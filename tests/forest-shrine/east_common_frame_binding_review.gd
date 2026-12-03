extends SceneTree
## Loads candidate fields directly; never activates the Host/process switch.
const Field=preload("res://scripts/forest/forest_east_host_source_field.gd")
const Host=preload("res://scripts/forest/forest_east_host_source_context.gd")
const Army=preload("res://scripts/forest/crowd/army_runtime.gd")
const Export=preload("res://tests/forest-shrine/east_host100_scaling_contract.gd")
const Fresh=preload("res://tests/forest-shrine/east_review_sources.gd")
const Regions=preload("res://scripts/forest/forest_freyja_regions.gd")
const Model=preload("res://scripts/forest/forest_model.gd")
const BASE="res://build/Other Files/Asset Toolkit/East Gate Region/Il Source Completion/Low Source Candidate/Host/Original100 Candidate/"
const FRAMES=BASE+"Common Source Candidate/GeometryGrade04/Frames/"
const OUT=BASE+"Common Source Candidate/GeometryGrade04/Binding Fixture/"
class ProbeModel extends RefCounted:
 var terrain
 # The isolated producer uses the neutral regional branch, avoiding the
 # canonical joined-Il installer; the actual field owns its East/North frame.
 var falan_area="north_coast"
 var falan_floor=0
 var falan_scale=1.3
 var navigation_region=Rect2i(-80,-80,160,160)
var checks=0
var failed=[]
var cases=[]
var bridge_unresolved=[]
var interfaces=[]
var exports={}
var physics_cases=[]
var models={}
var fields={}
var natives={}
var source_natives={}
var inputs:Dictionary
func _initialize():
 create_timer(600,true,false,true).timeout.connect(func():printerr("COMMON_FRAME_BINDING_TIMEOUT");quit(2));run.call_deferred()
func check(okay:bool,label:String):
 checks+=1
 if not okay:failed.append(label);if failed.size()<=15:printerr("COMMON_FRAME_BINDING_FAIL ",label)
func read(path:String)->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(path))
func world_point(field,cell:Vector2)->Vector3:
 var at:Vector2=field.source_point(cell);var high:float=field._covered_height(at.x,at.y)
 return Vector3(at.x,high,at.y)*1.3
func in_domain(nav:Dictionary,p:Vector3,guard:float=.601)->bool:
 return Rect2(Vector2(nav.bounds_min.x,nav.bounds_min.z),Vector2(nav.bounds_max.x-nav.bounds_min.x,nav.bounds_max.z-nav.bounds_min.z)).grow(-guard).has_point(Vector2(p.x,p.z))
func setup_area(area:String):
 var data=read(FRAMES+area+"-field.json");var field=Field.new();field.setup(data);fields[area]=field
 check(field.water_floors.size()>0 and int(data.schema)==2,"Component water-floor data loaded directly "+area)
 var legacy_data=data.duplicate(true);legacy_data.schema=1;legacy_data.erase("bank_cell_heights");legacy_data.water_rectangles=[]
 for row:Dictionary in data.water_floor_rectangles:legacy_data.water_rectangles.append(row.rect)
 var legacy=Field.new();legacy.setup(legacy_data)
 check(legacy.water_floors.is_empty() and legacy.bank_height(0)==2.1,"Schema1 retains2m floors and2.1bank fallback "+area)
 check(legacy.pieces.all(func(piece):return piece.h0==piece.h1 and piece.h0 in [2.,6.]),"Schema1 floor construction retains old constant heights "+area)
 var model=ProbeModel.new();model.terrain=field
 if area=="east_gate":
  var bounds:Rect2=field.mask_bounds();var low=Vector2i((bounds.position/6.).floor());model.navigation_region=Rect2i(low,Vector2i((bounds.end/6.).ceil())-low)
 var nav:Dictionary=Army.navigation_data(model,false);nav.route_spacing=3.*1.3
 var local:Dictionary=field.native_data();var transform_=Transform3D(Basis.from_scale(Vector3.ONE*1.3),Vector3.ZERO)
 for key:String in ["obstacle_min","obstacle_max"]:nav[key]=transform_*local[key];nav["friendly_"+key]=nav[key]
 source_natives[area]=ClassDB.instantiate("GoemonCrowdRuntime");source_natives[area].set_navigation(nav)
 exports[area]={"source_only":Export.export_nav(area,"source-only",nav,OUT)}
 # Keep the original model's obstacles as a separate stricter workload. No
 # scene/World/controller or private source context is installed.
 var original=Model.new();original.reset(42,{},Regions.layout(area),false)
 var existing:Dictionary=Army.navigation_data(original,true)
 var combined=nav.duplicate(true)
 for key:String in ["obstacle_min","obstacle_max","friendly_obstacle_min","friendly_obstacle_max"]:combined[key].append_array(existing[key])
 natives[area]=ClassDB.instantiate("GoemonCrowdRuntime");natives[area].set_navigation(combined)
 models[area]={"probe":model,"original":original,"nav":combined,"source_nav":nav}
 exports[area].with_existing_obstacles=Export.export_nav(area,"with-existing-obstacles",combined,OUT)
 exports[area].existing_obstacle_count=existing.obstacle_min.size();exports[area].existing_friendly_obstacle_count=existing.friendly_obstacle_min.size()
 var role_cases={}
 for index:int in field.water_floors:
  var cell=Vector2i(index%840,index/840);var role=field.serial(cell,1);var high:float=field.water_floors[index];var key=str(role)+":"+str(high)
  if not in_domain(nav,world_point(field,Vector2(cell))):continue
  if not role_cases.has(key):role_cases[key]=cell
 field.set_meta("binding_floor_cases",role_cases.values())
 for key:String in role_cases:
  var cell:Vector2i=role_cases[key];var p=world_point(field,Vector2(cell))
  check(field.serial(cell,0) in range(5000,5009) and field.serial(cell,1) in [250,251,252],"Only strict BGwater original controls receive floor "+area+key)
  check(absf(p.y/1.3-float(field.water_floors[field.index_of(cell)]))<.00002,"Component floor reaches GD effective support "+area+key)
  for radius:float in [.25,.35,.4967896938,.60]:check(source_natives[area].ally_ground_clear(p,radius),"Actual binding supports component floor "+area+key+"/"+str(radius))
 for cell:Vector2i in [Vector2i(696,245),Vector2i(696,247)]:
  var at=field.source_point(Vector2(cell))
  if not field.scoped(cell):continue
  check(not field.water_floors.has(field.index_of(cell)) and field.serial(cell,0) not in range(5000,5009),"Nonwater252 remains ground "+area+str(cell))
  check(absf(field._covered_height(at.x,at.y)-2.1)<.00002,"Nonwater252 paving keeps primary terrain datum "+area+str(cell))
