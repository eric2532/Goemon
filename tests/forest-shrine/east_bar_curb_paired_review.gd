extends "res://tests/forest-shrine/east_stilt_pilot_maps_review.gd"
## One actual source map, two frozen cameras, two exact private instance replacements.
const Curbs=preload("res://scripts/forest/forest_east_native_curbs.gd")
const BarGeometry=preload("res://tests/forest-shrine/east_bar_sign_geometry.gd")
const PAIR_OUTPUT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/BAR Curb Paired/"
const CURB_ROOT="assets/maps/falan/east_region/native_curbs/"
var bar_mesh:Mesh
var curb_mesh:Mesh
var target_bounds:AABB
var subject_bounds:Array[AABB]=[]
var pair_center:Vector2
var views=[]
var pair_hashes:Dictionary={}
var candidates_ready=false
func review_path()->String:return PAIR_OUTPUT
func sites()->Array:return []
func additional_source_paths()->Array:
 var paths=["scripts/forest/forest_east_native_curbs.gd","tools/prepare_east_native_curbs.py","tests/forest-shrine/east_bar_sign_geometry.gd","scripts/forest/forest_original_map_details.gd","tools/review_east_bar_sign_source.py","scripts/forest/forest_falan_courtyard.gd","scripts/forest/forest_static_boxes.gd","scripts/forest/forest_tina_harbor_details.gd","scripts/forest/forest_east_stilt_backgrounds.gd","scripts/forest/forest_east_stilt_camera.gd","scripts/forest/forest_east_minokia_pool_water.gd","scripts/forest/forest_east_native_trees.gd","scripts/forest/forest_world.gd","assets/maps/original_crossgate/catalog.json","assets/maps/original_crossgate/atlas-3.png","assets/maps/original_crossgate/east/atlas-16.png","assets/maps/original_crossgate/east/solid-16.png"]
 for name:String in DirAccess.get_files_at("res://"+CURB_ROOT):
  if name.get_extension()in["json","png","gdshader"]:paths.append(CURB_ROOT+name)
 return paths
func fixture_scope()->String:return "Actual43500 via central EastRegion owner and recorded143,114arrival; original source roof counts,48actor records, Native navigation/collision/links/NPC identities and normal road input preserved. Matched before/private-after normal and second cameras use original walk cells. Only BAR1233156at93,91 and curb10628at96,90 receive private candidate meshes at exact unchanged transforms; every other instance remains canonical. No product dispatch, kind change, global Forms cache replacement, new route or Survival edit. Technical and visual judgments remain separate."

