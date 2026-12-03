extends "res://tests/forest-shrine/east_minokia_vanes_canonical_review.gd"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane10719 Clear Depth/"
func sites()->Array:return [[43500,10719,Vector2i(34,155),"vane-10719-clear",Vector2i(36,153),Vector2i(36,155)]]
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_minokia_vanes_canonical_review.gd"]
func walk_pilot_road():pass
func fixture_scope()->String:return "Additional default10719 depth views from original main-component stands, to resolve the unchanged decorative lamp occluding the106/0run's second image. No scene/collision replacement or additional normal-road proof; retain the106/0canonical road/count/transform evidence. Source/Native/48NPC/travel/accepted scenery remain unchanged."

var first_eye=Vector3.ZERO
func camera_view(id:int,wanted:Vector2i,center:Vector2,_height:float,second:bool,bounds:AABB)->Dictionary:
 var stand=walk_cell(id,wanted);var at=Maps.point(id,stand)
 if not main_walk_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):return{}
 await position_at(at);var toward=(center-at).normalized();var target=bounds.get_center()
 for pitch in [.65,.9,1.1]:
  for orbit in [0.,.45,-.45,.85,-.85]:
   game.camera_rig.yaw=atan2(-toward.x,-toward.y)+orbit;game.camera_rig.pitch=pitch;game.camera_rig.reset_follow()
   for frame in 18:await physics_frame;game.camera_rig.update_camera(1./60.)
   var camera:Camera3D=game.camera_rig.camera;camera.look_at(target);camera.reset_physics_interpolation();var full=true
   for corner in 8:full=full and camera.is_position_in_frustum(bounds.get_endpoint(corner))
   var query=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);query.exclude=game.camera_rig.water_camera.probe.exclude
   var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=hit.is_empty()or bounds.grow(.25).has_point(hit.position)
   var distant=game.camera_rig.current_distance>game.camera_rig.unobstructed_distance*.8;var angle_ok=true;var angle=0.
   if second:
    var before=Vector2(first_eye.x-target.x,first_eye.z-target.z).normalized();var now=Vector2(camera.global_position.x-target.x,camera.global_position.z-target.z).normalized();angle=rad_to_deg(acos(clampf(before.dot(now),-1.,1.)));angle_ok=angle>=10.
   if full and clear and distant and angle_ok:
    if not second:first_eye=camera.global_position
    observations.append({"clear10719eye":{"cell":[stand.x,stand.y],"pitch":pitch,"orbit":orbit,"angle_from_first_degrees":angle,"full_bounds_in_frame":full,"original_collision_ray_clear":clear}})
    return {"cell":stand,"at":at,"pitch":pitch,"clear":clear,"framed":full,"distance_ok":distant,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{},"target_bounds":bounds}
 return{}
