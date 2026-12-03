extends "res://tests/forest-shrine/east_minokia_planters_baseline.gd"
const Hedges=preload("res://scripts/forest/forest_east_native_hedges.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/Before/"
func sites()->Array:return [
 [43500,10465,Vector2i(82,152),"hedge-corner",Vector2i(79,153),Vector2i(79,148)],
 [43500,10467,Vector2i(82,145),"hedge-row",Vector2i(79,143),Vector2i(79,149)],
 [43500,10468,Vector2i(100,152),"hedge-end",Vector2i(102,153),Vector2i(102,148)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial in Hedges.IDS
func site_mesh(_source:int,serial:int,g:Dictionary)->Mesh:return Hedges.mesh(serial,g)
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["scripts/forest/forest_east_native_hedges.gd","tools/prepare_east_native_hedges.gd","tools/prepare_east_native_hedges.py",Hedges.ROOT+"data.json"]
 for serial in Hedges.IDS:paths.append(Hedges.ROOT+str(serial)+".res")
 return paths
func fixture_scope()->String:return "Default original43500tall hedges before source-specific crown registration. All active low beds/stable/cottages/posts remain. Prepared resources supply bounds only; no private replacement. Two arrival-connected full-feature original normal-camera eyes per native variant, two normal road crossings. No route, collision, NPC or encounter edits."
func walk_pilot_road():
 for pair in [[Vector2i(80,143),Vector2i(80,147)],[Vector2i(102,143),Vector2i(102,147)]]:
  var start:Vector2i=pair[0];var finish:Vector2i=pair[1]
  for i in 5:check(main_walk_component.has(start+(finish-start)/4*i),"Original hedge-side road remains arrival-connected")
  var at=Maps.point(43500,start);var goal=Maps.point(43500,finish);await position_at(at);var direction=(goal-at).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
  for frame in 360:
   await physics_frame
   if map_position().distance_to(goal)<.6:break
  Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
  check(game.model.falan_floor==43500 and(map_position()-at).dot(direction)>10.5,"Normal input crosses original hedge-side road "+str(start))
