extends "res://tests/forest-shrine/east_stilt_pilot_maps_review.gd"
## One complete red cottage in its exact original source lot, before and private-after.
const Red=preload("res://scripts/forest/forest_east_red_stilt_compound.gd")
const Assembly=preload("res://tests/forest-shrine/east_red_stilt_bg_candidate.gd")
const RED_OUTPUT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Red Actual Compound/"
var target_bounds:AABB
var center:Vector2
var ready=false
var views=[]
var source_state:Dictionary
func review_path()->String:return RED_OUTPUT
func sites()->Array:return []
func additional_source_paths()->Array:
 var paths=[get_script().resource_path,"scripts/forest/forest_east_red_stilt_compound.gd","tools/prepare_east_red_stilt_compound.py","tools/prepare_east_red_stilt_backgrounds.py","tests/forest-shrine/east_red_stilt_bg_candidate.gd","scripts/forest/forest_east_stilt_backgrounds.gd","scripts/forest/forest_east_stilt_camera.gd","scripts/forest/forest_east_minokia_pool_water.gd","scripts/forest/forest_east_native_curbs.gd","scripts/forest/forest_original_map_details.gd"]
 for file in DirAccess.get_files_at(Red.ROOT):
  if file.get_extension()in["json","png"]:paths.append(Red.ROOT+file)
 return paths
func fixture_scope()->String:return "Actual43500 through proper EastRegion travel and original143,114arrival. Matched before/private-after complete red cottage at68,82 only, using exact BGstructural-alpha derivatives and96closed native-water datum cells. Native maps/walk/collision/navigation/links/48NPCs/source seed preserved; other red50,176 remains unchanged and no route is invented. Original source-facing body/roof/rightstairs/visible feet are retained; hidden ring supports and quiet helmet reverse remain inference. No runtime enrollment."
func prepare_candidate(state:Dictionary)->Dictionary:
 source_state=state
 var mesh=Red.mesh();ready=mesh!=null
 check(ready,"Complete red body/roof/stair/piling/helmet candidate constructs successfully")
 if not ready:return {"error":"Red candidate construction failed; no scene mutation"}
 var bounds=mesh.get_aabb();var anchor=Maps.point(43500,Vector2i(68,82))
 center=anchor+Vector2(bounds.get_center().x,bounds.get_center().z)
 target_bounds=AABB(game.model.world_point(anchor)+bounds.position*game.model.falan_scale,bounds.size*game.model.falan_scale)
 var triangles=0;var finite=true
 for row:Array in mesh.get_meta("east_cpu_arrays"):
  triangles+=(row[Mesh.ARRAY_INDEX].size()if row[Mesh.ARRAY_INDEX]is PackedInt32Array and not row[Mesh.ARRAY_INDEX].is_empty()else row[Mesh.ARRAY_VERTEX].size())/3
  for point:Vector3 in row[Mesh.ARRAY_VERTEX]:finite=finite and point.is_finite()
 check(finite and triangles>100,"Complete red candidate has finite cached CPUgeometry")
 ready=ready and finite
 return {"red_compound_bounds":var_to_str(bounds),"red_triangles":triangles,"red_surface_count":mesh.get_surface_count(),"actual_assignment":false,"gold_untouched":true}
