extends "res://tests/forest-shrine/east_blue_stilt_maps_review.gd"
const PAIR="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Bank10632 Paired/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Bank10632 Canonical/"
func sites()->Array:return []
func additional_source_paths()->Array:return super.additional_source_paths()+[PAIR,"scripts/forest/forest_coastal_mesh.gd"]
func fixture_scope()->String:return "Default43500three native10632bank segments at135..137,128: existing bank role descends below original paving cap. Exact source transforms/counts, original road/Native/collision/48NPC/travel and accepted scenery retained. Two exact paired eyes plus a fresh visible-bank angle; existing boundary-ray limits recorded separately, never false clear-ray claims. No private replacements, other-map role changes or Survival changes."
func prepare_candidate(state:Dictionary)->Dictionary:
 var gold=super.prepare_candidate(state);var g:Dictionary=Maps.Art.data().graphics["10632"];var mesh=Maps.Forms.mesh(10632,"bank",g,Maps.Art.solid_texture(int(g.page)));var expected=[];var actual=[]
 for x in range(135,138):
  var at=Maps.point(43500,Vector2i(x,128));expected.append(var_to_str(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))))
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=10632:continue
  check(batch.multimesh.mesh==mesh,"Canonical bank segments use the unchanged cached bank-role mesh")
  for index in batch.multimesh.instance_count:actual.append(var_to_str(batch.transform*batch.multimesh.get_instance_transform(index)))
 expected.sort();actual.sort();check(actual==expected and actual.size()==3,"All three original bank positions, orientations and scales remain exact")
 check(mesh.get_aabb().end.y<.019 and mesh.get_aabb().position.y< -2.1,"Canonical paving cap remains at ground with descending bank wall below water")
 return {"canonical_bank10632":true,"source_transforms":actual,"private_swaps":false,"preserved_gold":gold,"bank_bounds":var_to_str(mesh.get_aabb())}
func walk_pilot_road():
 var start=Maps.point(43500,Vector2i(131,124));var goal=Maps.point(43500,Vector2i(131,128));await position_at(start);var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Normal controls cross the unchanged original bank-side road")
 var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PAIR));check(prior.failures==0 and prior.captures.size()==4,"Original bank before camera evidence is complete")
 for item:Dictionary in prior.captures:
  if not str(item.name).begins_with("before-"):continue
  var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(43500,stand)
  check(camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Bank matched eye belongs to original reachable town under unchanged collision")
  await position_at(at);var pose:Transform3D=str_to_var(item.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation();await capture("bank-"+str(item.name).trim_prefix("before-"),43500,stand,"Default bank role; exact original before eye; first historical boundary-ray limit retained")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Bank default capture retains matched original pose")
 var g:Dictionary=Maps.Art.data().graphics["10632"];var bounds=Maps.Forms.mesh(10632,"bank",g,Maps.Art.solid_texture(int(g.page))).get_aabb();var at=Maps.point(43500,Vector2i(136,128));var visible=AABB(game.model.world_point(at)+Vector3(bounds.position.x,-2.1,bounds.position.z)*game.model.falan_scale,Vector3(bounds.size.x,2.118,bounds.size.z)*game.model.falan_scale)
 var view=await camera_view(43500,Vector2i(131,130),Vector2(visible.get_center().x,visible.get_center().z)/game.model.falan_scale,.05*game.model.falan_scale,true,visible)
 check(not view.is_empty()and view.framed and view.distance_ok,"Fresh bank review eye frames visible coping/wall at ordinary distance")
 if not view.is_empty()and view.framed and view.distance_ok:
  observations.append({"bank_fresh_eye":view,"physics_ray_scope":"Actual boundary result retained separately; no collision excluded or lowered."})
  await capture("bank-fresh",43500,view.cell,"Fresh original-source eye for visible bank; actual physics-ray result stored separately")
