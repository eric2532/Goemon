extends "res://tests/forest-shrine/east_minokia_stable_stalls_canonical.gd"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/Canonical Wide/"
func walk_pilot_road():
 await super.walk_pilot_road()
 var report:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/Before/review.json"))
 for row:Dictionary in report.captures:
  var cell=Vector2i(row.cell[0],row.cell[1]);check(main_walk_component.has(cell),"Wide stable eye remains arrival-connected")
  await position_at(Maps.point(43500,cell));var pose:Transform3D=str_to_var(row.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
  await capture(row.name,43500,cell,"Exact full-building before eye; original17.8degree-separated roads")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Wide stable eye matches its recorded before pose")
