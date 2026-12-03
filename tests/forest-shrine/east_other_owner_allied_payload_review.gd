extends SceneTree
## Exact allied lanes; no title, World, renderer, population or activation.
const Field=preload("res://scripts/forest/forest_east_host_source_field.gd")
const Owner=preload("res://scripts/forest/forest_east_host_il_bridge_owner.gd")
const Host=preload("res://scripts/forest/forest_east_host_source_context.gd")
const Army=preload("res://scripts/forest/crowd/army_runtime.gd")
const Model=preload("res://scripts/forest/forest_model.gd")
const Regions=preload("res://scripts/forest/forest_freyja_regions.gd")
const Export=preload("res://tests/forest-shrine/east_host100_scaling_contract.gd")
const Fresh=preload("res://tests/forest-shrine/east_review_sources.gd")
const Grade=preload("res://scripts/forest/forest_east_host_interface_grade.gd")
const BASE="res://build/Other Files/Asset Toolkit/East Gate Region/Il Source Completion/Low Source Candidate/Host/Original100 Candidate/Common Source Candidate/GeometryGrade04/"
const OUT=BASE+"Other Owner Interfaces/Allied Lane/"
class ProbeModel extends RefCounted:
 var terrain
 var falan_area="north_coast"
 var falan_floor=0
 var falan_scale=1.3
 var navigation_region=Rect2i(-80,-80,160,160)
var checks=0
var failed=[]
var exports={}
var cases=[]
var out_dir=OUT
var use_interface_grade=false
var grade_result={}
func _initialize():run.call_deferred()
func read(path:String)->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(path))
func check(okay:bool,label:String):
 checks+=1
 if not okay:failed.append(label);printerr("INTERFACE_ALLIED_FAIL ",label)
func frame_data(area:String)->Array:
 var f:Transform2D=Regions.frame(area);return [f.x.x,f.x.y,f.y.x,f.y.y,f.origin.x,f.origin.y]
func export_lanes(name_:String,area:String,nav:Dictionary,terrain):
 var ordinary=Export.export_nav(name_,"generic",nav,out_dir);var allied=nav.duplicate(true)
 allied.obstacle_min=nav.friendly_obstacle_min;allied.obstacle_max=nav.friendly_obstacle_max
 exports[name_]={"source_frame":frame_data(area),"generic":ordinary,"allied":Export.export_nav(name_,"allied",allied,out_dir)}
 var native=ClassDB.instantiate("GoemonCrowdRuntime");native.set_navigation(nav)
 var rows:Array=read(BASE+"Binding Fixture/inputs.json").outside_interfaces
 for i in rows.size():
  var row:Dictionary=rows[i];var points=[]
  for endpoint:Array in [row.cell,row.target]:
   var source=Vector2(endpoint[0],endpoint[1]);var at:Vector2=Regions.frame(area).inverse()*(source*3.);var high:float=terrain.height(at.x,at.y);var p=Vector3(at.x,high,at.y)*1.3;var radii=[]
   for radius:float in [.25,.35,.4967896938,.60]:radii.append(native.ally_ground_clear(p,radius))
   points.append({"source":endpoint,"gd_height":high if is_finite(high) else null,"allied_clear":radii})
  cases.append({"owner":name_,"index":i,"endpoints":points})
func run():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
 var paths=[get_script().resource_path,"scripts/forest/forest_east_host_source_field.gd","scripts/forest/forest_east_host_source_context.gd","scripts/forest/forest_east_host_il_bridge_owner.gd","scripts/forest/forest_model.gd","scripts/forest/forest_freyja_terrain.gd","scripts/forest/forest_east_road.gd","scripts/forest/forest_freyja_regions.gd","scripts/forest/crowd/army_runtime.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib",BASE+"Frames/east_gate-field.json",BASE+"Other Owner Interfaces/physical-owner-review.json",BASE+"Binding Fixture/inputs.json"]
 var base_script:Script=get_script()
 while base_script!=null:paths.append(base_script.resource_path);base_script=base_script.get_base_script()
 if use_interface_grade:paths.append(Grade.resource_path);paths.append(Grade.PATCH)
 var before=Fresh.snapshot(paths);check(Regions.private_source_context==null,"Allied producer leaves context null")
 var models={};var physical=read(BASE+"Other Owner Interfaces/physical-owner-review.json")
 for area:String in ["east_gate","freyja","south_gate"]:
  var model=Model.new();model.reset(42,{},Regions.layout(area),false);models[area]=model
  var nav=Army.navigation_data(model,true);export_lanes(area,area,nav,model.terrain)
  var prior:Dictionary=physical.exports[area].native;var reproduced=true
  for key:String in ["heights","covered","pieces","obstacle_min","obstacle_max","diagonal_flips"]:
   reproduced=reproduced and exports[area].generic.arrays[key].sha256==prior.arrays[key].sha256
  check(reproduced,"Model-only producer exactly reproduces actual/reference generic bytes "+area)
 var field=Field.new();field.setup(read(BASE+"Frames/east_gate-field.json"));Owner.prepare_canonical();Owner.install_support(field)
 if use_interface_grade:grade_result=Grade.apply(field,BASE+"Frames/east_gate-field.json")
 var probe=ProbeModel.new();probe.terrain=field;var bounds:Rect2=field.mask_bounds();var low=Vector2i((bounds.position/6.).floor());probe.navigation_region=Rect2i(low,Vector2i((bounds.end/6.).ceil())-low)
 var nav=Army.navigation_data(probe,false);nav.route_spacing=3.*1.3;var exact=field.native_data();var scale_=Transform3D(Basis.from_scale(Vector3.ONE*1.3),Vector3.ZERO)
 for key:String in ["obstacle_min","obstacle_max"]:nav[key]=scale_*exact[key];nav["friendly_"+key]=nav[key].duplicate()
 var old=Army.navigation_data(models.east_gate,true)
 for key:String in ["obstacle_min","obstacle_max","friendly_obstacle_min","friendly_obstacle_max"]:nav[key].append_array(old[key])
 export_lanes("private_east_gate","east_gate",nav,field)
 check(cases.size()==197*4,"All197 endpoints checked by actual allied binding in four existing/private owners")
 var changed=Fresh.changed(before);check(changed.is_empty(),"Allied producer inputs stayed frozen")
 check(not Host.ready(read("res://build/Other Files/Asset Toolkit/East Gate Region/Village Props/Cliff Audit/Source Context Audit/Prototype/field100-restore.json")),"Allied producer leaves default Host unready")
 var report={"checks":checks,"failures":failed,"grade":grade_result,"exports":exports,"actual_binding_endpoints":cases,"source_hashes":before,"source_changed":changed,"scope":"Model-only producer, no scenes or population. Generic arrays must exactly reproduce the physical-owner process; allied exports replace transport obstacle arrays with the actual friendly arrays, and actual binding endpoints are recorded separately."}
 var file=FileAccess.open(out_dir+"allied-payload-review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("EAST_OTHER_OWNER_ALLIED checks=",checks," failures=",failed.size()," endpoint_cases=",cases.size());models.clear();Owner.reset();Grade.reset();quit(0 if failed.is_empty() else 1)