func prepare_candidate(_state:Dictionary)->Dictionary:
 pair_hashes=Sources.snapshot(review_source_paths()+additional_source_paths()+["scripts/forest/forest_east_region.gd","scripts/forest/forest_explorer_travel.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib","scripts/forest/crowd/army_runtime.gd","scripts/forest/crowd/army_kit_data.gd","scripts/forest/crowd/east_region_sprites.gd","assets/characters/crossgate/east_region/motions.json","assets/maps/falan/east_region/routes.json","assets/maps/falan/east_region/population.json"])
 var graphic:Dictionary=Maps.Art.data().graphics["1233156"];bar_mesh=Maps.Forms.Details.sign_mesh(1233156,graphic)
 check(bar_mesh!=null,"BAR preparation returns a real mesh before any camera or replacement")
 if bar_mesh==null:return {"candidate_preparation_failed":"BAR returned null; no camera or private replacement allowed"}
 var proof=BarGeometry.review(bar_mesh,graphic)
 var geometry_ok=proof.has("checks")
 if not geometry_ok:return {"candidate_preparation_failed":"BAR proof unavailable; no camera or private replacement allowed"}
 for row:Dictionary in proof.checks:check(row.passed,row.message);geometry_ok=geometry_ok and row.passed
 if not geometry_ok:return {"candidate_preparation_failed":"BAR geometry/source proof failed; no camera or private replacement allowed","bar_geometry":proof}
 for serial in [10627,10628]:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var original=Maps.Forms.mesh(serial,"parapet",g,Maps.Art.solid_texture(int(g.page)));var candidate=Curbs.mesh(serial,g)
  check(original!=null and candidate!=null,"Curb"+str(serial)+" preparation returns real meshes")
  if original==null or candidate==null:return {"candidate_preparation_failed":"Curb mesh unavailable; no camera or private replacement allowed"}
  if not verify_uv_only(serial,original,candidate):return {"candidate_preparation_failed":"Curb UV-only contract failed; no camera or private replacement allowed"}
  if serial==10628:curb_mesh=candidate
 var bar_at=Maps.point(43500,Vector2i(93,91));var curb_at=Maps.point(43500,Vector2i(96,90));var bounds=bar_mesh.get_aabb()
 var local=AABB(Vector3(bar_at.x,0,bar_at.y)+bounds.position,bounds.size);subject_bounds.append(AABB(local.position*game.model.falan_scale,local.size*game.model.falan_scale));bounds=curb_mesh.get_aabb();var curb_bounds=AABB(Vector3(curb_at.x,0,curb_at.y)+bounds.position,bounds.size);subject_bounds.append(AABB(curb_bounds.position*game.model.falan_scale,curb_bounds.size*game.model.falan_scale));local=local.merge(curb_bounds)
 for subject:Dictionary in actual_subjects():subject_bounds.append(subject.bounds)
 pair_center=Vector2(local.get_center().x,local.get_center().z);target_bounds=AABB(local.position*game.model.falan_scale,local.size*game.model.falan_scale)
 candidates_ready=true
 return {"bar_geometry":proof,"joint_target_bounds":var_to_str(target_bounds),"geometry_scope":"BAR is reconstructed from exact alpha artwork; curb changes only UV and owned material. No candidate has yet been assigned to gameplay."}
