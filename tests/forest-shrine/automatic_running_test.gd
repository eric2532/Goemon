extends "res://tests/forest-shrine/crossgate_primary_targeting_test.gd"

const RUN_OUT="res://build/Other Files/Asset Toolkit/Automatic Running/"

func check_contexts():
 var m=game.model;var p=game.player
 var area=m.falan_area;var floor_id=m.falan_floor;var position=p.position
 for town in ["city","castle","il_village","alyut","laruka","venoa","kili","ghana"]:
  m.falan_area=town
  check(not game.player_auto_runs(),town+" keeps walking by default")
 for field in ["","freyja","south_gate","sokia_coast","sokia_desert","ghana_road"]:
  m.falan_area=field
  check(game.player_auto_runs(),field+" runs by default")
 var regions=game.FalanTour.Regions
 for joined in regions.CONNECTED_VILLAGES:
  m.falan_area=joined
  var village:String=regions.CONNECTED_VILLAGES[joined]
  var center:Vector2=regions.village_transform(village)*regions.village_bounds(village).get_center()
  p.position=Vector3(center.x,0,center.y)*m.falan_scale
  check(not game.player_auto_runs(),village+" walks inside its joined field boundary")
  p.position=Vector3(10000,0,10000)
  check(game.player_auto_runs(),village+" resumes running outside its boundary")
 m.falan_area="interior"
 for id in [1000,2010,3010,51004,51005,4201,51011,51012,51018,59520]:
  m.falan_floor=id
  check(not game.player_auto_runs(),"Town floor %d walks by default"%id)
 for id in [11003,13001,51001,51009,59500,59501,59510]:
  m.falan_floor=id
  check(game.player_auto_runs(),"Field/dungeon %d runs by default"%id)
 m.falan_area=area;m.falan_floor=floor_id;p.position=position

func move_case(running:bool,slow:bool=false):
 var p=game.player
 p.smoke_move=Vector2.RIGHT
 if slow:Input.action_press("walk_modifier")
 else:Input.action_release("walk_modifier")
 await driver.advance(30,func(_dt):advance(1,false))
 if DisplayServer.get_name()!="headless" and p.character_id==p.RogueRoster.KAZI_ID:
  var stage="ctrl" if slow else "field-run" if game.model.falan_area!="city" else "town-sprint" if running else "town-walk"
  game.camera_rig.camera.global_position=p.position+Vector3(6,5,10)
  game.camera_rig.camera.look_at(p.position+Vector3.UP)
  for frame in 4:
   await driver.advance(2,func(_dt):advance(1,false))
   await RenderingServer.frame_post_draw
   check(root.get_texture().get_image().save_png(RUN_OUT+stage+"-%d.png"%frame)==OK,"Captured "+stage)
 var speed=2.2 if slow else p.combat_tuning("sprint_speed" if running else "walk_speed")*p.movement_multiplier()
 check(absf(p.velocity.x-speed)<.02,"%d %s reaches %.1f m/s"%[p.character_id,"slow walk" if slow else "run" if running else "walk",speed])
 check(p.model.current_clip.begins_with("3:" if running and not slow else "1:"),"%d movement and animation agree"%p.character_id)
 p.smoke_move=Vector2.ZERO;Input.action_release("walk_modifier")
 await driver.advance(15,func(_dt):advance(1,false))

func run():
 create_timer(300).timeout.connect(func():printerr("AUTOMATIC_RUNNING_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(RUN_OUT)
 root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 game.set_process(false);game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.model.waves.patrol_posts.clear();game.model.waves.crossgate_pet_test=true
 game.settings.forest_pet_loadout=[];game.settings.gear_loadouts={}
 game.training_dummy.position=home+Vector3.DOWN*1000
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 for node in [game,game.camera_rig]:node.set_process_input(false);node.set_process_unhandled_input(false)
 Input.action_release("sprint");Input.action_release("walk_modifier")
 check_contexts()
 var original_area:String=game.model.falan_area
 for id in game.player.RogueRoster.CROSSGATE:
  game.model.falan_area=original_area
  await settle(id)
  var p=game.player;var kit=p.active_ability
  if kit.primary_is_ranged():
   game.settings.gear_loadouts={Gear.character_key(id):{"1":"weapon:sword"}}
   Gear.apply(p)
  p.timed_dodge.shadow_counter_enabled=false
  var target=place_target(kit.primary_reach()+10)
  await aim_sword(target);click_attack()
  check(kit.mode=="primary_approach","%d left click approaches an out-of-range enemy"%id)
  await driver.advance(3,func(_dt):advance(1,false))
  check(kit.mode=="primary_approach" and p.model.current_clip.begins_with("3:") and p.model.locomotion.actual_speed>2.5,"%d approaches with running frames without Shift or dash boots"%id)
  if DisplayServer.get_name()!="headless" and id==p.RogueRoster.KAZI_ID:
   for frame in 4:
    await driver.advance(1,func(_dt):advance(1,false))
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(RUN_OUT+"click-run-%d.png"%frame)==OK,"Captured click approach")
  kit.cancel(true)
  # Isolate the click animation from automatic field running.
  game.model.falan_area="city"
  kit.begin_primary_approach(target,(target.position-p.position).normalized())
  p.model.locomotion_velocity=Vector3.RIGHT*18
  p.model.animate(DT,18,true,0,0,false,0,false)
  check(p.model.current_clip.begins_with("3:"),"%d click approach also runs in a walking context"%id)
  kit.cancel(true)
  game.model.falan_area=original_area;await settle(id)
  await move_case(true)
  await move_case(true,true)
  game.model.falan_area="city";await settle(id)
  await move_case(false)
  Input.action_press("sprint");await move_case(true);Input.action_release("sprint")
  if DisplayServer.get_name()!="headless" and id==p.RogueRoster.KAZI_ID:
   game.camera_rig.camera.global_position=p.position+Vector3(6,5,10)
   game.camera_rig.camera.look_at(p.position+Vector3.UP)
   await RenderingServer.frame_post_draw
   check(root.get_texture().get_image().save_png(RUN_OUT+"kaz-town.png")==OK,"Captured current gameplay")
 game.model.falan_area=original_area
 game.queue_free();driver.queue_free();await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("AUTOMATIC_RUNNING_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
