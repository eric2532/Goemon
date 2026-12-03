extends "res://tests/forest-shrine/shin_sword_rush_test.gd"
const CLICK_OUT="res://build/Other Files/Asset Toolkit/Click Forgiveness/"

func fixture_attack_speed(id:int,value:float):
 var key=preload("res://scripts/character_balance.gd").key_for(id)
 game.character_tuning[key]["attack_speed"]=value
 check(is_equal_approx(game.player.combat_tuning("attack_speed"),value),"Fixture actually applies attack speed %.2f"%value)

func camera_frame():
 var rig=game.camera_rig
 rig.yaw=0;rig.pitch=game.COMBAT_CAMERA_PITCH;rig.combat_camera_angle=0
 rig.character_screen_offset=0;rig.reset_follow();rig.current_distance=rig.combat_distance();rig.update_camera(0)

func capture_click(stem:String):
 if DisplayServer.get_name()=="headless":return
 game.crowd.present_army(game.army_runtime.render_snapshot(),[])
 game.army_runtime.flush_presentation();game.forest_ui.sync()
 await frames(2);await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(CLICK_OUT+stem+".png")==OK,"Captured "+stem)

func screen_edges():
 for viewport in [Vector2i(1280,800),Vector2i(960,640)]:
  root.size=viewport;await frames(2)
  for distance in [12.0,30.0,60.0]:
   for side in [-1.0,1.0]:
    await settle(game.player.RogueRoster.KAZI_ID)
    var target=place_target(distance)
    var bounds:AABB=target.combat_bounds()
    var camera:Camera3D=game.camera_rig.camera
    var anchor=bounds.get_center()
    camera.global_position=anchor+Vector3(0,8,distance+8)
    camera.look_at(anchor);camera.make_current()
    var depth=-camera.to_local(anchor).z
    var center:Vector2=game.crosshair_screen_position()
    var pixel_width=camera.project_position(center+Vector2.RIGHT,depth).distance_to(camera.project_position(center,depth))
    var margin=pixel_width*10.0*viewport.y/800.0
    var original:Vector3=camera.global_position
    camera.global_position.x=anchor.x+side*(bounds.size.x*.5+game.CHASE_CLICK_PADDING+margin*.7)
    await physics_frame;await physics_frame
    var label="%s / %.0fm / side %.0f"%[viewport,distance,side]
    check(game.enemy_near_crosshair(120.0)==null,label+" reproduces the old edge miss")
    var kit=game.player.active_ability
    check(kit.primary_click_target().get("enemy")==target,label+" accepts the small screen margin")
    check(not kit.primary_in_range(target,Vector3.FORWARD),label+" retains actual melee reach")
    check(kit.mode.is_empty(),label+" hovering alone starts no attack")
    camera.global_position.x=anchor.x+side*(bounds.size.x*.5+game.CHASE_CLICK_PADDING+margin*1.5)
    await physics_frame
    check(kit.primary_click_target().is_empty(),label+" rejects aim outside the margin")
    camera.global_position=original

func close_roster():
 root.size=Vector2i(1280,800);await frames(2)
 var misses=0
 for id in game.player.RogueRoster.CROSSGATE:
  await settle(id)
  var target=place_target(1.4,1.4)
  camera_frame();await physics_frame;await physics_frame
  var camera:Camera3D=game.camera_rig.camera
  var kit=game.player.active_ability
  var pitch:float=game.camera_rig.pitch
  if game.enemy_near_crosshair(120.0)==null:misses+=1
  check(camera.unproject_position(target.combat_bounds().get_center()).y>game.crosshair_screen_position().y,"%d close body sits below the reticle"%id)
  check(kit.primary_click_target().get("enemy")==target,"%d accepts the close body without looking down"%id)
  click_attack()
  check(kit.selected_primary_enemy()==target and kit.mode=="attack","%d click starts its existing attack"%id)
  check(game.camera_rig.pitch==pitch,"%d leaves camera pitch unchanged"%id)
  kit.cancel(true)
 check(misses>0,"The normal camera reproduces the close side-selection failure (%d roster cases)"%misses)

