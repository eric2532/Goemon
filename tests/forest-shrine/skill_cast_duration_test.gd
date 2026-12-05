extends "res://scripts/recovered_goemon_gameplay_tests.gd"
const Skills=preload("res://scripts/spells/skill_balance.gd")
const Tiers=preload("res://scripts/spells/skill_effects.gd")
const OUT="res://build/Other Files/Asset Toolkit/Cast Shine Duration/"

func picture(stem:String):
 if DisplayServer.get_name()=="headless":return
 game.forest_ui.hide()
 await process_frame;await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OUT+stem+".png")==OK,"Captured "+stem)

func run():
 create_timer(120).timeout.connect(func():printerr("CAST_DURATION_TIMEOUT");quit(1))
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 var p=game.player
 game.set_process(false);game.set_physics_process(false);game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false);p.set_physics_process(false)
 game.camera_rig.set_process(false)
 for node in [game,p,game.camera_rig,game.forest_ui]:node.set_process_input(false);node.set_process_unhandled_input(false)
 root.gui_disable_input=true;root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 p.select_character(37);fresh();game.reset_character_tuning(37)
 p.team_progression.reset()
 var home=Vector3(0,0,60);home.y=game.model.world_height(home.x,home.z)+.05
 p.position=home;p.velocity=Vector3.ZERO
 game.training_dummy.position=home+Vector3.DOWN*1000
 game.camera_rig.camera.global_position=home+Vector3(14,10,18);game.camera_rig.camera.look_at(home+Vector3.UP*2)
 for level_ in [1,30]:
  for row in [["shin/sure-strike","shin_sure_strike"],["shin/double-edge","shin_sure_strike"],["shin/two-birds","shin_two_birds"],["kazi/combo","kazi_combo"],["lancelot/random-shot","lancelot_random_shot"],["bee/blink-flurry","bee/blink-flurry"],["kazi/guard-break","kazi/guard-break"],["shin/meditation","shin_meditation"]]:
   var kit=p.active_ability;kit.cancel(true);p.attack_chain.reset()
   Skills.set_level(p,row[0],level_);p.spell_loadout.casting_id=row[0]
   kit.start_charge(row[1]);p.spell_loadout.casting_id=""
   check(is_equal_approx(kit.duration,1.0),row[0]+" has a one-second windup")
   check(not kit.tick_charge(.5) and p.model.combo_glow.visible,row[0]+" shines halfway through")
   if row[0]=="shin/sure-strike":await picture("sure-strike-lv%d-half-second"%level_)
   if row[0]=="shin/sure-strike" and level_==30:
    check(not kit.tick_charge(.25),"EX shine continues beyond its previous full duration")
    await picture("sure-strike-lv30-three-quarter-second")
    check(not kit.tick_charge(.24),row[0]+" cannot release before one second")
   else:
    check(not kit.tick_charge(.49),row[0]+" cannot release before one second")
   check(kit.tick_charge(.02) and not p.model.combo_glow.visible,row[0]+" ends its shine at release")
   kit.cancel(true)
  for id in ["kazi/qigong","kazi/moon","kazi/fire","kazi/ice","kazi/wind","kazi/meteor"]:
   var kit=p.spell_loadout._instance(id).controller
   kit.cancel(true);kit.clear_cooldowns();p.attack_chain.reset();p.mana=p.max_mana
   Skills.set_level(p,id,level_);kit.start_cast()
   var duration=2.0/3.0 if id in ["kazi/fire","kazi/ice","kazi/wind","kazi/meteor"] else 1.0
   check(is_equal_approx(kit.charge_left,duration),id+" starts with its intended base windup")
   kit.tick(duration*.5)
   check(kit.charge_fx.visible and kit.native_contact==0,id+" keeps its shine halfway through the windup")
   if id=="kazi/fire":await picture("fire-lv%d-half-windup"%level_)
   kit.tick(duration*.5-.01)
   check(kit.charge_fx.visible and kit.native_contact==0,id+" cannot release before its full windup")
   kit.tick(.02)
   check(not kit.charge_fx.visible and kit.charge_left==0,id+" hides the shine when the attack starts")
   kit.cancel(true)
   check(not kit.is_attacking() and not kit.charge_fx.visible,id+" clears its cast for reuse")
 var heal=p.spell_loadout._instance("uru/recovery").controller
 p.mana=p.max_mana;heal.start_recovery();heal.tick(.99)
 check(heal.cast_left>0 and heal.arrival_left==0,"Recovery waits a full second before arrival")
 heal.tick(.02)
 check(heal.cast_left==0 and heal.arrival_left>0,"Recovery releases its arrival after one second")
 heal.cancel(true)
 var basic=p.spell_loadout._instance("kazi/fire").controller
 basic.basic_attack=true;basic.clear_cooldowns();basic.start_cast()
 check(is_equal_approx(basic.charge_duration,11.0/20.0),"Staff basic casts retain their existing cadence")
 basic.cancel(true);basic.basic_attack=false
 p.attack_chain.reset();p.active_ability.start_charge("shin_sure_strike")
 p.active_ability.ticket.shin_cast_speed=2.0
 check(not p.active_ability.tick_charge(.49) and p.active_ability.tick_charge(.02),"Existing double cast speed shortens the one-second base windup")
 p.active_ability.cancel(true)
 for repeat_ in 20:
  p.attack_chain.reset();p.active_ability.start_charge("shin_sure_strike")
  p.active_ability.tick_charge(.3);p.active_ability.cancel(true)
  check(not p.model.combo_glow.visible and not p.active_ability.is_attacking(),"Interrupted charge clears on reuse %d"%repeat_)
 print("CAST_DURATION_RESULT checks=%d failures=%d"%[checks,failures])
 game.queue_free();paused=false;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 quit(1 if failures else 0)
