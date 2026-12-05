extends "res://tests/forest-shrine/venoa_shop_facade_review.gd"
const PORTALS="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/Portal Depth/"
func run():
 if OS.get_cmdline_user_args().has("--freeze-before"):
  var House=load("res://scripts/forest/forest_venoa_buildings.gd");var Native=load("res://scripts/forest/forest_venoa_native_height.gd");var Finish=load("res://scripts/forest/forest_venoa_facade_details.gd")
  for pair in [["house.res",Native.native_mesh(House.prepare(SHOP))],["detail-11283.res",Finish.mesh(11283)]]:
   var path=PORTALS+"Before/"+pair[0];assert(not FileAccess.file_exists(path));assert(ResourceSaver.save(pair[1],path)==OK)
  print("SHOP_PORTAL_BEFORE_SAVED");quit();return
 if OS.get_cmdline_user_args().has("--shape"):
  var result=portal_checks();result["checks"]=checks;result["failures"]=failures;save_report(PORTALS+"shape.json",result);print("SHOP_PORTALS_SHAPE checks=",checks," failures=",failures);quit(1 if failures else 0);return
 await render_portals()

func save_report(path:String,report:Dictionary):
 var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
func portal_checks()->Dictionary:
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var Native=load("res://scripts/forest/forest_venoa_native_height.gd");var Finish=load("res://scripts/forest/forest_venoa_facade_details.gd");var actual:Mesh=Native.native_mesh(House.prepare(SHOP));var old:Mesh=load(PORTALS+"Before/house.res");var details:Mesh=Finish.mesh(SHOP)
 structure_checks(actual,old);geometry_checks(details)
 check(actual.surface_get_arrays(2)[Mesh.ARRAY_VERTEX].size()/3==2*(House.Data.FORMS[SHOP].roof.size()-1),"Continuous native roof backing follows every corrected source roof segment")
 var recipe=GDScript.new();recipe.source_code=FileAccess.get_file_as_string(PORTALS+"Before/forest_venoa_buildings.gd.txt");check(recipe.reload()==OK,"Accepted pre-portal house assembler loads")
 for id in [11276,11279,11280,11283,11286]:
  var a:Mesh=Native.native_mesh(recipe.prepare(id));var b:Mesh=Native.native_mesh(House.prepare(id));check(a.get_surface_count()==b.get_surface_count(),"Other house surface counts unchanged")
  for slot in a.get_surface_count():
   check(var_to_bytes(a.surface_get_arrays(slot))==var_to_bytes(b.surface_get_arrays(slot)),"Every other house complete surface arrays remain exact")
   check(material_signature(a.surface_get_material(slot),true)==material_signature(b.surface_get_material(slot),true),"Every other house effective material retained")
 for id in [11276,11279,11280,11283]:
  var path=PORTALS+"Before/detail-11283.res" if id==11283 else "res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Remaining Facades/Before/"+str(id)+".res";var a:Mesh=load(path);var b:Mesh=Finish.mesh(id);check(a.get_surface_count()==b.get_surface_count(),"Four accepted detail cache surface counts retained")
  for slot in b.get_surface_count():
   var x=a.surface_get_arrays(slot);var y=b.surface_get_arrays(slot)
   for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:check(var_to_bytes(x[channel])==var_to_bytes(y[channel]),"Every accepted frame position/UV/colour/topology remains exact")
   var maximum=0.
   for i in x[Mesh.ARRAY_NORMAL].size():maximum=maxf(maximum,x[Mesh.ARRAY_NORMAL][i].distance_to(y[Mesh.ARRAY_NORMAL][i]))
   check(maximum<.00007 and material_signature(a.surface_get_material(slot),true)==material_signature(b.surface_get_material(slot),true),"Accepted frame normals/effective materials retained")
 var rows=registration_records(details,actual);var missing=[];var maximum=0.
 for i in rows.size():
  if rows[i].samples.is_empty():missing.append(i)
  for sample in rows[i].samples:maximum=maxf(maximum,sample.error)
 check(missing.is_empty() and maximum<.0003,"All24source window/frame/door corners have actual source-matched backing")
 var row:Dictionary=House.Data.FORMS[SHOP];var origin=House.v(row.origin);var feet=[]
 for pixel in row.floor:feet.append(House.at_height(House.v(pixel),0.,origin))
 var empty_probe=ArrayMesh.new();var holes=[];var doors=[];var normal=Vector3(-(feet[2]-feet[1]).z,0.,(feet[2]-feet[1]).x).normalized()
 for door in row.doorways:
  var centre=Vector2.ZERO
  for pixel in door.pixels:centre+=House.v(pixel)
  centre/=4.
  for pixel in door.pixels:
   var inside=centre.lerp(House.v(pixel),.55);holes.append([inside,House.on_plane(inside,feet[1],feet[2],origin)])
  var plane=House.door_plane(row,feet,origin,int(door.stair));var bottom=[]
  for pixel in [door.pixels[2],door.pixels[3]]:bottom.append(House.on_plane(House.v(pixel),plane[0],plane[1],origin).y-3.)
  check(minf(bottom[0],bottom[1])>=0. and maxf(bottom[0],bottom[1])<.15,"Original door bases meet unchanged top-stair height with source threshold clearance")
  doors.append({"stair":door.stair,"panel_offset_from_wall":(plane[0]-feet[1]).dot(normal),"base_clearance":bottom})
 empty_probe.set_meta("source_attachments",holes);empty_probe.set_meta("original_graphic",SHOP);var hole_rows=registration_records(empty_probe,actual)
 for sample in hole_rows:check(sample.samples.is_empty(),"Old broad-wall door picture is removed inside the actual portal")
 var box=actual.get_aabb();var trim=details.get_aabb();check(trim.position.x>=box.position.x and trim.position.z>=box.position.z and trim.end.x<=box.end.x and trim.end.z<=box.end.z and trim.end.y<=box.end.y and trim.position.y>=0.,"New frames stay within the original house envelope")
 var inventory=[]
 for pair in [["before-house",old],["active-house",actual],["new-details",details]]:
  var surfaces=[]
  for slot in pair[1].get_surface_count():
   var arrays=pair[1].surface_get_arrays(slot);var indices=arrays[Mesh.ARRAY_INDEX];surfaces.append({"triangles":(indices.size() if indices!=null and indices.size()>0 else arrays[Mesh.ARRAY_VERTEX].size())/3,"texture":pair[1].surface_get_material(slot).get_shader_parameter("base_texture").resource_path})
  inventory.append({"state":pair[0],"surfaces":surfaces})
 return {"inventory":inventory,"registration":rows,"missing":missing,"max_uv_error":maximum,"doorways":doors,"hole_samples":hole_rows,"scope":"Source-measured4windows/2deep timber casings and solid6cmdoor leaves; original roof/stairs/foundation/bounds preserved. Five other houses and four accepted facade caches retained. Geometry/material verification uses the backend recorded in the run log; it is not captured visual/FPS/input acceptance."}
