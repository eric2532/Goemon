extends "res://tests/forest-shrine/crossgate_blast_coverage_test.gd"

const Evidence="res://build/Other Files/Asset Toolkit/Skill Impact Weight/"
var shots:Array=[]

func step_ticks(count_:int):
 for i in count_:
  await driver.advance(1,advance)
  for shot in shots:
   if is_instance_valid(shot) and shot.pool_live:shot._physics_process(DT)

func clean():
 var p=game.player
 for shot in shots:
  if is_instance_valid(shot) and shot.pool_live:shot.retire()
 shots.clear()
 p.cancel_charge();p.active_ability.cancel(true);p.active_ability.clear_cooldowns();p.spell_loadout.clear_cooldowns()
 p.attack_chain.reset();p.set_auto_attack(false);p.impact_pause=0;p.mana=p.max_mana
 p.position=home;p.velocity=Vector3.ZERO;p.facing=Vector3.FORWARD
 game.army_runtime.clear();game.model.enemies.clear();game.army_runtime.refresh_kits()
 game.crowd.army.presentation.effects.clear()

func picture(label_:String):
 if DisplayServer.get_name()=="headless":return
 game.forest_ui.hide();game.army_runtime.flush_presentation();game.crowd.army.presentation.draw_effects()
 await process_frame;await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(Evidence+label_+".png")==OK,"Captured "+label_)

func guarded_target()->Ninja:
 var army=game.army_runtime
 var at=home+Vector3(0,0,-1.4);at.y=game.model.surface_height(at.x,at.z)
 var row=game.model.waves.spawn_enemy(20,at);row.hp=1000000;row.max_hp=row.hp
 army.import_arrivals();army.sync_targets()
 var target=army.enemy_target(row.id)
 army.native.set_targets(army.external_targets())
 for i in 3:
  army.native.set_pose(target.handle,at,PI)
  target.take_hit(1,Vector3.FORWARD,false,{"action":"kazi_sword","accuracy":100.0})
  for j in 10:army.native.step(DT)
 for i in 40:
  if army.unit_state(target.handle).blocking:break
  army.native.step(DT)
 army.native.set_pose(target.handle,at,PI);army.sync_targets()
 check(army.unit_state(target.handle).blocking,"Native target raises its real guard before 崩擊")
 game.player.impact_pause=0
 return target

func contact(id:int,skill:String):
 clean()
 var p=game.player;var kit=p.active_ability;var army=game.army_runtime
 game.update_character_tuning(id,"accuracy",100)
 await step_ticks(3)
 var target=await guarded_target() if skill==Skills.Catalog.GUARD_BREAK else spawn(Vector3(0,0,-1.4));var bystander=spawn(Vector3(20,0,0))
 var hp:float=target.hp
 var local_ticket:Dictionary
 if skill==Skills.Catalog.GUARD_BREAK:
  kit.charge_guard_break(target,Vector3.FORWARD,0)
 else:
  check(p.spell_loadout.equip(id,"special_4",skill),"%d equips %s"%[id,skill])
  p.spell_loadout._cast(skill,"special_4")
 var frames_to_hit=0
 for i in 600:
  await step_ticks(1);frames_to_hit+=1
  if target.hp<hp:break
 if p.spell_loadout.current!=null:kit=p.spell_loadout.current.controller
 local_ticket=kit.ticket
 check(target.hp<hp,"%d %s lands a real native hit"%[id,skill])
 var stop=Skills.impact_stop(local_ticket)
 check(stop>0 and is_equal_approx(p.impact_pause/p.attack_speed_multiplier(),stop),"%d %s has the intended real-time impact pause"%[id,skill])
 if skill==Skills.Catalog.GUARD_BREAK:
  var recovery_rate:float=kit.primary_attack_tempo()
  kit.ticket.guard_break_connected=false
  check(kit.primary_attack_tempo()>=recovery_rate and is_equal_approx(kit.primary_attack_tempo()/recovery_rate,1.5),"崩擊 preserves its contact tempo and slows only its connected recovery")
  kit.ticket.guard_break_connected=true
 var frozen_pose:float=kit.pose_tick
 var before:float=target.hp
 await step_ticks(1)
 check(is_equal_approx(kit.pose_tick,frozen_pose) and target.hp==before,"%d %s holds the contact pose without duplicate damage"%[id,skill])
 check(army.unit_state(bystander.handle).stun==0,"%d %s leaves an unhit enemy unstunned"%[id,skill])
 if skill==Skills.Catalog.SURE_STRIKE:
  check(army.unit_state(target.handle).stun>=.25,"%d 乾坤 briefly stuns its actual victim"%id)
  target.apply_stun(1.0)
  target.take_hit(1,Vector3.FORWARD,false,local_ticket)
  check(army.unit_state(target.handle).stun>=1.0,"%d 乾坤 preserves a longer stun"%id)
 if id==37:
  await picture(skill.get_file()+"-impact")
 for i in 300:
  await step_ticks(1)
  if not kit.is_attacking():break
 check(not kit.is_attacking() and p.impact_pause<=0,"%d %s resumes and finishes after hitstop"%[id,skill])
 print("IMPACT_WEIGHT_CONTACT id=",id," skill=",skill," first_hit_ticks=",frames_to_hit," stop=",stop)

