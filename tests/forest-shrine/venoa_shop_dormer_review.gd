extends "res://tests/forest-shrine/venoa_shop_portal_review.gd"
const DORMER="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/Dormer/"
func run():
 if OS.get_cmdline_user_args().has("--freeze-before"):
  var Native=load("res://scripts/forest/forest_venoa_native_height.gd");var House=load("res://scripts/forest/forest_venoa_buildings.gd");var Finish=load("res://scripts/forest/forest_venoa_facade_details.gd")
  for item in [["house.res",Native.native_mesh(House.prepare(SHOP))],["detail-11284.res",Finish.mesh(SHOP)]]:
   var path=DORMER+"Before/"+item[0];assert(not FileAccess.file_exists(path));assert(ResourceSaver.save(item[1],path)==OK)
  print("SHOP_DORMER_BEFORE_SAVED");quit();return
 if OS.get_cmdline_user_args().has("--shape"):
  var result=dormer_checks();result["checks"]=checks;result["failures"]=failures;save_report(DORMER+"shape.json",result);print("SHOP_DORMER_SHAPE checks=",checks," failures=",failures);quit(1 if failures else 0);return
 await render_dormer()

func plane_triangles(mesh:Mesh,slot:int,point:Vector3,normal:Vector3)->Array:
 var arrays=mesh.surface_get_arrays(slot);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var result=[]
 for i in range(0,vertices.size(),3):
  var a:Vector3=vertices[i];var b:Vector3=vertices[i+1];var c:Vector3=vertices[i+2];var n=(c-a).cross(b-a)
  if n.length_squared()<.0000001 or n.normalized().dot(normal)<.99:continue
  if maxf(absf((a-point).dot(normal)),maxf(absf((b-point).dot(normal)),absf((c-point).dot(normal))))>.002:continue
  result.append([a,b,c])
 return result
func contains_point(triangles:Array,point:Vector3)->bool:
 for triangle in triangles:
  var a:Vector3=triangle[0];var e:Vector3=triangle[1]-a;var f:Vector3=triangle[2]-a;var n=e.cross(f);var v=point-a
  if absf(v.dot(n.normalized()))>.002:continue
  var den=e.dot(e)*f.dot(f)-pow(e.dot(f),2.)
  if absf(den)<.0000001:continue
  var u=(v.dot(e)*f.dot(f)-v.dot(f)*e.dot(f))/den;var w=(v.dot(f)*e.dot(e)-v.dot(e)*e.dot(f))/den
  if minf(u,minf(w,1.-u-w))>=-.001:return true
 return false