func close_contacts():
 await settle(game.player.RogueRoster.KAZI_ID)
 var p=game.player
 var target=place_target(1.4,1.4)
 camera_frame();await physics_frame;await physics_frame
 var kit=p.active_ability
 var before:float=target.hp
 await capture_click("close-before-click")
 click_attack()
 await driver.advance(1,func(_dt):advance(22,false))
 check(target.hp<before,"The close click lands a real native melee contact")
 await capture_click("close-contact")
 kit.cancel(true)
 var nodes=get_node_count()
 for i in 30:
  click_attack();kit.cancel(true)
 check(get_node_count()<=nodes,"Repeated close clicks add no targeting nodes")
 await settle(game.player.RogueRoster.KAZI_ID)
 target=place_target(3.5)
 camera_frame();await physics_frame;await physics_frame
 check(kit.primary_click_target().get("enemy")==target,"The cover fixture starts with a selectable close target")
 var wall=StaticBody3D.new();wall.collision_layer=1
 var collider=CollisionShape3D.new();var shape=BoxShape3D.new()
 shape.size=Vector3(5,6,.2);collider.shape=shape;wall.add_child(collider);game.add_child(wall)
 wall.global_position=home+Vector3(0,2,-.25)
 await physics_frame;await physics_frame
 check(kit.primary_click_target().is_empty(),"Close allowance respects solid cover")
 wall.queue_free();await physics_frame;await physics_frame
 game.model.visible_cells.clear()
 check(kit.primary_click_target().is_empty(),"Close allowance respects fog")
 game.model.update_vision(home)
 game.camera_rig.yaw=PI;game.camera_rig.reset_follow();game.camera_rig.update_camera(0)
 check(kit.close_primary_target()==null,"Close allowance rejects enemies behind the camera direction")
 camera_frame()
 var explicit=place_target(20.0)
 kit.primary_tab_target=weakref(explicit)
 check(kit.primary_click_target().get("enemy")==explicit,"An explicit target lock takes priority over close allowance")
 kit.primary_tab_target=null
 explicit=place_target(20.0,-5.0)
 game.camera_rig.camera.look_at(AttackChain.effect_anchor(explicit).position)
 await physics_frame;await physics_frame
 check(kit.primary_click_target().get("enemy")==explicit,"A directly aimed distant enemy takes priority over close allowance")
 target.mark_dead()
 check(kit.close_primary_target()==null,"Dead close targets and distant enemies cannot enter the close allowance")

func slow_windup():
 for id in [game.player.RogueRoster.KAZI_ID,game.player.RogueRoster.SHIN_ID]:
  await settle(id)
  var p=game.player
  fixture_attack_speed(id,.25)
  game.update_character_tuning(id,"accuracy",100)
  var target=place_target(1.3,1.8)
  camera_frame();await physics_frame;await physics_frame
  var kit=p.active_ability
  check(game.enemy_near_crosshair(120.0,game.CHASE_CLICK_PADDING,false,kit.PRIMARY_CLICK_SCREEN_MARGIN)==null,"%d crowded body needs the close allowance beyond the screen margin"%id)
  check(kit.close_primary_target()==target,"%d close allowance finds the crowded body"%id)
  var before:float=target.hp
  var camera_before:Transform3D=game.camera_rig.camera.global_transform
  var player_before:Vector3=p.position
  click_attack()
  check(kit.selected_primary_enemy()==target,"%d slow attack accepts the close side target"%id)
  for frame in 120:
   if not kit.state.get("primary_committed",false):
    var angle=lerpf(PI/4,PI*.7,minf(1.0,frame/20.0))
    var point=home+Vector3(sin(angle),0,-cos(angle))*lerpf(1.98,.9,minf(1.0,frame/20.0))
    game.army_runtime.native.set_pose(target.handle,point,0)
    game.army_runtime.sync_targets()
   await driver.advance(1,func(_dt):advance(1,false))
   if target.hp<before:break
  check(target.hp<before,"%d slow windup follows an enemy crowding past the player until actual contact"%id)
  check(p.position.distance_to(player_before)<.1 and game.camera_rig.camera.global_transform==camera_before,"%d slow hit needs no repositioning or camera adjustment"%id)
  kit.cancel(true)

func run():
 create_timer(180).timeout.connect(func():printerr("CLICK_FORGIVENESS_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(CLICK_OUT);root.size=Vector2i(1280,800)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow();await setup_fixture(doc.data)
 game.set_process(false);game.set_process_input(false);game.set_process_unhandled_input(false)
 game.camera_rig.set_process_input(false);game.camera_rig.set_process_unhandled_input(false)
 game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.music.stop();game.settings.forest_pet_loadout=[]
 game.training_dummy.position=home+Vector3.DOWN*1000;root.gui_release_focus()
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 await screen_edges()
 await close_roster()
 await close_contacts()
 await slow_windup()
 game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("CLICK_FORGIVENESS_RESULT checks=%d failures=%d"%[checks,failures])
 quit(1 if failures else 0)
