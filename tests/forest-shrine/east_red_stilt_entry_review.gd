extends "res://tests/forest-shrine/east_red_stilt_actual_review.gd"
## Clear front-right eye, then the original red-cottage door and return using normal input.
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Red Front Entry/"
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_red_stilt_actual_review.gd"]
func compound_proof()->Dictionary:return Assembly.apply(game.world.map_features,source_state)
func extra_views():pass
func fixture_scope()->String:return "Existing private Red68,82compound, unchanged model/BG/water proposal. One source-valid front-right73,91eye shows door/rightstairs while the original wheel remains in place. Ordinary input tests original68,88→43570(9,15)door and return. Fullsource/Native/collision/NPC/links checks remain required; no runtime hook or route added."
func walk_pilot_road():
 if not ready:return
 var proof=compound_proof();observations.append(proof)
 check(not proof.has("error"),"Existing private red assembly is unchanged for the entry review")
 if proof.has("error"):return
 collect_camera_canopies(1233283)
 await extra_views()
 var view=await front_right_camera()
 check(not view.is_empty(),"Found reachable front-right red door/stair view")
 if not view.is_empty():await matched_capture("red-front-right",view)
 var entry=Vector2i(68,88);var start_cell=Vector2i(68,90);var cells=source_state.size.x*source_state.size.y
 var entrance_rows=[]
 for x in range(67,70):
  var index=88*source_state.size.x+x
  entrance_rows.append({"cell":[x,88],"bg":source_state.raw.decode_u16(20+index*2),"pg1":source_state.raw.decode_u16(20+(cells+index)*2),"open":Maps.open(source_state.bits,source_state.size,Vector2i(x,88))})
 check(entrance_rows.all(func(row):return row.open),"All three original row88entry cells remain open")
 var native_links=Maps.links(43500,game.model.seed_value).duplicate(true)
 await position_at(Maps.point(43500,start_cell));var destination=Maps.point(43500,entry)
 var toward=(destination-map_position()).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);Input.action_press("move_forward")
 var frames=0
 for index in 480:
  await physics_frame;frames+=1
  if game.model.falan_floor!=43500:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 for index in 240:
  await physics_frame
  if not game.transitioning:break
 var entered=Maps.source_id(game.model.falan_floor)==43570
 check(entered,"Normal input enters the unchanged68,88red door to source43570")
 observations.append({"red_entry_input":{"source":43500,"start_cell":[68,90],"door_cell":[68,88],"expected_destination":43570,"expected_arrival":[9,15],"physics_frames":frames,"actual_floor":game.model.falan_floor,"entrance_source_tuples":entrance_rows}})
 if not entered:return
 var inside=Maps.state(43570,game.model.seed_value);var actual=map_position();var expected=Maps.point(43570,Vector2i(9,15))
 check(actual.distance_to(expected)<1.6,"Original red room arrival remains source9,15")
 var exits=Maps.links(43570,game.model.seed_value);var returning={}
 for link:Dictionary in exits:
  if Maps.source_id(int(link.get("floor",-1)))==43500:returning=link;break
 check(not returning.is_empty(),"Original room retains its town return link")
 if not returning.is_empty():
  var at:Vector2=returning.at
  var exit_cell=Vector2i(roundi((at.x-inside.origin.x)/3.),roundi((at.y-inside.origin.y)/3.))
  var choices=[Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN];var start=exit_cell;var found=false
  for offset:Vector2i in choices:
   var candidate=exit_cell+offset*2
   if Maps.open(inside.bits,inside.size,candidate):start=candidate;found=true;break
  check(found,"Original red room has a walkable return approach")
  if found:
   await position_at(Maps.point(43570,start));var direction=(at-map_position()).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
   for index in 480:
    await physics_frame
    if game.model.falan_floor!=43570:break
   Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
   for index in 240:
    await physics_frame
    if not game.transitioning:break
  check(game.model.falan_floor==43500,"Normal input returns through the original room exit to Minokia")
  observations.append({"red_return_input":{"exit_cell":[exit_cell.x,exit_cell.y],"approach_cell":[start.x,start.y],"actual_floor":game.model.falan_floor,"actual_map_position":var_to_str(map_position())}})
 if game.model.falan_floor==43500:check(Maps.links(43500,game.model.seed_value)==native_links,"Original town links remain identical after real room entry/return")
func front_right_camera()->Dictionary:
 var attempts=[];var best={};var best_score=-INF
 for seed in [Vector2i(73,91),Vector2i(75,91),Vector2i(72,92),Vector2i(77,91)]:
  var stand=walk_cell(43500,seed);var at=Maps.point(43500,stand)
  if not camera_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at)
  for pitch in [.65,.45,.85]:
   var toward=(center-at).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);game.camera_rig.pitch=pitch;game.camera_rig.reset_follow()
   for index in 14:await physics_frame;game.camera_rig.update_camera(1./60.)
   var camera:Camera3D=game.camera_rig.camera;var target=target_bounds.get_center();camera.look_at(target);camera.reset_physics_interpolation()
   var framed=0
   for corner in 8:
    if camera.is_position_in_frustum(target_bounds.get_endpoint(corner)):framed+=1
   var ray=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);ray.exclude=game.camera_rig.water_camera.probe.exclude
   var hit=game.world.get_world_3d().direct_space_state.intersect_ray(ray);var clear=(hit.is_empty()or target_bounds.grow(.25).has_point(hit.position))and not target_bounds.grow(.35).has_point(camera.global_position)
   var row={"cell":stand,"at":at,"yaw":game.camera_rig.yaw,"pitch":pitch,"camera":camera.global_transform,"clear":clear,"framed_corners":framed,"distance":game.camera_rig.current_distance,"desired_distance":game.camera_rig.unobstructed_distance}
   attempts.append({"cell":[stand.x,stand.y],"pitch":pitch,"clear":clear,"framed_corners":framed,"distance":row.distance})
   var score:float=framed*10+(100 if clear else 0)+float(row.distance)*.01
   if score>best_score:best=row;best_score=score
   if clear and framed==8:observations.append({"red_front_right_attempts":attempts});return row
 observations.append({"red_front_right_attempts":attempts})
 if not best.is_empty():check(best.clear and best.framed_corners==8,"Front-right red view has clear full-object framing")
 return best
