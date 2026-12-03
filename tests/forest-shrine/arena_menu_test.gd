extends "res://tests/forest-shrine/east_gate_survival_test.gd"
## Slime waves are retired from the menu; saved arena layouts remain compatible.
const Document=preload("res://scripts/forest/forest_map_document.gd")
const OUTPUT="res://build/Other Files/Asset Toolkit/Retired Slime Menu/"
var preferences="/tmp/retired-slime-menu-%d.cfg"%OS.get_process_id()
func _initialize():
 node_added.connect(func(node):
  if node.get_script()==load("res://scripts/forest/forest_game.gd"):node.settings_path=preferences)
 create_timer(180,true,false,true).timeout.connect(func():printerr("ARENA_MENU_TIMEOUT");quit(1))
 run.call_deferred()
func run():
 DirAccess.make_dir_recursive_absolute(OUTPUT)
 game=load("res://scenes/forest_title.tscn").instantiate()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 for size_ in [Vector2i(1280,800),Vector2i(960,600)]:
  root.size=size_;game.show_title()
  for i in 4:await process_frame
  check(game.find_child("ForestPlay",true,false)==null,"Slime waves have no main-menu entry: "+str(size_))
  var frame=game.find_child("TitleFrame",true,false)
  var buttons=frame.find_children("*","Button",true,false)
  check(root.get_visible_rect().encloses(frame.get_global_rect()),"Shorter title panel fits the window: "+str(size_))
  check(buttons.all(func(button):return frame.get_global_rect().encloses(button.get_global_rect())),"Every remaining button fits the panel: "+str(size_))
  for name_ in ["ForestEastGateSurvival","ForestSettings","ForestQuit"]:
   check(game.find_child(name_,true,false) is Button,"Menu retains "+name_)
  check(not buttons.any(func(button):return "SLIME" in button.text),"No slime-wave caption remains")
  if DisplayServer.get_name()!="headless":
   await RenderingServer.frame_post_draw
   check(root.get_texture().get_image().save_png(OUTPUT+"title-%d.png"%size_.x)==OK,"Captured remaining modes")
 for path in [Document.WIND_MEADOW_PATH,Document.WIND_MEADOW_LARGE_PATH]:
  var saved=Document.new(false)
  check(saved.read_file(path,false).is_empty() and saved.data.terrain_detail==Document.Model.Arena.ID,"Existing arena map compatibility remains: "+path)
 set_meta("forest_custom_layout",{"retired_menu_probe":true})
 set_meta("falan_venture",{"retired_menu_probe":true})
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit()
 check(game.rogue_roster_open and game.east_gate_survival.enabled(),"East Gate menu still opens its fighter selection")
 check(not has_meta("forest_custom_layout") and not has_meta("falan_venture"),"Survival entry clears previous map-session state")
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 check(is_instance_valid(game.equipment_hub),"Survival retains the normal Equipment flow")
 game.equipment_hub.enter_map()
 for i in 4:await physics_frame
 check(game.model.phase=="wave" and game.east_gate_survival.live().size()==1 and game.east_gate_survival.pending.size()==7,"Entering the map preserves the gentler first wave")
 game.show_main_menu();await scene_changed;game=current_scene
 for i in 4:await process_frame
 check(game.find_child("ForestPlay",true,false)==null and game.find_child("ForestEastGateSurvival",true,false) is Button,"Returning to the title keeps slime waves retired")
 game.queue_free();current_scene=null;paused=false
 for i in 4:await process_frame
 DirAccess.remove_absolute(preferences)
 print("ARENA_MENU_RESULT checks=",checks," failures=",failures);quit(1 if failures else 0)
