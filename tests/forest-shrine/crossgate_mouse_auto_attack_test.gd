extends "res://tests/forest-shrine/crossgate_hold_interruptions_test.gd"

func toggle_key(echo_:bool=false):
 var event=InputEventKey.new();event.physical_keycode=KEY_QUOTELEFT;event.pressed=true;event.echo=echo_
 game.player._unhandled_input(event)

func point_at(target:Ninja):
 var camera:Camera3D=game.camera_rig.camera
 camera.global_position=home+Vector3(0,5,10)
 camera.look_at(AttackChain.effect_anchor(target).position)
 await physics_frame;await physics_frame

func point_away():
 game.camera_rig.camera.look_at(home+Vector3(0,60,0))
 await physics_frame;await physics_frame

func auto_case(id:int):
 await settle(id);fixture_attack_speed(id,1.0);game.update_character_tuning(id,"accuracy",100)
 var p=game.player;var kit=p.active_ability
 var first=place_target(2.4,-2.2)
 var next=place_target(2.4,2.2)
 kit.primary_tab_target=weakref(next)
 await point_at(first);toggle_key();toggle_key(true)
 check(p.auto_attack_enabled and not kit.primary_held and not Input.is_action_pressed("light_attack"),"%d backtick toggles on without mouse hold; key repeat cannot toggle it off"%id)
 await run_ticks(1)
 check(kit.selected_primary_enemy()==first,"%d auto attack chooses mouse aim over a different Tab target"%id)
 await run_ticks(140)
 check(first.hp<first.max_hp and next.hp==next.max_hp,"%d pointed enemy receives real normal hits"%id)
 await point_at(next);await run_ticks(180)
 check(next.hp<next.max_hp and p.auto_aim_target()==next and (not kit.is_attacking() or kit.selected_primary_enemy()==next),"%d moving mouse aim switches the continuing attacks"%id)
 await point_away();await run_ticks(120)
 var serial:int=p.crossgate_attack_serial;var position:Vector3=p.position
 var before:float=next.hp
 await run_ticks(60)
 check(p.auto_attack_enabled and not kit.is_attacking() and p.crossgate_attack_serial==serial and next.hp==before and p.position.distance_to(position)<.1,"%d empty aim waits without using the Tab lock or a nearby fallback"%id)
 await point_at(next);await run_ticks(120)
 check(p.crossgate_attack_serial>serial and next.hp<before,"%d pointing at an enemy resumes automatically"%id)
 toggle_key();await run_ticks(120);serial=p.crossgate_attack_serial
 await run_ticks(60)
 check(not p.auto_attack_enabled and kit.primary_hold_target==null and p.crossgate_attack_serial==serial,"%d backtick off leaves no repeating intent"%id)

func approach_and_skill():
 await settle(game.player.RogueRoster.SHIN_ID)
 var p=game.player;var kit=p.active_ability
 var target=place_target(18)
 await point_at(target);toggle_key();await run_ticks(10)
 check(kit.mode=="primary_approach" and p.position.distance_to(home)>.1,"Pointed distant melee enemy uses the existing approach")
 await point_away();await run_ticks(12)
 var position:Vector3=p.position
 await run_ticks(12)
 check(kit.mode.is_empty() and p.position.distance_to(position)<.1,"Moving aim away stops an uncommitted automatic approach")
 await point_at(target);await run_ticks(240)
 check(target.hp<target.max_hp,"Pointing back approaches and lands actual damage")
 check(p.spell_loadout.equip(p.character_id,"equip",p.spell_loadout.Catalog.MEDITATION),"Equipped a priority skill during mouse auto attack")
 p.mana=p.max_mana;tap("equip")
 check(kit.clip=="6" and kit.ticket.get("action")=="shin_meditation" and p.auto_attack_enabled,"A pressed skill takes immediate priority while auto remains enabled")
 await run_ticks(180)
 check(kit.ticket.get("action")!="shin_meditation" and target.hp<target.max_hp,"Mouse auto attack resumes after the skill")
 kit.shin_meditation_cooldown=0;p.mana=p.max_mana;tap("equip");toggle_key()
 var serial:int=p.crossgate_attack_serial
 await run_ticks(180)
 check(not p.auto_attack_enabled and not kit.is_attacking() and p.crossgate_attack_serial==serial,"Backtick can turn auto off during a skill without cancelling that skill")

func cleanup_gates():
 await settle(game.player.RogueRoster.KAZI_ID)
 var p=game.player;var kit=p.active_ability
 var target=place_target(3)
 await point_at(target);toggle_key()
 p.defend_held=true;await run_ticks(30)
 check(p.auto_attack_enabled and not kit.is_attacking(),"Guard suspends automatic attacks")
 toggle_key();check(not p.auto_attack_enabled,"Backtick can disable auto while guarding")
 p.defend_held=false;p.combat_hold_left=.2;toggle_key();toggle_key()
 check(not p.auto_attack_enabled,"Backtick can disable auto during forced recovery")
 p.combat_hold_left=0;toggle_key();p._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
 check(not p.auto_attack_enabled and kit.primary_hold_target==null,"Focus loss clears automatic intent")
 game.paused=true;toggle_key();check(not p.auto_attack_enabled,"Paused backtick cannot enable automatic attacks");game.paused=false
 await point_at(target);toggle_key()
 var wall=StaticBody3D.new();wall.collision_layer=1
 var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(8,8,.2);shape.shape=box;wall.add_child(shape);game.add_child(wall)
 wall.position=home+Vector3(0,2,-.3)
 await physics_frame;await physics_frame;await run_ticks(30)
 check(not p.auto_attack_running() and not kit.is_attacking(),"Pointed auto attacks respect solid cover")
 wall.queue_free();await physics_frame;await physics_frame
 game.model.visible_cells.clear();p.auto_lock_refresh=0;await run_ticks(12)
 check(not p.auto_attack_running() and not kit.is_attacking(),"Pointed auto attacks respect fog")
 game.model.update_vision(home);p.set_auto_attack(false)
 await point_at(target);mouse_hold(true);toggle_key();toggle_key()
 var serial:int=p.crossgate_attack_serial
 await run_ticks(120)
 check(not p.auto_attack_enabled and kit.primary_held and p.crossgate_attack_serial>serial,"Toggling auto off preserves a real held left attack")
 mouse_hold(false);kit.cancel(true)

func run():
 create_timer(180).timeout.connect(func():printerr("MOUSE_AUTO_TIMEOUT");quit(1))
 root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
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
 var event=InputEventKey.new();event.physical_keycode=KEY_QUOTELEFT
 check(InputMap.event_is_action(event,"auto_attack_toggle"),"Physical backtick is bound to auto attack")
 event.physical_keycode=KEY_J;check(not InputMap.event_is_action(event,"auto_attack_toggle"),"J remains available for Explore travel")
 for id in game.player.RogueRoster.CROSSGATE:await auto_case(id)
 await approach_and_skill()
 await cleanup_gates()
 if DisplayServer.get_name()!="headless":
  var target=place_target(3);await point_at(target);toggle_key();await run_ticks(18)
  await capture_click("backtick-auto-attack")
 game.player.set_auto_attack(false);game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("MOUSE_AUTO_RESULT checks=%d failures=%d"%[checks,failures])
 quit(1 if failures else 0)
