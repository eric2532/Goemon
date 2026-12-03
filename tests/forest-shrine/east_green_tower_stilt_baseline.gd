extends "res://tests/forest-shrine/east_blue_stilt_canonical_review.gd"
const Green=preload("res://scripts/forest/forest_east_green_tower_stilt.gd")
var main_walk_component:Dictionary={}
func prepare_candidate(state:Dictionary)->Dictionary:
 main_walk_component=camera_component.duplicate()
 check(main_walk_component.size()==3604,"Keep the original arrival-connected town walk component for every cottage view")
 return super.prepare_candidate(state)
func walk_cell(id:int,wanted:Vector2i)->Vector2i:
 if id!=43500 or main_walk_component.is_empty():return super.walk_cell(id,wanted)
 var saved=camera_component;var saved_map=camera_component_map
 camera_component=main_walk_component;camera_component_map=id
 var result=super.walk_cell(id,wanted)
 camera_component=saved;camera_component_map=saved_map
 return result
func capture(label:String,source:int,stand:Vector2i,method:String):
 check(main_walk_component.has(stand),"Cottage camera remains connected to original arrival roads "+label)
 if not main_walk_component.has(stand):return
 await super.capture(label,source,stand,method)
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Green Tower/Before/"
func sites()->Array:return [
 [43500,1233287,Vector2i(44,82),"green-4482",Vector2i(49,89),Vector2i(38,89)],
 [43500,1233287,Vector2i(90,82),"green-9082",Vector2i(96,89),Vector2i(84,89)],
 [43500,1233287,Vector2i(90,143),"green-90143",Vector2i(96,150),Vector2i(84,150)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial==1233287
func site_mesh(_source:int,_serial:int,_g:Dictionary)->Mesh:return Green.mesh()
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["scripts/forest/forest_east_green_tower_stilt.gd","scripts/forest/forest_east_green_tower_backgrounds.gd","tools/prepare_east_green_tower_stilt.py"]
 for name:String in DirAccess.get_files_at(Green.ROOT):
  if name.get_extension()in["json","png"]:paths.append(Green.ROOT+name)
 return paths
func fixture_scope()->String:return "Original default43500green-tower compounds before registration. Repaired Gold/Red/Blue/stable/shed/posts remain active. Proposed geometry supplies bounds only; no scene swap or source edit. Record two original reachable cameras per northern house and preserve source/walk/Native/collision/48NPC/travel."
func walk_pilot_road():
 for x in range(47,52):check(main_walk_component.has(Vector2i(x,91)),"Normal review road uses original arrival-connected open cells")
 var start=Maps.point(43500,Vector2i(47,91));var goal=Maps.point(43500,Vector2i(51,91));await position_at(start);var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Normal input crosses original road beside northern green-tower houses")
