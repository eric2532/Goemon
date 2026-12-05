extends "res://tests/forest-shrine/crossgate_held_attack_test.gd"

class Delivery extends "res://scripts/forest/crowd/army_runtime.gd":
 var queued:Array=[]
 func _take_scene_events()->Array:
  var result=queued;queued=[];return result

func settle(id:int):
 for shot in shots:
  if is_instance_valid(shot) and shot.pool_live:shot.retire()
 await super.settle(id)
 game.player.clear_cursed_afflictions()
 game.player.active_ability.clear_cooldowns();game.player.spell_loadout.clear_cooldowns()
 game.player.mana=game.player.max_mana

func status_hold(id:int,index:int):
 mouse_hold(false);await settle(id)
 game.update_character_tuning(id,"accuracy",100)
 var p=game.player;var kit=p.active_ability
 var target=place_target(1.4)
 camera_frame();await physics_frame;await physics_frame
 kit.primary_tab_target=weakref(target);mouse_hold(true)
 p.invuln=0;p.apply_cursed_affliction(index,.25,target.forest_id)
 check(kit.primary_held,"%d status %d preserves held input"%[id,index])
 var serial:int=p.crossgate_attack_serial
 await run_ticks(6)
 if index!=5:check(p.crossgate_attack_serial==serial,"%d status %d does not skip recovery"%[id,index])
 await run_ticks(160)
 check(p.crossgate_attack_serial>serial and target.hp<target.max_hp,"%d status %d resumes real attacks without another press"%[id,index])
 mouse_hold(false)

func cast_hold(id:int,release:bool):
 mouse_hold(false);await settle(id)
 game.update_character_tuning(id,"accuracy",100)
 var p=game.player;var kit=p.active_ability;var loadout=p.spell_loadout
 var target=place_target(1.4)
 camera_frame();await physics_frame;await physics_frame
 kit.primary_tab_target=weakref(target)
 var spell=loadout._instance(loadout.Catalog.RECOVERY)
 p.mana=p.max_mana;spell.controller.start_recovery()
 check(loadout.primary_skill_busy(),"%d fixture starts real Recovery"%id)
 mouse_hold(true)
 var serial:int=p.crossgate_attack_serial
 check(kit.primary_held and not kit.is_attacking(),"%d press during Recovery records hold without interrupting"%id)
 if release:mouse_hold(false)
 await run_ticks(180)
 check(not loadout.primary_skill_busy(),"%d Recovery finishes normally"%id)
 check((p.crossgate_attack_serial==serial and target.hp==target.max_hp) if release else (p.crossgate_attack_serial>serial and target.hp<target.max_hp),"%d Recovery %s"%[id,"release prevents a delayed attack" if release else "resumes held real attacks"])
 mouse_hold(false)

func bat_hold():
 await settle(game.player.RogueRoster.KAZI_ID)
 var p=game.player;var kit=p.active_ability
 var target=place_target(1.4)
 camera_frame();await physics_frame;await physics_frame
 kit.primary_tab_target=weakref(target);mouse_hold(true)
 p.invuln=0
 var delivery=Delivery.new();delivery.game_ref=weakref(game)
 delivery.queued=[{"serial":1,"kind":"external_damage","external_kind":0,"unit_kind":17,"action_index":1,"source_id":target.forest_id,"amount":1.0,"position":target.position,"projectile":false}]
 delivery.dispatch_events();delivery.free()
 check(p.combat_hold_left>0 and kit.primary_held,"Native bat hit stuns without releasing held input")
 var serial:int=p.crossgate_attack_serial
 await run_ticks(4)
 check(p.crossgate_attack_serial==serial,"Held input cannot skip bat stun")
 await run_ticks(120)
 check(p.crossgate_attack_serial>serial,"Held input resumes after native bat stun")
 mouse_hold(false)

