extends "res://tests/forest-shrine/east_gate_survival_test.gd"
const Terrain=preload("res://scripts/forest/east_gate_survival_terrain.gd")
const Assets=preload("res://scripts/forest/forest_wind_meadow_assets.gd")
const Scenery=preload("res://scripts/forest/forest_scenery.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Survival/Forest/"
var samples=[]
func _initialize():
 create_timer(300,true,false,true).timeout.connect(func():printerr("SURVIVAL_FOREST_TIMEOUT");quit(1))
 run.call_deferred()
func capture(label_:String):
 if DisplayServer.get_name()=="headless":return
 game.world.sync(0);game.army_runtime.flush_presentation();game.forest_ui.sync()
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OUT+label_+".png")==OK,"Captured "+label_)
func run():
 DirAccess.make_dir_recursive_absolute(OUT);root.size=Vector2i(1440,900);root.title="Cross Gate · East Gate Forest"
 var layout=Terrain.layout();var counts={};var quadrants={}
 check(layout==Terrain.layout(),"Forest placements reproduce exactly for entry and retry")
 check(layout.props.size()>=180,"Survival has a full forest rather than sparse corner scenery")
 for row in layout.props:
  counts[row.kind]=int(counts.get(row.kind,0))+1
  quadrants[Vector2i(signi(row.x),signi(row.z))]=true
  check(Scenery.is_tree(row.kind) and Scenery.player_passable(row.kind),"Shared tree bounds and player passage for "+row.kind)
 check(counts.size()==3 and ["woodland","evergreen","silverleaf"].all(func(kind):return counts.has(kind)),"Only the three selected tree families populate Survival")
 check(quadrants.size()==4,"Forest surrounds all four sides")
 check(layout.props.all(func(row):return Vector2(row.x,row.z).length()*6>=18 and absf(row.x*6)>=9 and absf(row.z*6)>=9),"Center, reward and continuous approaches remain clear")
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/survival-forest-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit()
 game.settings.forest_pet_loadout=[];game.settings.forest_level_up_cards=false
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.model.team_progression.cards_enabled=false;game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 game.tuning.invincible=true
 var s=game.east_gate_survival;var army=game.army_runtime
 check(s.live().size()==1 and s.pending.size()==7,"Original first-wave counts and staggered arrivals remain")
 check(game.model.props.size()==layout.props.size() and game.model.scenery_obstacles.size()==layout.props.size(),"Every forest tree uses the shared collision/navigation owner")
 var rendered=0
 for node in game.world.find_children("*","MultiMeshInstance3D",true,false):
  if node.get_meta("crossgate_tree_part","")=="Canopy":rendered+=node.multimesh.instance_count
 check(rendered==layout.props.size(),"Every tree is drawn through the existing native terrain batches")
 for kind in counts:
  var path=Scenery.asset(kind);var key="truetrue"+str(Color.WHITE)+path.get_file().get_basename()
  check(Assets.wind_materials.has(key) and Assets.wind_materials[key] in game.world.fog_materials,"Existing wind and canopy cutaway owns "+kind)
 var octants={}
 for elite in [false,true]:
  var profile=s.patrol_profile(0,elite)
  var radius=.85*army.pet_geometry[s.Dimensions.offset(profile.role,profile.skin)+6]*(2. if elite else 1.)
  for side in 4:
   for slot in 8:
    var point=s.spawn_point(side,slot,profile)
    check(point.is_finite(),"Reachable forest arrival side=%d slot=%d elite=%s"%[side,slot,elite])
    if point.is_finite():
     octants[posmod(floori((atan2(point.z,point.x)+PI/8.)/(PI/4.)),8)]=true
     check(army.native.can_reach(point,game.model.world_point(Vector2.ZERO),radius),"Native route reaches the fight from the surrounding forest")
 check(octants.size()==8,"Enemy approaches cover every compass octant")
 await capture("player-view")
 var camera=game.camera_rig.camera;game.camera_rig.set_process(false)
 var projection=camera.projection;var old_size=camera.size;var old_transform=camera.global_transform
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=210;camera.global_position=Vector3(0,200,90);camera.look_at(Vector3(0,6,0));camera.reset_physics_interpolation()
 await capture("forest-overview")
 camera.projection=projection;camera.size=old_size;camera.global_transform=old_transform;camera.reset_physics_interpolation();game.camera_rig.set_process(true)
 var start=game.player.position
 Input.action_press("move_forward")
 for i in 45:await physics_frame
 Input.action_release("move_forward")
 check(game.player.position.distance_to(start)>2.,"Normal movement input crosses the forest center")
 await capture("moving-view")
 game.set_physics_process(false);game.player.set_physics_process(false)
 for row in s.live():
  var handle:int=army.handles.get(row.id,0)
  if handle:army.apply_hit(handle,{"amount":row.max_hp*2.,"magical":true,"accuracy":100.})
 s.index=1;s.start_wave()
 for i in 900:
  s.tick(.1);army.integration_tick(.1)
  if s.live().size()==s.live_cap():break
 check(s.live().size()==128 and s.live_cap()==128,"Full original mega-wave population remains reachable in the forest")
 game.set_physics_process(true);game.player.set_physics_process(true)
 await capture("mega-wave")
 var before=Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT);var node_count=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
 var last=Time.get_ticks_usec();var focused=0
 for i in 120:
  await process_frame
  var now=Time.get_ticks_usec();samples.append((now-last)/1000.);last=now
  if DisplayServer.window_is_focused():focused+=1
 check(game.model.props.size()==layout.props.size(),"Repeated combat retains every tree")
 var result={"checks":checks,"failures":failures,"tree_count":layout.props.size(),"families":counts,"octants":octants.size(),"mega_alive":s.live().size(),"frame_ms":samples,"focused_frames":focused,"resources_before":before,"resources_after":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"nodes_before":node_count,"nodes_after":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"scope":"Focused movement, native routing, unchanged 128-enemy cap and short rendered workload; not long-session or subjective smoothness qualification."}
 FileAccess.open(OUT+("headless" if DisplayServer.get_name()=="headless" else "rendered")+".json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
 print("SURVIVAL_FOREST_RESULT trees=",layout.props.size()," families=",counts," octants=",octants.size()," alive=",s.live().size()," checks=",checks," failures=",failures)
 quit(1 if failures else 0)
