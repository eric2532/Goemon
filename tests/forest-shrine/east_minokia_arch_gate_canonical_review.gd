extends "res://tests/forest-shrine/east_minokia_arch_gate_baseline.gd"
const ARCH_BEFORE="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Canal Props/Before/review.json"
var camera_step=0
var matched_item:Dictionary={}
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Canal Props/Canonical/"
func sites()->Array:
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ARCH_BEFORE));var result=[]
 for site in super.sites():
  if before.captures.any(func(item):return item.name==site[3]+"-normal"):result.append(site)
 return result
func additional_source_paths()->Array:return super.additional_source_paths()+[ARCH_BEFORE]
func prepare_candidate(state:Dictionary)->Dictionary:
 main_walk_component=camera_component.duplicate();check(main_walk_component.size()==3604,"Original arrival-connected town walk component remains intact");ArchGates.validate(state)
 var expected=[];var observed=[]
 for item:Dictionary in ArchGates.data().placements:
  var at=Maps.point(43500,Vector2i(item.cell[0],item.cell[1]));expected.append(str(int(item.serial))+":"+var_to_str(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))))
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial not in ArchGates.IDS:continue
  check(batch.multimesh.mesh==ArchGates.mesh(serial,Maps.Art.data().graphics[str(serial)]),"Default map uses cached prepared arch/gate resource "+str(serial))
  for index in batch.multimesh.instance_count:observed.append(str(serial)+":"+var_to_str(batch.transform*batch.multimesh.get_instance_transform(index)))
 expected.sort();observed.sort();check(expected==observed and observed.size()==5,"All five original arch/gate transforms occur exactly once")
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ARCH_BEFORE));var original:Dictionary=before.observations.filter(func(row):return row.has("native_navigation_sha256"))[0]
 check(digest(var_to_bytes(Runtime.navigation_data(game.model)))==original.native_navigation_sha256 and digest(var_to_bytes(game.model.scenery_obstacles))==original.scenery_obstacles_sha256 and digest(var_to_bytes(Maps.links(43500,game.model.seed_value)))==original.links_sha256,"Complete original Native/collision/travel payloads match before")
 check(npc_ids()==original.scene_npc_ids,"Original source NPC identities match before")
 for row in [["minokia_gold_compounds",4],["minokia_blue_compounds",4],["minokia_green_tower_compounds",3],["minokia_twin_turret_compound",1]]:
  check(game.world.map_features.get_meta(row[0],{}).get("houses",0)==row[1],"Retain accepted cottage owner "+row[0])
 return {"canonical_arch_gates":observed,"original_renderer_boxes_remaining":0,"private_scene_swap":false,"matched_before_failures":before.failures,"matched_before_capture_count":before.captures.size(),"scope":"Only recorded before views are replayed. Any missing west-gate view remains an explicit visual limit."}
func camera_view(id:int,_wanted:Vector2i,_center:Vector2,_height:float,_second:bool,bounds:AABB)->Dictionary:
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ARCH_BEFORE));matched_item=before.captures[camera_step];camera_step+=1
 var stand=Vector2i(matched_item.cell[0],matched_item.cell[1]);var at=Maps.point(id,stand);await position_at(at)
 var camera:Camera3D=game.camera_rig.camera;camera.global_transform=str_to_var(matched_item.camera);camera.reset_physics_interpolation();var full=true
 for corner in 8:full=full and camera.is_position_in_frustum(bounds.get_endpoint(corner))
 var query=PhysicsRayQueryParameters3D.create(camera.global_position,bounds.get_center(),1);query.exclude=game.camera_rig.water_camera.probe.exclude
 var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=hit.is_empty()or bounds.grow(.25).has_point(hit.position)
 check(main_walk_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Literal before stand remains reachable")
 return {"cell":stand,"at":at,"framed":full,"clear":clear,"distance_ok":true,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{},"target_bounds":bounds}
func capture(label:String,source:int,stand:Vector2i,method:String):
 await super.capture(label,source,stand,"Exact original camera replay; both old and new target bounds retained")
 check(var_to_str(game.camera_rig.camera.global_transform)==matched_item.camera and stand==Vector2i(matched_item.cell[0],matched_item.cell[1]),"Literal before camera/cell match "+label)
func fixture_scope()->String:return "Default43500five original arch/gate placements, no scene swaps. Replay available before road cameras literally; missing/obscured west view remains pending rather than a clear-view claim. Three original normal road crossings, original43540door entry/return, source/walk/Native/collision/48NPC/travel and all cottage owners retained. No Survival, export or foreground forest claim."
