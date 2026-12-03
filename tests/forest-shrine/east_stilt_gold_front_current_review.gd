extends "res://tests/forest-shrine/east_stilt_water_canonical_review.gd"
## One fresh current-game front for the user's Minokia design review.
const ORIGINAL="res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Gold Canonical/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Current Canonical Front/"
func sites()->Array:return [[43500,1233284,Vector2i(108,101),"minokia-current-front"]]
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_stilt_water_canonical_review.gd",ORIGINAL]
func landmark(_site:Array):
 var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ORIGINAL));var records:Array=original.captures.filter(func(record):return record.name=="minokia-gold-pilot-front-second")
 check(records.size()==1,"Original canonical source-facing camera is uniquely recorded")
 if records.size()!=1:return
 var reference:Dictionary=records[0];var stand=Vector2i(102,109);var at=Maps.point(43500,stand);await position_at(at)
 check(game.model.falan_floor==43500 and camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Current front eye uses the same original reachable town-road cell102,109")
 check(reference.cell==[102.,109.]and int(reference.source)==43500,"Recorded front eye is from the same source cell and map")
 var pose:Variant=str_to_var(reference.camera);check(typeof(pose)==TYPE_TRANSFORM3D,"Recorded camera transform is available without inventing a new view")
 if typeof(pose)!=TYPE_TRANSFORM3D:return
 var camera:Camera3D=game.camera_rig.camera;camera.projection=int(reference.projection);camera.global_transform=pose;camera.reset_physics_interpolation()
 var bounds=Cottages.mesh(1233284).get_aabb();var anchor=Maps.point(43500,Vector2i(108,101));var center=anchor+Vector2(bounds.get_center().x,bounds.get_center().z);var target=game.model.world_point(center,(bounds.position.y+bounds.size.y*.65)*game.model.falan_scale)
 var ray=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);ray.exclude=game.camera_rig.water_camera.probe.exclude;var hit=game.world.get_world_3d().direct_space_state.intersect_ray(ray)
 var world_bounds=AABB(game.model.world_point(anchor)+bounds.position*game.model.falan_scale,bounds.size*game.model.falan_scale)
 check(camera.is_position_in_frustum(target)and(hit.is_empty()or world_bounds.grow(.25).has_point(hit.position)),"Recorded reachable camera still frames the current cottage front")
 observations.append({"single_current_front":true,"source_cell":[102,109],"copied_recorded_gameplay_camera":true,"live161water_fix":true,"private_scene_swap":false,"same_geometry_as_accepted_gold":true,"original_camera_report":ORIGINAL})
 await capture("minokia-current-canonical-front",43500,stand,"Original recorded reachable source-facing gameplay camera, freshly drawn from the current canonical scene with161waterfix")
func capture(label:String,source:int,stand:Vector2i,method:String):
 if DisplayServer.get_name()=="headless":return
 game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();game.ui.hide();game.set_process(false);root.show();root.grab_focus()
 for index in 6:await process_frame
 var drawn=[false]
 var fresh=func():drawn[0]=true
 RenderingServer.frame_post_draw.connect(fresh,CONNECT_ONE_SHOT)
 RenderingServer.force_draw(false)
 for index in 30:
  if drawn[0]:break
  await process_frame
 if RenderingServer.frame_post_draw.is_connected(fresh):RenderingServer.frame_post_draw.disconnect(fresh)
 check(drawn[0],"Bounded explicit draw completes a fresh current front")
 if drawn[0]:
  var shot=root.get_texture().get_image();check(shot!=null and not shot.is_empty()and shot.save_png(review_path()+label+".png")==OK,"Rendered one current canonical front")
  captures.append({"name":label,"source":source,"cell":[stand.x,stand.y],"method":method,"camera":var_to_str(game.camera_rig.camera.global_transform),"projection":game.camera_rig.camera.projection,"fresh_explicit_draw":true})
 game.set_process(true);game.ui.show();print("EAST_CURRENT_FRONT_CAPTURE ",label," fresh=",drawn[0])
func fixture_scope()->String:return "ONE fresh current canonical43500source-facing door/stair screenshot at original reachable102,109, using the recorded Gold Canonical front-second camera and live accepted4gold/161water. No private swap, geometry/material/layout change or new camera angle. Existing source/Native/collision/travel/NPC identity and normal-road checks remain active. No whole-village or performance acceptance is implied."
