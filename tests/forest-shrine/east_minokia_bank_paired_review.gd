extends "res://tests/forest-shrine/east_hospital_sign_paired_review.gd"
func sign_serial()->int:return 10632
func sign_cell()->Vector2i:return Vector2i(136,128)
func road_start()->Vector2i:return Vector2i(131,124)
func road_end()->Vector2i:return Vector2i(131,128)
func second_stand()->Vector2i:return Vector2i(132,132)
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Bank10632 Paired/"
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_coastal_mesh.gd","assets/maps/original_crossgate/east/atlas-6.png","assets/maps/original_crossgate/east/solid-6.png"]
func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,_second:bool,bounds:AABB)->Dictionary:
 return await super.camera_view(id,wanted,center,.05*game.model.falan_scale,true,bounds)
func fixture_scope()->String:return "Private10632at136,128 bank role comparison. Original bank drawing remains upright brick below a horizontal paving cap, using the existing Forms bank geometry; original material and source pixels retained. Only one exact visual instance changes. Adjacent source road131,124→131,128 input and two matched main-town eyes. Raw/walk/Native/collision/48NPC/travel and accepted scenery unchanged; no Main registration."
func prepare_candidate(state:Dictionary)->Dictionary:
 var g:Dictionary=Maps.Art.data().graphics["10632"];var texture:Texture2D=Maps.Art.solid_texture(int(g.page));var old:Mesh;var source_at=Maps.point(43500,sign_cell())
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=10632:continue
  for index in batch.multimesh.instance_count:
   var pose=batch.transform*batch.multimesh.get_instance_transform(index)
   if pose.origin.distance_to(Vector3(source_at.x,0,source_at.y))<.00001:old=batch.multimesh.mesh;observations.append({"actual_bank_source_owner":{"batch":str(batch.name),"kind":Maps.Forms.kind(10632,false,g),"bounds":var_to_str(old.get_aabb())}})
 check(old!=null,"Trace bank to its actual current source instance before proposing a change")
 if old==null:return {"error":"Current source bank unavailable"}
 bar_mesh=Maps.Forms.mesh(10632,"bank",g,texture)
 check(bar_mesh==Maps.Forms.mesh(10632,"bank",g,texture),"Existing bank role caches its native mesh without another owner")
 check(bar_mesh.get_aabb().end.y<.019 and bar_mesh.get_aabb().position.y< -2.1 and bar_mesh.get_aabb().position.y<old.get_aabb().position.y-2.,"Existing shallow cap gains the original descending brick bank below ground")
 check(absf(bar_mesh.get_aabb().position.x-old.get_aabb().position.x)<.00001 and absf(bar_mesh.get_aabb().position.z-old.get_aabb().position.z)<.00001 and absf(bar_mesh.get_aabb().size.x-old.get_aabb().size.x)<.00001 and absf(bar_mesh.get_aabb().size.z-old.get_aabb().size.z)<.00001,"Bank preserves the original3m footprint in both horizontal axes")
 var arrays=bar_mesh.surface_get_arrays(0);var top=0;var down=0
 for i in arrays[Mesh.ARRAY_VERTEX].size():
  var p:Vector3=arrays[Mesh.ARRAY_VERTEX][i];var normal:Vector3=arrays[Mesh.ARRAY_NORMAL][i]
  if normal.y>.9:top+=1;check(absf(p.y-.018)<.00001,"Paving cap vertex remains at native ground height")
  if p.y< -2.1:down+=1
 check(top==6 and down>0,"Bank has distinct upward coping and descending wall faces")
 for cell in [Vector2i(135,128),Vector2i(136,128),Vector2i(137,128)]:
  var index=cell.y*state.size.x+cell.x;check(state.raw.decode_u16(20+(state.size.x*state.size.y+index)*2)==10632 and not Maps.open(state.bits,state.size,cell),"Original closed bank tuple remains unchanged"+str(cell))
 var at=Maps.point(43500,sign_cell());var local=bar_mesh.get_aabb().merge(old.get_aabb());var end=local.end;local.position.y=-2.1;local.size.y=end.y+2.1;local.position+=Vector3(at.x,0,at.y);target_bounds=AABB(local.position*game.model.falan_scale,local.size*game.model.falan_scale);candidates_ready=errors==0
 return {"source_graphic":10632,"source_cell":[136,128],"native_rgba_sha256":g.rgba_sha256,"old_bounds":var_to_str(old.get_aabb()),"candidate_bounds":var_to_str(bar_mesh.get_aabb()),"existing_role":"bank","source_crop_or_layer_changed":false}

func walk_pilot_road():
 if not candidates_ready:return
 var start=Maps.point(43500,road_start());var goal=Maps.point(43500,road_end());await position_at(start);var toward=(goal-start).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);Input.action_press("move_forward")
 for frame in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(toward)>10.5,"Normal input crosses unchanged source road beside closed bank cells")
 var center=Vector2(target_bounds.get_center().x,target_bounds.get_center().z)/game.model.falan_scale;collect_camera_canopies(10632)
 for i in 2:
  var view=await camera_view(43500,road_start()if i==0 else second_stand(),center,0.,true,target_bounds)
  check(not view.is_empty()and view.framed and view.distance_ok,"Bank review eye is source-reachable and frames the visible bank at ordinary distance"+str(i))
  if view.is_empty()or not view.framed or not view.distance_ok:return
  check(camera_component.has(view.cell),"Bank eye shares original main-town walk component")
  observations.append({"bank_review_eye":view,"physics_ray_scope":"Preserve original closed-cell boundary; record its actual ray result separately, never count it as a clear ray when false."})
  view["camera"]=game.camera_rig.camera.global_transform;views.append(view)
 for i in views.size():
  await position_at(views[i].at);game.camera_rig.camera.global_transform=views[i].camera;game.camera_rig.camera.reset_physics_interpolation();await capture("before-"+str(i),43500,views[i].cell,"Actual original shallow bank cap; frozen source-reachable eye")
 observations.append(replace_exact(10632,sign_cell(),bar_mesh))
 for i in views.size():
  await position_at(views[i].at);game.camera_rig.camera.global_transform=views[i].camera;game.camera_rig.camera.reset_physics_interpolation();await capture("after-"+str(i),43500,views[i].cell,"Existing bank role below original cap; same before eye; collision unchanged")
