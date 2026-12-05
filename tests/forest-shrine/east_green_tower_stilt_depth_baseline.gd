extends "res://tests/forest-shrine/east_green_tower_stilt_baseline.gd"
var first_eye=Vector3.ZERO
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Green Tower/Before Depth/"
func sites()->Array:return [
 [43500,1233287,Vector2i(44,82),"green-4482-depth",Vector2i(48,87),Vector2i(48,87)],
 [43500,1233287,Vector2i(90,82),"green-9082-depth",Vector2i(94,87),Vector2i(94,87)],
 [43500,1233287,Vector2i(90,143),"green-90143-depth",Vector2i(94,148),Vector2i(94,148)]]
func camera_pitches()->Array:return [.65,.9,1.1]
func camera_view(id:int,wanted:Vector2i,center:Vector2,_height:float,second:bool,bounds:AABB)->Dictionary:
 var attempts=[]
 for shift in [Vector2i(0,4),Vector2i(4,4),Vector2i(-4,4),Vector2i(0,8),Vector2i(4,8),Vector2i(-4,8)]:
  var stand=walk_cell(id,wanted+shift);var at=Maps.point(id,stand)
  if not camera_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at);var toward=(center-at).normalized();var target=bounds.get_center()
  for pitch in camera_pitches():
   for orbit in [0.,.45,-.45,.85,-.85,1.2,-1.2]:
    game.camera_rig.yaw=atan2(-toward.x,-toward.y)+orbit;game.camera_rig.pitch=pitch;game.camera_rig.reset_follow()
    for frame in 18:await physics_frame;game.camera_rig.update_camera(1./60.)
    var camera:Camera3D=game.camera_rig.camera;camera.look_at(target);camera.reset_physics_interpolation();var full=true
    for corner in 8:full=full and camera.is_position_in_frustum(bounds.get_endpoint(corner))
    var query=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);query.exclude=game.camera_rig.water_camera.probe.exclude
    var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=hit.is_empty()or bounds.grow(.25).has_point(hit.position);var distant=game.camera_rig.current_distance>game.camera_rig.unobstructed_distance*.8;var angle=0.
    if second:
     var a=Vector2(first_eye.x-target.x,first_eye.z-target.z).normalized();var b=Vector2(camera.global_position.x-target.x,camera.global_position.z-target.z).normalized();angle=rad_to_deg(acos(clampf(a.dot(b),-1.,1.)))
    attempts.append({"cell":[stand.x,stand.y],"pitch":pitch,"orbit":orbit,"framed":full,"clear":clear,"distance_ok":distant,"angle":angle})
    if full and clear and distant and(not second or angle>=15.):
     if not second:first_eye=camera.global_position
     observations.append({"original_green_tower_depth_eye":{"cell":[stand.x,stand.y],"pitch":pitch,"orbit":orbit,"angle_from_first_degrees":angle,"full_bounds_in_frame":true,"original_collision_ray_clear":true},"attempts":attempts})
     return {"cell":stand,"at":at,"pitch":pitch,"clear":true,"framed":true,"distance_ok":true,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{},"target_bounds":bounds}
 observations.append({"failed_green_tower_depth_attempts":attempts,"second":second})
 return{}
