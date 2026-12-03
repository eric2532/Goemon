extends "res://tests/forest-shrine/east_gate_survival_test.gd"
func _initialize():
 create_timer(180,true,false,true).timeout.connect(func():printerr("SURVIVAL_RETRY_TIMEOUT");quit(1))
 run.call_deferred()
func check_opening(label_:String):
 var s=game.east_gate_survival
 check(s.enabled()and s.stage=="groups"and game.model.wave==1,"Retry restores Survival wave one: "+label_)
 check(s.live().size()==1 and s.pending.size()==7 and s.arrival_clock>0.,"Retry prepares navigation and starts staggered arrivals: "+label_)
 check(game.army_runtime.navigation_revision==game.model.navigation_revision,"Retry prepares the current map navigation: "+label_)
func run():
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/survival-retry-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false;game.equipment_hub.enter_map()
 for i in 4:await physics_frame
 check_opening("initial entry")
 game.set_physics_process(false);game.player.set_physics_process(false)
 var s=game.east_gate_survival
 s.index=s.encounters.size()-1;s.award_weapon();game.player.position=game.model.world_point(Vector2.ZERO,.15)
 check(game.exploration_loot.open_nearest(),"Claim the final weapon through the real chest owner")
 s.tick(.01)
 check(game.model.phase=="victory","Final claim reaches victory")
 game.restart_area();await scene_changed;game=current_scene;game.settings_path="/tmp/survival-retry-victory-%d.cfg"%OS.get_process_id()
 for i in 6:await physics_frame
 check_opening("victory")
 game.player.hp=0;game.defeat();game.set_phase_view()
 game.restart_area();await scene_changed;game=current_scene;game.settings_path="/tmp/survival-retry-defeat-%d.cfg"%OS.get_process_id()
 for i in 6:await physics_frame
 check_opening("defeat")
 game.show_main_menu();await scene_changed;game=current_scene;game.settings_path="/tmp/survival-retry-menu-%d.cfg"%OS.get_process_id()
 for i in 4:await process_frame
 check(game.find_child("ForestEastGateSurvival",true,false)is Button and not game.model.has_meta("east_gate_survival"),"Menu return retires Survival state")
 game.queue_free();current_scene=null;paused=false
 for i in 4:await process_frame
 print("SURVIVAL_RETRY_RESULT checks=",checks," failures=",failures);quit(1 if failures else 0)
