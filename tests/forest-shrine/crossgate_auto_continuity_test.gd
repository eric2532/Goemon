extends "res://tests/forest-shrine/crossgate_mouse_auto_attack_test.gd"
const ACTIVE_SKILLS=["shin/sure-strike","shin/double-edge","kazi/guard-break","shin/meditation","kazi/combo","bee/blink-flurry","uru/recovery","uru/spirit","kazi/moon","kazi/qigong","kazi/fire","kazi/ice","kazi/wind","kazi/meteor","kazi/kagerou","bog/cave-bears","lancelot/random-shot","lancelot/barrage-shadows","blademaster/mirror-image"]
var continuity_target:Ninja

func continuity_ticks(count:int):
 await driver.advance(1,func(_dt):
  for i in count:
   if is_instance_valid(continuity_target) and not continuity_target.dead:
    game.camera_rig.camera.global_position=game.player.global_position+Vector3(0,5,10)
    game.camera_rig.camera.look_at(AttackChain.effect_anchor(continuity_target).position)
   advance(1,false)
   for shot in shots:
    if is_instance_valid(shot) and shot.pool_live:shot._physics_process(DT))

func begin_auto(id:int):
 game.player.set_auto_attack(false);await settle(id)
 fixture_attack_speed(id,1.0);game.update_character_tuning(id,"accuracy",100)
 continuity_target=place_target(3.0)
 await point_at(continuity_target);toggle_key();await continuity_ticks(1)

func resume_check(label_:String):
 var p=game.player;var kit=p.active_ability
 var resumed=false
 for i in 69:
  await continuity_ticks(7)
  if not p.spell_loadout.primary_skill_busy() and kit.primary_can_yield_to_skill():resumed=true;break
 check(p.auto_attack_enabled and resumed,label_+" returns to a normal attack with auto still enabled")
 if not resumed:
  print("AUTO_RESUME_TRACE label=",label_," mode=",kit.mode," action=",kit.ticket.get("action")," skill=",kit.ticket.get("skill_id")," current=",p.spell_loadout.current," aim=",p.auto_aim_target()," target=",continuity_target," offset=",kit.primary_target_offset(continuity_target)," player=",p.position," target_position=",continuity_target.position)
  return
 var hits_before:int=kit.primary_combo_hits
 await continuity_ticks(180)
 check(p.auto_attack_enabled and kit.primary_combo_hits>hits_before,label_+" lands a fresh normal hit after resuming")

func skill_case(id:int,skill:String):
 game.player.set_auto_attack(false);await settle(id)
 var p=game.player;var kit=p.active_ability;var loadout=p.spell_loadout
 var spec:Dictionary=loadout.Catalog.all()[skill]
 if not loadout.Catalog.weapon_compatible(spec,p.model):return
 fixture_attack_speed(id,1.0);game.update_character_tuning(id,"accuracy",100)
 check(loadout.equip(id,"equip",skill),"%d equips %s"%[id,skill])
 p.mana=p.max_mana;kit.clear_cooldowns();loadout.clear_cooldowns()
 continuity_target=place_target(3.0)
 await point_at(continuity_target);toggle_key();await continuity_ticks(1)
 var prepared=loadout.instances.get("%d:%s"%[id,skill])
 if prepared!=null:check(not prepared.busy(),"%d / %s prepared controller stays idle before its skill press"%[id,skill])
 var mana_before:float=p.mana
 loadout.number_input(1,true);loadout.number_input(1,false)
 var label_="%d / %s"%[id,skill]
 if p.mana>=mana_before:
  var instance=loadout.instances.get("%d:%s"%[id,skill])
  var controller=instance.controller if instance!=null else kit
  print("AUTO_CAST_TRACE label=",label_," grounded=",p.is_on_floor()," mode=",controller.get("mode")," cooldown=",controller.get("combo_cooldown")," hop=",controller.next_combo_hop({},32.0) if controller.has_method("next_combo_hop") else {}," slot=",loadout.numbered_slots[0])
 check(p.mana<mana_before,label_+" actually casts through its numbered slot")
 check(p.auto_attack_enabled,label_+" preserves the enabled toggle")
 await resume_check(label_)
 p.set_auto_attack(false)

