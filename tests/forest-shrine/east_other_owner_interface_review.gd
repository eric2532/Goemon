extends "res://tests/forest-shrine/east_region_review.gd"
## Fixed197 endpoint audit; reference owners use isolated, invisible physics masks.
const Field=preload("res://scripts/forest/forest_east_host_source_field.gd")
const IlOwner=preload("res://scripts/forest/forest_east_host_il_bridge_owner.gd")
const Host=preload("res://scripts/forest/forest_east_host_source_context.gd")
const Army=preload("res://scripts/forest/crowd/army_runtime.gd")
const Model=preload("res://scripts/forest/forest_model.gd")
const FreyjaArt=preload("res://scripts/forest/forest_freyja_art.gd")
const Export=preload("res://tests/forest-shrine/east_host100_scaling_contract.gd")
const Fresh=preload("res://tests/forest-shrine/east_review_sources.gd")
const BASE="res://build/Other Files/Asset Toolkit/East Gate Region/Il Source Completion/Low Source Candidate/Host/Original100 Candidate/Common Source Candidate/GeometryGrade04/"
const INTERFACE_OUT=BASE+"Other Owner Interfaces/"
class ProbeModel extends RefCounted:
 var terrain
 var falan_area="north_coast"
 var falan_floor=0
 var falan_scale=1.3
 var navigation_region=Rect2i(-80,-80,160,160)
var references={}
var payloads={}
var interface_rows=[]
var excluded:Array[RID]=[]
func read(path:String)->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(path))
func local_point(area:String,p:Vector2)->Vector2:return Tour.Regions.frame(area).inverse()*(p*3.)
func world_point(area:String,p:Vector2,y:float)->Vector3:
 var at=local_point(area,p);return Vector3(at.x,y,at.y)*1.3
func collect_exclusions(node:Node):
 if node is CollisionObject3D and not node is StaticBody3D:excluded.append(node.get_rid())
 for child in node.get_children():collect_exclusions(child)
func collider_info(body:Node)->Dictionary:
 var parents=[];var at=body
 for i in 6:
  if at==null:break
  parents.append(str(at.name));at=at.get_parent()
 var meta={}
 for key:String in ["source_map","source_graphic","original_map_ground","native_bank_cap","source_cell","halo_material"]:
  if body.has_meta(key):meta[key]=var_to_str(body.get_meta(key))
 return {"path":str(body.get_path()),"ancestors":parents,"metadata":meta}
func ray(p:Vector2,mask:int,high:float=80.,low:float=-15.)->Dictionary:
 var query=PhysicsRayQueryParameters3D.create(world_point("east_gate",p,high),world_point("east_gate",p,low),mask);query.exclude=excluded
 var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query)
 if hit.is_empty():return {"hit":false}
 return {"hit":true,"height":hit.position.y/1.3,"collider":collider_info(hit.collider),"normal":[hit.normal.x,hit.normal.y,hit.normal.z]}
func isolate(node:Node,mask:int):
 if node is CollisionObject3D:node.collision_layer=mask;node.collision_mask=0
 for child in node.get_children():isolate(child,mask)
func frame_data(area:String)->Array:
 var frame:Transform2D=Tour.Regions.frame(area);return [frame.x.x,frame.x.y,frame.y.x,frame.y.y,frame.origin.x,frame.origin.y]
func reference(area:String,mask:int,ground:ShaderMaterial):
 var model=Model.new();model.reset(42,{},Tour.Regions.layout(area),false);references[area]=model
 var node=Node3D.new();node.name="ExistingReference_"+area;node.visible=false;root.add_child(node)
 var frame:Transform2D=Tour.Regions.frame("east_gate").inverse()*Tour.Regions.frame(area)
 node.transform=Transform3D(Basis(Vector3(frame.x.x,0,frame.x.y),Vector3.UP,Vector3(frame.y.x,0,frame.y.y)).scaled(Vector3.ONE*1.3),Vector3(frame.origin.x,0,frame.origin.y)*1.3)
 var body=StaticBody3D.new();body.name="ExactReferenceTerrainCollision";var shape=CollisionShape3D.new();shape.shape=model.terrain.collision();body.add_child(shape);node.add_child(body)
 FreyjaArt.build(node,ground.duplicate(),model.terrain,1.3,false);isolate(node,mask)
 var nav=Army.navigation_data(model,true);payloads[area]={"source_frame":frame_data(area),"native":Export.export_nav(area,"existing-reference",nav,INTERFACE_OUT),"scope":"Existing canonical terrain, water support and bridge geometry only; other-goal scenery layout unchanged"}