func selected_edges():
 for row:Dictionary in inputs.historical_failed_edges:
  var area:String=row.area;var field=fields[area];var a=Vector2(row.a[0],row.a[1]);var b=Vector2(row.b[0],row.b[1]);var record={"area":area,"a":row.a,"b":row.b,"radii":[]}
  for radius:float in [.25,.35,.4967896938,.60]:
   var direct=true;var with_existing=true;var samples=[]
   for i in 21:
    var p=world_point(field,a.lerp(b,i/20.));var clear:bool=p.is_finite() and source_natives[area].ally_ground_clear(p,radius)
    var actual:bool=p.is_finite() and natives[area].ally_ground_clear(p,radius)
    direct=direct and clear;with_existing=with_existing and actual
    if not clear:samples.append({"t":i/20.,"world":var_to_str(p)})
   var from=world_point(field,a);var to=world_point(field,b)
   var forward:bool=source_natives[area].can_reach_ally(from,to,radius);var back:bool=source_natives[area].can_reach_ally(to,from,radius)
   check(direct and forward and back,"Actual binding selected original edge "+area+str(a)+"→"+str(b)+"/"+str(radius))
   record.radii.append({"radius":radius,"source_samples_clear":direct,"source_reachable_forward":forward,"source_reachable_return":back,"with_existing_obstacles_samples_clear":with_existing,"failed_source_samples":samples})
  cases.append(record)
 check(cases.size()==13,"All13 historical selected edges are represented")
func bridge_and_interfaces():
 var bridge_cells:Array=fields.east_gate.proposal.protected_bridge_cells
 for area:String in fields:
  var field=fields[area];var nav:Dictionary=models[area].nav
  for index_ in bridge_cells:
   var index=int(index_);var cell=Vector2(index%840,index/840)
   for dx:float in [-.25,0.,.25]:
    for dz:float in [-.25,0.,.25]:
     var at=field.source_point(cell+Vector2(dx,dz));var target=Vector3(at.x,6.,at.y)*1.3
     if not in_domain(nav,target,0.):continue
     var high:float=field._covered_height(at.x,at.y);var supported:bool=source_natives[area].ally_ground_clear(target,0.)
     if field.source_open(Vector2i(cell)) and (not is_finite(high) or absf(high-6.)>.00002 or not supported):
      bridge_unresolved.append({"area":area,"cell":[cell.x,cell.y],"offset":[dx,dz],"field_height":high if is_finite(high) else null,"native6m_supported_radius0":supported,"status":"existing whole6m owner not demonstrated by standalone field"})
 for row:Dictionary in inputs.outside_interfaces:
  var a=Vector2(row.cell[0],row.cell[1]);var b=Vector2(row.target[0],row.target[1]);var record=row.duplicate(true);record.frames=[]
  for area:String in fields:
   var field=fields[area];var from=world_point(field,a);var to=world_point(field,b)
   if not in_domain(models[area].nav,from) or not in_domain(models[area].nav,to):continue
   var radii=[]
   for radius:float in [.25,.35,.4967896938,.60]:
    radii.append({"radius":radius,"from_clear":from.is_finite() and natives[area].ally_ground_clear(from,radius),"target_clear":to.is_finite() and natives[area].ally_ground_clear(to,radius)})
   record.frames.append({"area":area,"from_height":from.y if from.is_finite() else null,"target_height":to.y if to.is_finite() else null,"radii":radii})
  interfaces.append(record)
 check(interfaces.size()==197,"All197 outside interfaces are queried/accounted without claiming another owner")
