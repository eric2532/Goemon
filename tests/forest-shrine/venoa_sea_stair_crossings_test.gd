extends "res://tests/forest-shrine/venoa_sea_approach_scenery_review.gd"
const Room=preload("res://scripts/forest/forest_falan_room_art.gd")
const Finish=preload("res://scripts/forest/forest_sea_stair_material.gd")
const OUTPUT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/stair-material-crossings.json"
func run():
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/sea-stair-crossings-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var cases=[
  [15005,Vector2i(10,5),13268,"south_lakes",-1,Vector2(1029,1491)],
  [15005,Vector2i(18,34),13269,"interior",15003,Vector2(57,48)],
  [15003,Vector2i(49,46),13268,"interior",15005,Vector2(9,27)],
  [15003,Vector2i(27,29),13268,"interior",15004,Vector2(27,-36)],
  [15004,Vector2i(24,13),13269,"interior",15003,Vector2(-9,-3)],
  [15004,Vector2i(11,44),13268,"sokia_coast",-1,Vector2(720,795)],
 ]
 var results=[];var shared_caps:Material
 for row in cases:
  var id:int=row[0];var cell:Vector2i=row[1];var serial:int=row[2]
  check(Room.Data.FREYJA_STAIRS[id].has([cell,serial]),"Frozen crossing keeps its original source stair "+str(id)+str(cell))
  var at:Vector2=Tour.Indoor.floor_info(id)[1]+Vector2(cell)*3.;var layout=Tour.Indoor.layout(id);layout.seed=90824;Tour.travel(game,layout,{"arrival":at,"yaw":0.,"velocity":Vector3.ZERO});game.player.set_physics_process(true)
  for i in 12:await physics_frame
  game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
  var connected=floor_component(id,at);var stand=at
  for step:Vector2 in [Vector2(0,3),Vector2(-3,0),Vector2(3,0),Vector2(0,-3)]:
   if connected.has(at+step):stand=at+step;break
  check(stand!=at,"Original source-open ground approaches the stair "+str(id))
  game.player.position=game.model.world_point(stand,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Original stair approach retains native clearance")
  var parts=Finish.parts(game.world.map_features);check(parts.size()==(20 if id==15003 else 25),"All original stair surfaces stay active")
  for node in parts:check(node.get_active_material(0)==Finish.surface(node.mesh.size.y<=.13),"Prepared material remains active during actual travel")
  if shared_caps==null:shared_caps=Finish.surface(true)
  check(Finish.surface(true)==shared_caps and Finish.surfaces.size()==2,"Repeated map visits reuse the same two immutable stair materials")
  var result=await walk_to_local(at,row[3],row[4]);var actual=Vector2(game.player.position.x,game.player.position.z)/game.model.falan_scale
  var expected:Vector2=row[5] if row[3]=="interior" else Tour.Regions.frame(row[3]).affine_inverse()*row[5]
  check(actual.distance_to(expected)<1.,"Original stair arrives at its exact source exit/return anchor")
  results.append({"floor":id,"cell":var_to_str(cell),"graphic":serial,"expected_arrival":var_to_str(expected),"actual_arrival":var_to_str(actual),"movement":result})
 var file=FileAccess.open(OUTPUT,FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures,"crossings":results,"scope":"Normal forward input through all six original13268/13269stairs with active stone surfaces. Exact original destination areas/floors and arrival anchors checked; no collision, native masks, encounters or travel edits."},"  "));file.close();print("SEA_STAIR_CROSSINGS checks=",checks," failures=",failures);quit(1 if failures else 0)