func native_skill_hold(skill:String,release:bool):
 mouse_hold(false);await settle(game.player.RogueRoster.SHIN_ID)
 var p=game.player;var kit=p.active_ability
 game.update_character_tuning(p.character_id,"accuracy",100)
 var target=place_target(14.0)
 await aim_sword(target);mouse_hold(true)
 p.spell_loadout._cast(skill,"")
 check(kit.state.get("approach_skill","")==skill,"Native skill takes over the distant approach")
 check(kit.primary_held,"Native skill preserves the held button independently of its target")
 if release:mouse_hold(false)
 await run_ticks(240)
 var serial:int=p.crossgate_attack_serial
 var before:float=target.hp
 await run_ticks(120)
 check((p.crossgate_attack_serial==serial and target.hp==before) if release else (p.crossgate_attack_serial>serial and target.hp<before),"Native skill %s"%("release prevents continuation" if release else "returns to held normal attacks"))
 if not release and skill==p.spell_loadout.Catalog.SURE_STRIKE:await capture_click("held-resumed-after-skill")
 mouse_hold(false)

func skill_priority(id:int):
 mouse_hold(false);await settle(id)
 var p=game.player;var kit=p.active_ability;var loadout=p.spell_loadout
 var skill:String=loadout.Catalog.SURE_STRIKE
 check(loadout.equip(id,"equip",skill),"%d equips the priority skill"%id)
 fixture_attack_speed(id,.25);game.update_character_tuning(id,"accuracy",100)
 var target=place_target(1.4)
 camera_frame();await physics_frame;await physics_frame
 kit.primary_tab_target=weakref(target);mouse_hold(true)
 check(kit.primary_can_yield_to_skill() and not kit.state.get("primary_committed",false),"%d fixture starts an uncommitted normal attack"%id)
 var old_ticket:Dictionary=kit.ticket
 tap("equip")
 check(kit.clip=="6" and kit.ticket.get("skill_id")==skill and not is_same(kit.ticket,old_ticket),"%d pressed skill immediately replaces the normal attack"%id)
 check(kit.primary_held and kit.primary_combo_hits==0 and target.hp==target.max_hp,"%d cancelling the normal windup keeps hold but abandons its contact"%id)
 if id==p.RogueRoster.SHIN_ID:await capture_click("held-priority-skill")
 mouse_hold(false)
 await run_ticks(600)
 check(target.hp<target.max_hp and kit.primary_combo_hits==0 and not kit.is_attacking(),"%d only the priority skill connects after release"%id)
 fixture_attack_speed(id,1.0)

func rejected_skill():
 await settle(game.player.RogueRoster.SHIN_ID)
 var p=game.player;var kit=p.active_ability;var loadout=p.spell_loadout
 check(loadout.equip(p.character_id,"equip",loadout.Catalog.MEDITATION),"Equipped priority skill rejection fixture")
 var target=place_target(1.4)
 camera_frame();await physics_frame;await physics_frame
 kit.primary_tab_target=weakref(target);mouse_hold(true)
 var original:Dictionary=kit.ticket
 p.mana=0;tap("equip")
 check(is_same(original,kit.ticket) and kit.clip=="5","An unaffordable skill leaves the current normal attack intact")
 p.mana=p.max_mana;kit.shin_meditation_cooldown=10;tap("equip")
 check(is_same(original,kit.ticket) and kit.clip=="5","A skill on cooldown leaves the current normal attack intact")
 kit.shin_meditation_cooldown=0;tap("equip")
 check(kit.clip=="6" and not is_same(original,kit.ticket),"The ready skill replaces that same normal attack immediately")
 mouse_hold(false);kit.cancel(true)

