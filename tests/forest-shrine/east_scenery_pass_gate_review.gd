extends "res://tests/forest-shrine/east_region_review.gd"
## Fixed current-source baseline for the scenery pass; normal crossings plus direct loads.
const Fresh=preload("res://tests/forest-shrine/east_review_sources.gd")
var source_before:Dictionary={}

func _initialize():
 phase="Scenery Pass2026-12-02-After" if "--scenery-after" in OS.get_cmdline_user_args() else "Scenery Pass2026-12-02-Before"
 source_before=Fresh.snapshot([get_script().resource_path,"res://tests/forest-shrine/east_region_review.gd","res://scripts/forest/forest_original_maps.gd","res://scripts/forest/forest_east_native_trees.gd","res://scripts/forest/forest_freyja_terrain.gd","res://scripts/forest/forest_freyja_regions.gd","res://scripts/forest/forest_falan_tour.gd","res://scripts/forest/forest_game.gd","res://scripts/forest/forest_world.gd"])
 super._initialize()

func normal_gate_round_trip():
 await super.normal_gate_round_trip()
 await open_area("east_gate")
 var at=Tour.Regions.frame("east_gate").inverse()*(Vector2(475,196)*3.)
 await position_at(at)
 check(Tour.area(game.model)=="east_gate","Direct load selects Explore's original East Gate field")
 check(game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Matched direct-load East Gate stand remains open")
 await gameplay_capture("direct-east-gate-normal","direct load; original100(475,196)",PI)
 var side=at+Vector2(9,4)
 check(game.model.terrain.disk_clear(Vector3(side.x,0,side.y),.55),"Second camera stand is on reachable gate ground")
 check(road_connected(at,side,.55),"Second stand connects to the gate through existing open ground")
 await position_at(side)
 await gameplay_capture("direct-east-gate-side","direct load; second open stand beside original100(475,196)",PI*.75)

func baseline_landmarks():
 # Village and cave views use their own source-owned scenery fixtures.
 pass

func finish():
 check(Tour.Regions.private_source_context==null,"Normal gate travel keeps the private source context disabled")
 for script_path in ["forest_east_source_context_review","forest_east_il_low_source","forest_east_alyut_source_context","forest_east_host_source_context"]:
  check(not ResourceLoader.has_cached("res://scripts/forest/"+script_path+".gd"),"Normal gate travel leaves private script unloaded: "+script_path)
 var changed=Fresh.changed(source_before)
 check(changed.is_empty(),"Captured scenery dependencies stayed unchanged during this run")
 var path=REVIEW+phase+"/verification.json"
 var report:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
 report.source_hashes=source_before;report.source_changed=changed
 report.checks=checks;report.failures=errors;report.observations=observations
 report.scope="Current Explore East Gate direct-load matched views plus normal exit/return and default-null private context. No Survival, dense-forest benchmark or whole-region visual acceptance."
 var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 await super.finish()