func walk_pilot_road():
 if not ready:return
 collect_camera_canopies(1233283)
 for angle in 2:
  var view=await red_camera(angle)
  check(not view.is_empty(),"Reachable full-building red view "+str(angle))
  if view.is_empty():continue
  views.append(view);await matched_capture("before-"+str(angle),view)
 if views.is_empty():return
 var proof=Assembly.apply(game.world.map_features,source_state)
 check(not proof.has("error"),"Private exact red compound assembly succeeds")
 observations.append(proof)
 if proof.has("error"):return
 for angle in views.size():await matched_capture("after-"+str(angle),views[angle])
 var start=Maps.point(43500,Vector2i(62,92));var target=Maps.point(43500,Vector2i(66,92))
 if not camera_component.has(Vector2i(62,92))or not camera_component.has(Vector2i(66,92)):
  observations.append({"road":"Chosen red-front road seeds not both on original town component; no route inferred"});return
 await position_at(start);var direction=(target-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for index in 360:
  await physics_frame
  if map_position().distance_to(target)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Normal controls cross the original red-front town road")
func red_camera(angle:int)->Dictionary:
 var seeds=[Vector2i(60,91),Vector2i(62,92),Vector2i(57,91),Vector2i(64,94),Vector2i(59,94),Vector2i(68,94),Vector2i(55,91),Vector2i(62,97)]if angle==0 else[Vector2i(78,88),Vector2i(78,91),Vector2i(79,84),Vector2i(79,80),Vector2i(75,76),Vector2i(69,74),Vector2i(61,75),Vector2i(58,78)]
 var attempts=[];var tried={};var best={};var best_score=-INF
 for seed:Vector2i in seeds:
  var stand=walk_cell(43500,seed)
  if tried.has(stand):continue
  tried[stand]=true;var at=Maps.point(43500,stand)
  if not camera_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at)
  for pitch in [.65,.85,.45]:
   var toward=(center-at).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);game.camera_rig.pitch=pitch;game.camera_rig.reset_follow()
   for index in 14:await physics_frame;game.camera_rig.update_camera(1./60.)
   var camera:Camera3D=game.camera_rig.camera;var target=target_bounds.get_center();camera.look_at(target);camera.reset_physics_interpolation()
   var framed=0
   for corner in 8:
    var point=target_bounds.get_endpoint(corner)
    if camera.is_position_in_frustum(point):framed+=1
   var ray=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);ray.exclude=game.camera_rig.water_camera.probe.exclude
   var hit=game.world.get_world_3d().direct_space_state.intersect_ray(ray)
   var clear=(hit.is_empty()or target_bounds.grow(.25).has_point(hit.position))and not target_bounds.grow(.35).has_point(camera.global_position)
   var row={"cell":stand,"at":at,"yaw":game.camera_rig.yaw,"pitch":pitch,"camera":camera.global_transform,"clear":clear,"framed_corners":framed,"distance":game.camera_rig.current_distance,"desired_distance":game.camera_rig.unobstructed_distance,"ray_hit":{}if hit.is_empty()else{"position":var_to_str(hit.position),"collider":str(hit.collider.get_path())}}
   attempts.append({"cell":[stand.x,stand.y],"pitch":pitch,"clear":clear,"framed_corners":framed,"distance":row.distance,"ray_hit":row.ray_hit})
   var score:float=framed*10+(100 if clear else 0)+float(row.distance)*.01
   if score>best_score:best_score=score;best=row
   if clear and framed==8:
    observations.append({"red_camera_attempts":attempts,"angle":angle});return row
 observations.append({"red_camera_attempts":attempts,"angle":angle,"scope":"Best diagnostic retained when the original logical boundary prevents a clear full-building gameplay eye"})
 if not best.is_empty():check(best.clear and best.framed_corners==8,"Red view has clear full-object framing "+str(angle))
 return best
func matched_capture(label:String,view:Dictionary):
 await position_at(view.at);game.camera_rig.yaw=view.yaw;game.camera_rig.pitch=view.pitch;game.camera_rig.reset_follow()
 for index in 4:await physics_frame
 game.camera_rig.camera.global_transform=view.camera;game.camera_rig.camera.reset_physics_interpolation()
 check(camera_component.has(view.cell)and game.model.terrain.disk_clear(Vector3(view.at.x,0,view.at.y),.55),"Red matched camera remains on the original town walk component "+label)
 await capture(label,43500,view.cell,"Matched reachable gameplay eye; source-facing complete compound before/after" )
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
 check(drawn[0],"Bounded fresh red draw "+label)
 if drawn[0]:
  var shot=root.get_texture().get_image();check(shot!=null and not shot.is_empty()and shot.save_png(review_path()+label+".png")==OK,"Rendered complete red cottage "+label)
  captures.append({"name":label,"source":source,"cell":[stand.x,stand.y],"camera":var_to_str(game.camera_rig.camera.global_transform),"method":method})
  var checkpoint=FileAccess.open(review_path()+"capture-checkpoint.json",FileAccess.WRITE);checkpoint.store_string(JSON.stringify({"checks":checks,"failures":errors,"captures":captures,"observations":observations},"  "));checkpoint.close()
 game.set_process(true);game.ui.show();print("EAST_RED_ACTUAL_CAPTURE ",label)