func verify_uv_only(serial:int,original:Mesh,candidate:Mesh)->bool:
 var retained:Array=candidate.get_meta("native_curb_original_arrays",[]);var six_vertex_faces=retained.size()==1
 if six_vertex_faces:
  var row:Array=retained[0];var points:PackedVector3Array=row[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=row[Mesh.ARRAY_NORMAL];var indices=row[Mesh.ARRAY_INDEX]
  six_vertex_faces=points.size()>0 and points.size()%6==0 and normals.size()==points.size()and(indices==null or indices is PackedInt32Array and indices.is_empty())
  if six_vertex_faces:
   for first in range(0,points.size(),6):
    var cross=(points[first+2]-points[first]).cross(points[first+1]-points[first]);six_vertex_faces=six_vertex_faces and cross.length_squared()>.00000001;var geometric_normal=cross.normalized()
    for index in range(first,first+6):six_vertex_faces=six_vertex_faces and normals[index].is_equal_approx(normals[first])and absf(geometric_normal.dot(points[index]-points[first]))<.00001 and absf(geometric_normal.dot(normals[index]))>.9999
 check(six_vertex_faces,"Curb"+str(serial)+" UV groups are complete nonindexed coplanar six-vertex faces with uniform normals")
 var same=original.get_surface_count()==candidate.get_surface_count();var uv_changed=false;var vertices=0
 if same:
  for slot in original.get_surface_count():
   same=same and original.surface_get_primitive_type(slot)==candidate.surface_get_primitive_type(slot)
   var a=original.surface_get_arrays(slot);var b=candidate.surface_get_arrays(slot)
   for attribute in Mesh.ARRAY_MAX:
    if attribute==Mesh.ARRAY_TEX_UV:uv_changed=uv_changed or var_to_bytes(a[attribute])!=var_to_bytes(b[attribute])
    else:same=same and var_to_bytes(a[attribute])==var_to_bytes(b[attribute])
   vertices+=a[Mesh.ARRAY_VERTEX].size()
 check(same,"Curb"+str(serial)+" retains every vertex/normal/index and all non-UV arrays/primitive slots exactly")
 check(uv_changed,"Curb"+str(serial)+" changes the source projection UVs")
 observations.append({"curb_uv_only_geometry":{"serial":serial,"vertices":vertices,"same_non_uv_arrays":same,"uv_changed":uv_changed,"original_bounds":var_to_str(original.get_aabb()),"candidate_bounds":var_to_str(candidate.get_aabb()),"comparison":"One fixture-only readback of both uploaded meshes; no production readback or timing claim."}})
 return six_vertex_faces and same and uv_changed

func placement_signature()->Dictionary:
 var result={"1233156":[],"10628":[]}
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=str(int(batch.get_meta("source_graphic",0)))
  if not result.has(serial):continue
  for index in batch.multimesh.instance_count:result[serial].append(var_to_str(batch.transform*batch.multimesh.get_instance_transform(index)))
 for serial in result:result[serial].sort()
 return result
func copy_instances(source:MultiMesh,indices:Array,mesh:Mesh)->MultiMesh:
 var result=MultiMesh.new();result.transform_format=source.transform_format;result.use_colors=source.use_colors;result.use_custom_data=source.use_custom_data;result.mesh=mesh;result.instance_count=indices.size()
 for index in indices.size():
  var source_index:int=indices[index];result.set_instance_transform(index,source.get_instance_transform(source_index))
  if source.use_colors:result.set_instance_color(index,source.get_instance_color(source_index))
  if source.use_custom_data:result.set_instance_custom_data(index,source.get_instance_custom_data(source_index))
 return result
func replace_exact(serial:int,cell:Vector2i,candidate:Mesh)->Dictionary:
 check(candidates_ready and candidate!=null,"Exact private replacement requires completed nonnull candidate proof"+str(serial))
 if not candidates_ready or candidate==null:return {"error":"Candidate preparation incomplete; source batch was not touched","serial":serial}
 var at=Maps.point(43500,cell);var expected=Vector3(at.x,0,at.y);var found=[]
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=serial:continue
  for index in batch.multimesh.instance_count:
   var pose=batch.transform*batch.multimesh.get_instance_transform(index)
   if pose.origin.distance_to(expected)<.00001:found.append([batch,index,pose])
 check(found.size()==1,"Exact private replacement finds one source"+str(serial)+"at"+str(cell))
 if found.size()!=1:return {"error":"Exact source instance unavailable","serial":serial}
 var batch:MultiMeshInstance3D=found[0][0];var index:int=found[0][1];var original=batch.multimesh;var keep=[]
 for item in original.instance_count:
  if item!=index:keep.append(item)
 check(original.visible_instance_count in[-1,original.instance_count]and batch.get_child_count()==0,"Source batch has no hidden instances or child ownership to alter")
 var replacement=batch.duplicate()as MultiMeshInstance3D;replacement.name="PrivateExact_"+str(serial)+"_"+str(cell.x)+"_"+str(cell.y);replacement.multimesh=copy_instances(original,[index],candidate);replacement.set_meta("private_candidate_cell",cell);batch.get_parent().add_child(replacement)
 batch.multimesh=copy_instances(original,keep,original.mesh)
 check((replacement.transform*replacement.multimesh.get_instance_transform(0)).is_equal_approx(found[0][2]),"Private candidate preserves exact source instance basis/position"+str(serial))
 return {"serial":serial,"source_cell":[cell.x,cell.y],"original_batch":str(batch.get_path()),"private_batch":str(replacement.get_path()),"unchanged_pose":var_to_str(found[0][2]),"other_batch_instances_unchanged":keep.size()}

func cross_road(phase_name:String):
 var start=Maps.source_point(43500,Vector2i(95,94));var target=Maps.source_point(43500,Vector2i(99,94));await position_at(start)
 var direction=(target-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward");var frames=0
 for index in 360:
  await physics_frame;frames+=1
  if map_position().distance_to(target)<.6 or game.model.falan_floor!=43500:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5 and absf((map_position()-start).cross(direction))<.6,"Normal controls cross the unchanged town road beside the BAR and curb "+phase_name)
 observations.append({"normal_road_input":{"phase":phase_name,"start_cell":[95,94],"target_cell":[99,94],"physics_frames":frames,"final_position":var_to_str(map_position())}})
func walk_pilot_road():
 if not candidates_ready:
  check(false,"Comparison stops after candidate preparation failure; source scene stays untouched")
  return
 await cross_road("before")
 var before=placement_signature();check(before["1233156"].size()==1 and before["10628"].size()==368,"Canonical before retains one BAR and all368original10628curbs")
 collect_camera_canopies(-1)
 for angle in 2:
  var wanted=Vector2i(91,94)if angle==0 else Vector2i(95,95)
  var view=await pair_camera(wanted,angle==1)
  check(not view.is_empty(),"Found reachable joint BAR/curb camera"+str(angle))
  if view.is_empty():continue
  views.append(view);await pair_capture("before-"+str(angle),view,"Canonical before; original Forms BAR/curb meshes")
 var swaps=[replace_exact(1233156,Vector2i(93,91),bar_mesh),replace_exact(10628,Vector2i(96,90),curb_mesh)]
 check(placement_signature()==before,"Private BAR/curb split retains complete effective source instance counts, bases and positions")
 observations.append({"exact_private_swaps":swaps,"all_effective_source_transforms_unchanged":placement_signature()==before})
 await cross_road("after")
 for index in views.size():await pair_capture("after-"+str(index),views[index],"Private candidate at the same exact two source anchors and matched gameplay camera")

func actual_subjects()->Array:
 var subjects=[]
 for spec in [[1233156,Vector2i(93,91)],[10628,Vector2i(96,90)]]:
  var at=Maps.point(43500,spec[1]);var expected=Vector3(at.x,0,at.y)
  for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   if int(batch.get_meta("source_graphic",0))!=spec[0]:continue
   for index in batch.multimesh.instance_count:
    var pose=batch.transform*batch.multimesh.get_instance_transform(index)
    if pose.origin.distance_to(expected)<.00001:subjects.append({"serial":spec[0],"cell":[spec[1].x,spec[1].y],"bounds":(batch.global_transform*batch.multimesh.get_instance_transform(index))*batch.multimesh.mesh.get_aabb()})
 return subjects
func subject_rays(camera:Camera3D)->Array:
 var rays=[]
 for subject:Dictionary in actual_subjects():
  var bounds:AABB=subject.bounds;var query=PhysicsRayQueryParameters3D.create(camera.global_position,bounds.get_center(),1);query.exclude=game.camera_rig.water_camera.probe.exclude
  var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=(hit.is_empty()or bounds.grow(.25).has_point(hit.position))and not bounds.grow(.35).has_point(camera.global_position)
  rays.append({"serial":subject.serial,"source_cell":subject.cell,"actual_world_bounds":var_to_str(bounds),"target":var_to_str(bounds.get_center()),"clear":clear,"ray_hit":{}if hit.is_empty()else{"position":var_to_str(hit.position),"collider":str(hit.collider.get_path())}})
 return rays

func pair_camera(wanted:Vector2i,second:bool)->Dictionary:
 var tried={};var attempts=[];var best={}
 var seeds=[]
 for anchor in([wanted,Vector2i(94,96)]if second else[wanted]):
  for shift in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(1,1)]:seeds.append(anchor+shift)
 for seed:Vector2i in seeds:
  var stand=walk_cell(43500,seed)
  if tried.has(stand):continue
  tried[stand]=true;var at=Maps.point(43500,stand)
  if not camera_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at)
  if game.model.falan_floor!=43500:check(false,"Joint camera retains Minokia");return{}
  var toward=(pair_center-at).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);game.camera_rig.pitch=.45 if second else ordinary_pitch();game.camera_rig.reset_follow()
  for index in 18:await physics_frame;game.camera_rig.update_camera(1./60.)
  var camera:Camera3D=game.camera_rig.camera;var target=target_bounds.get_center()
  if second:camera.look_at(target);camera.reset_physics_interpolation()
  var query=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);query.exclude=game.camera_rig.water_camera.probe.exclude
  var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var rays=subject_rays(camera);var clear=rays.size()==2 and rays.all(func(row):return row.clear)
  var framed=camera.is_position_in_frustum(target)
  for bounds:AABB in subject_bounds:
   for corner in 8:framed=framed and camera.is_position_in_frustum(bounds.get_endpoint(corner))
  var distance_ok=game.camera_rig.current_distance>game.camera_rig.unobstructed_distance*.8
  var view={"cell":stand,"at":at,"yaw":game.camera_rig.yaw,"pitch":game.camera_rig.pitch,"camera":camera.global_transform,"clear":clear,"framed":framed,"distance_ok":distance_ok,"distance":game.camera_rig.current_distance,"desired_distance":game.camera_rig.unobstructed_distance,"ray_subjects":rays,"legacy_joint_ray_hit":{}if hit.is_empty()else{"position":var_to_str(hit.position),"collider":str(hit.collider.get_path())},"second":second}
  attempts.append({"cell":[stand.x,stand.y],"clear":clear,"framed":framed,"distance_ok":distance_ok,"ray_subjects":rays,"legacy_joint_ray_hit":view.legacy_joint_ray_hit})
  if best.is_empty()or clear and not best.clear:best=view
  if clear and framed and distance_ok:best=view;break
 observations.append({"joint_camera_attempts":attempts,"second":second})
 if not best.is_empty():
  check(best.clear and best.framed and best.distance_ok,"Joint view is clear/framed and retains80percent ordinary camera distance"+str(second))
  observations.append({"joint_camera":{"source_cell":[best.cell.x,best.cell.y],"walk_component_cells":camera_component.size(),"clear":best.clear,"framed":best.framed,"distance_ok":best.distance_ok,"ray_subjects":best.ray_subjects,"legacy_joint_ray_hit":best.legacy_joint_ray_hit,"occlusion_method":"Separate rays to each actual subject midpoint, with its own bounds; empty-space joint midpoint is diagnostic only.","scope":"If a camera guard fails its image is diagnostic only; no failed guard is relaxed."}})
 return best

