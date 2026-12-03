extends "res://tests/forest-shrine/east_stilt_pilot_maps_review.gd"
## Read the published scene: accepted primary camera plus one new reachable depth angle.
const Curbs=preload("res://scripts/forest/forest_east_native_curbs.gd")
const BarGeometry=preload("res://tests/forest-shrine/east_bar_sign_geometry.gd")
const CANONICAL_OUTPUT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/BAR Curb Canonical/"
const ACCEPTED_PAIR="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/BAR Curb Paired Accepted Primary 38910/review.json"
const APPROVAL="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/publication-approval.json"
var approved_views=[]
var approved_bounds=AABB()
var approved_pair_sha=""
var canonical_ready=false
var approval_sha=""
var approval:Dictionary={}
func review_path()->String:return CANONICAL_OUTPUT
func sites()->Array:return []
func fixture_scope()->String:return "Canonical43500 via the existing Minokia travel/arrival, without fixture mesh assignment or private replacement. Verify one published BAR and all282/368curbs at every original PG1 pose. Replay Root's accepted38910primary camera and seek a fresh nearer reachable second angle using actual board/curb geometry. Historical38910second-camera failure and54470null images remain invalid; publication approval does not rewrite them. Preserve source/Native/collision/NPC/links through normal road input."
func additional_source_paths()->Array:
 var paths=["tests/forest-shrine/east_bar_sign_geometry.gd","scripts/forest/forest_original_map_details.gd","scripts/forest/forest_east_native_curbs.gd","scripts/forest/forest_falan_courtyard.gd","scripts/forest/forest_tina_harbor_details.gd","scripts/forest/forest_east_stilt_backgrounds.gd","scripts/forest/forest_east_stilt_camera.gd","scripts/forest/forest_east_minokia_pool_water.gd","scripts/forest/forest_east_native_trees.gd","scripts/forest/forest_world.gd","assets/maps/original_crossgate/east/atlas-16.png","assets/maps/original_crossgate/east/solid-16.png","assets/maps/falan/east_region/native_signs/1233156-source.res","tools/prepare_east_bar_cpu_image.gd",ACCEPTED_PAIR,APPROVAL]
 for name:String in DirAccess.get_files_at(Curbs.ROOT):
  if name.get_extension()in["json","png","gdshader"]:paths.append(Curbs.ROOT+name)
 return paths

