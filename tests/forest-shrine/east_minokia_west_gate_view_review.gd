extends "res://tests/forest-shrine/east_twin_turret_baseline.gd"
const Models=preload("res://scripts/forest/forest_east_minokia_arch_gates.gd")
var first_west_eye=Vector3.ZERO
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Canal Props/West Gate Ray Trace/"
func sites()->Array:return [[43500,11075,Vector2i(17,114),"west-gate",Vector2i(18,111),Vector2i(19,115)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial==11075
func site_mesh(_source:int,serial:int,g:Dictionary)->Mesh:return Models.mesh(serial,g)
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["scripts/forest/forest_east_minokia_arch_gates.gd","scripts/forest/forest_east_stilt_camera.gd","scripts/forest/forest_original_water_camera.gd"]
 for name:String in DirAccess.get_files_at(Models.ROOT):
  if name.get_extension()in["json","png","res"]:paths.append(Models.ROOT+name)
 return paths
func walk_pilot_road():pass
func hit_record(hit:Dictionary,id:int)->Dictionary:
 if hit.is_empty():return{}
 var body:Node3D=hit.collider;var state=Maps.state(id);var local=game.world.map_features.to_local(hit.position);var cell=Vector2i(roundi((local.x-state.origin.x)/3.),roundi((local.z-state.origin.y)/3.));var row={"name":str(body.name),"path":str(body.get_path()),"class":body.get_class(),"position":var_to_str(hit.position),"map_local_position":var_to_str(local),"source_cell":[cell.x,cell.y],"layer":body.collision_layer}
 if Rect2i(Vector2i.ZERO,state.size).has_point(cell):
  var index=cell.y*state.size.x+cell.x;row.source_tuple=[state.raw.decode_u16(20+index*2),state.raw.decode_u16(20+(state.size.x*state.size.y+index)*2)];row.source_open=Maps.open(state.bits,state.size,cell)
 var shapes=[]
 for child in body.get_children():
  if child is CollisionShape3D and child.shape is BoxShape3D:shapes.append({"position":var_to_str(child.position),"size":var_to_str(child.shape.size),"global_transform":var_to_str(child.global_transform)})
 row.shapes=shapes;return row
func camera_view(id:int,_wanted:Vector2i,center:Vector2,_height:float,second:bool,bounds:AABB)->Dictionary:
 var attempts=[];var target=bounds.get_center();var stands=[Vector2i(18,111),Vector2i(18,110),Vector2i(18,109),Vector2i(19,115),Vector2i(20,115),Vector2i(19,116),Vector2i(22,116),Vector2i(26,113),Vector2i(26,109),Vector2i(24,116)]
 for stand:Vector2i in stands:
  var at=Maps.point(id,stand)
  if not main_walk_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at);var toward=(center-at).normalized()
  for pitch in [.35,.65,1.0,.2]:
   for orbit in [0.,.45,-.45,.9,-.9,1.4,-1.4,PI]:
    game.camera_rig.yaw=atan2(-toward.x,-toward.y)+orbit;game.camera_rig.pitch=pitch;game.camera_rig.reset_follow()
    for frame in 12:await physics_frame;game.camera_rig.update_camera(1./60.)
    var camera:Camera3D=game.camera_rig.camera;camera.look_at(target);camera.reset_physics_interpolation();var full=true
    for corner in 8:full=full and camera.is_position_in_frustum(bounds.get_endpoint(corner))
    var query=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);query.exclude=game.camera_rig.water_camera.probe.exclude;var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=hit.is_empty()or bounds.grow(.25).has_point(hit.position);var distant=game.camera_rig.current_distance>game.camera_rig.unobstructed_distance*.8;var angle=0.
    if second:
     var a=Vector2(first_west_eye.x-target.x,first_west_eye.z-target.z).normalized();var b=Vector2(camera.global_position.x-target.x,camera.global_position.z-target.z).normalized();angle=rad_to_deg(acos(clampf(a.dot(b),-1.,1.)))
    attempts.append({"cell":[stand.x,stand.y],"pitch":pitch,"orbit":orbit,"framed":full,"clear":clear,"distance_ok":distant,"angle":angle,"hit":hit_record(hit,id)})
    if full and clear and distant and(not second or angle>=15.):
     if not second:first_west_eye=camera.global_position
     observations.append({"west_gate_camera":{"cell":[stand.x,stand.y],"pitch":pitch,"orbit":orbit,"angle":angle,"full_bounds":true,"clear_ray":true,"ordinary_camera_distance":true},"ray_attempts":attempts})
     return {"cell":stand,"at":at,"framed":true,"clear":true,"distance_ok":true,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{},"target_bounds":bounds}
 observations.append({"west_gate_failed_ray_attempts":attempts,"second":second})
 # Retain an honest blocked diagnostic from the final reachable stand, without a clear-view claim.
 if not attempts.is_empty():await capture("west-gate-blocked-diagnostic",43500,Vector2i(attempts[-1].cell[0],attempts[-1].cell[1]),"Blocked original-camera diagnostic; not a passed visual review")
 return{}
func fixture_scope()->String:return "Read-only default43500west11075at17,114visibility/ray trace. Existing arrival-connected stands only, actual camera collision/distance and full bounds required. Record exact source collider hits instead of removing barriers or inventing access. No source/mesh/route/NPC/collision change; no normal-crossing or foreground-performance claim."
