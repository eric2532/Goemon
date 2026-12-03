extends "res://tests/forest-shrine/east_minokia_stable_depth_baseline.gd"
const EYES="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Canonical/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/Before Matched/"
func sites()->Array:return []
func fixture_scope()->String:return "Current default stable11082before stall-depth repair, replaying the four existing source-connected canonical eyes. Two source-facing views inspect feeding bays; the close views crop the building and are detail evidence, not full-bounds coverage. Original road/Native/collision/48NPC/travel preserved. Separate Before/ gives full-building depth views."
func additional_source_paths()->Array:return super.additional_source_paths()+[EYES,"tests/forest-shrine/east_minokia_stable_stalls_replay.gd"]
func walk_pilot_road():
 await super.walk_pilot_road()
 var report:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(EYES))
 for row:Dictionary in report.captures:
  var cell=Vector2i(row.cell[0],row.cell[1]);var at=Maps.point(43500,cell)
  check(main_walk_component.has(cell)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Existing stable detail eye remains arrival-connected and collision-clear")
  await position_at(at);var pose:Transform3D=str_to_var(row.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
  await capture(row.name,43500,cell,"Exact existing canonical stable detail eye; building may be cropped")
  var actual=game.camera_rig.camera.global_transform;var origin_error=actual.origin.distance_to(pose.origin);var basis_error=maxf(actual.basis.x.distance_to(pose.basis.x),maxf(actual.basis.y.distance_to(pose.basis.y),actual.basis.z.distance_to(pose.basis.z)))
  observations.append({"stable_detail_pose":row.name,"literal_equal":actual==pose,"origin_error_m":origin_error,"basis_error":basis_error})
  check(origin_error<.0001 and basis_error<.000001,"Stable detail camera retains the recorded pose within native transform precision")