func prepare_candidate(state:Dictionary)->Dictionary:
 var preparation_errors=errors
 if not FileAccess.file_exists(APPROVAL)or not FileAccess.file_exists(ACCEPTED_PAIR):check(false,"Root publication decision and accepted primary evidence exist before canonical proof");return{}
 approval=JSON.parse_string(FileAccess.get_file_as_string(APPROVAL));approval_sha=FileAccess.get_sha256(APPROVAL)
 var authorized=int(approval.get("source",-1))==43500 and bool(approval.get("accepted",false))and approval.get("primary_reference",{}).get("report","")==ACCEPTED_PAIR
 check(authorized,"Root publication decision authorizes this43500primary reference without changing historical failures")
 if not authorized:return{}
 var accepted=JSON.parse_string(FileAccess.get_file_as_string(ACCEPTED_PAIR));approved_pair_sha=FileAccess.get_sha256(ACCEPTED_PAIR)
 var valid=accepted is Dictionary and accepted.get("source_changed_during_run",[]).is_empty()
 check(valid,"Accepted primary evidence has a frozen source snapshot")
 if not valid:return{}
 var reference:Dictionary=approval.primary_reference
 var after:Array=accepted.captures.filter(func(row):return row.name==reference.get("capture","after-0"));var before:Array=accepted.captures.filter(func(row):return row.name==reference.get("before_capture","before-0"))
 var matched=after.size()==1 and before.size()==1
 if matched:matched=after[0].camera==before[0].camera and after[0].cell==before[0].cell and int(after[0].projection)==int(before[0].projection)and int(after[0].source)==43500 and Vector2i(after[0].cell[0],after[0].cell[1])==Vector2i(91,94)
 check(matched,"Root accepted primary before/after camera and legal91,94stand match exactly")
 if matched:approved_views.append(after[0])
 observations.append({"publication_decision":approval,"accepted_private_report_failures":accepted.get("failures",-1),"historical_limits":"Only38910primary is accepted; its failed101,92second ray and54470null-image attempt remain invalid. Fresh canonical second angle is new evidence."})
 for row:Dictionary in accepted.observations:
  if row.has("joint_target_bounds"):approved_bounds=str_to_var(row.joint_target_bounds)
  if row.has("source_raw_sha256")and int(row.get("source",-1))==43500:
   check(digest(state.raw)==row.source_raw_sha256 and digest(state.bits)==row.source_walk_sha256,"Canonical Minokia retains the accepted original raw bytes and walk bits")
   check(digest(var_to_bytes(Maps.links(43500,game.model.seed_value)))==row.links_sha256 and npc_ids()==row.scene_npc_ids,"Canonical Minokia retains the accepted travel links and source NPC identities")
   observations.append({"accepted_private_scene":{"native_navigation_sha256":row.native_navigation_sha256,"scenery_obstacles_sha256":row.scenery_obstacles_sha256},"canonical_scene":{"native_navigation_sha256":digest(var_to_bytes(Runtime.navigation_data(game.model))),"scenery_obstacles_sha256":digest(var_to_bytes(game.model.scenery_obstacles))},"scope":"Whole Native/collision bytes are independently preserved within this canonical run by the inherited Minokia fixture; cross-process hashes are recorded without assuming ephemeral owner IDs are stable."})
 var meshes={};var expected={};var actual={};var bound={};var aliases:Dictionary=Maps.Art.data().maps[Maps.path_for(43500)].get("graphic_aliases",{})
 for serial in [1233156,10627,10628]:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)]
  meshes[str(serial)]=Maps.Forms.mesh(serial,"detail_sign",g,Maps.Art.solid_texture(int(g.page)))if serial==1233156 else Curbs.mesh(serial,g)
  expected[str(serial)]=[];actual[str(serial)]=[];bound[str(serial)]=true
 var cells=state.size.x*state.size.y
 for index in cells:
  var native=state.raw.decode_u16(20+(cells+index)*2);var serial=str(int(aliases.get(str(native),native)))
  if not expected.has(serial):continue
  var cell=Vector2i(index%state.size.x,index/state.size.x);var at=Maps.point(43500,cell)
  expected[serial].append(var_to_str(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))))
 var no_private=true
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  no_private=no_private and not batch.has_meta("private_candidate_cell")and not str(batch.name).begins_with("PrivateExact_")
  var serial=str(int(batch.get_meta("source_graphic",0)))
  if not actual.has(serial):continue
  bound[serial]=bound[serial]and batch.multimesh!=null and batch.multimesh.mesh==meshes[serial]
  if batch.multimesh==null:continue
  for index in batch.multimesh.instance_count:actual[serial].append(var_to_str(batch.transform*batch.multimesh.get_instance_transform(index)))
 for serial in expected:
  expected[serial].sort();actual[serial].sort()
  check(bound[serial]and actual[serial]==expected[serial],"Canonical source"+serial+" shares the approved cached mesh at every unchanged PG1 transform")
 check(expected["1233156"].size()==1 and expected["10627"].size()==282 and expected["10628"].size()==368,"Canonical binding covers one BAR,282north/south curbs and368east/west curbs")
 check(no_private,"Canonical map contains no fixture replacement nodes")
 var proof=BarGeometry.review(meshes["1233156"],Maps.Art.data().graphics["1233156"])
 for row:Dictionary in proof.checks:check(row.passed,row.message)
 canonical_ready=errors==preparation_errors and approved_views.size()==1 and approved_bounds.size.length_squared()>0.
 return {"canonical_binding":{"source_counts":{"1233156":actual["1233156"].size(),"10627":actual["10627"].size(),"10628":actual["10628"].size()},"source_transforms":actual,"no_private_nodes":no_private,"accepted_pair_sha256":approved_pair_sha,"approved_view_count":approved_views.size(),"published_bar_geometry":proof},"no_fixture_mesh_assignment":true}

