extends "res://tests/forest-shrine/venoa_shop_dormer_review.gd"
const APPROACH="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Approach Shells/"
func run():
 OUT_CURRENT=APPROACH+"Survey/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));assert(not FileAccess.file_exists(OUT_CURRENT+"review.json"));root.size=Vector2i(1440,900)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-approach-shells-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var Roads=load("res://assets/maps/falan/undersea_entrances.gd");var road:Array=Roads.VENOA_ROADS.bear_to_sea;var inverse:Transform2D=Tour.Regions.frame("south_lakes").affine_inverse();var entry:Vector2=inverse*(Vector2(road[road.size()-19])*3.);var layout=Tour.Regions.layout("south_lakes");layout.seed=90824;Tour.travel(game,layout,{"arrival":entry,"yaw":0.,"velocity":Vector3.ZERO})
 for i in 20:await physics_frame
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();paused=true;game.paused=true
 check(game.model.falan_area=="south_lakes","Actual Southern Lakes owner loads from existing source route")
 var physics=var_to_bytes(physical_records());var snapshots=[];var buildings=[];var walls=[];var plans=[];var candidates=[]
 for row in game.model.falan_frontier_plan:
  if row[0] is String and row[0] in ["falan_shop","falan_townhouse"] and row.size()>3:plans.append({"kind":row[0],"graphic":row[3],"pose":var_to_str(row[1]),"box":var_to_str(row[2])})
 for node in game.world.map_features.find_children("*","GeometryInstance3D",true,false):
  if node is MeshInstance3D or node is MultiMeshInstance3D:snapshots.append([node,scene_record(node)])
  if node is MeshInstance3D and str(node.name).begins_with("BlueCGVillageBuilding_"):
   var record={"name":str(node.name),"graphic":node.get_meta("source_graphic",0),"path":str(node.get_path()),"pose":var_to_str(node.global_transform),"bounds":var_to_str(node.mesh.get_aabb()),"native":node.mesh.get_meta("venoa_native_height",false),"has_facade":node.has_node("NativeFacadeDetails")};buildings.append(record)
  if node is MultiMeshInstance3D and str(node.name).begins_with("NativeVenoaWall_"):walls.append({"name":str(node.name),"instances":node.multimesh.instance_count,"native":node.multimesh.mesh.get_meta("venoa_native_height",false)})
 for pair in [[11284,Vector2(-196.5,30)],[11286,Vector2(-180,73.5)]]:
  var point:Vector2=pair[1];var ground=Vector3(point.x,game.model.surface_height(point.x,point.y),point.y);var nearby=[]
  for offset:Vector2 in [Vector2(0,24),Vector2(24,0),Vector2(-24,0),Vector2(0,-24)]:
   var p=game.model.world_point(point+offset,.15);nearby.append({"point":var_to_str(point+offset),"clear":game.army_runtime.native.can_reach(p,p,.35),"entry_reachable":game.army_runtime.native.can_reach(game.model.world_point(entry,.15),p,.35)})
  candidates.append({"graphic":pair[0],"point":var_to_str(point),"terrain_disk_clear":game.model.terrain.disk_clear(ground,1.2),"height":ground.y,"in_world_bounds":game.model.world_bounds().has_point(point),"nearby":nearby})
 var toward:Vector2=inverse*(Vector2(road[road.size()-17])*3.);game.player.position=game.model.world_point(entry,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0);await normal_shot("actual-source-road",atan2(-(toward-entry).x,-(toward-entry).y))
 for snapshot in snapshots:check(scene_record(snapshot[0])==snapshot[1],"Read-only approach survey preserves all current geometry/material/root/buffer records")
 check(var_to_bytes(physical_records())==physics,"Read-only survey preserves all static collision")
 save_report(OUT_CURRENT+"review.json",{"checks":checks,"failures":failures,"area":game.model.falan_area,"entry":var_to_str(entry),"world_bounds":var_to_str(game.model.world_bounds()),"buildings":buildings,"wall_batches":walls,"planned_coastal_shells":plans,"legacy_candidates":candidates,"geometry_records":snapshots.size(),"captures":frames,"scope":"Read-only actual South Lakes source-route load. Inventory legacy copied village shells and test their land/query eligibility before changing any owner or route. Query reachability is not held-input traversal; no source edits, activation or FPS acceptance."});print("VENOA_APPROACH_SHELL_SURVEY checks=",checks," failures=",failures," buildings=",buildings.size()," wall_batches=",walls.size()," plans=",plans.size());quit(1 if failures else 0)
