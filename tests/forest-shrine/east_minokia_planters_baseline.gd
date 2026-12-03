extends "res://tests/forest-shrine/east_green_tower_stilt_depth_baseline.gd"
const Planters=preload("res://scripts/forest/forest_east_minokia_planters.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/Before/"
func sites()->Array:return [
 [43500,10427,Vector2i(134,112),"brick-low",Vector2i(131,108),Vector2i(131,110)],
 [43500,10452,Vector2i(59,139),"brick-high",Vector2i(56,135),Vector2i(56,139)],
 [43500,10453,Vector2i(59,140),"brick-low-turned",Vector2i(56,136),Vector2i(56,140)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial in Planters.IDS
func site_mesh(_source:int,serial:int,g:Dictionary)->Mesh:return Planters.mesh(serial,g)
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["scripts/forest/forest_east_minokia_planters.gd","tools/prepare_east_minokia_planters.gd","scripts/forest/forest_falan_street_details.gd","assets/maps/falan/city_planter_art.png","assets/maps/falan/city_planter_leaves.png"]
 for serial in Planters.IDS:paths.append(Planters.ROOT+str(serial)+".res")
 return paths
func fixture_scope()->String:return "Default original43500low brick beds before Falan master reuse. Existing accepted scenery remains active. Three source families, two arrival-connected full-bounds/original-ray/ordinary-distance/15degree views each. Original139..143,114and57,139..143road input. Proposed resources supply bounds only; no scene swap or source edit."
func walk_pilot_road():
 for pair in [[Vector2i(139,114),Vector2i(143,114)],[Vector2i(57,139),Vector2i(57,143)]]:
  var start:Vector2i=pair[0];var finish:Vector2i=pair[1]
  for i in 5:check(main_walk_component.has(start+(finish-start)/4*i),"Original road beside low brick beds stays arrival-connected")
  var at=Maps.point(43500,start);var goal=Maps.point(43500,finish);await position_at(at);var direction=(goal-at).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
  for frame in 360:
   await physics_frame
   if map_position().distance_to(goal)<.6:break
  Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
  check(game.model.falan_floor==43500 and(map_position()-at).dot(direction)>10.5,"Normal input crosses original planter-side road "+str(start))
