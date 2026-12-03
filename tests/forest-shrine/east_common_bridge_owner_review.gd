extends "res://tests/forest-shrine/east_region_review.gd"
## Actual existing bridge geometry only; private projection is removed on exit.
const Field=preload("res://scripts/forest/forest_east_host_source_field.gd")
const Host=preload("res://scripts/forest/forest_east_host_source_context.gd")
const Army=preload("res://scripts/forest/crowd/army_runtime.gd")
const Export=preload("res://tests/forest-shrine/east_host100_scaling_contract.gd")
const Fresh=preload("res://tests/forest-shrine/east_review_sources.gd")
const BASE="res://build/Other Files/Asset Toolkit/East Gate Region/Il Source Completion/Low Source Candidate/Host/Original100 Candidate/Common Source Candidate/GeometryGrade04/"
const BRIDGE_OUT=BASE+"Bridge Owners/"
class ProbeModel extends RefCounted:
 var terrain
 var falan_area="north_coast"
 var falan_floor=0
 var falan_scale=1.3
 var navigation_region=Rect2i(-80,-80,160,160)
var rows=[]
var payloads={}
var owners={}
var source_rows=[]
var saved_bridge:Node3D
var source_mesh:Mesh
var source_shape:ConcavePolygonShape3D
var geometry={}
var tagged=[]
var frame_fields={}
func read(path:String)->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(path))
func source_local(area:String,p:Vector2)->Vector2:return Tour.Regions.frame(area).inverse()*(p*3.)
func source_world(area:String,p:Vector2,height:float)->Vector3:
 var at=source_local(area,p);return Vector3(at.x,height,at.y)*1.3
func mark_owner(node:Node,mask:int):
 if node is CollisionObject3D:
  tagged.append([node,node.collision_layer]);node.collision_layer|=mask
 for child in node.get_children():mark_owner(child,mask)
func restore_tags():
 for row in tagged:
  if is_instance_valid(row[0]):row[0].collision_layer=row[1]
 tagged.clear()
func ray(area:String,p:Vector2,mask:int,top:float=14.,bottom:float=-3.)->Dictionary:
 var query=PhysicsRayQueryParameters3D.create(source_world(area,p,top),source_world(area,p,bottom),mask)
 var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query)
 if hit.is_empty():return {"hit":false}
 return {"hit":true,"height":hit.position.y/1.3,"collider":str(hit.collider.get_path()),"normal":[hit.normal.x,hit.normal.y,hit.normal.z]}
func native_payload(area:String)->Dictionary:
 var original=Army.navigation_data(game.model,true)
 payloads[area]={"actual_original_world":Export.export_nav(area,"actual-original-world",original,BRIDGE_OUT)}
 var actual=ClassDB.instantiate("GoemonCrowdRuntime");actual.set_navigation(original)
 var field=Field.new();field.setup(read(BASE+"Frames/"+area+"-field.json"))
 frame_fields[area]=field
 var model=ProbeModel.new();model.terrain=field
 if area=="east_gate":
  var bounds:Rect2=field.mask_bounds();var low=Vector2i((bounds.position/6.).floor());model.navigation_region=Rect2i(low,Vector2i((bounds.end/6.).ceil())-low)
 var candidate=Army.navigation_data(model,false);candidate.route_spacing=3.*1.3
 var local=field.native_data();var scale_=Transform3D(Basis.from_scale(Vector3.ONE*1.3),Vector3.ZERO)
 for key:String in ["obstacle_min","obstacle_max"]:candidate[key]=scale_*local[key];candidate["friendly_"+key]=candidate[key]
 var proposed=ClassDB.instantiate("GoemonCrowdRuntime");proposed.set_navigation(candidate)
 payloads[area].private_field=Export.export_nav(area,"private-field-no-bridge-owner",candidate,BRIDGE_OUT)
 return {"actual":actual,"private":proposed,"field":field}
