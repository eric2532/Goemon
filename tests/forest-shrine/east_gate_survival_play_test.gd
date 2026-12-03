extends "res://tests/forest-shrine/east_gate_survival_test.gd"
const OUT="res://build/Other Files/Asset Toolkit/East Gate Survival/"
func _initialize():
 create_timer(300).timeout.connect(func():printerr("SURVIVAL_PLAY_TIMEOUT");quit(1))
 run.call_deferred()
func capture(label_:String):
 if DisplayServer.get_name()=="headless":return
 game.world.sync(0);game.army_runtime.flush_presentation();game.forest_ui.sync()
 for i in 3:await process_frame
 RenderingServer.force_draw()
 root.get_texture().get_image().save_png(OUT+label_+".png")
func run():
 DirAccess.make_dir_recursive_absolute(OUT)
 root.size=Vector2i(1280,800)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-gate-survival-play-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 await capture("menu")
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit()
 game.settings.gear_loadouts={};game.settings.skill_item_loadouts={};game.settings.spell_loadouts={};game.settings.cosmetic_loadouts={};game.settings.accessory_drops={};game.settings.sword_upgrades={};game.settings.forest_pet_loadout=game.model.waves.Pets.DEFAULT.duplicate()
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false
 game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 var summon=InputEventKey.new();summon.physical_keycode=KEY_P;summon.pressed=true;game._input(summon)
 var s=game.east_gate_survival;var initial_level=game.model.team_progression.level
 check(not game.tuning.invincible and game.player.run_upgrades.damage==0,"Early-wave fighter has ordinary damage and vulnerability")
 await capture("four-approaches")
 var boss_seen=false;var elapsed=0.
 while elapsed<210 and s.stage!="reward" and game.player.hp>0:
  if s.stage=="bosses"and not boss_seen:
   check(elapsed>=99.9,"First wave gives its small regular packs at least one hundred seconds to arrive")
   check(s.live().filter(func(e):return e.get("survival_primary",false)).size()==4,"Four identical primary bosses spawn")
   boss_seen=true;await capture("four-bosses")
  var targets=s.live()
  targets.sort_custom(func(a,b):return a.pos.distance_squared_to(game.player.position)<b.pos.distance_squared_to(game.player.position))
  if not targets.is_empty():
   var target=game.army_runtime.enemy_target(targets[0].id)
   if is_instance_valid(target):
    game.player.active_ability.primary_hold_target=weakref(target)
  await physics_frame;elapsed+=1./60.
 check(boss_seen and s.stage=="reward"and game.player.hp>0,"Ordinary loadout defeats the complete early wave")
 check(game.model.team_progression.level>initial_level,"Original kill XP levels the player")
 check(not game.explore_access.enabled()and game.explore_access.encounters.is_empty(),"No Explore stories or return portals enter Survival")
 await capture("weapon-reward")
 print("SURVIVAL_PLAY_STATE elapsed=",elapsed," hp=",game.player.hp," stage=",s.stage," level=",game.model.team_progression.level," kills=",game.kills," peak=",s.peak_alive," lane_arrivals=",s.lane_arrivals)
 if s.stage=="reward":
  var slot=game.exploration_loot.slots.filter(func(row):return row.active and row.get("boss",false))[0]
  game.player.position=slot.pos+Vector3.UP*.15
  for i in 3:await physics_frame
  check(game.exploration_loot.open_nearest(),"Center reward uses the normal chest interaction")
  s.tick(.1)
  check(game.exploration_loot.opened_chests.has(s.reward_key)and s.intermission_left>0,"Weapon is saved during the automatic countdown")
  var previous=s.index
  for i in 120:await physics_frame
  check(s.index==previous,"Collection break allows time to equip")
  game.show_equipment_hub(true)
  check(is_instance_valid(game.equipment_hub),"Wave reward can be equipped in the ordinary Equipment screen")
  game.enter_equipped_map()
  s.tick(s.intermission_left+.01)
  check(s.index==previous+1 and s.stage=="groups"and s.live().size()>0,"Automatic Next Wave continues the full run")
 print("SURVIVAL_PLAY_RESULT checks=",checks," failures=",failures)
 game.settings_path="/tmp/east-gate-survival-play-cleanup.cfg"
 quit(1 if failures else 0)
