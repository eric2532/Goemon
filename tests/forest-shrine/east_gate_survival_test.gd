extends SceneTree
var game
var checks=0
var failures=0
func check(ok:bool,message:String):
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",message)
 else:print("PASS ",message)
func _initialize():
 create_timer(240).timeout.connect(func():printerr("SURVIVAL_TIMEOUT");quit(1))
 run.call_deferred()
func run():
 root.size=Vector2i(1280,800)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-gate-survival-test.cfg"
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var button=game.find_child("ForestEastGateSurvival",true,false)
 check(button is Button,"Title offers East Gate Survival")
 button.pressed.emit()
 check(game.rogue_roster_open,"Survival shares character selection")
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 check(is_instance_valid(game.equipment_hub),"Survival shares Equipment")
 game.settings.forest_level_up_cards=false
 game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 var survival=game.east_gate_survival
 check(survival.enabled()and game.model.phase=="wave","Survival launches immediately")
 check(Vector2(game.player.position.x,game.player.position.z).length()<1.,"Player starts in center")
 check(survival.live().size()==1 and survival.pending.size()==7 and not survival.mega_wave(),"First wave starts one enemy and staggers the seven remaining arrivals")
 print("SURVIVAL_STATE ",survival.stage," pending=",survival.pending.size()," count=",survival.encounters.size()," props=",game.model.props.size())
 for i in 4:check(survival.live(i).size()+survival.pending.filter(func(job):return job.side==i).size()==2,"Initial side %d keeps its two scheduled enemies"%i)
 print("SURVIVAL_RESULT checks=",checks," failures=",failures)
 game.get_tree().paused=false
 quit(1 if failures else 0)
