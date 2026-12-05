extends "res://tests/forest-shrine/venoa_facade_details_review.gd"
const SHOP=11284
const SOURCE_FRAMES=[
 {"face":"left","pixels":[Vector2(121,410),Vector2(145,426),Vector2(145,460),Vector2(121,444)]},
 {"face":"right","pixels":[Vector2(282,374),Vector2(303,358),Vector2(303,449),Vector2(282,465)]},
 {"face":"right","pixels":[Vector2(478,230),Vector2(499,214),Vector2(499,310),Vector2(478,326)]}]
func probe_mesh()->Mesh:
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var row:Dictionary=House.Data.FORMS[SHOP];var origin=House.v(row.origin);var feet=[];var attachments=[]
 for pixel in row.floor:feet.append(House.at_height(House.v(pixel),0.,origin))
 for spec in SOURCE_FRAMES:
  var line=[feet[0],feet[1]] if spec.face=="left" else [feet[1],feet[2]]
  for pixel in spec.pixels:attachments.append([pixel,House.on_plane(pixel,line[0],line[1],origin)])
 var mesh=ArrayMesh.new();mesh.set_meta("original_graphic",SHOP);mesh.set_meta("source_attachments",attachments);return mesh
func run():
 if OS.get_cmdline_user_args().has("--structure-shape"):
  shape_structure();return
 if OS.get_cmdline_user_args().has("--freeze-projection-mesh"):
  var path="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/projection-native.res";assert(not FileAccess.file_exists(path));var native=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(load("res://scripts/forest/forest_venoa_buildings.gd").prepare(SHOP));assert(ResourceSaver.save(native,path)==OK);print("SHOP_PROJECTION_BASELINE_SAVED");quit();return
 if OS.get_cmdline_user_args().has("--render-projection") or OS.get_cmdline_user_args().has("--render-structure"):
  await render_projection();return
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var Native=load("res://scripts/forest/forest_venoa_native_height.gd");var actual=Native.native_mesh(House.prepare(SHOP));var frozen=Native.native_mesh(load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/BlueCGVillageBuilding_11284.res"));var probe=probe_mesh();var a=registration_records(probe,frozen);var b=registration_records(probe,actual);var before_error=0.;var after_error=0.;var missing=[]
 for row in a:
  for sample in row.samples:before_error=maxf(before_error,sample.error)
 for i in b.size():
  if b[i].samples.is_empty():missing.append(i)
  else:
   for sample in b[i].samples:after_error=maxf(after_error,sample.error)
 check(before_error>50. and after_error<.0003,"Measured minor-normal projection correction restores actual existing facade UVs")
 for slot in actual.get_surface_count():
  var x=frozen.surface_get_arrays(slot);var y=actual.surface_get_arrays(slot)
  for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:check(var_to_bytes(x[channel])==var_to_bytes(y[channel]),"Projection-only repair retains exact source geometry/normals/topology/other attributes")
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/projection-probe.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures,"before_max_uv_error":before_error,"after_max_uv_error":after_error,"missing_after":missing,"before":a,"after":b,"bounds":var_to_str(actual.get_aabb()),"scope":"Actual frozen/native 11284 mesh UV probe. Missing backing is tracked separately from source reflection; no rendered or whole-house acceptance."},"  "));file.close();print("VENOA_SHOP_PROJECTION checks=",checks," failures=",failures," uv_before=",before_error," uv_after=",after_error," missing=",missing);quit(1 if failures else 0)