func released_shot_priority():
 await settle(game.player.RogueRoster.LANCELOT_ID)
 var p=game.player;var kit=p.active_ability;var loadout=p.spell_loadout
 check(loadout.equip(p.character_id,"equip",loadout.Catalog.MEDITATION),"Archer equips a priority skill")
 var target=place_target(14.0)
 await aim_sword(target);mouse_hold(true)
 for i in 240:
  await run_ticks(1)
  if kit.state.get("primary_committed",false):break
 var released=shots.filter(func(shot):return is_instance_valid(shot) and shot.pool_live)
 check(kit.state.get("primary_committed",false) and not released.is_empty(),"Fixture releases an actual normal projectile")
 tap("equip")
 check(kit.clip=="6" and kit.ticket.get("action")=="shin_meditation" and released.all(func(shot):return shot.pool_live),"A pressed skill cancels recovery while preserving the released projectile")
 mouse_hold(false);await run_ticks(180)
 check(target.hp<target.max_hp and not kit.is_attacking(),"The released projectile still connects while the skill completes")

func dodge_hold(id:int,release:bool):
 mouse_hold(false);await settle(id)
 var p=game.player;var kit=p.active_ability
 var target=place_target(1.4)
 camera_frame();await physics_frame;await physics_frame
 kit.primary_tab_target=weakref(target);mouse_hold(true)
 p.accessory_bonuses.backstep=1;p.timed_dodge.shadow_counter_enabled=false
 tap("timed_dodge")
 var serial:int=p.crossgate_attack_serial
 check(p.timed_dodge.reacting and not kit.is_attacking() and kit.primary_held,"%d dodge cancels the attack without releasing the button"%id)
 if release:mouse_hold(false)
 await run_ticks(4)
 check(p.crossgate_attack_serial==serial,"%d held input waits for the dodge to finish"%id)
 await run_ticks(180)
 check(p.crossgate_attack_serial==serial if release else p.crossgate_attack_serial>serial,"%d dodge %s"%[id,"release prevents continuation" if release else "resumes held attacks"])
 mouse_hold(false);p.accessory_bonuses.erase("backstep")

func instant_skill_priority(skill:String):
 mouse_hold(false);await settle(game.player.RogueRoster.BOG_ID)
 var p=game.player;var kit=p.active_ability;var loadout=p.spell_loadout
 check(loadout.equip(p.character_id,"equip",skill),"Equip instant skill "+skill)
 var target=place_target(1.4)
 camera_frame();await physics_frame;await physics_frame
 kit.primary_tab_target=weakref(target);mouse_hold(true);tap("equip")
 check(not kit.is_attacking() and kit.primary_held and target.hp==target.max_hp,"Instant skill immediately cancels the normal windup: "+skill)
 check(kit.kagerou_enabled if skill==loadout.Catalog.KAGEROU else not game.army_runtime.pending_cave_bears.is_empty(),"Instant skill actually executes: "+skill)
 mouse_hold(false);kit.disable_kagerou()

func run():
 create_timer(180).timeout.connect(func():printerr("HOLD_INTERRUPTION_TIMEOUT");quit(1))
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
 for id in game.player.RogueRoster.CROSSGATE:
  for index in [1,2,5]:await status_hold(id,index)
  await cast_hold(id,false)
 await cast_hold(game.player.RogueRoster.KAZI_ID,true)
 await bat_hold()
 for skill in [game.player.spell_loadout.Catalog.GUARD_BREAK,game.player.spell_loadout.Catalog.SURE_STRIKE]:
  await native_skill_hold(skill,false)
  await native_skill_hold(skill,true)
 for id in game.player.RogueRoster.CROSSGATE:await skill_priority(id)
 await rejected_skill()
 await released_shot_priority()
 for id in [game.player.RogueRoster.KAZI_ID,game.player.RogueRoster.LANCELOT_ID,game.player.RogueRoster.MAZE_ID]:
  await dodge_hold(id,false)
  await dodge_hold(id,true)
 for skill in [game.player.spell_loadout.Catalog.KAGEROU,game.player.spell_loadout.Catalog.BEARS]:await instant_skill_priority(skill)
 mouse_hold(false);game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("HOLD_INTERRUPTION_RESULT checks=%d failures=%d"%[checks,failures])
 quit(1 if failures else 0)
