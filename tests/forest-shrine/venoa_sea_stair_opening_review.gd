extends "res://tests/forest-shrine/venoa_sea_approach_scenery_review.gd"
const Room=preload("res://scripts/forest/forest_falan_room_art.gd")
const OPENINGS="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Stair Openings/"
func covered_mesh(current:Mesh,id:int,hole:Vector2)->Mesh:
 var arrays=current.surface_get_arrays(0).duplicate(true)
 var original:Array=bytes_to_var(FileAccess.get_file_as_bytes(OPENINGS+str(id)+"-floor-before.bin"))
 var vertices:PackedVector3Array=original[Mesh.ARRAY_VERTEX];var bounds=Rect2(hole-Vector2.ONE*1.5,Vector2.ONE*3.);var indices=[]
 for i in range(0,vertices.size(),3):
  var at=(vertices[i]+vertices[i+1]+vertices[i+2])/3.
  if bounds.has_point(Vector2(at.x,at.z)):indices.append_array([i,i+1,i+2])
 check(indices.size()==6,"Before view restores exactly two original covering triangles "+str(id))
 for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV]:
  var data=arrays[slot];var stride=4 if slot==Mesh.ARRAY_TANGENT else 1
  for index in indices:
   for offset in stride:data.append(original[slot][index*stride+offset])
  arrays[slot]=data
 var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return mesh
func opening_shot(id:int,label:String,at:Vector2,hole:Vector2):
 game.player.position=game.model.world_point(at,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
 check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Original adjacent stair viewpoint keeps native clearance "+label)
 var floor_:MeshInstance3D=game.world.map_features.find_child("ArchivedRoomFloor",true,false);var current=floor_.mesh;var yaw=atan2(-(hole-at).x,-(hole-at).y)
 var was_paused=paused;var game_was_paused=game.paused;paused=true;game.paused=true
 floor_.mesh=covered_mesh(current,id,hole);await normal_shot(label+"-before",yaw)
 floor_.mesh=current;await normal_shot(label+"-after",yaw)
 var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal stair-opening camera/player pair "+label)
 game.paused=game_was_paused;paused=was_paused
func run():
 OUT_CURRENT=OPENINGS+"Matched/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));root.size=Vector2i(1440,900)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-stair-openings-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 for id in [15005,15004]:
  var cell:Vector2i
  for row in Room.Data.FREYJA_STAIRS[id]:
   if row[1]==13269:cell=row[0]
  var hole:Vector2=Tour.Indoor.floor_info(id)[1]+Vector2(cell)*3.;var layout=Tour.Indoor.layout(id);layout.seed=90824;Tour.travel(game,layout,{"arrival":hole,"yaw":0.,"velocity":Vector3.ZERO});game.player.set_physics_process(true)
  for i in 12:await physics_frame
  game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting()
  var connected=floor_component(id,hole);var views=[]
  for step:Vector2 in [Vector2(0,3),Vector2(-3,0),Vector2(3,0),Vector2(0,-3)]:
   if connected.has(hole+step):views.append(hole+step)
  check(views.size()>=2,"Original descending stair has two adjacent source-open views "+str(id))
  for i in mini(2,views.size()):await opening_shot(id,"floor%d-angle%d"%[id,i+1],views[i],hole)
  if OS.get_cmdline_user_args().has("--walk"):crossings.append({"floor":id,"normal_down_stair":await walk_to_local(hole,"interior",15003)})
  game.player.set_physics_process(false)
 var file=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures,"captures":frames,"crossings":crossings,"scope":"Two source13269visual openings only. Before restores the original two floor triangles; every other current floor/pool/stair/material/physical plan stays unchanged. Current actual mesh is used after; exact camera/player pairs and original downward warp input checked."},"  "));file.close();print("SEA_STAIR_OPENING_REVIEW checks=",checks," failures=",failures);quit(1 if failures else 0)