func run():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(INTERFACE_OUT));phase="OtherOwnerInterfaces"
 var paths=[get_script().resource_path,"scripts/forest/forest_east_host_source_field.gd","scripts/forest/forest_east_host_source_context.gd","scripts/forest/forest_east_host_il_bridge_owner.gd","scripts/forest/forest_freyja_art.gd","scripts/forest/forest_freyja_destination_art.gd","scripts/forest/forest_freyja_terrain.gd","scripts/forest/forest_east_road.gd","scripts/forest/forest_freyja_regions.gd","scripts/forest/forest_world.gd","scripts/forest/forest_model.gd","scripts/forest/forest_falan_tour.gd","scripts/forest/forest_east_region_art.gd","scripts/forest/forest_painterly_surface.gdshader","scripts/forest/crowd/army_runtime.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib",BASE+"Frames/east_gate-field.json",BASE+"Binding Fixture/inputs.json"]
 var base_script:Script=get_script()
 while base_script!=null:paths.append(base_script.resource_path);base_script=base_script.get_base_script()
 var before=Fresh.snapshot(paths);check(Tour.Regions.private_source_context==null,"Interface owner audit starts without private activation")
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-interfaces-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false)
 game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);await open_area("east_gate")
 var original=Army.navigation_data(game.model,true);payloads.east_gate={"source_frame":frame_data("east_gate"),"native":Export.export_nav("east_gate","existing-reference",original,INTERFACE_OUT),"scope":"Actual normal title/Explore World and its genuine Native producer"}
 var field=Field.new();field.setup(read(BASE+"Frames/east_gate-field.json"));IlOwner.prepare_canonical();IlOwner.install_support(field)
 var model=ProbeModel.new();model.terrain=field;var bounds:Rect2=field.mask_bounds();var low=Vector2i((bounds.position/6.).floor());model.navigation_region=Rect2i(low,Vector2i((bounds.end/6.).ceil())-low)
 var current=Army.navigation_data(model,false);current.route_spacing=3.*1.3;var exact=field.native_data();var scale_=Transform3D(Basis.from_scale(Vector3.ONE*1.3),Vector3.ZERO)
 for key:String in ["obstacle_min","obstacle_max"]:current[key]=scale_*exact[key];current["friendly_"+key]=current[key].duplicate()
 for key:String in ["obstacle_min","obstacle_max","friendly_obstacle_min","friendly_obstacle_max"]:current[key].append_array(original[key])
 payloads.private_east_gate={"source_frame":frame_data("east_gate"),"native":Export.export_nav("east_gate","private-current-owner",current,INTERFACE_OUT)}
 var ground:ShaderMaterial
 for node:MeshInstance3D in game.world.find_children("*","MeshInstance3D",true,false):
  if node.material_override is ShaderMaterial and node.material_override.shader.resource_path=="res://scripts/forest/wind_meadow_ground.gdshader":ground=node.material_override;break
 reference("freyja",1<<24,ground);reference("south_gate",1<<25,ground);collect_exclusions(root)
 await physics_frame;await physics_frame
 var rows:Array=read(BASE+"Binding Fixture/inputs.json").outside_interfaces;check(rows.size()==197,"All197 fixed interfaces retained without discovery")
 var normal_native=ClassDB.instantiate("GoemonCrowdRuntime");normal_native.set_navigation(original)
 for i in rows.size():
  var row:Dictionary=rows[i];var a=Vector2(row.cell[0],row.cell[1]);var b=Vector2(row.target[0],row.target[1]);var record=row.duplicate(true);record.index=i;record.samples=[]
  for s in 21:
   var p=a.lerp(b,s/20.);var original_height:float=game.model.terrain._covered_height(local_point("east_gate",p).x,local_point("east_gate",p).y)
   var sample={"t":s/20.,"source":[p.x,p.y],"normal_east":ray(p,1),"freyja":ray(p,1<<24),"south_gate":ray(p,1<<25),"normal_native_height":original_height if is_finite(original_height) else null}
   if s in [0,20]:
    var target=world_point("east_gate",p,original_height);sample.normal_binding_clear=is_finite(original_height)and normal_native.ally_ground_clear(target,.4967896938)
   record.samples.append(sample)
  interface_rows.append(record)
 check(interface_rows.size()==197,"Each fixed interface has both exact endpoints and19 interior owner samples")
 var changed=Fresh.changed(before);check(changed.is_empty(),"Interface owner audit inputs stayed frozen")
 check(Tour.Regions.private_source_context==null,"Interface owner audit leaves the process switch null")
 check(not Host.ready(read("res://build/Other Files/Asset Toolkit/East Gate Region/Village Props/Cliff Audit/Source Context Audit/Prototype/field100-restore.json")),"Interface owner audit leaves default Host unready")
 var report={"checks":checks,"failures":errors,"observations":observations,"exports":payloads,"interfaces":interface_rows,"source_hashes":before,"source_changed":changed,"scope":"Read-only fixed197 endpoint/owner audit. One actual normal East scene plus invisible isolated canonical Freyja/South Gate terrain/water/bridge resources and genuine Native payloads. No other-goal layout, Host, World/Main activation, water datum or route change."}
 var file=FileAccess.open(INTERFACE_OUT+"physical-owner-review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("EAST_OTHER_OWNER_INTERFACES checks=",checks," failures=",errors," interfaces=",interface_rows.size())
 normal_native=null;references.clear();IlOwner.reset();await finish()
