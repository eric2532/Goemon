extends "res://tests/forest-shrine/east_twin_turret_baseline.gd"
const TwinOwner=preload("res://scripts/forest/forest_east_twin_turret_backgrounds.gd")
const TWIN_BEFORE="res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Twin Turret/Before/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Twin Turret/Canonical/"
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_east_twin_turret_backgrounds.gd",TWIN_BEFORE]
func prepare_candidate(state:Dictionary)->Dictionary:
 var preserved=super.prepare_candidate(state);var owner=TwinOwner.new(state);var proof:Dictionary=game.world.map_features.get_meta("minokia_twin_turret_compound",{})
 check(proof.get("houses",0)==1 and proof.get("changed_bg_tuples",0)==53 and proof.get("native_water_cells",0)==97,"Default map activates one complete cottage with53retained BG and97closed pool cells")
 check(proof.get("original_bg_triangles",0)==106 and proof.get("original_water_triangles",0)==194 and proof.get("no_gpu_ground_readback",false),"Original floor triangles and UVs stay with the existing CPU-array builder")
 var repaired=[];var original=[]
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=1233285:continue
  for index in batch.multimesh.instance_count:
   var pose=batch.transform*batch.multimesh.get_instance_transform(index)
   if batch.multimesh.mesh==Twin.mesh():repaired.append(pose)
   else:original.append(pose)
 var north=Maps.point(43500,Vector2i(67,115));var south=Maps.point(43500,Vector2i(37,186))
 check(repaired.size()==1 and repaired[0].is_equal_approx(Transform3D(Basis.IDENTITY,Vector3(north.x,0,north.y))),"Cached solid cottage is active at its exact original transform")
 check(original.size()==1 and original[0].origin.is_equal_approx(Vector3(south.x,0,south.y)),"Incomplete southern source retains its original renderer and anchor")
 var row=Twin.data();var g:Dictionary={"origin":row.origin};var supports_closed=true
 for index in [0,4]:
  var spec:Dictionary=row.modules[index];var foot=Twin.East.point(Twin.East.v(spec.base),float(spec.level_pixels)/Twin.East.Fit.VERTICAL,g)
  var cell=Vector2i(67,115)+Vector2i(roundi(foot.x/3.),roundi(foot.z/3.))
  supports_closed=supports_closed and not Maps.open(state.bits,state.size,cell)
 check(supports_closed,"Inferred turret supports remain in original closed cells beside the road")
 return {"canonical_twin_turret_owner":proof,"preserved_existing_cottages":preserved,"private_scene_swaps":false}
func camera_view(id:int,_wanted:Vector2i,_center:Vector2,_height:float,second:bool,bounds:AABB)->Dictionary:
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(TWIN_BEFORE));var item:Dictionary=before.captures[1 if second else 0]
 check(before.failures==0 and before.captures.size()==2,"Matched original baseline is complete")
 var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(id,stand);await position_at(at)
 var camera:Camera3D=game.camera_rig.camera;camera.global_transform=str_to_var(item.camera);camera.reset_physics_interpolation()
 var full=true
 for corner in 8:full=full and camera.is_position_in_frustum(bounds.get_endpoint(corner))
 var query=PhysicsRayQueryParameters3D.create(camera.global_position,bounds.get_center(),1);query.exclude=game.camera_rig.water_camera.probe.exclude
 var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=hit.is_empty()or bounds.grow(.25).has_point(hit.position)
 check(main_walk_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Exact before cell remains arrival-connected and clear")
 observations.append({"matched_original_camera":{"cell":[stand.x,stand.y],"camera":item.camera,"full_bounds":full,"physics_clear":clear,"before_angle_separation_degrees":74.875280110636}})
 return {"cell":stand,"at":at,"framed":full,"clear":clear,"distance_ok":true,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{},"target_bounds":bounds}
func capture(label:String,source:int,stand:Vector2i,method:String):
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(TWIN_BEFORE));var item:Dictionary=before.captures[1 if label.ends_with("-second")else 0]
 await super.capture(label,source,stand,method)
 check(var_to_str(game.camera_rig.camera.global_transform)==item.camera and stand==Vector2i(item.cell[0],item.cell[1]),"Literal original camera and cell match "+label)
func fixture_scope()->String:return "Canonical43500/1233285at67,115, exact two before cameras74.875degrees apart, original64,123to72,123normal road and68,118to43540entry/return. No scene swaps. Southern37,186 unchanged. Retain original Native/collision/NPC/travel and all earlier accepted scenery. Roof transitions, finial/hanging-detail depth and surroundings remain unfinished."
