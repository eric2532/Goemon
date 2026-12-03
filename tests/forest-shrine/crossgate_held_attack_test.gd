extends "res://tests/forest-shrine/crossgate_click_forgiveness_test.gd"
const HOLD_OUT="res://build/Other Files/Asset Toolkit/Held Attack/"

func mouse_hold(down:bool):
 var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
 if down:game.player._unhandled_input(event)
 else:game.player._input(event)

func defeat_target(target:Ninja):
 target.take_hit(target.hp*2,Vector3.FORWARD,true,{"tower":true,"accuracy":100.0})
 check(target.dead,"Fixture lethal hit defeats the native target")

func run_ticks(count:int):
 await driver.advance(1,func(_dt):
  for i in count:
   advance(1,false)
   for shot in shots:
    if is_instance_valid(shot) and shot.pool_live:shot._physics_process(DT))

func roster_hold(id:int):
 mouse_hold(false);await settle(id)
 game.update_character_tuning(id,"accuracy",100)
 var p=game.player;var kit=p.active_ability
 var first=place_target(1.4,1.4)
 var next=place_target(1.4,-1.4)
 var farther=place_target(3.8,2.8)
 camera_frame();await physics_frame;await physics_frame
 kit.primary_tab_target=weakref(first)
 mouse_hold(true)
 check(kit.primary_held and kit.selected_primary_enemy()==first,"%d holds the explicitly selected enemy"%id)
 defeat_target(first)
 await run_ticks(160)
 check(next.hp<next.max_hp and farther.hp==farther.max_hp,"%d transfers the hold to the closest nearby enemy after a kill"%id)
 var before:float=next.hp
 await run_ticks(100)
 check(next.hp<before,"%d repeats without another click"%id)
 defeat_target(next)
 defeat_target(farther)
 var far=place_target(25.0)
 game.camera_rig.pitch=.6;game.camera_rig.reset_follow();game.camera_rig.update_camera(0)
 check(game.enemy_near_crosshair(120.0,game.CHASE_CLICK_PADDING,false,kit.PRIMARY_CLICK_SCREEN_MARGIN)==null,"%d distant-wait fixture aims at empty ground"%id)
 await run_ticks(100)
 var serial:int=p.crossgate_attack_serial
 var position:Vector3=p.position
 await run_ticks(60)
 check(kit.primary_held and not kit.is_attacking() and p.crossgate_attack_serial==serial and p.position.distance_to(position)<.1 and far.hp==far.max_hp,"%d waits without air swings or chasing a distant enemy"%id)
 var arrival=place_target(1.4,-1.4)
 await physics_frame;await physics_frame
 await run_ticks(160)
 if arrival.hp==arrival.max_hp:print("HELD_ARRIVAL id=",id," held=",kit.primary_held," mode=",kit.mode," selected=",kit.selected_primary_enemy()," held_ref=",kit.primary_hold_target," offset=",kit.primary_target_offset(arrival)," player=",p.position," target=",arrival.position," in_view=",game.camera_rig.camera.is_position_in_frustum(AttackChain.aim_point(arrival,p.position+Vector3.UP)))
 check(arrival.hp<arrival.max_hp,"%d resumes when an enemy enters close reach"%id)
 mouse_hold(false)
 await run_ticks(100)
 serial=p.crossgate_attack_serial;before=arrival.hp
 await run_ticks(60)
 check(not kit.primary_held and kit.primary_hold_target==null and p.crossgate_attack_serial==serial and arrival.hp==before,"%d release stops continuation after the current attack"%id)