func interrupt_cases(id:int):
 for status in [1,2,5]:
  await begin_auto(id)
  var p=game.player;p.invuln=0;p.apply_cursed_affliction(status,.2,continuity_target.forest_id)
  check(p.auto_attack_enabled,"%d status %d keeps auto enabled"%[id,status])
  await resume_check("%d status %d"%[id,status])
 await begin_auto(id)
 var p=game.player;var kit=p.active_ability
 p.accessory_bonuses.backstep=1;p.timed_dodge.shadow_counter_enabled=false
 tap("timed_dodge")
 check(p.timed_dodge.reacting and p.auto_attack_enabled,"%d dodge starts without clearing auto"%id)
 await resume_check("%d dodge"%id)
 p.accessory_bonuses.erase("backstep")
 await begin_auto(id)
 var defense_serial:int=p.crossgate_attack_serial
 var defend=InputEventAction.new();defend.action="defend";defend.pressed=true;p._unhandled_input(defend)
 await continuity_ticks(90)
 check(p.defend_held and p.auto_attack_enabled and p.crossgate_attack_serial==defense_serial,"%d defense suspends new automatic attacks without clearing the toggle"%id)
 defend.pressed=false;p._input(defend)
 await resume_check("%d defense release"%id)
 game.paused=true;var serial:int=p.crossgate_attack_serial
 await continuity_ticks(30)
 check(p.auto_attack_enabled and p.crossgate_attack_serial==serial,"%d pause preserves auto without advancing attacks"%id)
 game.paused=false
 await resume_check("%d unpause"%id)
 kit.hit();check(p.auto_attack_enabled,"%d hurt recovery preserves auto"%id)
 await resume_check("%d hurt recovery"%id)
 game.player.set_auto_attack(false)

func menu_cases():
 var id:int=game.player.RogueRoster.KAZI_ID
 for panel in ["status","pets","equipment","level-up"]:
  await begin_auto(id)
  var p=game.player;var kit=p.active_ability
  var next=place_target(3.0,3.0);await physics_frame;await physics_frame
  if panel=="status":game.show_status_panel()
  elif panel=="pets":game.show_pet_loadout()
  elif panel=="equipment":game.show_equipment_hub(true)
  else:
   var progress=game.model.team_progression
   progress.cards_enabled=true;progress.level=2;progress.choices=0
   progress.offer.assign(["stat/vitality"]);progress.offer_rarities.assign([-1])
   game.show_team_upgrade()
  check(game.paused and paused and p.auto_attack_enabled,panel+" panel suspends gameplay without clearing auto")
  continuity_target=next
  var serial:int=p.crossgate_attack_serial
  await continuity_ticks(14)
  check(p.crossgate_attack_serial==serial,panel+" panel cannot advance auto attacks while open")
  if panel=="status":game.close_status_panel()
  elif panel=="pets":game.close_pet_loadout()
  elif panel=="equipment":game.back_from_equipment()
  else:check(game.choose_team_upgrade("stat/vitality",game.model.team_progression.choice_level()),"Level-up fixture chooses its offered card")
  check(not game.paused and not paused and p.auto_attack_enabled,panel+" panel resumes with auto still enabled")
  check(p.auto_aim_target()==continuity_target,panel+" close reads the new mouse aim instead of its pre-menu target")
  await resume_check(panel+" close")
  p.set_auto_attack(false)

func repeated_casts():
 var id:int=game.player.RogueRoster.KAZI_ID
 await begin_auto(id)
 var p=game.player;var loadout=p.spell_loadout
 check(loadout.equip(id,"equip","kazi/qigong"),"Repeated-use fixture equips Qi")
 var nodes=0;var resources=0.0
 for cycle in 10:
  p.mana=p.max_mana;loadout.clear_cooldowns()
  loadout.number_input(1,true);loadout.number_input(1,false)
  await resume_check("Repeated Qi %d"%cycle)
  game.sound_library.cancel();await frames(3)
  print("AUTO_REPEAT_MEMORY cycle=",cycle," nodes=",get_node_count()," resources=",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
  if cycle==2:nodes=get_node_count();resources=Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
 check(get_node_count()<=nodes and Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)<=resources,"Repeated skill/auto continuation adds no warmed nodes or resources")
 p.set_auto_attack(false)