func render_projection():
 var structure=OS.get_cmdline_user_args().has("--render-structure")
 OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/"+("Structure Active/" if structure else "Projection Active/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));root.size=Vector2i(1440,900)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-shop-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var layout=Tour.Regions.layout("venoa");layout.seed=90824;Tour.travel(game,layout,{"arrival":Tour.Regions.entry_point("venoa"),"yaw":PI*.5,"velocity":Vector3.ZERO})
 for i in 12:await physics_frame
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();paused=true;game.paused=true
 var Native=load("res://scripts/forest/forest_venoa_native_height.gd");var House=load("res://scripts/forest/forest_venoa_buildings.gd");var building:MeshInstance3D=game.world.map_features.find_child("BlueCGVillageBuilding_11284",true,false);var actual:Mesh=building.mesh;var old:Mesh=load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/projection-native.res") if structure else Native.native_mesh(load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/BlueCGVillageBuilding_11284.res"));var expected=Native.native_mesh(House.prepare(SHOP));var physics=var_to_bytes(physical_records());var snapshots=[];var unrelated=[];var placement=building.global_transform
 check(actual==expected,"Default playable house uses corrected source projection")
 if structure:structure_checks(actual,old)
 else:
  for slot in actual.get_surface_count():
   var a=old.surface_get_arrays(slot);var b=actual.surface_get_arrays(slot)
   for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:check(var_to_bytes(a[channel])==var_to_bytes(b[channel]),"UV-only repair retains exact geometry and other vertex attributes")
   check(material_signature(old.surface_get_material(slot),true)==material_signature(actual.surface_get_material(slot),true),"Original house effective materials retained")
 for node in game.world.map_features.find_children("*","GeometryInstance3D",true,false):
  if (node is MeshInstance3D or node is MultiMeshInstance3D) and node!=building:
   snapshots.append([node,scene_record(node)])
   if node.name!="NativeFacadeDetails" and not str(node.name).begins_with("BlueCGVillageBuilding_") and not str(node.name).begins_with("NativeVenoaWall_"):unrelated.append(scene_record(node))
 unrelated.sort_custom(func(a,b):return bytes_hash(var_to_bytes(a))<bytes_hash(var_to_bytes(b)))
 var frozen="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/"
 check(unrelated.size()==1317 and var_to_bytes(unrelated)==FileAccess.get_file_as_bytes(frozen+"other-scenery.bin"),"All1317unrelated records retain their frozen baseline")
 check(physics==FileAccess.get_file_as_bytes(frozen+"physics.bin"),"All original static collision retains frozen baseline")
 var probe=probe_mesh();var rows=registration_records(probe,actual);var missing=[];var maximum=0.
 for i in rows.size():
  if rows[i].samples.is_empty():missing.append(i)
  for sample in rows[i].samples:maximum=maxf(maximum,sample.error)
 check(missing==([] if structure else [0,1,4,5,8,9]) and maximum<.0003,"Every sampled facade corner has source-matched actual backing" if structure else "Projection repair is distinct from six known missing upper backing anchors")
 var row:Dictionary=House.Data.FORMS[SHOP];var origin=House.v(row.origin);var feet=[]
 for pixel in row.floor:feet.append(House.at_height(House.v(pixel),0.,origin))
 var entry=game.model.world_point(Tour.Regions.entry_point("venoa"),.15);var views=[]
 for spec in [[0,Vector2(13,0)],[1,Vector2(13,-5)],[2,Vector2(13,4)]]:
  var frame=SOURCE_FRAMES[spec[0]];var edge=[feet[0],feet[1]] if frame.face=="left" else [feet[1],feet[2]];var along:Vector3=edge[1]-edge[0];var normal:Vector3=building.global_basis*Vector3(-along.z,0,along.x).normalized();normal=normal.normalized();var tangent=Vector3.UP.cross(normal);var target=Vector3.ZERO
  for pixel in frame.pixels:target+=building.global_transform*House.on_plane(pixel,edge[0],edge[1],origin)
  target/=4.;var offset:Vector2=spec[1];var wanted_world=target+normal*offset.x+tangent*offset.y;var wanted=Vector2(wanted_world.x,wanted_world.z)/game.model.falan_scale;var candidates=[];var found=false;var point=wanted
  for z in range(-4,5):
   for x in range(-4,5):candidates.append((wanted/3.).round()*3.+Vector2(x,z)*3.)
  candidates.sort_custom(func(a,b):return a.distance_squared_to(wanted)<b.distance_squared_to(wanted))
  for candidate:Vector2 in candidates:
   var at=game.model.world_point(candidate,.15)
   if game.army_runtime.native.can_reach(at,at,.35) and game.army_runtime.native.can_reach(entry,at,.35):point=candidate;found=true;break
  check(found,"Shop view has native clearance and reachability from original entry");views.append({"point":var_to_str(point),"wanted":var_to_str(wanted),"found":found})
  if not found:continue
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  var toward=Vector2(target.x,target.z)/game.model.falan_scale;var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="shop-angle%d"%(frames.size()/2+1)
  building.mesh=old;await normal_shot(label+"-before",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during before frame")
  building.mesh=actual;await normal_shot(label+"-after",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during after frame")
  check(frames[-2].camera==frames[-1].camera and frames[-2].player==frames[-1].player,"Literal normal camera/player matched")
 check(building.global_transform==placement,"Original house root unchanged")
 for snapshot in snapshots:check(scene_record(snapshot[0])==snapshot[1],"Every other current house/wall/detail/prop record unchanged")
 var file=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures,"captures":frames,"views":views,"unchanged_other_records":snapshots.size(),"missing_backing_anchors":missing,"uv_max_error":maximum,"structure":structure,"placement":var_to_str(placement),"model_scale":game.model.falan_scale,"roof_quads":var_to_str(actual.get_meta("native_roof_quads")),"scope":"11284structure candidate from source cap contours/inset end-gable/native roof backing; no new frames active; stair/door contact still pending. Old projection mesh compared with active source, all other records/collision exact. Query reachability is not held-input traversal; unfocused captures are not FPS evidence." if structure else "Active source projection-only11284repair; all geometry/materials/collision unchanged. Missing backing remains pending. Query reachability is not held-input traversal; unfocused captures are not FPS evidence."},"  "));file.close();print("VENOA_SHOP_PROJECTION_RENDER checks=",checks," failures=",failures);quit(1 if failures else 0)

