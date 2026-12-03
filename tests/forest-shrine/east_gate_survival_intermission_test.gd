extends "res://tests/forest-shrine/east_gate_survival_progression_test.gd"
const Music=preload("res://scripts/forest/crossgate_music.gd")
func _initialize():
 create_timer(180,true,false,true).timeout.connect(func():printerr("SURVIVAL_INTERMISSION_TIMEOUT");quit(1))
 run.call_deferred()
func run():
 DirAccess.make_dir_recursive_absolute(OUT)
 root.size=Vector2i(1280,800)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/survival-intermission-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false
 game.settings.music_enabled=true;game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 game.set_physics_process(false);game.player.set_physics_process(false);game.set_process(false);game.exploration_loot.set_process(false)
 game.tuning.invincible=true
 var s=game.east_gate_survival;var loot=game.exploration_loot
 game.sync_area_music()
 check(game.music.stream==Music.STREAMS.b0 and game.music.playing,"Spawned opening enemies immediately start regular battle music")
 var nearest=s.live()[0]
 game.army_runtime.set_pose(game.army_runtime.handles[nearest.id],game.player.position+Vector3.RIGHT*3,0.)
 game._tick_battle_music(.3)
 check(game.music.stream==Music.STREAMS.b0,"Ordinary enemies retain regular battle music")
 game.music.seek(12);game.sync_area_music()
 check(game.music.get_playback_position()>10.,"Continued combat does not restart the track")
 drain_groups();game.army_runtime.import_arrivals();game._tick_battle_music(.3)
 check(s.stage=="bosses"and s.live().filter(func(e):return e.get("survival_primary",false)).size()==4,"Four primary bosses arrive before boss music")
 check(game.music.stream==Music.STREAMS.b1 and game.music.playing,"Boss arrival starts the original boss soundtrack")
 game.settings.music_enabled=false;game.apply_music_setting()
 check(not game.music.playing,"Survival boss music respects mute")
 game.settings.music_enabled=true;game.apply_music_setting()
 for i in 100:
  eliminate(s.live());game.army_runtime.integration_tick(.25);s.tick(.8);flush_arrivals()
  if s.stage=="reward":break
 game._tick_battle_music(.3)
 check(s.stage=="reward"and s.intermission_left==30.,"Clearing all bosses starts a thirty-second break")
 check(game.music.stream==Music.STREAMS.f1 and game.music.playing,"Waiting uses the outside East Gate soundtrack")
 check(s.countdown_text().contains("00:30")and game.find_child("SurvivalNextWave",true,false)==null,"HUD shows the countdown without a Next Wave button")
 var chest=loot.slots.filter(func(slot):return slot.active and slot.get("boss",false))[0]
 var saved_key:String=s.reward_key
 game.settings.music_enabled=false;game.apply_music_setting();game._tick_battle_music(.3)
 check(game.music.stream==Music.STREAMS.f1 and not game.music.playing,"Waiting soundtrack also respects mute")
 game.settings.music_enabled=true;game.apply_music_setting()
 # Exercise the real gameplay clock, including pausing it through Equipment.
 game.set_physics_process(true)
 for i in 60:await physics_frame
 game.show_equipment_hub(true)
 var paused_left:float=s.intermission_left
 for i in 60:await process_frame
 check(is_instance_valid(game.equipment_hub)and is_equal_approx(s.intermission_left,paused_left),"Equipment pauses the countdown")
 game.enter_equipped_map()
 game.player.hp=1.;loot.eat(0);game.forest_ui.sync()
 check(game.player.hp>1 and game.forest_ui.message==loot.food_text.text and not loot.receipt.visible and loot.receipt_left==0.,"Field food heals and reports its effect only in the top HUD")
 await capture("intermission-top-food")
 game.set_physics_process(false)
 var meal="royal-feast"
 loot.spawn_food(Loot.FOODS.size()+Loot.Nutrition.ITEMS.keys().find(meal),game.player.position)
 var food_slot=loot.slots.filter(func(slot):return slot.active and slot.get("reward","")==meal)[0]
 check(loot.finish_nutrition(food_slot)and game.forest_ui.message==loot.food_text.text and not loot.receipt.visible,"Nutrition meal also keeps only the top effect message")
 await capture("intermission-top-meal")
 game.set_physics_process(true)
 var deadline=Time.get_ticks_msec()+35000
 while s.index==0 and Time.get_ticks_msec()<deadline:await physics_frame
 game.set_physics_process(false)
 check(s.index==1 and s.stage=="groups"and s.live().size()>0 and s.live().size()+s.pending.size()>=64,"Actual gameplay automatically launches the next wave after thirty seconds")
 game._tick_battle_music(.3)
 check(game.music.stream==Music.STREAMS.b0 and game.music.playing,"Next wave enemy arrivals restore regular battle music")
 check(chest.active and not loot.opened_chests.has(saved_key),"An unclaimed weapon survives the automatic wave transition")
 game.player.position=chest.pos+Vector3.UP*.15
 check(loot.open_nearest()and loot.opened_chests.has(saved_key),"The previous wave's weapon remains claimable")
 check(loot.receipt.visible and loot.receipt_left>0,"Weapon rewards retain their equipment receipt")
 eliminate(s.live());s.pending=[];loot.clear()
 s.index=s.encounters.size()-1;s.start_wave();drain_groups()
 for i in 100:
  eliminate(s.live());game.army_runtime.integration_tick(.25);s.tick(.8);flush_arrivals()
  if s.stage=="reward":break
 s.tick(31.)
 check(s.stage=="reward"and s.index==s.encounters.size()-1,"Final wave waits for its weapon instead of scheduling an extra wave")
 game.player.position=game.model.world_point(Vector2.ZERO,.15);loot.open_nearest();s.tick(.1)
 check(s.stage=="victory"and game.model.phase=="victory","Final weapon still opens the victory screen")
 game.restart_area();await scene_changed;game=current_scene
 game.settings_path="/tmp/survival-intermission-retry-%d.cfg"%OS.get_process_id()
 for i in 6:await physics_frame
 check(game.east_gate_survival.index==0 and game.east_gate_survival.stage=="groups"and game.east_gate_survival.intermission_left==0.,"Retry resets the countdown and starts wave one immediately")
 print("SURVIVAL_INTERMISSION_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
