extends "res://tests/forest-shrine/east_minokia_vanes_canonical_review.gd"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Reverse Metal/Before/"
func sites()->Array:return []
func fixture_scope()->String:return "Default Minokia vanes before reverse-metal finish. All7source anchors/4drawings and normal road retained;10existing reachable eyes replayed literally. One historical10719eye remains lamp-occluded, with two separate clear eyes. No private replacement."
func walk_pilot_road():
 await super.walk_pilot_road()
 for report_path in ["res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vanes Canonical/review.json","res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane10719 Clear Depth/review.json"]:
  var report:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(report_path))
  for row:Dictionary in report.captures:
   if str(row.name).begins_with("vane-10721-"):continue
   var cell=Vector2i(row.cell[0],row.cell[1]);var at=Maps.point(43500,cell)
   check(main_walk_component.has(cell)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Recorded vane eye stays arrival-connected and collision-clear")
   await position_at(at);var pose:Transform3D=str_to_var(row.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
   await capture(row.name,43500,cell,"Exact recorded default vane eye; historical occlusion retained separately from two clear10719eyes")
   check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Vane eye retains the recorded pose")
