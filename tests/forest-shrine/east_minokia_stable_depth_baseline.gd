extends "res://tests/forest-shrine/east_green_tower_stilt_depth_baseline.gd"
const Stable=preload("res://scripts/forest/forest_east_minokia_stable.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/Before/"
func sites()->Array:return [[43500,11082,Vector2i(135,110),"stable-stalls",Vector2i(132,105),Vector2i(132,108)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial==11082
func site_mesh(_source:int,_serial:int,g:Dictionary)->Mesh:return Stable.mesh(g)
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_east_minokia_stable.gd","scripts/forest/forest_east_minokia_shed.gd"]
func fixture_scope()->String:return "Default stable11082 before stall-depth repair. Original arrival component, strict full bounds/original ray/ordinary distance/15degree second view. Original139..143,114road. No scene swap; Gold/Red/Blue/Green/shed/posts remain active."
func walk_pilot_road():
 for x in range(139,144):check(main_walk_component.has(Vector2i(x,114)),"Stable review road is original arrival-connected open source")
 var start=Maps.point(43500,Vector2i(139,114));var goal=Maps.point(43500,Vector2i(143,114));await position_at(start);var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Normal input crosses unchanged stable road")
