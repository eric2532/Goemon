extends "res://tests/forest-shrine/east_minokia_west_gate_view_review.gd"
const Crates=preload("res://scripts/forest/forest_east_minokia_crates.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Crates/Before/"
func sites()->Array:return [
 [43500,11016,Vector2i(14,113),"shipping-cluster",Vector2i(18,110),Vector2i(19,115)],
 [43500,11018,Vector2i(18,112),"north-crate",Vector2i(18,110),Vector2i(19,115)],
 [43500,11018,Vector2i(18,115),"south-crate",Vector2i(19,115),Vector2i(19,116)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial in Crates.IDS
func site_mesh(_source:int,serial:int,g:Dictionary)->Mesh:
 if serial==11018:return combined_bounds(serial,g)
 var parts=[combined_bounds(serial,g)]
 for dx in [-1,-2]:parts.append(Crates.East.transformed_existing(combined_bounds(11018,Maps.Art.data().graphics["11018"]),Transform3D(Basis.IDENTITY,Vector3(dx*3.,0,0))))
 return Crates.East.combine(parts)
func combined_bounds(serial:int,g:Dictionary)->Mesh:
 var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var skin=Crates.East.structure();skin.box(old.get_aabb())
 return Crates.East.combine([Crates.mesh(serial,g),skin.finish()])
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["scripts/forest/forest_east_minokia_crates.gd","tools/prepare_east_minokia_crates.py"]
 for name in DirAccess.get_files_at(Crates.ROOT):
  if name.get_extension()in["json","png","res"]:paths.append(Crates.ROOT+name)
 return paths
func prepare_candidate(state:Dictionary)->Dictionary:
 var prior=super.prepare_candidate(state);Crates.validate(state);var count_=0;var trace=[]
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial not in Crates.IDS:continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var family=Maps.Forms.kind(serial,false,g);var old=Maps.Forms.mesh(serial,family,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial))
  check(batch.multimesh.mesh==old,"Actual original crate renderer "+str(serial)+"/"+family);count_+=batch.multimesh.instance_count
  trace.append({"serial":serial,"family":family,"bounds":str(batch.multimesh.mesh.get_aabb()),"count":batch.multimesh.instance_count})
 check(count_==5,"All five original crate placements retain their before renderer")
 return {"prior_cottages":prior,"crate_before_renderer":trace,"candidate_bounds_only":true,"scene_swapped":false}
func walk_pilot_road():
 var start=Maps.point(43500,Vector2i(19,116));var goal=Maps.point(43500,Vector2i(24,116));await position_at(start)
 var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 480:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>14.2 and absf((map_position()-start).cross(direction))<.6,"Normal controls cross original west-quay19,116to24,116road")
func fixture_scope()->String:return "Original43500five crates before repair; proposed mesh supplies comparison bounds only. Two original connected road eyes per cluster/north/south site, exact source/Native/collision/NPC/travel retention and normal west-quay19,116to24,116crossing. No production swap, Survival or foreground performance claim."

func camera_view(id:int,_wanted:Vector2i,center:Vector2,_height:float,second:bool,bounds:AABB)->Dictionary:
 var attempts=[];var target=bounds.get_center();var stands=[Vector2i(18,110),Vector2i(18,109),Vector2i(21,109),Vector2i(24,109),Vector2i(25,109),Vector2i(18,111),Vector2i(19,115),Vector2i(20,115),Vector2i(19,116),Vector2i(22,116),Vector2i(26,113),Vector2i(26,109),Vector2i(24,116)]
 for stand:Vector2i in stands:
  var at=Maps.point(id,stand)
  if not main_walk_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at);var toward=(center-at).normalized()
  for pitch in [1.15,1.1,.65,.35,.2]:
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
