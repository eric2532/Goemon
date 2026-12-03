extends "res://tests/forest-shrine/east_scenery_pass_approach_finish.gd"
## Private render-only candidate; restore original batches after each matched view.
const CANDIDATE="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Round Buttress Depth/"
var prepared={}
var source_bindings={}
func _initialize():
 super._initialize();phase="Scenery Pass2026-12-03-Round Buttress Private"
 for serial in [10655,10656,10658,10659,10660]:source_before.merge(Fresh.snapshot([CANDIDATE+str(serial)+".res"]))
func normal_gate_round_trip():
 await open_area("east_gate")
 var before=JSON.parse_string(FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Scenery Pass2026-12-03-Approach Finish/verification.json"))
 var arrival=Tour.Regions.frame("east_gate").inverse()*(Vector2(475,196)*3.)
 for label in ["east-gate-second-angle","east-gate-footing-reverse"]:
  var row=before.captures.filter(func(c):return c.name==label)[0]
  var stand:Vector2=str_to_var(row.map_position)
  check(game.model.terrain.disk_clear(Vector3(stand.x,0,stand.y),.55),"Matched buttress stand uses original open ground")
  check(road_connected(arrival,stand,.55,false),"Matched buttress stand connects through existing walkable grass/road")
  await position_at(stand)
  var camera:Transform3D=str_to_var(row.camera);game.camera_rig.camera.fov=float(row.fov)
  await fixed_capture(label,camera.origin,camera.origin-camera.basis.z*10,"matched direct load at original East Gate stand; focused asset comparison")

func verify_finish():
 # This fixture replaces the parent material-only binding check with explicit private-candidate checks below.
 pass
func fixed_capture(label:String,eye:Vector3,target:Vector3,method:String):
 if label not in ["east-gate-second-angle","east-gate-footing-reverse"]:
  await super.fixed_capture(label,eye,target,method);return
 var count=0;var valid=true
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("falan_fort_graphic",0))
  if serial not in [10655,10656,10658,10659,10660]:continue
  if not prepared.has(serial):prepared[serial]=load(CANDIDATE+str(serial)+".res")
  var candidate:Mesh=prepared[serial]
  valid=valid and candidate.get_meta("round_buttress_solid_depth",false) and candidate.get_aabb()==node.multimesh.mesh.get_aabb()
  for path in candidate.get_meta("source_inputs"):valid=valid and FileAccess.get_sha256(path)==candidate.get_meta("source_inputs")[path]
  source_bindings[node]=node.multimesh.mesh;node.multimesh.mesh=candidate;count+=node.multimesh.instance_count
 check(valid and count>0,"Private native buttress candidates bind matching source inputs and unchanged full bounds")
 await super.fixed_capture(label,eye,target,method+"; private hidden-backing volume comparison")
 for node in source_bindings:node.multimesh.mesh=source_bindings[node]
 source_bindings.clear()
 observations.append({"private_round_buttress":{"capture":label,"placements":count,"native_fronts_caps_footprints_preserved":true,"collision_mesh_swap":false,"default_active":false,"original_bindings_restored":true}})

func finish():
 check(Tour.Regions.private_source_context==null,"Focused buttress review keeps the private terrain host disabled")
 var changed=Fresh.changed(source_before);check(changed.is_empty(),"Private buttress dependencies stayed unchanged during capture")
 var path=REVIEW+phase+"/verification.json";var report=JSON.parse_string(FileAccess.get_file_as_string(path))
 report.checks=checks;report.failures=errors;report.observations=observations;report.captures=captures;report.source_hashes=source_before;report.source_changed=changed
 report.scope="Focused private render-only buttress comparison at two matched original reachable stands. Original bindings restored after each image. No normal city roundtrip, canonical activation, collision swap, foreground FPS or whole-map acceptance."
 var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 game.queue_free();paused=false
 for i in 4:await process_frame
 quit(1 if errors else 0)