func render_portals():
 OUT_CURRENT=PORTALS+"Active/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));assert(not FileAccess.file_exists(OUT_CURRENT+"review.json"),"Preserve published/previous portal review; archive an iteration before replacing it");root.size=Vector2i(1440,900)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-portals-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var layout=Tour.Regions.layout("venoa");layout.seed=90824;Tour.travel(game,layout,{"arrival":Tour.Regions.entry_point("venoa"),"yaw":PI*.5,"velocity":Vector3.ZERO})
 for i in 12:await physics_frame
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();paused=true;game.paused=true
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var Native=load("res://scripts/forest/forest_venoa_native_height.gd");var Finish=load("res://scripts/forest/forest_venoa_facade_details.gd");var building:MeshInstance3D=game.world.map_features.find_child("BlueCGVillageBuilding_11284",true,false);var details:MeshInstance3D=building.get_node("NativeFacadeDetails");var actual:Mesh=building.mesh;var old:Mesh=load(PORTALS+"Before/house.res");var placement=building.global_transform;var detail_pose=details.transform;var physics=var_to_bytes(physical_records());var snapshots=[];var unrelated=[];var census=[0,0,0]
 check(actual==Native.native_mesh(House.prepare(SHOP)) and details.mesh==Finish.mesh(SHOP) and details.transform==Transform3D.IDENTITY,"Default playable owner activates new shop panels/casings without moving the original root")
 var diagnostics=portal_checks()
 for node in game.world.map_features.find_children("*","GeometryInstance3D",true,false):
  if node is MeshInstance3D and node.name=="NativeFacadeDetails":
   census[0]+=1
   for frame in node.mesh.get_meta("source_frames"):
    if frame.window:census[1]+=1
    else:census[2]+=1
  if (node is MeshInstance3D or node is MultiMeshInstance3D) and node!=building and node!=details:
   snapshots.append([node,scene_record(node)])
   if node.name!="NativeFacadeDetails" and not str(node.name).begins_with("BlueCGVillageBuilding_") and not str(node.name).begins_with("NativeVenoaWall_"):unrelated.append(scene_record(node))
 check(census==[6,20,4],"Current village retains six detailed houses with20windows/4doors")
 unrelated.sort_custom(func(a,b):return bytes_hash(var_to_bytes(a))<bytes_hash(var_to_bytes(b)))
 var frozen="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/"
 check(unrelated.size()==1317 and var_to_bytes(unrelated)==FileAccess.get_file_as_bytes(frozen+"other-scenery.bin"),"All1317unrelated scenery records retain frozen pre-facade baseline")
 check(physics==FileAccess.get_file_as_bytes(frozen+"physics.bin"),"Original static physics retain frozen pre-facade baseline")
 var prior=JSON.parse_string(FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/Structure Active/review.json"));var entry=game.model.world_point(Tour.Regions.entry_point("venoa"),.15);var views=[]
 for i in 3:
  var reference:Dictionary=prior.captures[i*2+1];var position:Vector3=str_to_var(reference.player);check(game.army_runtime.native.can_reach(position,position,.35) and game.army_runtime.native.can_reach(entry,position,.35),"Same source review position retains entry-connected clearance")
  game.player.position=position;game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=position;game.world.sync(0)
  var yaw=float(reference.yaw);var label="portal-angle%d"%(i+1)
  building.mesh=old;details.hide();await normal_shot(label+"-before",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during before frame")
  building.mesh=actual;details.show();await normal_shot(label+"-after",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during after frame")
  check(frames[-2].camera==frames[-1].camera and frames[-2].player==frames[-1].player,"Literal normal camera/player before-after match")
  check(frames[-1].camera==reference.camera and frames[-1].player==reference.player,"Literal camera/player match to retained structural review")
  views.append({"point":reference.player,"yaw":yaw,"query_reachable":true})
 for snapshot in snapshots:check(scene_record(snapshot[0])==snapshot[1],"Every other current geometry/material/root/instance buffer unchanged")
 check(building.mesh==actual and building.global_transform==placement and details.mesh==Finish.mesh(SHOP) and details.transform==detail_pose,"Active original house and new detail ownership/placement retained")
 diagnostics.merge({"checks":checks,"failures":failures,"captures":frames,"views":views,"census":census,"other_current_records":snapshots.size(),"scope":"Default active Explore shop:4source-contour windows/2deep timber casings/solid leaves; three literal same-player/camera pairs and continuity with structural review. Original roof/stairs/physics/1317unrelated frozen records and accepted other house/detail assets preserved. Query reachability is not held-input traversal. Unfocused rendering is not FPS/whole-map acceptance."},true)
 save_report(OUT_CURRENT+"review.json",diagnostics);print("SHOP_PORTALS_RENDER checks=",checks," failures=",failures);quit(1 if failures else 0)


func structure_checks(actual:Mesh,old:Mesh):
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var row:Dictionary=House.Data.FORMS[SHOP];var origin=House.v(row.origin)
 check(actual.get_meta("native_foundation")==old.get_meta("native_foundation"),"Original source foundation unchanged")
 check(actual.get_meta("native_roof_profile")==[[2,353],[21,340],[44,327],[62,326],[83,330],[99,346],[119,380],[145,425],[164,455],[182,472]],"Reviewed source rim replaces the old contour that crossed visible upper-window art")
 var a:Array=old.get_meta("native_roof_points");var b:Array=actual.get_meta("native_roof_points")
 for i in 4:check(a[i]==b[i],"Original first four roof stations retained")
 check(a[-1]==b[-1] and actual.get_meta("native_roof_rear")==old.get_meta("native_roof_rear"),"Original eave endpoint/ridge depth retained")
 var error=0.
 for i in b.size():error=maxf(error,House.project(b[i],origin).distance_to(House.v(row.roof[i])))
 check(error<.0001,"Every actual corrected roof station reprojects to its reviewed source rim pixel")
 var box=actual.get_aabb();var prior=old.get_aabb();check(absf(box.position.x-prior.position.x)<.00001 and absf(box.position.z-prior.position.z)<.00001 and absf(box.end.x-prior.end.x)<.00001 and absf(box.end.z-prior.end.z)<.00001,"Entire original house XZ footprint retained")
 check(var_to_bytes(actual.get_meta("native_body_tops"))==var_to_bytes(old.get_meta("native_body_tops")),"Original body wall/eave plane retained despite the corrected upper roof curve")
 check(actual.get_surface_count()==3,"One shared native roof backing surface added")
 for slot in old.get_surface_count():check(material_signature(old.surface_get_material(slot),true)==material_signature(actual.surface_get_material(slot),true),"Original house materials retained")
 var vertices:PackedVector3Array=actual.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var maximum=0.
 for stair in row.stairs:
  var aa=House.at_height(House.v(stair[0]),3.,origin);var bb=House.at_height(House.v(stair[1]),3.,origin);var cc=House.at_height(House.v(stair[2]),0.,origin);var dd=House.at_height(House.v(stair[3]),0.,origin)
  for step in 8:
   var t=step/8.;var next=(step+1)/8.;var height=3.*(1.-t)
   var points=[aa.lerp(dd,t),bb.lerp(cc,t),bb.lerp(cc,next),aa.lerp(dd,next)]
   for point:Vector3 in points:
    point.y=height;var nearest=INF
    for vertex:Vector3 in vertices:nearest=minf(nearest,point.distance_to(vertex))
    maximum=maxf(maximum,nearest)
   for point:Vector3 in [points[2],points[3]]:
    point.y=height-3./8.;var nearest=INF
    for vertex:Vector3 in vertices:nearest=minf(nearest,point.distance_to(vertex))
    maximum=maxf(maximum,nearest)
 check(maximum<.00001,"Every original stair tread/riser vertex retains its actual source position")
 print("SHOP_STRUCTURE_STAIR_MAX_ERROR ",maximum)
