extends "res://tests/forest-shrine/east_bar_curb_canonical_review.gd"
## Published owners only: BAR depth photo and exact original Red before-camera replays.
const RED_REFERENCE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Red Actual Compound/review.json"
const RED_ROOT="res://assets/maps/falan/east_region/red_stilt_study/"
const FINAL_OUTPUT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Final Exact Views/"
var red_reference:Dictionary={}
var red_reference_sha=""
func review_path()->String:return FINAL_OUTPUT
func fixture_scope()->String:return "One canonical43500load, no mesh assignments. Published BAR depth photo from legal93,94 with clear actual board/fullbounds/ordinarydistance/changedangle; the lower-curb-center ray is recorded separately as an existing occlusion, not a pass or joint failure. Two published Red views replay original RedActualCompound.before-0/1camera transforms and source cells exactly. Preserve original raw/walk/Native/collision/NPC/links/seed; keep historical failed camera packets. No ground manifests/scenes are pinned or changed."
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+[RED_REFERENCE,"scripts/forest/forest_east_red_stilt_compound.gd","scripts/forest/forest_east_red_stilt_backgrounds.gd","tools/prepare_east_red_stilt_backgrounds.py","tools/prepare_east_red_stilt_compound.py"]
 for name:String in DirAccess.get_files_at(RED_ROOT):
  if name.get_extension()in["json","png"]:paths.append(RED_ROOT+name)
 return paths
func prepare_candidate(state:Dictionary)->Dictionary:
 var result=super.prepare_candidate(state)
 if not canonical_ready:return result
 if not FileAccess.file_exists(RED_REFERENCE):check(false,"Exact original Red camera evidence exists");canonical_ready=false;return result
 red_reference=JSON.parse_string(FileAccess.get_file_as_string(RED_REFERENCE));red_reference_sha=FileAccess.get_sha256(RED_REFERENCE)
 var valid=int(red_reference.get("failures",-1))==0 and red_reference.get("source_changed_during_run",[]).is_empty()
 check(valid,"Original Red camera reference is its frozen30/0actual source packet")
 canonical_ready=canonical_ready and valid
 return result

func walk_pilot_road():
 check(canonical_ready,"Published binding/source checks pass before the focused canonical photos")
 if not canonical_ready:return
 var stand=Vector2i(93,94);var at=Maps.point(43500,stand);var legal=camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55)
 check(legal,"BAR second eye93,94is on the unchanged original town walk component")
 if legal:
  await position_at(at);var center=approved_bounds.get_center();var toward=(Vector2(center.x,center.z)/game.model.falan_scale-at).normalized()
  game.camera_rig.yaw=atan2(-toward.x,-toward.y);game.camera_rig.pitch=.45;game.camera_rig.reset_follow()
  for index in 18:await physics_frame;game.camera_rig.update_camera(1./60.)
  var camera:Camera3D=game.camera_rig.camera;camera.look_at(center);camera.reset_physics_interpolation()
  var rays=subject_rays(camera);var bar:Array=rays.filter(func(row):return int(row.serial)==1233156);var curb:Array=rays.filter(func(row):return int(row.serial)==10628)
  var primary:Transform3D=str_to_var(approved_views[0].camera);var old=Vector2(primary.origin.x-center.x,primary.origin.z-center.z).normalized();var now=Vector2(camera.global_position.x-center.x,camera.global_position.z-center.z).normalized();var angle=rad_to_deg(acos(clampf(old.dot(now),-1.,1.)))
  var distance_ok=game.camera_rig.current_distance>game.camera_rig.unobstructed_distance*.8;var bar_ok=bar.size()==1 and bar[0].clear and bar[0].framed and distance_ok and angle>10.
  check(bar_ok,"Published BAR second view has clear actual board, full-object framing, ordinary distance and a distinct depth angle")
  observations.append({"bar_second_view":{"cell":[93,94],"bar_subject":bar,"ordinary_distance_ok":distance_ok,"angle_from_primary_degrees":angle},"curb_lower_center_diagnostic":curb,"scope":"Curb lower center is behind existing boundary/planter geometry. That ray remains recorded as occluded; the unchanged108vertex curb and accepted cap images are separate evidence. No obstacle exclusion was added."})
  if bar_ok:await capture("bar-second-9394",43500,stand,"Canonical BAR only depth proof; curb lower-center occlusion is a separate diagnostic")
 for index in 2:
  var references:Array=red_reference.captures.filter(func(row):return row.name=="before-"+str(index))
  check(references.size()==1,"One exact original Red before camera is recorded"+str(index))
  if references.size()!=1:continue
  var reference:Dictionary=references[0];stand=Vector2i(reference.cell[0],reference.cell[1]);at=Maps.point(43500,stand)
  legal=camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55)
  check(legal,"Exact Red before-camera stand remains reachable in the published map"+str(index))
  if not legal:continue
  await position_at(at)
  var camera:Camera3D=game.camera_rig.camera;var pose:Transform3D=str_to_var(reference.camera)
  camera.projection=Camera3D.PROJECTION_PERSPECTIVE;camera.fov=63.;camera.global_transform=pose;camera.reset_physics_interpolation()
  var label="red-matched-"+str(index)
  await capture(label,43500,stand,"Exact RedActualCompound.before-"+str(index)+"transform/source stand; active published body/roof-wing/BG/water; no scene swap")
  check(var_to_str(camera.global_transform)==reference.camera,"Published Red camera matches the original before transform exactly"+str(index))
  observations.append({"red_exact_replay":{"capture":label,"reference_capture":reference.name,"reference_report_sha256":red_reference_sha,"cell":[stand.x,stand.y],"camera":var_to_str(camera.global_transform),"reference_camera":reference.camera,"same_transform":var_to_str(camera.global_transform)==reference.camera,"fov":camera.fov,"new_owner_active":game.world.map_features.get_meta("minokia_red_compound",{})}})
 check(FileAccess.get_sha256(RED_REFERENCE)==red_reference_sha and FileAccess.get_sha256(ACCEPTED_PAIR)==approved_pair_sha and FileAccess.get_sha256(APPROVAL)==approval_sha,"Original camera evidence and publication decision remain immutable")