func collision_checks():
 var holder=Node3D.new();root.add_child(holder)
 for area:String in fields:
  var field=fields[area];var body=StaticBody3D.new();var shape=CollisionShape3D.new();shape.shape=field.collision();body.add_child(shape);body.scale=Vector3.ONE*1.3;holder.add_child(body)
  await physics_frame;await physics_frame
  var probes=[Vector2i(664,379),Vector2i(561,14),Vector2i(696,245),Vector2i(696,247)]
  for cell:Vector2i in field.get_meta("binding_floor_cases",[]):probes.append(cell)
  for cell:Vector2i in probes:
   var p=world_point(field,Vector2(cell))
   if not in_domain(models[area].nav,p) or not is_finite(p.y):continue
   var query=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP*2.)
   var hit=holder.get_world_3d().direct_space_state.intersect_ray(query);var error=absf(hit.position.y-p.y) if not hit.is_empty() else INF
   check(error<.001,"Physical collision matches effective Native/GD floor "+area+str(cell))
   physics_cases.append({"area":area,"cell":[cell.x,cell.y],"expected_world_height":p.y,"ray_height":null if hit.is_empty() else hit.position.y,"absolute_error":error if is_finite(error) else null})
  body.queue_free();await physics_frame
 holder.queue_free()
func run():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT));inputs=read(OUT+"inputs.json")
 var paths=[get_script().resource_path,"scripts/forest/forest_east_host_source_field.gd","scripts/forest/forest_east_host_source_context.gd","scripts/forest/crowd/army_runtime.gd","scripts/forest/forest_freyja_regions.gd","scripts/forest/forest_model.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib",BASE+"manifest.json",FRAMES+"manifest.json",OUT+"inputs.json"]
 for area:String in ["east_gate","north_coast"]:paths.append(FRAMES+area+"-field.json")
 paths.append(read(FRAMES+"east_gate-field.json").source_raw_path)
 paths.append("res://build/Other Files/Asset Toolkit/East Gate Region/Village Props/Cliff Audit/Source Context Audit/Prototype/field100-restore.json")
 var before=Fresh.snapshot(paths);check(Regions.private_source_context==null,"Private source switch remains null")
 check(not Host.ready(read("res://build/Other Files/Asset Toolkit/East Gate Region/Village Props/Cliff Audit/Source Context Audit/Prototype/field100-restore.json")),"Canonical Host remains unready")
 for area:String in ["east_gate","north_coast"]:setup_area(area)
 selected_edges()
 for cell:Vector2i in [Vector2i(686,193),Vector2i(686,196)]:
  var a=world_point(fields.east_gate,Vector2(cell));var b=world_point(fields.north_coast,Vector2(cell));check(absf(a.y-b.y)<.00002,"Both frames retain exact shared anchor "+str(cell))
  for area:String in fields:
   for radius:float in [.25,.35,.4967896938,.60]:check(source_natives[area].ally_ground_clear(world_point(fields[area],Vector2(cell)),radius),"Actual binding shared anchor "+area+str(cell)+"/"+str(radius))
 bridge_and_interfaces();await collision_checks()
 check(Regions.private_source_context==null,"Fixture did not activate a world or process context")
 var changed=Fresh.changed(before);check(changed.is_empty(),"Loaded consumer/export sources remained unchanged")
 var report={"checks":checks,"failures":failed.size(),"failed":failed,"selected_edges":cases,"bridge_unresolved":bridge_unresolved,"outside_interfaces":interfaces,"physics_floor_rays":physics_cases,"exports":exports,"source_hashes":before,"source_changed":changed,"scope":"Direct private Field.setup, actual production Army scalar/vector producer and canonical Native binding; separately includes unchanged model obstacles and physical floor raycasts. No Host readiness, World/Explore process activation, live player/pet travel or visible-water acceptance."}
 var file=FileAccess.open(OUT+"binding-review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("COMMON_FRAME_BINDING checks=",checks," failures=",failed.size()," bridge_unresolved=",bridge_unresolved.size()," outside_interfaces=",interfaces.size())
 natives.clear();source_natives.clear();models.clear();fields.clear();quit(0 if failed.is_empty() else 1)
