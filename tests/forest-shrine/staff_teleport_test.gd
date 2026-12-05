extends "res://tests/forest-shrine/timed_dodge_test.gd"
const TELEPORT_OUT="res://build/Other Files/Asset Toolkit/Staff Teleport/"
const Gear=preload("res://scripts/forest/equipment.gd")

func snap_case(id:int):
 if id in [34,36]:game.settings.kaz_skin=preload("res://scripts/kaz_skins.gd").MAZE if id==36 else preload("res://scripts/kaz_skins.gd").DEFAULT
 await settle(id)
 var p=game.player
 p.timed_dodge.shadow_counter_enabled=false
 var owner=Gear.character_key(id)
 var routes:Dictionary=Gear.allowed(id,game.settings)
 if not routes.has("staff"):return
 check(game.save_equipment_loadouts({owner:{"1":"weapon:staff","accessory:1":"accessory:21884"}},{},{}),"Equip staff and free backstep for %d"%id)
 check(p.model.current_weapon()=="staff","Equipped weapon identifies staff for %d"%id)
 var start:Vector3=p.position
 var health:float=p.hp
 var presentation=game.crowd.army.presentation
 presentation.clear()
 if id==p.RogueRoster.RUBY_ID:await smoke_capture("before")
 p.mana=5
 key();key(false)
 var expected:Vector3=p.model.kagerou_step*p.model.KAGEROU_BACK_TICKS*p.timed_dodge.STAFF_DISTANCE
 check(p.timed_dodge.teleporting and Vector3(p.position.x-start.x,0,p.position.z-start.z).distance_to(expected)<.1,"Staff %d instantly teleports five ordinary dodge distances"%id)
 check(p.timed_dodge.reacting and p.invuln>0 and p.mana==15,"Teleport preserves protection and one MP reward for %d"%id)
 check(game.last_sound_voice.get_meta("kind","")=="cg_staff_teleport" and game.last_sound_voice.stream==preload("res://assets/audio/crossgate/cgsys10a.wav"),"Staff teleport plays selected source sound 61 through the existing voice pool for %d"%id)
 var smoke:Array=presentation.effects.filter(func(e):return e.kind=="staff-teleport")
 check(smoke.size()==2 and smoke[0].position.distance_to(start+Vector3.UP*p.model.standing_height()*.5)<.01 and smoke[1].position.distance_to(p.position+Vector3.UP*p.model.standing_height()*.5)<.01,"One original puff stays at departure and one at arrival for %d"%id)
 var endpoint:Vector3=p.position
 key();key(false);key(true,true);key(false)
 check(p.position.is_equal_approx(endpoint) and p.mana==15,"Cooldown and key echoes cannot repeat teleport or MP for %d"%id)
 p.take_hit_from(1,Vector3.BACK,false,0)
 check(p.hp==health,"Teleport keeps dodge immunity for %d"%id)
 if id==p.RogueRoster.RUBY_ID:
  await driver.advance(1,func(_dt):advance(4,false))
  await smoke_capture("puffs")
 await driver.advance(1,func(_dt):advance(50,false))
 check(Vector3(p.position.x-endpoint.x,0,p.position.z-endpoint.z).length()<.1 and not p.timed_dodge.reacting,"Teleport finishes without another step or return for %d"%id)
 check(not presentation.effects.any(func(e):return e.kind=="staff-teleport"),"Both smoke slots expire for %d"%id)
 check(game.save_equipment_loadouts({},{},{}),"Restore original equipment for %d"%id)

func smoke_capture(stem:String):
 if DisplayServer.get_name()=="headless":return
 game.camera_rig.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 game.camera_rig.camera.size=21
 game.camera_rig.camera.global_position=home+Vector3(14,17,22)
 game.camera_rig.camera.look_at(home+Vector3(0,1,5.5))
 game.army_runtime.flush_presentation();game.crowd.army.presentation.draw_effects();game.forest_ui.sync()
 await frames(2);await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(TELEPORT_OUT+stem+".png")==OK,"Captured in-game "+stem)

func run():
 cfg=TELEPORT_OUT+"test-settings.cfg"
 create_timer(240).timeout.connect(func():printerr("STAFF_TELEPORT_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(TELEPORT_OUT)
 root.size=Vector2i(1280,800)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow();await setup_fixture(doc.data)
 game.set_process(false);game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.music.stop();game.settings.forest_pet_loadout=[];game.model.waves.crossgate_pet_test=true;game.model.waves.patrol_posts.clear()
 game.training_dummy.position=home+Vector3.DOWN*1000
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 for id in game.player.RogueRoster.CROSSGATE:await snap_case(id)
 await settle(game.player.RogueRoster.RUBY_ID)
 var p=game.player
 p.timed_dodge.shadow_counter_enabled=false
 check(p.model.current_weapon()=="staff","Ruby's native staff also selects teleport")
 var attacker=spawn();check(await wait_warning(),"Native attacker opens timed staff teleport")
 game.update_character_tuning(p.character_id,"counter_chance",100)
 var start:Vector3=p.position
 key();key(false)
 check(p.position.distance_to(start)>1 and not p.active_ability.shin_counter.is_empty() and p.active_ability.shin_counter.source==attacker.id and p.active_ability.shin_counter.origin.is_equal_approx(start),"Timed teleport keeps counter anchored to the original attacker and departure")
 finish_counter()
 await settle(p.RogueRoster.RUBY_ID);p.timed_dodge.shadow_counter_enabled=false
 var owner=Gear.character_key(p.character_id)
 check(game.save_equipment_loadouts({owner:{"accessory:1":"accessory:21884"}},{},{}),"Equip boots for blocked-path teleport")
 var wall=StaticBody3D.new();wall.collision_layer=1
 var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(5,4,.25);shape.shape=box;wall.add_child(shape);game.add_child(wall);wall.global_position=home+Vector3(0,1,3)
 await physics_frame;await physics_frame
 key();key(false)
 check(p.position.z>=home.z and p.position.z<home.z+2.7,"Teleport stops before a wall instead of crossing it")
 wall.queue_free();await physics_frame;await physics_frame
 await settle(p.RogueRoster.RUBY_ID);p.timed_dodge.shadow_counter_enabled=false
 var nodes=0;var resources=0.0
 for i in 35:
  if i==5:nodes=get_node_count();resources=Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
  p.position=home;p.velocity=Vector3.ZERO;key();key(false)
  await driver.advance(1,func(_dt):advance(50,false))
 check(get_node_count()<=nodes and Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)<=resources,"Thirty warmed teleports retain no new nodes or resources")
 p.timed_dodge.reset()
 check(not p.timed_dodge.teleporting and not p.timed_dodge.reacting,"Reset clears teleport state")
 print("STAFF_TELEPORT_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
 game.queue_free();current_scene=null;await frames(3)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg));quit(1 if failures else 0)