func walk_pilot_road():
 check(canonical_ready,"Canonical binding/source preparation succeeds before walking or capture")
 if not canonical_ready:return
 var start=Maps.source_point(43500,Vector2i(95,94));var target=Maps.source_point(43500,Vector2i(99,94));await position_at(start)
 var direction=(target-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward");var frames=0
 for index in 360:
  await physics_frame;frames+=1
  if map_position().distance_to(target)<.6 or game.model.falan_floor!=43500:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5 and absf((map_position()-start).cross(direction))<.6,"Canonical normal controls cross the same town road beside the BAR and curb")
 observations.append({"normal_road_input":{"start_cell":[95,94],"target_cell":[99,94],"physics_frames":frames,"final_position":var_to_str(map_position())}})
 check(approved_views.size()==1 and approved_bounds.size.length_squared()>0.,"Canonical replay has the accepted primary camera and measured target bounds")
 if approved_views.size()!=1 or approved_bounds.size.length_squared()==0.:return
 for index in approved_views.size():
  var reference:Dictionary=approved_views[index];var stand=Vector2i(reference.cell[0],reference.cell[1]);var at=Maps.point(43500,stand)
  var legal=Maps.open(Maps.state(43500).bits,Maps.state(43500).size,stand)and camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55)
  check(legal,"Canonical matched camera retains the accepted reachable source stand"+str(index))
  if not legal:continue
  await position_at(at)
  var camera:Camera3D=game.camera_rig.camera;var accepted_pose:Transform3D=str_to_var(reference.camera)
  camera.projection=int(reference.projection);camera.global_transform=accepted_pose;camera.reset_physics_interpolation()
  var rays=subject_rays(camera)
  check(rays.size()==2 and rays.all(func(row):return row.clear and row.framed),"Canonical accepted camera remains clear and fully frames both actual subjects"+str(index))
  observations.append({"canonical_subject_rays":{"capture":"canonical-"+str(index),"ray_subjects":rays,"method":"Actual lettered BAR face and curb geometry; full-object framing; original collision exclusions"}})
  check(camera.global_transform.is_equal_approx(accepted_pose),"Canonical camera copies the exact accepted private transform"+str(index))
  await capture("canonical-"+str(index),43500,stand,"Canonical published owners; exact accepted after-"+str(index)+" camera/source stand; no fixture mesh assignment")
  check(camera.global_transform.is_equal_approx(accepted_pose),"Canonical bounded draw retains the accepted camera transform"+str(index))
 var second=await nearer_second()
 check(not second.is_empty(),"Fresh nearer canonical second angle is legal, clear, fully framed and keeps ordinary camera distance")
 if not second.is_empty():
  await position_at(second.at);game.camera_rig.camera.global_transform=second.camera;game.camera_rig.camera.reset_physics_interpolation()
  observations.append({"canonical_subject_rays":{"capture":"canonical-1","ray_subjects":second.rays,"new_evidence":true,"angle_from_primary_degrees":second.angle_degrees}})
  await capture("canonical-1",43500,second.cell,"Fresh nearer reachable canonical depth angle; not a matched historical before view")
 check(FileAccess.get_sha256(ACCEPTED_PAIR)==approved_pair_sha and FileAccess.get_sha256(APPROVAL)==approval_sha,"Accepted primary report and Root publication decision remain immutable")

func subject_rays(camera:Camera3D)->Array:
 var result=[]
 for spec in [[1233156,Vector2i(93,91)],[10628,Vector2i(96,90)]]:
  var serial:int=spec[0];var cell:Vector2i=spec[1];var at=Maps.point(43500,cell);var expected=Vector3(at.x,0,at.y)
  for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   if int(batch.get_meta("source_graphic",0))!=serial:continue
   for index in batch.multimesh.instance_count:
    var pose=batch.transform*batch.multimesh.get_instance_transform(index)
    if pose.origin.distance_to(expected)>.00001:continue
    var world_pose=batch.global_transform*batch.multimesh.get_instance_transform(index);var bounds=world_pose*batch.multimesh.mesh.get_aabb();var target_bounds=bounds
    if serial==1233156:
     var points:PackedVector3Array=batch.multimesh.mesh.get_meta("native_bar_arrays")[0][Mesh.ARRAY_VERTEX]
     target_bounds=AABB(world_pose*points[0],Vector3.ZERO)
     for point:Vector3 in points:target_bounds=target_bounds.expand(world_pose*point)
    var query=PhysicsRayQueryParameters3D.create(camera.global_position,target_bounds.get_center(),1);query.exclude=game.camera_rig.water_camera.probe.exclude
    var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=(hit.is_empty()or bounds.grow(.25).has_point(hit.position))and not bounds.grow(.35).has_point(camera.global_position);var framed=true
    for corner in 8:framed=framed and camera.is_position_in_frustum(bounds.get_endpoint(corner))
    result.append({"serial":serial,"source_cell":[cell.x,cell.y],"actual_world_bounds":var_to_str(bounds),"target_geometry_bounds":var_to_str(target_bounds),"target":var_to_str(target_bounds.get_center()),"clear":clear,"framed":framed,"ray_hit":{}if hit.is_empty()else{"position":var_to_str(hit.position),"collider":str(hit.collider.get_path())}})
 return result