func hit_and_cancellation():
 await settle(game.player.RogueRoster.KAZI_ID)
 fixture_attack_speed(game.player.RogueRoster.KAZI_ID,.25)
 var p=game.player;var kit=p.active_ability
 var target=place_target(2.5)
 camera_frame();await physics_frame;await physics_frame
 kit.primary_tab_target=weakref(target);mouse_hold(true)
 p.invuln=0
 p.take_hit_from(1.0,Vector3.ZERO,false,0,false,false,false,false,true)
 check(kit.mode=="hurt" and kit.primary_held,"Taking damage interrupts the swing but preserves the held button")
 var serial:int=p.crossgate_attack_serial
 await run_ticks(6)
 check(kit.mode=="hurt" and p.crossgate_attack_serial==serial,"Held attacks respect hit recovery")
 await run_ticks(120)
 check(p.crossgate_attack_serial>serial and target.hp<target.max_hp,"Held attacks resume after hit recovery")
 if DisplayServer.get_name()!="headless":
  game.crowd.present_army(game.army_runtime.render_snapshot(),[]);game.forest_ui.sync()
  await frames(2);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(HOLD_OUT+"resumed-after-hit.png")==OK,"Captured held attack after taking damage")
 mouse_hold(false);kit.cancel(true)
 kit.primary_tab_target=weakref(target);mouse_hold(true)
 kit.hit();mouse_hold(false);serial=p.crossgate_attack_serial
 await run_ticks(100)
 check(not kit.primary_held and p.crossgate_attack_serial==serial,"Releasing during hit recovery prevents a later attack")
 kit.cancel(true);p.combat_hold_left=.1;mouse_hold(true);serial=p.crossgate_attack_serial
 check(kit.primary_held and kit.mode.is_empty(),"A press during forced recovery remembers the hold without attacking")
 await run_ticks(120)
 check(p.crossgate_attack_serial>serial,"A hold pressed during forced recovery resumes afterward")
 mouse_hold(false);kit.cancel(true)
 camera_frame();mouse_hold(true)
 game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
 check(not kit.primary_held and kit.primary_hold_target==null,"Focus loss clears held intent")
 game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
 mouse_hold(false);camera_frame();mouse_hold(true)
 p._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
 check(not kit.primary_held,"Player focus notification also clears held intent")
 mouse_hold(false);kit.cancel(true);camera_frame();mouse_hold(true)
 var defend=InputEventAction.new();defend.action="defend";defend.pressed=true;p._unhandled_input(defend)
 check(not kit.primary_held,"Defending clears held intent")
 defend.pressed=false;p._input(defend)
 kit.cancel(true);camera_frame();mouse_hold(true)
 game.paused=true;game._sync_camera_mouse()
 check(not kit.primary_held,"Pause clears held intent")
 game.paused=false;game._sync_camera_mouse();mouse_hold(false);kit.cancel(true)
 camera_frame();game.camera_rig.camera.look_at(home+Vector3(12,8,0));mouse_hold(true)
 var wall=StaticBody3D.new();wall.collision_layer=1
 var collision=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(8,8,.2);collision.shape=box;wall.add_child(collision);game.add_child(wall)
 wall.position=home+Vector3(0,2,-.3)
 await physics_frame;await physics_frame
 kit.primary_hold_target=null;kit.primary_hold_retry=0
 check(kit.held_primary_enemy()==null,"Held reacquisition respects solid cover")
 wall.queue_free();await physics_frame;await physics_frame
 game.model.visible_cells.clear();kit.primary_hold_retry=0
 check(kit.held_primary_enemy()==null,"Held reacquisition respects fog")
 mouse_hold(false);game.model.update_vision(home)

func empty_press():
 await settle(game.player.RogueRoster.KAZI_ID)
 camera_frame();mouse_hold(true)
 await run_ticks(30)
 var kit=game.player.active_ability
 check(kit.primary_held and kit.mode.is_empty(),"Holding on empty space waits without swinging")
 var target=place_target(1.4,-1.4)
 await physics_frame;await physics_frame
 await run_ticks(120)
 check(target.hp<target.max_hp,"A hold begun on empty space attacks a new nearby enemy")
 mouse_hold(false)
 await settle(game.player.RogueRoster.KAZI_ID)
 target=place_target(0.0,2.2)
 camera_frame();await physics_frame;await physics_frame
 check(game.player.active_ability.primary_click_target().is_empty(),"Side-click fixture is outside ordinary pointed selection")
 mouse_hold(true);mouse_hold(false)
 check(game.player.active_ability.selected_primary_enemy()==target,"A quick combat click can attack a nearby side enemy without precise aim")
 await run_ticks(120)
 check(target.hp<target.max_hp and not game.player.active_ability.primary_held,"The quick side click lands once without enabling a held attack")