func dormer_checks()->Dictionary:
 var result=portal_checks();var House=load("res://scripts/forest/forest_venoa_buildings.gd");var Native=load("res://scripts/forest/forest_venoa_native_height.gd");var Finish=load("res://scripts/forest/forest_venoa_facade_details.gd");var actual:Mesh=Native.native_mesh(House.prepare(SHOP));var before:Mesh=load(DORMER+"Before/house.res")
 for key in ["native_foundation","native_roof_profile","native_roof_points","native_roof_rear","native_roof_quads","native_body_tops","native_eave_surface","native_origin"]:check(var_to_bytes(before.get_meta(key))==var_to_bytes(actual.get_meta(key)),"Accepted main roof/body/foundation data retained exactly")
 for pair in [[before,actual,2],[load(DORMER+"Before/detail-11284.res"),Finish.mesh(SHOP),0],[load(DORMER+"Before/detail-11284.res"),Finish.mesh(SHOP),1]]:
  var x=pair[0].surface_get_arrays(pair[2]);var y=pair[1].surface_get_arrays(pair[2]);var maximum=0.
  for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:check(var_to_bytes(x[channel])==var_to_bytes(y[channel]),"Accepted roof backing/new shop casing and window arrays retained")
  for i in x[Mesh.ARRAY_NORMAL].size():maximum=maxf(maximum,x[Mesh.ARRAY_NORMAL][i].distance_to(y[Mesh.ARRAY_NORMAL][i]))
  check(maximum<.00007 and material_signature(pair[0].surface_get_material(pair[2]),true)==material_signature(pair[1].surface_get_material(pair[2]),true),"Accepted backing/shop detail normals/effective materials preserved")
 var row:Dictionary=House.Data.FORMS[SHOP];var feature:Dictionary=row.dormers[0];var origin=House.v(row.origin);var roof:Array=actual.get_meta("native_roof_quads");var a=House.surface_point(House.v(feature.roof_contacts[0]),roof,origin);var b=House.surface_point(House.v(feature.roof_contacts[1]),roof,origin);var along:Vector3=b-a;var normal=Vector3(-along.z,0,along.x).normalized();var front=[];var attachments=[];var back=House.delta(House.v(feature.rear)-House.v(feature.roof[feature.peak]));var vertices:PackedVector3Array=actual.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var max_vertex_error=0.
 for pixel in feature.roof:
  var p=House.on_plane(House.v(pixel),a,b,origin);front.append(p);attachments.append([House.v(pixel),p])
  for point:Vector3 in [p,p+back]:
   var nearest=INF
   for vertex:Vector3 in vertices:nearest=minf(nearest,vertex.distance_to(point))
   max_vertex_error=maxf(max_vertex_error,nearest)
 check(max_vertex_error<.00005,"Every reviewed front/rear rim point is present on the actual native roof skin")
 var front_faces=plane_triangles(actual,0,a,normal);var contacts=[]
 for point:Vector3 in [a,b]:
  var base=House.roof_base(point,roof);check(point.distance_to(base)<.00001 and contains_point(front_faces,point),"Actual painted front gable meets both original source timber feet on the main roof")
  contacts.append(var_to_str(point))
 var no_native_back=plane_triangles(actual,0,a+back,-normal);var timber_back=plane_triangles(actual,1,a+back,-normal);check(no_native_back.is_empty() and not timber_back.is_empty(),"Dormer rear uses inferred timber geometry rather than reflected fragments of the whole building picture")
 var probe=ArrayMesh.new();probe.set_meta("original_graphic",SHOP);probe.set_meta("source_attachments",attachments);var samples=registration_records(probe,actual);var max_uv_error=0.
 for sample in samples:
  check(not sample.samples.is_empty(),"Actual source rim has native paint backing")
  for value in sample.samples:max_uv_error=maxf(max_uv_error,value.error)
 check(max_uv_error<.0005,"Visible curved rim/front gable preserves its original source paint projection")
 var inventory=[]
 for pair in [["before",before],["active",actual]]:
  var surfaces=[]
  for slot in pair[1].get_surface_count():
   var arrays=pair[1].surface_get_arrays(slot);surfaces.append({"triangles":arrays[Mesh.ARRAY_VERTEX].size()/3,"texture":pair[1].surface_get_material(slot).get_shader_parameter("base_texture").resource_path})
  inventory.append({"state":pair[0],"surfaces":surfaces})
 result["inventory"]=inventory;result["dormer"]={"front_profile":feature.roof,"roof_contacts":feature.roof_contacts,"contact_positions":contacts,"front_normal":var_to_str(normal),"back_roof_offset":var_to_str(back),"max_actual_vertex_error":max_vertex_error,"max_rim_uv_error":max_uv_error,"native_rear_face_triangles":no_native_back.size(),"timber_rear_face_triangles":timber_back.size(),"source_samples":samples};result["scope"]="Actual curved dormer rim, source timber-foot contacts/main-roof support and inferred timber rear; five other houses/five accepted detail caches/main roof/body/stairs/materials retained. Geometry/material result is not visual/FPS/input acceptance.";return result
