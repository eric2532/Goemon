extends "res://tests/forest-shrine/crossgate_mouse_auto_attack_test.gd"
const REACH_OUT="res://build/Other Files/Asset Toolkit/Followup Reach/"

func click_attack():
 var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true
 event.position=game.crosshair_screen_position();event.global_position=event.position
 root.push_input(event,true);event.pressed=false;root.push_input(event,true)

func followup_case(id:int,approach:bool,repeats:int=1):
 await settle(id);fixture_attack_speed(id,1.0);game.update_character_tuning(id,"accuracy",100)
 var p=game.player;var kit=p.active_ability;var army=game.army_runtime
 var target=place_target(kit.primary_reach()+4)
 if not approach:
  var low=0.5;var high=kit.primary_reach()+5.0
  for i in 18:
   var middle=(low+high)*.5
   army.native.set_pose(target.handle,home+Vector3.FORWARD*middle,0);army.sync_targets()
   if kit.primary_in_range(target,Vector3.FORWARD):low=middle
   else:high=middle
  army.native.set_pose(target.handle,home+Vector3.FORWARD*(low-.005),0);army.sync_targets()
 await point_at(target)
 for cycle in repeats:
  var before:float=target.hp
  var start:Vector3=p.position
  var first_hp=before
  var serial=0
  var first_at=0.0
  var shifted=false
  var contacted=false
  click_attack()
  check(kit.selected_primary_enemy()==target and kit.is_attacking(),"%d click starts the intended real attack (%s / %d)"%[id,"charge" if approach else "edge",cycle])
  if kit.selected_primary_enemy()!=target or not kit.is_attacking():
   print("FOLLOWUP_START_TRACE mode=",kit.mode," hit=",game.crosshair_ray_hit()," offset=",kit.primary_target_offset(target)," grounded=",p.is_on_floor()," range=",kit.primary_in_range(target,p.facing)," focus=",root.gui_get_focus_owner())
  for i in 240:
   await run_ticks(1)
   if not shifted and target.hp<before:
    check(kit.cut_times.size()>=2,"%d has an authored second contact"%id)
    first_hp=target.hp;serial=p.crossgate_attack_serial;first_at=kit.elapsed
    # A real target can recoil or step back between the two authored contacts.
    army.native.set_pose(target.handle,target.position+Vector3.FORWARD*.75,0);army.sync_targets()
    check(not kit.primary_in_range(target,p.facing),"%d target moves outside exact reach after the first hit"%id)
    shifted=true
   elif shifted and target.hp<first_hp:
    contacted=true
    check(p.crossgate_attack_serial==serial,"%d follow-up keeps its original attack ticket"%id)
    check(kit.elapsed>=first_at and kit.cut_index==2,"%d follow-up retains its authored contact order"%id)
    break
   if shifted and not kit.is_attacking():break
  check(shifted and contacted,"%d second swing closes the gap and deals native damage (%s / %d)"%[id,"charge" if approach else "edge",cycle])
  if approach:check(p.position.distance_to(start)>.5,"%d actual click charges into melee"%id)
  if contacted:check(kit.primary_in_range(target,p.facing),"%d damage still requires exact equipped reach"%id)
  if DisplayServer.get_name()!="headless" and id==p.RogueRoster.KAZI_ID and approach and cycle==0:
   game.crowd.present_army(army.render_snapshot(),[]);game.forest_ui.sync()
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(REACH_OUT+"kaz-second-contact.png")
  kit.cancel(true);p.impact_pause=0;p.attack_left=0;p.velocity=Vector3.ZERO
  await run_ticks(5)

func native_recoil_case():
 var id=game.player.RogueRoster.KAZI_ID
 await settle(id);fixture_attack_speed(id,1.0);game.update_character_tuning(id,"accuracy",100)
 var p=game.player;var kit=p.active_ability;var army=game.army_runtime
 var target=place_target(kit.primary_reach()+4)
 var low=.5;var high=kit.primary_reach()+5.0
 for i in 18:
  var middle=(low+high)*.5
  army.native.set_pose(target.handle,home+Vector3.FORWARD*middle,0);army.sync_targets()
  if kit.primary_in_range(target,Vector3.FORWARD):low=middle
  else:high=middle
 army.native.set_pose(target.handle,home+Vector3.FORWARD*(low-.005),0);army.sync_targets()
 await point_at(target)
 var initial:float=target.hp;var first_hp=initial;var first_position:Vector3=target.position
 var first=false;var second=false;var recoil=false
 click_attack()
 for i in 240:
  await driver.advance(1,func(_dt):advance(1,true))
  if not first and target.hp<initial:
   first=true;first_hp=target.hp;first_position=target.position
  elif first:
   recoil=recoil or target.position.z<first_position.z-.005
   if target.hp<first_hp:second=true;break
  if first and not kit.is_attacking():break
 check(first and recoil,"Real native recoil moves the enemy after Kaz's first edge contact")
 check(second,"Kaz's second swing lands with native enemy movement enabled")
 kit.cancel(true)

func run():
 create_timer(240).timeout.connect(func():printerr("FOLLOWUP_REACH_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(REACH_OUT)
 cfg="/tmp/followup-reach-%d.cfg"%OS.get_process_id()
 root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow();await setup_fixture(doc.data)
 game.set_process(false);game.set_process_input(false);game.set_process_unhandled_input(false)
 game.camera_rig.set_process_input(false);game.camera_rig.set_process_unhandled_input(false)
 game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.music.stop();game.settings.forest_pet_loadout=[];game.tuning.invincible=true
 game.training_dummy.position=home+Vector3.DOWN*1000;root.gui_release_focus()
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 driver.process_mode=Node.PROCESS_MODE_ALWAYS
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 for approach in [false,true]:await followup_case(game.player.RogueRoster.KAZI_ID,approach,3)
 await native_recoil_case()
 game.player.active_ability.cancel(true);game.sound_library.cancel();game.music.stop()
 game.queue_free();current_scene=null;await frames(3)
 DirAccess.remove_absolute(cfg)
 print("FOLLOWUP_REACH_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
