extends "res://tests/forest-shrine/east_blue_stilt_maps_review.gd"
const Shed=preload("res://scripts/forest/forest_east_minokia_shed.gd")
const PAIR="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Shed11083 Paired/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Shed11083 Canonical/"
func sites()->Array:return [[43500,11083,Vector2i(135,127),"shed-fresh",Vector2i(131,132),Vector2i(131,120)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial==11083
func site_mesh(_source:int,_serial:int,g:Dictionary)->Mesh:return Shed.mesh(g)
func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,_second:bool,bounds:AABB)->Dictionary:return await super.camera_view(id,wanted,center,height,true,bounds)
func additional_source_paths()->Array:return super.additional_source_paths()+[PAIR,"scripts/forest/forest_east_minokia_shed.gd","scripts/forest/forest_east_minokia_stable.gd","scripts/forest/forest_east_region_art.gd"]
func fixture_scope()->String:return "Default43500native livestock shed11083at135,127, no private replacement. Exact original source transform, two matched before eyes plus fresh reachable angles, source road131,124→131,128. Preserve source/walk/Native/collision/48NPC/travel and accepted scenery. Other maps and Survival unchanged. Record tall nearby original pieces for next bounded trace, not acceptance."
func prepare_candidate(state:Dictionary)->Dictionary:
 var gold=super.prepare_candidate(state);var g:Dictionary=Maps.Art.data().graphics["11083"];var expected=Shed.mesh(g);var at=Maps.point(43500,Vector2i(135,127));var count_=0;var remaining=[]
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  for index in batch.multimesh.instance_count:
   var pose=batch.transform*batch.multimesh.get_instance_transform(index)
   if serial==11083:
    count_+=1;check(batch.multimesh.mesh==expected and pose.is_equal_approx(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))),"Default shed uses its cached source-specific mesh at the exact original anchor/basis")
   elif batch.multimesh.mesh.get_aabb().size.y>12. and pose.origin.distance_to(Vector3(at.x,0,at.y))<65.:remaining.append({"source_graphic":serial,"pose":var_to_str(pose),"bounds":var_to_str(batch.multimesh.mesh.get_aabb())})
 check(count_==1 and expected.get_meta("raised_vent_panels",[]).size()==4,"Exactly one original pig shed with two raised vent pairs is active")
 check(expected.get_aabb().position.y>= -2.121 and expected.get_aabb().end.y<10. and expected.get_aabb().size.x<15. and expected.get_aabb().size.z<36.,"Default roof covers retain measured source scale without runaway projections")
 var blue:Dictionary=game.world.map_features.get_meta("minokia_blue_compounds",{});check(blue.get("houses",0)==4,"Accepted four blue compounds remain active")
 return {"canonical_livestock_shed":true,"source_cell":[135,127],"native_rgba_sha256":g.rgba_sha256,"bounds":var_to_str(expected.get_aabb()),"private_swaps":false,"preserved_gold":gold,"remaining_tall_source_instances":remaining}
func walk_pilot_road():
 var start=Maps.point(43500,Vector2i(131,124));var goal=Maps.point(43500,Vector2i(131,128));await position_at(start);var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Normal controls cross the original shed-side road")
 var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PAIR));check(prior.failures==0 and prior.captures.size()==4,"Matched original shed eyes are available after visual review")
 for item:Dictionary in prior.captures:
  if not str(item.name).begins_with("before-"):continue
  var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(43500,stand)
  check(camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Matched shed stand remains source-reachable with original collision")
  await position_at(at);var pose:Transform3D=str_to_var(item.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation();await capture("shed-"+str(item.name).trim_prefix("before-"),43500,stand,"Default original pig shed; exact original before eye, no private replacement")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Default shed capture retains exact paired camera")