func render_dormer():
 OUT_CURRENT=DORMER+"Active/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));assert(not FileAccess.file_exists(OUT_CURRENT+"review.json"),"Preserve published/previous portal review; archive an iteration before replacing it");root.size=Vector2i(1440,900)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-portals-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var layout=Tour.Regions.layout("venoa");layout.seed=90824;Tour.travel(game,layout,{"arrival":Tour.Regions.entry_point("venoa"),"yaw":PI*.5,"velocity":Vector3.ZERO})
 for i in 12:await physics_frame
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();paused=true;game.paused=true
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var Native=load("res://scripts/forest/forest_venoa_native_height.gd");var Finish=load("res://scripts/forest/forest_venoa_facade_details.gd");var building:MeshInstance3D=game.world.map_features.find_child("BlueCGVillageBuilding_11284",true,false);var details:MeshInstance3D=building.get_node("NativeFacadeDetails");var actual:Mesh=building.mesh;var old:Mesh=load(DORMER+"Before/house.res");var placement=building.global_transform;var detail_pose=details.transform;var physics=var_to_bytes(physical_records());var snapshots=[];var unrelated=[];var census=[0,0,0]
 check(actual==Native.native_mesh(House.prepare(SHOP)) and details.mesh==Finish.mesh(SHOP) and details.transform==Transform3D.IDENTITY,"Default playable owner activates new shop panels/casings without moving the original root")
 var diagnostics=dormer_checks()
 for node in game.world.map_features.find_children("*","GeometryInstance3D",true,false):
  if node is MeshInstance3D and node.name=="NativeFacadeDetails":
   census[0]+=1
   for frame in node.mesh.get_meta("source_frames"):
    if frame.window:census[1]+=1
    else:census[2]+=1
  if (node is MeshInstance3D or node is MultiMeshInstance3D) and node!=building :
   snapshots.append([node,scene_record(node)])
   if node.name!="NativeFacadeDetails" and not str(node.name).begins_with("BlueCGVillageBuilding_") and not str(node.name).begins_with("NativeVenoaWall_"):unrelated.append(scene_record(node))
 check(census==[6,20,4],"Current village retains six detailed houses with20windows/4doors")
 unrelated.sort_custom(func(a,b):return bytes_hash(var_to_bytes(a))<bytes_hash(var_to_bytes(b)))
 var frozen="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/"
 check(unrelated.size()==1317 and var_to_bytes(unrelated)==FileAccess.get_file_as_bytes(frozen+"other-scenery.bin"),"All1317unrelated scenery records retain frozen pre-facade baseline")
 check(physics==FileAccess.get_file_as_bytes(frozen+"physics.bin"),"Original static physics retain frozen pre-facade baseline")
 var prior=JSON.parse_string(FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/Portal Depth/Active/review.json"));var entry=game.model.world_point(Tour.Regions.entry_point("venoa"),.15);var views=[]
 for i in 3:
  var reference:Dictionary=prior.captures[i*2+1];var position:Vector3=str_to_var(reference.player);check(game.army_runtime.native.can_reach(position,position,.35) and game.army_runtime.native.can_reach(entry,position,.35),"Same source review position retains entry-connected clearance")
  game.player.position=position;game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=position;game.world.sync(0)
  var yaw=float(reference.yaw);var label="dormer-angle%d"%(i+1)
  building.mesh=old;await normal_shot(label+"-before",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during before frame")
  building.mesh=actual;await normal_shot(label+"-after",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during after frame")
  check(frames[-2].camera==frames[-1].camera and frames[-2].player==frames[-1].player,"Literal normal camera/player before-after match")
  check(frames[-1].camera==reference.camera and frames[-1].player==reference.player,"Literal camera/player match to retained structural review")
  views.append({"point":reference.player,"yaw":yaw,"query_reachable":true})
 for snapshot in snapshots:check(scene_record(snapshot[0])==snapshot[1],"Every other current geometry/material/root/instance buffer unchanged")
 check(building.mesh==actual and building.global_transform==placement and details.mesh==Finish.mesh(SHOP) and details.transform==detail_pose,"Active original house and new detail ownership/placement retained")
 diagnostics.merge({"checks":checks,"failures":failures,"captures":frames,"views":views,"census":census,"other_current_records":snapshots.size(),"scope":"Default active Explore shop dormer: reviewed curved rim, source timber-foot contacts on actual main roof, solid underside and inferred timber rear. Accepted casings/windows remain visible in BOTH states. Three literal normal-camera/player pairs also match prior portal views. Main roof/body/stairs/physics/five other houses/five detail caches and1317unrelated frozen records preserved; query reachability is not held-input traversal, unfocused rendering is not foreground FPS/whole-map acceptance."},true)
 save_report(OUT_CURRENT+"review.json",diagnostics);print("SHOP_DORMER_RENDER checks=",checks," failures=",failures);quit(1 if failures else 0)