func weapon_case():
 var id:int=game.player.RogueRoster.LANCELOT_ID
 await begin_auto(id)
 var p=game.player;var gear=preload("res://scripts/forest/equipment.gd")
 game.show_equipment_hub(true)
 var hub=game.equipment_hub
 hub.selected_item="weapon:sword";hub.selected_slot="1";hub.equip_selected()
 check(gear.equipped(game.settings.gear_loadouts,id)=="weapon:sword","Equipment UI equips a compatible sword during automatic bow attacks")
 if p.model.current_weapon()!="sword":print("AUTO_EQUIPMENT_TRACE character=",p.character_id," wearer=",hub.wearer_key," status=",hub.status.text," compatible=",gear.allowed(id,game.settings).keys()," equipped=",gear.equipped(game.settings.gear_loadouts,id))
 check(p.auto_attack_enabled and p.model.current_weapon()=="sword","Changing the equipped weapon preserves auto intent")
 game.back_from_equipment()
 await resume_check("Weapon swap to sword")
 game.show_equipment_hub(true)
 hub=game.equipment_hub;hub.selected_item="weapon:bow";hub.selected_slot="1";hub.equip_selected()
 check(gear.equipped(game.settings.gear_loadouts,id)=="weapon:bow","Equipment UI restores the compatible bow during auto attacks")
 game.back_from_equipment()
 await resume_check("Weapon swap to bow")
 p.set_auto_attack(false)

func native_weapon_cases(id:int):
 var skills=preload("res://scripts/spells/skill_balance.gd")
 var gear=preload("res://scripts/forest/equipment.gd")
 var p=game.player
 var native_id:String=p.RogueRoster.CROSSGATE[id].id+"/two-birds"
 if skills.all().has(native_id) and gear.allowed(id,game.settings).has("polearm"):
  await begin_auto(id)
  p.model.apply_gear_weapon("polearm",gear.allowed(id,game.settings).polearm)
  p.active_ability.cancel(true);p.active_ability.clear_cooldowns()
  game.balance_lab_trial={"skills":{"equip":"shin/two-birds"}}
  p.spell_loadout.refresh_numbered_slots();p.mana=p.max_mana
  p.spell_loadout.number_input(1,true);p.spell_loadout.number_input(1,false)
  check(p.auto_attack_enabled and p.active_ability.ticket.get("skill_id")=="shin/two-birds","%d native Two Birds executes without clearing auto"%id)
  await resume_check("%d native Two Birds"%id)
  game.balance_lab_trial={};p.set_auto_attack(false)
 if p.RogueRoster.has_crossgate_throws(id):
  await begin_auto(id)
  p.model.set_maze_weapon(p.RogueRoster.MazeWeapon.KUNAI);p.active_ability.prepare_projectiles()
  p.active_ability.cancel(true);p.active_ability.clear_cooldowns()
  game.balance_lab_trial={"skills":{"equip":"maze/blade-dance"}}
  p.spell_loadout.refresh_numbered_slots();p.mana=p.max_mana
  p.spell_loadout.number_input(1,true);p.spell_loadout.number_input(1,false)
  check(p.auto_attack_enabled and p.active_ability.ticket.get("skill_id")=="maze/blade-dance","%d native Blade Dance executes without clearing auto"%id)
  await resume_check("%d native Blade Dance"%id)
  game.balance_lab_trial={};p.set_auto_attack(false)

func run():
 create_timer(900).timeout.connect(func():printerr("AUTO_CONTINUITY_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute("res://build/Other Files/Asset Toolkit/Auto Continuity")
 cfg="res://build/Other Files/Asset Toolkit/Auto Continuity/settings-%d.cfg"%OS.get_process_id()
 root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow();await setup_fixture(doc.data)
 game.set_process(false);game.set_process_input(false);game.set_process_unhandled_input(false)
 game.camera_rig.set_process_input(false);game.camera_rig.set_process_unhandled_input(false)
 game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.music.stop();game.settings.forest_pet_loadout=[];game.tuning.invincible=false;game.tuning.enemy_damage=1
 game.training_dummy.position=home+Vector3.DOWN*1000;root.gui_release_focus()
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 driver.process_mode=Node.PROCESS_MODE_ALWAYS
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 preload("res://scripts/character_projectile_pool.gd").service(game).launched.connect(func(shot):
  if not shots.has(shot):shots.append(shot)
  shot.set_physics_process(false))
 var ids=game.player.RogueRoster.CROSSGATE.keys()
 if "--representative" in OS.get_cmdline_user_args():ids=[game.player.RogueRoster.KAZI_ID,game.player.RogueRoster.MAZE_ID,game.player.RogueRoster.LANCELOT_ID]
 for id in ids:
  for skill in ACTIVE_SKILLS:await skill_case(id,skill)
  await native_weapon_cases(id)
  await interrupt_cases(id)
  print("AUTO_CONTINUITY_CHARACTER id=%d checks=%d failures=%d"%[id,checks,failures])
 await menu_cases()
 await weapon_case()
 await repeated_casts()
 game.player.set_auto_attack(false);game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("AUTO_CONTINUITY_RESULT checks=%d failures=%d"%[checks,failures])
 quit(1 if failures else 0)