func inspect(area:String,candidate:bool=false):
 var bridge=game.world.find_child("IlRiverBridge",true,false)
 var city_bridge=game.world.find_child("FreyjaStoneBridge",true,false)
 var city=game.world.find_child("FalanGateDistrict",true,false)
 if candidate:bridge=game.world.find_child("PrivateExactEastIlBridgeProjection",true,false)
 if bridge!=null:mark_owner(bridge,1<<28)
 if city_bridge!=null:mark_owner(city_bridge,1<<29)
 if city!=null:mark_owner(city,1<<30)
 await physics_frame;await physics_frame
 var bindings=native_payload(area) if not candidate else {}
 var field_body=StaticBody3D.new();field_body.name="IsolatedPrivateFieldCollision";field_body.collision_layer=1<<27;field_body.collision_mask=0;field_body.scale=Vector3.ONE*1.3
 var field_shape=CollisionShape3D.new();field_shape.shape=frame_fields[area].collision();field_body.add_child(field_shape);root.add_child(field_body)
 await physics_frame;await physics_frame
 owners[area+("-exact-master-projection" if candidate else "-original")]={"il_bridge":str(bridge.get_path()) if bridge!=null else null,"city_bridge":str(city_bridge.get_path()) if city_bridge!=null else null,"city_vista":str(city.get_path()) if city!=null else null,"source_frame":var_to_str(Tour.Regions.frame(area)),"bridge_bounds":var_to_str(game.model.terrain.il_bridge_bounds())}
 for row:Dictionary in source_rows:
  if row.area!=area:continue
  var p=Vector2(row.cell[0]+row.offset[0],row.cell[1]+row.offset[1])
  var record={"area":area,"source":[p.x,p.y],"cell":row.cell,"offset":row.offset,"projection_candidate":candidate,"whole_world":ray(area,p,1),"il_owner":ray(area,p,1<<28),"stone_bridge_owner":ray(area,p,1<<29),"city_vista_owner":ray(area,p,1<<30),"owner_at6":ray(area,p,(1<<28)|(1<<29)|(1<<30),6.2,5.7),"private_field_collision":ray(area,p,1<<27),"effective_private_field_plus_owner":ray(area,p,(1<<27)|(1<<28)|(1<<29)|(1<<30))}
  if not candidate:
   record.original_model_height=game.model.surface_height(source_local(area,p).x,source_local(area,p).y)
   var at=source_local(area,p);var high:float=bindings.field._covered_height(at.x,at.y)
   record.private_field_height=high if is_finite(high) else null
   record.actual_native6m=[];record.private_native6m=[]
   for radius:float in [0.,.4967896938]:
    record.actual_native6m.append(bindings.actual.ally_ground_clear(source_world(area,p,6.),radius))
    record.private_native6m.append(bindings.private.ally_ground_clear(source_world(area,p,6.),radius))
  rows.append(record)
 restore_tags()
 field_body.queue_free();await physics_frame
func projection_transform()->Transform3D:
 var frame:Transform2D=Tour.Regions.frame("north_coast").inverse()*Tour.Regions.frame("east_gate")
 return Transform3D(Basis(Vector3(frame.x.x,0,frame.x.y),Vector3.UP,Vector3(frame.y.x,0,frame.y.y)),Vector3(frame.origin.x,0,frame.origin.y))