func audio():
 var p=game.player;var lib=game.sound_library
 lib.select_character(p.character_id)
 var custom=SoundLibrary.KAZ_SWORD_IMPACTS.hit
 lib.custom.hit=custom;lib.gains.hit=.5
 var baseline={"action":"shin_basic"}
 game.sound("hit",.7,false,baseline,p.character_id,custom)
 var volume=db_to_linear(game.last_sound_voice.volume_db)
 for pair in [[{"sure_strike_size":1.0},1.25],[{"guard_break_target":null},1.5],[{"combo_hit_size":1.0},1.15],[{"sure_strike_size":1.0,"sure_strike_polearm":true},1.0]]:
  game.sound("hit",.7,false,pair[0],p.character_id,custom)
  check(game.last_sound_voice.stream==custom and is_equal_approx(db_to_linear(game.last_sound_voice.volume_db)/volume,pair[1]),"Recorded hit and Studio gain retain the exact %.2fx skill gain"%pair[1])
  var order:int=game.voice_idx
  lib.mutes.hit=true;game.sound("hit",.7,false,pair[0],p.character_id,custom)
  check(game.voice_idx==order,"Skill hit still respects mute")
  lib.mutes.erase("hit")
 lib.custom.erase("hit");lib.gains.erase("hit")

func run():
 create_timer(360).timeout.connect(func():printerr("IMPACT_WEIGHT_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(Evidence);root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 var p=game.player;var army=game.army_runtime
 game.set_process(false);army.set_process(false);army.set_physics_process(false);game.camera_rig.set_process(false)
 for node in [game,p,game.camera_rig,game.forest_ui]:node.set_process_input(false);node.set_process_unhandled_input(false)
 root.gui_disable_input=true
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 game.model.falan_floor=0;game.model.waves.patrol_posts.clear();game.model.waves.crossgate_pet_test=true
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 game.training_dummy.position=home+Vector3.DOWN*1000
 game.camera_rig.camera.global_position=home+Vector3(12,9,15);game.camera_rig.camera.look_at(home+Vector3(0,1,-1))
 var pool=preload("res://scripts/character_projectile_pool.gd").service(game)
 pool.launched.connect(func(shot):shots.append(shot);shot.set_physics_process(false))
 var roster=[37,34,43] if "--impact-preview" in OS.get_cmdline_user_args() else p.RogueRoster.CROSSGATE.keys()
 for id in roster:
  p.select_character(id);fresh();game.reset_character_tuning(id);game.update_character_tuning(id,"critical_chance",0)
  if id==37:p.model.select_stance(1)
  p.position=home;p.velocity=Vector3.ZERO;await step_ticks(20)
  await contact(id,Skills.Catalog.SURE_STRIKE)
  if p.model.current_weapon() not in ["bow","kunai","boomerang"]:await contact(id,Skills.Catalog.GUARD_BREAK)
  await contact(id,Skills.Catalog.COMBO)
 p.select_character(37);fresh();p.model.select_stance(1);clean();audio()
 var kit=p.active_ability
 kit.start_shin_area_cast();await step_ticks(400)
 check(p.impact_pause==0,"A missed 乾坤 never starts hitstop")
 var evader=spawn(Vector3(0,0,-1.4));var rejected=p.attack_chain.make_ticket("shin_sure_strike")
 rejected.sure_strike_size=1.0;rejected.accuracy=-10000.0
 var evader_hp:float=evader.hp
 check(evader.take_hit(1,Vector3.FORWARD,false,rejected)==false and evader.hp==evader_hp and army.unit_state(evader.handle).stun==0 and p.impact_pause==0,"An evaded 乾坤 adds no damage, stun or hitstop")
 clean()
 var target=spawn(Vector3(0,0,-1.4));var ticket=p.attack_chain.make_ticket("shin_sure_strike")
 ticket.sure_strike_size=1.0;ticket.accuracy=100.0
 target.take_hit(1,Vector3.FORWARD,false,ticket)
 army.native.step(.8)
 check(army.unit_state(target.handle).stun<=0,"Native victim recovers after its short stun")
 samples.sort();print("IMPACT_WEIGHT_TICK_US p95=",samples[floori(samples.size()*.95)]," max=",samples.back())
 print("IMPACT_WEIGHT_RESULT checks=%d failures=%d"%[checks,failures])
 game.queue_free();paused=false;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 quit(1 if failures else 0)