func aim_switch(id:int):
 mouse_hold(false);await settle(id)
 fixture_attack_speed(id,.1);game.update_character_tuning(id,"accuracy",100)
 var p=game.player;var kit=p.active_ability
 var first=place_target(2.4,-2.2)
 var next=place_target(2.4,2.2)
 await aim_sword(first);kit.primary_tab_target=weakref(first);mouse_hold(true)
 await run_ticks(1)
 check(not kit.state.get("primary_committed",false),"%d switch fixture is still in windup"%id)
 var ticket_before:Dictionary=kit.ticket
 var elapsed_before:float=kit.elapsed
 game.camera_rig.camera.look_at(AttackChain.effect_anchor(next).position)
 await physics_frame;await run_ticks(8)
 check(kit.selected_primary_enemy()==next and kit.primary_hold_target.get_ref()==next,"%d aiming at a new enemy redirects the held windup"%id)
 check(kit.primary_tab_target==null,"%d mouse aim overrides the previous target lock"%id)
 check(is_same(kit.ticket,ticket_before) and kit.elapsed>elapsed_before,"%d changing aim preserves the attack ticket and clock"%id)
 await run_ticks(600)
 check(next.hp<next.max_hp,"%d the redirected attack actually hits the newly aimed enemy"%id)
 mouse_hold(false)

func committed_aim_switch():
 await settle(game.player.RogueRoster.LANCELOT_ID)
 fixture_attack_speed(game.player.RogueRoster.LANCELOT_ID,.25)
 var kit=game.player.active_ability
 var first=place_target(14,-6)
 var next=place_target(14,6)
 var camera:Camera3D=game.camera_rig.camera
 camera.global_position=home+Vector3(0,3.5,8)
 camera.look_at(AttackChain.effect_anchor(first).position)
 await physics_frame;await physics_frame
 check(game.crosshair_ray_hit().get("collider")==first,"The released-arrow fixture aims at the original enemy's visible body")
 mouse_hold(true)
 for i in 240:
  await run_ticks(1)
  if kit.state.get("primary_committed",false):break
 check(kit.state.get("primary_committed",false),"The bow fixture has released its first arrow")
 var ticket_before:Dictionary=kit.ticket
 game.camera_rig.camera.look_at(AttackChain.effect_anchor(next).position)
 await physics_frame;await run_ticks(8)
 check(kit.primary_hold_target.get_ref()==next and kit.selected_primary_enemy()==first and is_same(kit.ticket,ticket_before),"Aiming after release selects the next enemy without redirecting the committed arrow")
 await run_ticks(300)
 check(kit.selected_primary_enemy()==next and next.hp<next.max_hp,"The next bow attack hits the newly aimed enemy")
 game.camera_rig.camera.look_at(home+Vector3(0,60,0))
 await physics_frame;await run_ticks(8)
 check(kit.primary_hold_target.get_ref()==next,"Moving onto empty space retains the valid held target")
 mouse_hold(false)

func run():
 create_timer(180).timeout.connect(func():printerr("HELD_ATTACK_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(HOLD_OUT);root.size=Vector2i(1280,800)
 root.set_flag(Window.FLAG_NO_FOCUS,true)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow();await setup_fixture(doc.data)
 game.set_process(false);game.set_process_input(false);game.set_process_unhandled_input(false)
 game.camera_rig.set_process_input(false);game.camera_rig.set_process_unhandled_input(false)
 game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.music.stop();game.settings.forest_pet_loadout=[];game.tuning.invincible=false;game.tuning.enemy_damage=1
 game.training_dummy.position=home+Vector3.DOWN*1000;root.gui_release_focus()
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 preload("res://scripts/character_projectile_pool.gd").service(game).launched.connect(func(shot):
  if not shots.has(shot):shots.append(shot)
  shot.set_physics_process(false))
 for id in game.player.RogueRoster.CROSSGATE:await roster_hold(id)
 await hit_and_cancellation()
 await empty_press()
 for id in game.player.RogueRoster.CROSSGATE:await aim_switch(id)
 await committed_aim_switch()
 mouse_hold(false);game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("HELD_ATTACK_RESULT checks=%d failures=%d"%[checks,failures])
 quit(1 if failures else 0)