func structure_checks(actual:Mesh,old:Mesh):
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var row:Dictionary=House.Data.FORMS[SHOP];var origin=House.v(row.origin)
 check(actual.get_meta("native_foundation")==old.get_meta("native_foundation"),"Original source foundation unchanged")
 check(actual.get_meta("native_roof_profile")==old.get_meta("native_roof_profile"),"Original main roof source stations unchanged")
 var a:Array=old.get_meta("native_roof_points");var b:Array=actual.get_meta("native_roof_points")
 check(var_to_bytes(a)==var_to_bytes(b) and actual.get_meta("native_roof_rear")==old.get_meta("native_roof_rear"),"Main roof source depth and physical stations retained")
 check(actual.get_aabb().is_equal_approx(old.get_aabb()),"Entire original house footprint/height envelope unchanged")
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

func shape_structure():
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var Native=load("res://scripts/forest/forest_venoa_native_height.gd");var old:Mesh=load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/projection-native.res");var actual:Mesh=Native.native_mesh(House.prepare(SHOP));structure_checks(actual,old)
 var recipe=GDScript.new();recipe.source_code=FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/forest_venoa_buildings.gd.projection-stage.txt");check(recipe.reload()==OK,"Archived accepted assembler compiles for unchanged-house comparison")
 for id in [11276,11279,11280,11283,11286]:
  var before:Mesh=Native.native_mesh(recipe.prepare(id));var after:Mesh=Native.native_mesh(House.prepare(id));check(before.get_surface_count()==after.get_surface_count(),"Other accepted house surface count unchanged")
  for slot in before.get_surface_count():
   var a=before.surface_get_arrays(slot);var b=after.surface_get_arrays(slot)
   for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]:check(var_to_bytes(a[channel])==var_to_bytes(b[channel]),"Every other house vertex/normal/UV/colour/topology attribute stays exact")
   check(material_signature(before.surface_get_material(slot),true)==material_signature(after.surface_get_material(slot),true),"Other accepted house effective materials unchanged")
 var samples=registration_records(probe_mesh(),actual);var maximum=0.
 for sample in samples:
  check(not sample.samples.is_empty(),"All12original facade corners backed by actual wall geometry")
  for point in sample.samples:maximum=maxf(maximum,point.error)
 check(maximum<.0003,"Actual source paint matches every facade corner")
 var inventory=[]
 for state in [["before",old],["active",actual]]:
  var surfaces=[]
  for slot in state[1].get_surface_count():
   var a=state[1].surface_get_arrays(slot);var indices=a[Mesh.ARRAY_INDEX];surfaces.append({"triangles":(indices.size() if indices!=null and not indices.is_empty() else a[Mesh.ARRAY_VERTEX].size())/3,"texture":state[1].surface_get_material(slot).get_shader_parameter("base_texture").resource_path})
  inventory.append({"state":state[0],"surfaces":surfaces})
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/House 11284 Shop/structure-shape.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures,"inventory":inventory,"samples":samples,"max_uv_error":maximum,"scope":"Headless source geometry guard:11284original roof/foundation/bounds/stairs/materials retained;12facade corners backed; five other house assemblies match archived accepted source exactly. Geometry inventory is not FPS evidence."},"  "));file.close();print("SHOP_STRUCTURE_SHAPE checks=",checks," failures=",failures," max_uv_error=",maximum);quit(1 if failures else 0)
