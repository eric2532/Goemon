extends "res://tests/forest-shrine/east_green_tower_stilt_depth_baseline.gd"
const Twin=preload("res://scripts/forest/forest_east_twin_turret_stilt.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Twin Turret/Before/"
func sites()->Array:return [[43500,1233285,Vector2i(67,115),"twin-67115",Vector2i(72,120),Vector2i(63,120)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial==1233285
func site_mesh(_source:int,_serial:int,_graphic:Dictionary)->Mesh:return Twin.mesh()
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["tests/forest-shrine/east_twin_turret_baseline.gd","scripts/forest/forest_east_twin_turret_stilt.gd","tools/prepare_east_twin_turret_stilt.py"]
 for name:String in DirAccess.get_files_at(Twin.ROOT):
  if name.get_extension()in["json","png"]:paths.append(Twin.ROOT+name)
 return paths
func fixture_scope()->String:return "Original43500/1233285at67,115 before enrollment. Candidate supplies bounds only; no scene swap. Two fully framed arrival-connected original-road cameras, normal road and original43540entry/return. Southern37,186 is unchanged. Existing accepted scenery remains active."
func walk_pilot_road():
 for x in range(64,73):check(main_walk_component.has(Vector2i(x,123)),"Original road south of twin cottage remains connected")
 var start=Maps.point(43500,Vector2i(64,123));var goal=Maps.point(43500,Vector2i(72,123));await position_at(start)
 var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 480:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>22.5 and absf((map_position()-start).cross(direction))<.6,"Normal input crosses original64,123to72,123road")
 await doorway(Vector2i(68,118),43540)