func run():
 phase="CommonBridgeOwners";root.size=Vector2i(1440,900);root.title="Cross Gate · Existing bridge owners"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BRIDGE_OUT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVIEW+phase))
 var paths=[get_script().resource_path,"scripts/forest/forest_freyja_art.gd","scripts/forest/forest_freyja_terrain.gd","scripts/forest/forest_east_road.gd","scripts/forest/forest_falan_frontier.gd","scripts/forest/forest_falan_fortifications.gd","scripts/forest/crowd/army_runtime.gd","scripts/forest/forest_east_host_source_field.gd","scripts/forest/forest_east_host_source_context.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib",BASE+"Frames/east_gate-field.json",BASE+"Frames/north_coast-field.json",BASE+"Binding Fixture/binding-review.json"]
 var before=Fresh.snapshot(paths);source_rows=read(BASE+"Binding Fixture/binding-review.json").bridge_unresolved
 check(source_rows.size()==218,"All218 earlier bridge-owner questions are retained")
 check(Tour.Regions.private_source_context==null,"Private Host process switch starts null")
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-bridge-owner-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false)
 game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 await open_area("east_gate")
 var bridge:Node3D=game.world.find_child("IlRiverBridge",true,false)
 check(bridge!=null,"Normal East Explore builds the existing whole IlRiverBridge")
 if bridge==null:await finish();return
 saved_bridge=bridge.duplicate();source_mesh=bridge.find_child("ArchivedGrassDeck",true,false).mesh
 source_shape=bridge.find_child("CollisionShape3D",true,false).shape
 var vertices:PackedVector3Array=source_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var faces:PackedVector3Array=source_shape.get_faces()
 var mesh_path=BRIDGE_OUT+"existing-east-il-deck-vertices.bin";var face_path=BRIDGE_OUT+"existing-east-il-collision-faces.bin"
 var mesh_file=FileAccess.open(mesh_path,FileAccess.WRITE);mesh_file.store_buffer(vertices.to_byte_array());mesh_file.close()
 var face_file=FileAccess.open(face_path,FileAccess.WRITE);face_file.store_buffer(faces.to_byte_array());face_file.close()
 geometry={"owner":"forest_freyja_art.gd::il_bridge","vertices":vertices.size(),"collision_face_vertices":faces.size(),"mesh_vertices_sha256":FileAccess.get_sha256(mesh_path),"collision_faces_sha256":FileAccess.get_sha256(face_path),"original_local_transform":var_to_str(bridge.transform),"north_projection_transform":var_to_str(projection_transform()),"deck_vertical_offset_from_original_terrain":.015}
 await inspect("east_gate")
 var at=source_local("east_gate",Vector2(556.5,233));await position_at(source_local("east_gate",Vector2(552,233)))
 await fixed_capture("east-original-il-owner",game.model.world_point(at+Vector2(14,-10))+Vector3.UP*13.,game.model.world_point(at)+Vector3.UP*1.,"Existing normal East IlRiverBridge; original World and Native payload")
 await open_area("north_coast")
 check(game.world.find_child("IlRiverBridge",true,false)==null,"Normal North has no existing IlRiverBridge projection")
 await inspect("north_coast")
 at=source_local("north_coast",Vector2(556.5,233))
 await fixed_capture("north-original-missing-owner",game.model.world_point(at+Vector2(14,-10))+Vector3.UP*13.,game.model.world_point(at)+Vector3.UP*1.,"Original North at matching source bridge before the temporary master projection")
 var valley=game.world.find_child("WindMeadowValley",true,false)
 saved_bridge.name="PrivateExactEastIlBridgeProjection";saved_bridge.transform=projection_transform()*saved_bridge.transform;valley.add_child(saved_bridge)
 var deck:MeshInstance3D=saved_bridge.find_child("ArchivedGrassDeck",true,false)
 check(deck.mesh==source_mesh,"North temporary clone shares the exact original East deck mesh")
 check(saved_bridge.find_child("CollisionShape3D",true,false).shape==source_shape,"North temporary clone shares the exact original East collision shape")
 # World-space terrain paint needs the destination frame; geometry is unchanged.
 for child in valley.get_children():
  if child is MeshInstance3D and child!=saved_bridge and child.material_override is ShaderMaterial:
   deck.material_override=child.material_override;break
 await inspect("north_coast",true)
 await fixed_capture("north-exact-master-projection",game.model.world_point(at+Vector2(14,-10))+Vector3.UP*13.,game.model.world_point(at)+Vector3.UP*1.,"Temporary exact East whole-master projection only; no candidate Native support or Host activation")
 saved_bridge.queue_free();await physics_frame;await physics_frame
 check(Tour.Regions.private_source_context==null,"Host stays unloaded after both real World frames and temporary geometry")
 var changed=Fresh.changed(before);check(changed.is_empty(),"Focused bridge fixture source and product inputs remained frozen")
 check(not Host.ready(read("res://build/Other Files/Asset Toolkit/East Gate Region/Village Props/Cliff Audit/Source Context Audit/Prototype/field100-restore.json")),"Default Host remains unready")
 var report={"checks":checks,"failures":errors,"observations":observations,"owners":owners,"whole_geometry":geometry,"rows":rows,"exports":payloads,"captures":captures,"source_hashes":before,"source_changed":changed,"scope":"One normal title/Explore process and both actual World frames. All218 bridge questions measured against actual geometry and genuine Native payloads. North candidate shares exact East whole-master mesh/collision; no fabricated deck, Native owner, runtime activation, water tier change or player/pet travel acceptance."}
 var file=FileAccess.open(BRIDGE_OUT+"bridge-owner-review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("COMMON_BRIDGE_OWNERS checks=",checks," failures=",errors," original_rows=",source_rows.size()," total_rows=",rows.size())
 await finish()
