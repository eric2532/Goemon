extends "res://tests/forest-shrine/crossgate_held_attack_test.gd"
const PATH_OUT="res://build/Other Files/Asset Toolkit/Charge Path/"

func look_at_target(target:Ninja):
 var camera:Camera3D=game.camera_rig.camera
 camera.global_position=home+Vector3(0,5,10)
 camera.look_at(AttackChain.effect_anchor(target).position)
 await physics_frame;await physics_frame

func path_case(id:int):
 mouse_hold(false);await settle(id)
 game.update_character_tuning(id,"accuracy",100)
 var p=game.player;var kit=p.active_ability
 var far=place_target(18)
 var second=place_target(5.5)
 var first=place_target(2.8)
 await look_at_target(far)
 kit.primary_tab_target=weakref(far)
 mouse_hold(true)
 check(kit.selected_primary_enemy()==far,"%d starts with the selected distant enemy"%id)
 if kit.primary_is_ranged():
  check(kit.prioritize_primary_path(far,kit.primary_target_offset(far),DT)==far,"%d ranged fire keeps its existing projectile targeting"%id)
  mouse_hold(false);return
 check(kit.mode=="primary_approach","%d begins the actual melee approach"%id)
 await run_ticks(1)
 check(kit.selected_primary_enemy()==first and kit.primary_hold_target.get_ref()==first,"%d prioritizes the first fitted body in the approach path"%id)
 for frame in 120:
  await run_ticks(1)
  if first.hp<first.max_hp:break
 check(first.hp<first.max_hp and far.hp==far.max_hp,"%d hits the path enemy before the original target"%id)
 check(p.position.z>first.position.z,"%d stops in front instead of charging through the enemy"%id)
 mouse_hold(false)

func ordered_hold():
 await settle(game.player.RogueRoster.KAZI_ID)
 game.update_character_tuning(game.player.RogueRoster.KAZI_ID,"accuracy",100)
 var kit=game.player.active_ability
 var far=place_target(18)
 var second=place_target(7)
 var first=place_target(3)
 await look_at_target(far);kit.primary_tab_target=weakref(far);mouse_hold(true)
 for frame in 180:
  await run_ticks(1)
  if first.hp<first.max_hp:break
 check(kit.selected_primary_enemy()==first and first.hp<first.max_hp,"Held charge attacks the first path enemy")
 defeat_target(first)
 for frame in 240:
  await run_ticks(1)
  if second.hp<second.max_hp:break
 check(second.hp<second.max_hp and far.hp==far.max_hp,"Held charge clears the next path enemy before the original target")
 defeat_target(second)
 for frame in 360:
  await run_ticks(1)
  if far.hp<far.max_hp:break
 check(far.hp<far.max_hp,"After the path clears, holding resumes the originally aimed enemy")
 mouse_hold(false)

func exclusions():
 await settle(game.player.RogueRoster.KAZI_ID)
 var kit=game.player.active_ability
 var far=place_target(18)
 var side=place_target(2.8,4)
 place_target(24)
 kit.begin_primary_approach(far,Vector3.FORWARD)
 var offset:Vector3=kit.primary_target_offset(far)
 check(kit.prioritize_primary_path(far,offset,DT)==far,"Off-path and behind-target enemies do not steal the charge")
 var blocker=place_target(3)
 var visible:Dictionary=game.model.visible_cells.duplicate()
 game.model.visible_cells.clear()
 check(kit.prioritize_primary_path(far,offset,DT)==far,"Hidden path enemies are excluded")
 game.model.visible_cells=visible
 var wall=StaticBody3D.new();wall.collision_layer=1
 var collision=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(8,8,.2);collision.shape=box;wall.add_child(collision);game.add_child(wall)
 wall.position=home+Vector3(0,2,-.3)
 await physics_frame;await physics_frame
 check(kit.prioritize_primary_path(far,offset,DT)==far,"Solid cover prevents path interception")
 wall.queue_free();await physics_frame;await physics_frame
 kit.state.approach_skill=kit.GUARD_BREAK
 check(kit.prioritize_primary_path(far,offset,DT)==far,"Explicit charged skills retain their selected target")
 kit.state.erase("approach_skill");kit.ticket.guard_reply=true
 check(kit.prioritize_primary_path(far,offset,DT)==far,"Guard replies retain their retaliation target")
 kit.ticket.clear()
 defeat_target(blocker)
 check(kit.prioritize_primary_path(far,offset,DT)==far,"Dead path enemies are excluded")
 check(side.hp==side.max_hp,"Path selection itself applies no damage")

