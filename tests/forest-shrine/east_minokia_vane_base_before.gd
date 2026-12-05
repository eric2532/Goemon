extends "res://tests/forest-shrine/east_minokia_vane_back_review.gd"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Stepped Bases/Before/"
func fixture_scope()->String:return "Default Minokia posts before source-matched square bases; accepted silver reverse faces retained.12existing source-connected eyes and original road. No private replacement."
func walk_pilot_road():
 await super.walk_pilot_road()
 var report:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Reverse Metal/Clear10718/review.json"))
 for row:Dictionary in report.captures:
  var cell=Vector2i(row.cell[0],row.cell[1]);var at=Maps.point(43500,cell)
  check(main_walk_component.has(cell)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Base review eye retains original arrival access/collision")
  await position_at(at);var pose:Transform3D=str_to_var(row.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
  await capture(row.name,43500,cell,"Exact existing crescent reverse eye; base finish comparison")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Base review camera retains its exact recorded eye")
