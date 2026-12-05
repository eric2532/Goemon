extends "res://tests/forest-shrine/crossgate_blast_coverage_test.gd"

const Lab=preload("res://scripts/forest/balance_lab_values.gd")
const Data=preload("res://scripts/forest/balance_lab_catalog.gd")
const Cards=preload("res://scripts/forest/balance_lab_cards.gd")
const QI="kazi/qigong"
const ALIAS="maze/qigong"
const EVIDENCE="res://build/Other Files/Asset Toolkit/Shared Spells/"

func run():
 root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 create_timer(300).timeout.connect(func():printerr("SHARED_SPELL_TIMEOUT");quit(1))
 var catalog=Skills.Catalog
 for id in Skills.all():
  var canonical:String=catalog.canonical_id(id)
  check(Skills.all().has(canonical),"Shared definition exists for "+id)
  check(catalog.canonical_id(canonical)==canonical,"Shared identity is stable for "+id)
  if canonical!=id:check(not catalog.available(Skills.all()[id]),"Alias stays out of visible choices: "+id)
 check(catalog.canonical_id("musashi/counter")=="musashi/counter","Retired unrelated skills keep their identity")
 var old={"skill/"+ALIAS:{"damage":2.0,"count":5},"skill/"+QI:{"damage":3.0},
  "skill/shin-special/two-birds":{"damage":2.0},"skill/shin/two-birds":{"size":1.5},
  "weapon_skill/weapon:sword/"+ALIAS:{"damage":4.0},"card/skill/"+ALIAS:{"enabled":0}}
 var shared=Lab.shared_skill_keys(old)
 check(shared["skill/"+QI]=={"damage":3.0,"count":5},"Shared Qi values win conflicts and retain alias-only fields")
 check(shared["skill/shin/two-birds"]=={"damage":2.0,"size":1.5},"Both native Two Birds settings merge into one skill")
 check(Lab.shared_skill_keys(shared)==shared,"Preset migration is idempotent")
 check(Lab.shared_skill_keys({42:{"damage":2},"skill/"+ALIAS:3}).is_empty(),"Malformed preset groups are rejected")
 check(Lab.skill_value(shared,"weapon:sword",QI,"damage",1)==4 and Lab.skill_value(shared,"weapon:sword",ALIAS,"damage",1)==4,"Both Qi IDs read the same weapon override")
 check(Cards.sanitize(old).has("card/skill/"+QI),"Old Qi upgrade cards migrate without disappearing")
 check(Cards.Team.skill_card_profile(shared,ALIAS+"|original:2818")==shared["card/skill/"+QI],"Saved pet Qi aliases read the same card tuning")
 check(Skills.sanitized({ALIAS:{"damage":2.0},QI:{"size":1.5}})=={QI:{"damage":2.0,"size":1.5}},"Saved ordinary tuning also merges by shared identity")
 var wire=preload("res://scripts/forest/pet_catalog.gd")
 check(wire.skill_codes([QI,ALIAS,"kazi/fire"])==PackedInt32Array([3,4,6]),"Pet wire aliases keep their stable codes")
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 var data=Data.new(game)
 var seen={}
 for id in data.skill_ids:
  var family:String=Skills.Levels.family(id)
  check(not seen.has(family),"One Balance Lab entry for "+family)
  seen[family]=true
 check("shin/two-birds" in data.skill_ids and not "shin-special/two-birds" in data.skill_ids,"Two Birds appears once")
 check(QI in data.skill_ids and not ALIAS in data.skill_ids,"Qi appears once")
 check(data.sanitize(old)==shared,"Full preset validation preserves migrated skill, weapon and card settings")
 seen.clear()
 for id in Cards.skill_ids():
  var family:String=Skills.Levels.family(id)
  check(not seen.has(family),"One upgrade card entry for "+family)
  seen[family]=true
 var p=game.player;var army=game.army_runtime
 game.set_process(false);army.set_process(false);army.set_physics_process(false)
 game.camera_rig.set_process(false);game.camera_rig.set_physics_process(false)
 game.model.waves.patrol_posts.clear();game.training_dummy.position=home+Vector3.DOWN*1000
 game.balance_lab_values=shared
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 home.y=game.model.surface_height(home.x,home.z)+.05
 for character in catalog.Roster.CROSSGATE:
  p.select_character(character);fresh();p.position=home;p.velocity=Vector3.ZERO
  await driver.advance(20,advance)
  p.mana=p.max_mana
  check(p.spell_loadout.equip(character,"equip",QI) and p.spell_loadout.equip(character,"surge",ALIAS),"Fighter %d accepts old and shared Qi assignments"%character)
  var instance=p.spell_loadout._instance(QI)
  check(instance==p.spell_loadout._instance(ALIAS) and not p.spell_loadout.instances.has("%d:%s"%[character,ALIAS]),"Fighter %d prepares one Qi controller"%character)
  instance.controller.clear_cooldowns()
  p.spell_loadout._cast(ALIAS,"surge")
  check(p.spell_loadout.current==instance and instance.controller.ticket.skill_id==QI,"Fighter %d casts the shared Qi ticket"%character)
  p.spell_loadout.cancel()
  var cooldown:float=instance.controller.cooldown
  p.spell_loadout._cast(QI,"equip")
  check(cooldown>0 and p.spell_loadout.current==null and instance.controller.cooldown==cooldown,"Fighter %d cannot bypass Qi cooldown with its alias"%character)
  check(Skills.effective(p,QI,"damage")==Skills.effective(p,ALIAS,"damage"),"Fighter %d shares Qi tuning"%character)
  for family in ["two-birds","blade-dance"]:
   var native_id:String=catalog.Roster.CROSSGATE[character].id+"/"+family
   if not Skills.all().has(native_id):continue
   var id:String=catalog.canonical_id(native_id)
   var item="weapon:polearm" if family=="two-birds" else "weapon:kunai"
   check(data.skill_compatible(id,item,character),"Fighter %d retains its native %s route"%[character,family])
  var gear=preload("res://scripts/forest/equipment.gd")
  if Skills.all().has(catalog.Roster.CROSSGATE[character].id+"/two-birds") and gear.allowed(character,game.settings).has("polearm"):
   p.model.apply_gear_weapon("polearm",gear.allowed(character,game.settings).polearm)
   p.active_ability.cancel(true);p.active_ability.clear_cooldowns()
   p.position=home;p.velocity=Vector3.DOWN*30;p.move_and_slide()
   check(p.model.current_weapon()=="polearm" and p.is_on_floor(),"Native Two Birds fixture has a spear and is on the ground")
   game.balance_lab_trial={"skills":{"sky_strike":"shin/two-birds"}}
   p.spell_loadout.refresh_numbered_slots();p.mana=p.max_mana
   p.spell_loadout.number_input(3,true);p.spell_loadout.number_input(3,false)
   check(p.active_ability.ticket.get("skill_id","")=="shin/two-birds" and p.active_ability.is_attacking(),"Fighter %d casts the single native Two Birds entry"%character)
   p.active_ability.cancel();game.balance_lab_trial={}
 if DisplayServer.get_name()!="headless":
  DirAccess.make_dir_recursive_absolute(EVIDENCE)
  var layer=CanvasLayer.new();root.add_child(layer)
  var editor=preload("res://scripts/forest/balance_lab_ui.gd").new();editor.game=game;layer.add_child(editor)
  editor.change_category(3);editor.search.text="氣功";editor.refresh_entries()
  check(editor.entries.item_count==1,"Rendered Lab search has one Qi entry")
  await frames(3);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(EVIDENCE+"one-qi-entry.png")==OK,"Captured the shared Qi entry")
  editor.search.text="一石二鳥";editor.refresh_entries()
  check(editor.entries.item_count==1,"Rendered Lab search has one Two Birds entry")
  await frames(3);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(EVIDENCE+"one-two-birds-entry.png")==OK,"Captured the shared Two Birds entry")
  layer.queue_free()
 game.queue_free();paused=false;await frames()
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("SHARED_SPELL_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
