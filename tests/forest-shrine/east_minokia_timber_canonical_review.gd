extends "res://tests/forest-shrine/east_minokia_timber_baseline.gd"
const TIMBER_BEFORE="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Timber/Before/review.json"
var camera_index=0
var matched:Dictionary={}
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Timber/Canonical/"
func additional_source_paths()->Array:return super.additional_source_paths()+[TIMBER_BEFORE]
func prepare_candidate(state:Dictionary)->Dictionary:
 main_walk_component=camera_component.duplicate();check(main_walk_component.size()==3604,"Original arrival component remains intact");Timber.validate(state);var expected=[];var actual=[];var crates=0
 for p:Dictionary in Timber.data().placements:
  var at=Maps.point(43500,Vector2i(p.cell[0],p.cell[1]));expected.append(str(int(p.serial))+":"+var_to_str(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))))
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial in Crates.IDS:
   check(batch.multimesh.mesh==Crates.mesh(serial,Maps.Art.data().graphics[str(serial)]),"Keep active crate master "+str(serial));crates+=batch.multimesh.instance_count
  if serial not in Timber.IDS:continue
  check(batch.multimesh.mesh==Timber.mesh(serial,Maps.Art.data().graphics[str(serial)]),"Default timber batch uses cached prepared resource "+str(serial))
  for i in batch.multimesh.instance_count:actual.append(str(serial)+":"+var_to_str(batch.transform*batch.multimesh.get_instance_transform(i)))
 actual.sort();expected.sort();check(actual==expected and actual.size()==3,"All three original timber transforms occur exactly once");check(crates==5,"Keep all five original crates")
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(TIMBER_BEFORE));var original:Dictionary=before.observations.filter(func(row):return row.has("native_navigation_sha256"))[0]
 check(digest(var_to_bytes(Runtime.navigation_data(game.model)))==original.native_navigation_sha256 and digest(var_to_bytes(game.model.scenery_obstacles))==original.scenery_obstacles_sha256 and digest(var_to_bytes(Maps.links(43500,game.model.seed_value)))==original.links_sha256,"Complete original Native/collision/travel match before");check(npc_ids()==original.scene_npc_ids,"Original NPC identities match before")
 for row in [["minokia_gold_compounds",4],["minokia_blue_compounds",4],["minokia_green_tower_compounds",3],["minokia_twin_turret_compound",1]]:check(game.world.map_features.get_meta(row[0],{}).get("houses",0)==row[1],"Keep accepted cottage owner "+row[0])
 return {"canonical_timber":actual,"scene_swapped":false,"before_checks":before.checks,"before_failures":before.failures}
func camera_view(id:int,_wanted:Vector2i,_center:Vector2,_height:float,_second:bool,bounds:AABB)->Dictionary:
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(TIMBER_BEFORE));var usable=before.captures.filter(func(item):return not str(item.name).contains("diagnostic"));matched=usable[camera_index];camera_index+=1
 var stand=Vector2i(matched.cell[0],matched.cell[1]);var at=Maps.point(id,stand);await position_at(at);var camera:Camera3D=game.camera_rig.camera;camera.global_transform=str_to_var(matched.camera);camera.reset_physics_interpolation();var framed=true
 for c in 8:framed=framed and camera.is_position_in_frustum(bounds.get_endpoint(c))
 var query=PhysicsRayQueryParameters3D.create(camera.global_position,bounds.get_center(),1);query.exclude=game.camera_rig.water_camera.probe.exclude;var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=hit.is_empty()or bounds.grow(.25).has_point(hit.position)
 check(main_walk_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Matched stand remains on original arrival road")
 return {"cell":stand,"at":at,"framed":framed,"clear":clear,"distance_ok":true,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{},"target_bounds":bounds}
func capture(label:String,source:int,stand:Vector2i,method:String):
 await super.capture(label,source,stand,"Default active timber, replayed original before camera/cell")
 var pose:Transform3D=str_to_var(matched.camera);var actual:Transform3D=game.camera_rig.camera.global_transform;var delta=actual.origin.distance_to(pose.origin)
 for axis in 3:
  for coordinate in 3:delta=maxf(delta,absf(actual.basis[axis][coordinate]-pose.basis[axis][coordinate]))
 check(delta<=.000001 and stand==Vector2i(matched.cell[0],matched.cell[1]),"Before camera/cell match within1e-6assignment precision "+label);observations.append({"matched_camera":label,"maximum_pose_delta":delta,"literal_camera_string_equal":var_to_str(actual)==matched.camera,"exact_cell":stand==Vector2i(matched.cell[0],matched.cell[1])})
func fixture_scope()->String:return "Default43500three original timber props, no scene swaps: arched gate plus distinct three-/four-log masonry screens. Two original before cameras/cells, normal19,116to24,116quay crossing, original source/walk/Native/collision/48NPC/travel and prior crate/cottage owners retained. No Survival/export/foreground performance claim."
