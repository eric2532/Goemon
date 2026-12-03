extends "res://tests/forest-shrine/east_hospital_sign_paired_review.gd"
const NativeLamps=preload("res://scripts/forest/forest_east_minokia_lamps.gd")
const EVIDENCE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/"
func review_path()->String:return EVIDENCE+"Posts Canonical/"
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_east_minokia_lamps.gd","tests/forest-shrine/east_minokia_lamp_paired_review.gd",EVIDENCE+"Hospital Paired/review.json",EVIDENCE+"SHOP Paired/review.json",EVIDENCE+"Lamp Paired/review.json","assets/maps/falan/east_region/native_signs/1233168-source.res","assets/maps/falan/east_region/native_signs/10424-lamp.res"]
func fixture_scope()->String:return "Default playable43500 only:21original double lamps, hospital and SHOP signs plus existing BAR. Exact complete source anchors/scales and Native/collision/48NPCs/travel preserved. No fixture swaps. Replays both private before-camera transforms for each additional family; other buildings and terrain remain unfinished."
func prepare_candidate(state:Dictionary)->Dictionary:
 var proof=super.prepare_candidate(state);var wanted={10424:21,1233156:1,1233167:1,1233168:1};var seen={};var aliases:Dictionary=Maps.Art.data().maps[Maps.path_for(43500)].get("graphic_aliases",{});var cells=state.size.x*state.size.y
 for serial in wanted:seen[serial]=[]
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if not wanted.has(serial):continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var expected_mesh=NativeLamps.mesh(g)if serial==10424 else Maps.Forms.mesh(serial,"detail_sign",g,Maps.Art.solid_texture(int(g.page)))
  check(batch.multimesh.mesh==expected_mesh,"Default source"+str(serial)+"uses its approved cached complete model")
  for index in batch.multimesh.instance_count:seen[serial].append(var_to_str(batch.transform*batch.multimesh.get_instance_transform(index)))
 for serial in wanted:
  var expected=[]
  for index in cells:
   var native=state.raw.decode_u16(20+(cells+index)*2)
   if int(aliases.get(str(native),native))!=serial:continue
   var at=Maps.point(43500,Vector2i(index%state.size.x,index/state.size.x));expected.append(var_to_str(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))))
  seen[serial].sort();expected.sort();check(seen[serial]==expected and expected.size()==wanted[serial],"Every original source"+str(serial)+"placement retains its exact transform and count")
 var bar_g:Dictionary=Maps.Art.data().graphics["1233156"];var bar=Maps.Forms.mesh(1233156,"detail_sign",bar_g,Maps.Art.solid_texture(int(bar_g.page)))
 for item:Dictionary in BarGeometry.review(bar,bar_g).checks:check(item.passed,item.message)
 return {"source_binding_counts":wanted,"exact_transform_checks":true,"private_swaps":false,"hospital_geometry":proof}
func walk_pilot_road():
 var start=Maps.point(43500,road_start());var goal=Maps.point(43500,road_end());await position_at(start);var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Canonical normal input crosses the unchanged original town road")
 for family in ["Hospital","SHOP","Lamp"]:
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(EVIDENCE+family+" Paired/review.json"))
  var qualified=prior.failures==0
  if family=="Lamp":qualified=prior.failures==1 and prior.source_changed_during_run==["tools/review_east_bar_sign_source.py"]
  check(qualified and prior.captures.size()==4,"Original "+family+"paired cameras are available; lamp historical report retains its one non-render source-tool drift failure")
  for item:Dictionary in prior.captures:
   if not str(item.name).begins_with("before-"):continue
   var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(43500,stand)
   check(camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Canonical "+family+"paired stand remains reachable with original collision")
   await position_at(at);var pose:Transform3D=str_to_var(item.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
   await capture(family.to_lower()+"-"+str(item.name).trim_prefix("before-"),43500,stand,"Active default models; exact paired before camera; no fixture mesh assignment")
   check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Canonical "+family+"draw retains its exact matched transform")