func nearer_second()->Dictionary:
 var seeds=approval.get("canonical_second_seeds",[[95,95],[94,96]]);var tried={};var attempts=[];var primary:Transform3D=str_to_var(approved_views[0].camera)
 for seed:Array in seeds:
  for shift in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(1,1)]:
   var stand=walk_cell(43500,Vector2i(seed[0],seed[1])+shift)
   if tried.has(stand):continue
   tried[stand]=true;var at=Maps.point(43500,stand)
   if not camera_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
   await position_at(at);var toward=(Vector2(approved_bounds.get_center().x,approved_bounds.get_center().z)/game.model.falan_scale-at).normalized()
   game.camera_rig.yaw=atan2(-toward.x,-toward.y);game.camera_rig.pitch=.45;game.camera_rig.reset_follow()
   for frame in 18:await physics_frame;game.camera_rig.update_camera(1./60.)
   var camera:Camera3D=game.camera_rig.camera;camera.look_at(approved_bounds.get_center());camera.reset_physics_interpolation()
   var rays=subject_rays(camera);var clear=rays.size()==2 and rays.all(func(row):return row.clear and row.framed);var distance_ok=game.camera_rig.current_distance>game.camera_rig.unobstructed_distance*.8
   var center=approved_bounds.get_center();var old=Vector2(primary.origin.x-center.x,primary.origin.z-center.z).normalized();var now=Vector2(camera.global_position.x-center.x,camera.global_position.z-center.z).normalized();var angle=rad_to_deg(acos(clampf(old.dot(now),-1.,1.)))
   attempts.append({"cell":[stand.x,stand.y],"clear_and_framed":clear,"distance_ok":distance_ok,"angle_degrees":angle,"rays":rays})
   if clear and distance_ok and angle>10.:
    observations.append({"fresh_second_camera_attempts":attempts});return {"cell":stand,"at":at,"camera":camera.global_transform,"rays":rays,"angle_degrees":angle}
 observations.append({"fresh_second_camera_attempts":attempts,"scope":"No original obstacle or guard was removed; if no legal view passes, the second angle remains incomplete."});return{}

func capture(label:String,source:int,stand:Vector2i,method:String):
 if DisplayServer.get_name()=="headless":return
 game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();game.ui.hide();game.set_process(false);root.show()
 for index in 4:await process_frame
 var drawn=[false];var fresh=func():drawn[0]=true
 RenderingServer.frame_post_draw.connect(fresh,CONNECT_ONE_SHOT);RenderingServer.force_draw(false)
 for index in 30:
  if drawn[0]:break
  await process_frame
 if RenderingServer.frame_post_draw.is_connected(fresh):RenderingServer.frame_post_draw.disconnect(fresh)
 check(drawn[0],"Canonical capture completes a bounded fresh draw"+label)
 if drawn[0]:
  var shot=root.get_texture().get_image();check(shot!=null and not shot.is_empty()and shot.save_png(review_path()+label+".png")==OK,"Rendered "+label)
  captures.append({"name":label,"source":source,"cell":[stand.x,stand.y],"method":method,"camera":var_to_str(game.camera_rig.camera.global_transform),"projection":game.camera_rig.camera.projection,"fov":game.camera_rig.camera.fov,"accepted_pair_sha256":approved_pair_sha,"freshness":"Connect-first force_draw(false), bounded30frames","fixture_mesh_assignments":0})
 game.set_process(true);game.ui.show();print("EAST_BAR_CURB_CANONICAL_CAPTURE ",label)