func pair_capture(label:String,view:Dictionary,method:String):
 await position_at(view.at);game.camera_rig.yaw=view.yaw;game.camera_rig.pitch=view.pitch;game.camera_rig.reset_follow()
 for index in 4:await physics_frame
 game.camera_rig.camera.global_transform=view.camera;game.camera_rig.camera.reset_physics_interpolation()
 check(game.model.falan_floor==43500 and camera_component.has(view.cell)and game.model.terrain.disk_clear(Vector3(view.at.x,0,view.at.y),.55),"Matched capture retains the legal original source stand"+label)
 var rays=subject_rays(game.camera_rig.camera);check(rays.size()==2 and rays.all(func(row):return row.clear),"Matched capture has clear independent rays to both actual subjects "+label)
 observations.append({"matched_subject_rays":{"capture":label,"ray_subjects":rays}})
 await capture(label,43500,view.cell,method)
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
 check(drawn[0],"Matched capture completes a bounded fresh draw"+label)
 if drawn[0]:
  var shot=root.get_texture().get_image();check(shot!=null and not shot.is_empty()and shot.save_png(review_path()+label+".png")==OK,"Rendered "+label)
  captures.append({"name":label,"source":source,"cell":[stand.x,stand.y],"method":method,"camera":var_to_str(game.camera_rig.camera.global_transform),"projection":game.camera_rig.camera.projection,"freshness":"Connect-first force_draw(false), bounded30frames"})
  var checkpoint=FileAccess.open(review_path()+"capture-checkpoint.json",FileAccess.WRITE)
  checkpoint.store_string(JSON.stringify({"checks":checks,"failures":errors,"captures":captures,"observations":observations,"source_hashes":pair_hashes,"source_changed":Sources.changed(pair_hashes),"scope":"Incremental matched-camera evidence only. Final parent source/navigation/collision/NPC/link checks are still pending until review.json is written."},"  "));checkpoint.close()
 game.set_process(true);game.ui.show();print("EAST_BAR_CURB_CAPTURE ",label)