func dynamic_dash():
 await settle(game.player.RogueRoster.KAZI_ID)
 game.update_character_tuning(game.player.RogueRoster.KAZI_ID,"accuracy",100)
 var p=game.player;var kit=p.active_ability
 p.accessory_bonuses.attack_dash=1
 var far=place_target(24)
 await look_at_target(far);kit.primary_tab_target=weakref(far);mouse_hold(true)
 await run_ticks(2)
 var point=p.position+Vector3.FORWARD*3
 var row=game.model.waves.spawn_enemy(0,point);row.hp=1000000;row.max_hp=row.hp
 game.army_runtime.import_arrivals();game.army_runtime.sync_targets()
 var blocker=game.army_runtime.enemy_target(row.id)
 await physics_frame;await physics_frame
 for frame in 180:
  await run_ticks(1)
  if blocker.hp<blocker.max_hp:break
 check(blocker.hp<blocker.max_hp and far.hp==far.max_hp,"An enemy entering an active fast approach is attacked first")
 check(p.position.z>blocker.position.z,"The fast approach does not pass through the new enemy")
 if DisplayServer.get_name()!="headless":
  game.crowd.present_army(game.army_runtime.render_snapshot(),[]);game.forest_ui.sync()
  await frames(2);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(PATH_OUT+"path-enemy-first.png")==OK,"Captured the in-path interception")
 mouse_hold(false);p.accessory_bonuses.erase("attack_dash")

func windup_and_path_width():
 await settle(game.player.RogueRoster.KAZI_ID)
 fixture_attack_speed(game.player.RogueRoster.KAZI_ID,.25)
 var p=game.player;var kit=p.active_ability
 var far=place_target(18)
 var blocker=place_target(3)
 kit.start_selected_primary(Vector3.FORWARD,far)
 var before:Dictionary=kit.ticket
 await run_ticks(1)
 check(kit.selected_primary_enemy()==blocker and is_same(kit.ticket,before),"A moving windup changes to the path enemy without restarting its attack")
 mouse_hold(false);kit.cancel(true)
 var half_width:float=blocker.local_combat_box().size.x*.5
 var radius:float=p.body_shape.shape.radius*p.growth_multiplier()
 game.army_runtime.native.set_pose(blocker.handle,home+Vector3(half_width+radius-.05,0,-3),0)
 game.army_runtime.sync_targets()
 kit.begin_primary_approach(far,Vector3.FORWARD)
 var offset:Vector3=kit.primary_target_offset(far)
 check(kit.prioritize_primary_path(far,offset,DT)==blocker,"A body grazing the player's actual path is prioritized")
 game.army_runtime.native.set_pose(blocker.handle,home+Vector3(half_width+radius+.05,0,-3),0)
 game.army_runtime.sync_targets();kit.track_selected_primary(far,kit.PRIMARY_RUSH_DISTANCE)
 check(kit.prioritize_primary_path(far,offset,DT)==far,"An enemy just outside the player's body-width path is not intercepted")

func run():
 create_timer(180).timeout.connect(func():printerr("CHARGE_PATH_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(PATH_OUT);root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow();await setup_fixture(doc.data)
 for node in [game,game.player,game.camera_rig,game.army_runtime]:node.set_process(false);node.set_physics_process(false)
 game.set_process_input(false);game.set_process_unhandled_input(false)
 game.camera_rig.set_process_input(false);game.camera_rig.set_process_unhandled_input(false)
 game.music.stop();game.settings.forest_pet_loadout=[];game.tuning.invincible=false;game.tuning.enemy_damage=1
 game.training_dummy.position=home+Vector3.DOWN*1000;root.gui_release_focus()
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 preload("res://scripts/character_projectile_pool.gd").service(game).launched.connect(func(shot):
  if not shots.has(shot):shots.append(shot)
  shot.set_physics_process(false))
 for id in game.player.RogueRoster.CROSSGATE:await path_case(id)
 await ordered_hold()
 await exclusions()
 await dynamic_dash()
 await windup_and_path_width()
 mouse_hold(false);game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("CHARGE_PATH_RESULT checks=%d failures=%d"%[checks,failures])
 quit(1 if failures else 0)
