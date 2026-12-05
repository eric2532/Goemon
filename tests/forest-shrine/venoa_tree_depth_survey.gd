extends "res://tests/forest-shrine/venoa_sea_annex_review.gd"
func run():
 if OS.get_cmdline_user_args().has("--height-material-probe"):
  material_probe();return
 OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Tree Depth/Current/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));root.size=Vector2i(1440,900)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-tree-survey-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var layout=Tour.Regions.layout("venoa");layout.seed=90824;Tour.travel(game,layout,{"arrival":Tour.Regions.entry_point("venoa"),"yaw":PI*.5,"velocity":Vector3.ZERO})
 for i in 12:await physics_frame
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();paused=true;game.paused=true
 if OS.get_cmdline_user_args().has("--native-building-preview") or OS.get_cmdline_user_args().has("--freeze-native-height"):
  await native_building_preview();return
 var Owner=load("res://scripts/forest/forest_ruby_region_art.gd");var expected={};var body_counts={};var canopy_counts={};var snapshot=[];var inventory=[];var physical=var_to_bytes(physical_records())
 for row in Owner.catalog().areas.venoa.trees:expected[int(row[2])]=int(expected.get(int(row[2]),0))+1
 for node in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if not node.has_meta("ruby_region_tree"):continue
  var id=int(node.get_meta("ruby_region_tree"));var part=str(node.get_meta("crossgate_tree_part"));var mesh:Mesh=node.multimesh.mesh;var arrays=[];var poses=[];var bounds=[]
  for slot in mesh.get_surface_count():arrays.append(var_to_bytes(mesh.surface_get_arrays(slot)))
  for i in node.multimesh.instance_count:
   var pose:Transform3D=node.multimesh.get_instance_transform(i);poses.append(var_to_str(pose));bounds.append(var_to_str(pose*mesh.get_aabb()))
  snapshot.append([node,node.multimesh,mesh,node.global_transform,var_to_bytes(node.multimesh.buffer),node.material_override,arrays])
  if part=="Body":body_counts[id]=int(body_counts.get(id,0))+node.multimesh.instance_count
  elif part=="Canopy":canopy_counts[id]=int(canopy_counts.get(id,0))+node.multimesh.instance_count
  inventory.append({"source_graphic":id,"part":part,"instances":node.multimesh.instance_count,"mesh_bounds":var_to_str(mesh.get_aabb()),"poses":poses,"local_bounds":bounds})
 check(expected.size()==15 and expected.values().reduce(func(a,b):return a+b,0)==36,"Frozen source36trees/15graphic IDs retained")
 check(body_counts==expected and canopy_counts==expected,"Actual runtime uses36recovered bodies and36volumetric canopies, not26generic tree anchors")
 var entry=game.model.world_point(Tour.Regions.entry_point("venoa"),.15);var views=[]
 for view in [[Vector2(48,-9),Vector2(36,-36)],[Vector2(39,-9),Vector2(57,-45)],[Vector2(15,9),Vector2(-3,0)],[Vector2(0,9),Vector2(-3,0)],[Vector2(-18,36),Vector2(-30,24)],[Vector2(-42,39),Vector2(-30,24)]]:
  var wanted:Vector2=view[0];var point=wanted;var found=false;var candidates=[]
  for z in range(-4,5):
   for x in range(-4,5):candidates.append(wanted+Vector2(x,z)*3.)
  candidates.sort_custom(func(a,b):return a.distance_squared_to(wanted)<b.distance_squared_to(wanted))
  for candidate:Vector2 in candidates:
   var p=game.model.world_point(candidate,.15)
   if game.army_runtime.native.can_reach(p,p,.35) and game.army_runtime.native.can_reach(entry,p,.35):point=candidate;found=true;break
  views.append({"wanted":var_to_str(wanted),"point":var_to_str(point),"native_reachable_from_entry":found});check(found,"Current tree viewpoint has native clearance and reachability from entry")
  if not found:continue
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  var toward:Vector2=view[1];await normal_shot("trees-angle%d"%(frames.size()+1),atan2(-(toward-point).x,-(toward-point).y))
 for row in snapshot:
  check(row[0].multimesh==row[1] and row[1].mesh==row[2] and row[0].global_transform==row[3] and var_to_bytes(row[1].buffer)==row[4] and row[0].material_override==row[5],"Read-only tree owner/geometry/material/instance buffers retained")
  for slot in row[6].size():check(var_to_bytes(row[2].surface_get_arrays(slot))==row[6][slot],"Read-only original tree arrays retained")
 check(var_to_bytes(physical_records())==physical,"All original static collision unchanged")
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"source_trees":36,"source_graphics":15,"expected":expected,"actual_body_counts":body_counts,"actual_canopy_counts":canopy_counts,"inventory":inventory,"views":views,"captures":frames,"changed":false,"scope":"Read-only direct-load Venoa actual tree-owner/depth/proportion survey. Native query reachability/clearance recorded; no normal-input traversal, visual acceptance, FPS or source modification."},"  "));f.close();print("VENOA_TREE_SURVEY checks=",checks," failures=",failures);quit(1 if failures else 0)

func native_building_preview():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/";var active=OS.get_cmdline_user_args().has("--require-active");var porch_regression=OS.get_cmdline_user_args().has("--porch-regression");var eave_regression=OS.get_cmdline_user_args().has("--eave-regression");var shop_dormer=OS.get_cmdline_user_args().has("--shop-dormer-regression");var shop_portals=shop_dormer or OS.get_cmdline_user_args().has("--shop-portal-regression");var shop_structure=shop_portals or OS.get_cmdline_user_args().has("--shop-structure-regression");var shop_regression=shop_structure or OS.get_cmdline_user_args().has("--shop-projection-regression");var regression=shop_regression or porch_regression or OS.get_cmdline_user_args().has("--facade-regression") or eave_regression;OUT_CURRENT=dir+("Shop Dormer Regression/" if shop_dormer else "Shop Portal Regression/" if shop_portals else "Shop Structure Regression/" if shop_structure else "Shop Projection Regression/" if shop_regression else "Porch Regression/" if porch_regression else "Eave Regression/" if eave_regression else "Facade Regression/" if regression else "Active/" if active else "Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 var Fit=load("res://scripts/forest/forest_falan_proportions.gd");var frame:Transform3D=Fit.native_coastal_frame().affine_inverse();var nodes=[];var old={};var prepared={};var placements=[];var other=[];var rows=[];var buildings=0;var walls=0;var physics=var_to_bytes(physical_records());var current={};var frozen={};var material_differences=[]
 if active:
  var report=JSON.parse_string(FileAccess.get_file_as_string(dir+"Diagnostic/review.json"))
  for row in report.geometry:
   var mesh:Mesh=load(dir+"Before/"+row.sample_node+".res");frozen[int(mesh.get_meta("original_graphic"))]=mesh
  check(physics==FileAccess.get_file_as_bytes(dir+"Before/physics.bin"),"Active source retains frozen original static collision")
 for node in game.world.map_features.find_children("*","GeometryInstance3D",true,false):
  if (node is MeshInstance3D and str(node.name).begins_with("BlueCGVillageBuilding_")) or (node is MultiMeshInstance3D and str(node.name).begins_with("NativeVenoaWall_")):
   var actual:Mesh=node.mesh if node is MeshInstance3D else node.multimesh.mesh;current[node]=actual
   var mesh:Mesh=frozen[int(actual.get_meta("original_graphic"))] if active else actual
   if active and int(actual.get_meta("original_graphic")) in [11280,11283,11284]:mesh=load("res://scripts/forest/forest_venoa_buildings.gd").prepare(int(actual.get_meta("original_graphic"))) # Scoped source geometry corrections have independent frozen-original/source-pixel/stair reviews.
   nodes.append(node);old[node]=mesh;placements.append([node,node.global_transform,var_to_bytes(node.multimesh.buffer) if node is MultiMeshInstance3D else PackedByteArray()])
   if not prepared.has(mesh):
    var shape:Mesh=actual if active else Fit.transformed(mesh,frame);prepared[mesh]=shape;var arrays=[];var maximum=0.
    if active:
     var runtime=load("res://scripts/forest/forest_venoa_native_height.gd");check(actual.get_meta("venoa_native_height",false) and runtime.meshes.values().has(actual),"Current playable Venoa uses the scoped cached native mesh")
     for source:Mesh in runtime.meshes:
      if runtime.meshes[source]!=actual:continue
      for slot in source.get_surface_count():check(source.surface_get_material(slot)==actual.surface_get_material(slot),"Live native derivative retains actual unchanged shared source material object")
    for slot in mesh.get_surface_count():
     var a=mesh.surface_get_arrays(slot);var b=shape.surface_get_arrays(slot);var positions=true
     for i in a[Mesh.ARRAY_VERTEX].size():
      var p:Vector3=a[Mesh.ARRAY_VERTEX][i];var q:Vector3=b[Mesh.ARRAY_VERTEX][i];positions=positions and p.x==q.x and p.z==q.z;maximum=maxf(maximum,absf(q.y-p.y*Fit.VERTICAL*.045))
     check(positions and maximum<.00001,"Only explicit city-to-native physical Y frame changes; exact XZ retained")
     for index in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:
      var expected=a[index]
      #11276and11284have independently measured minor-normal UV repairs; keep their original frozen geometry/UV baselines intact.
      if active and index==Mesh.ARRAY_TEX_UV and int(actual.get_meta("original_graphic")) in [11276,11284]:expected=load("res://scripts/forest/forest_venoa_buildings.gd").prepare(int(actual.get_meta("original_graphic"))).surface_get_arrays(slot)[index]
      check(var_to_bytes(expected)==var_to_bytes(b[index]),"Original colour/topology and accepted source UVs retained")
     var before_material=material_signature(mesh.surface_get_material(slot),true);var after_material=material_signature(shape.surface_get_material(slot),true)
     if before_material!=after_material:
      var changed=[]
      for index in mini(before_material.size(),after_material.size()):
       if before_material[index]!=after_material[index]:changed.append([index,var_to_str(before_material[index]).substr(0,240),var_to_str(after_material[index]).substr(0,240)])
      material_differences.append({"node":str(node.name),"slot":slot,"differences":changed})
     check(before_material==after_material,"Accepted source paint/eave material definition retained")
     var normal=frame.basis.inverse().transposed();var error=0.
     for i in a[Mesh.ARRAY_NORMAL].size():error=maxf(error,((normal*a[Mesh.ARRAY_NORMAL][i]).normalized()-b[Mesh.ARRAY_NORMAL][i]).length())
     check(error<.00015,"Actual source normals follow the native height frame within packed precision")
    var name=str(node.name);var path=dir+"Before/"+name+".res"
    if not active and not FileAccess.file_exists(path):check(ResourceSaver.save(mesh,path)==OK,"Freeze actual current accepted geometry/material baseline")
    rows.append({"sample_node":name,"before_bounds":var_to_str(mesh.get_aabb()),"after_bounds":var_to_str(shape.get_aabb()),"height_ratio":Fit.VERTICAL*.045,"surfaces":shape.get_surface_count()})
   if node is MeshInstance3D:buildings+=1
   else:walls+=node.multimesh.instance_count
  elif (node is MeshInstance3D or node is MultiMeshInstance3D) and node.name!="NativeFacadeDetails":
   var mesh:Mesh=node.mesh if node is MeshInstance3D else node.multimesh.mesh
   if mesh==null:continue
   var arrays=[]
   for slot in mesh.get_surface_count():arrays.append(var_to_bytes(mesh.surface_get_arrays(slot)))
   other.append([node,mesh,node.global_transform,node.material_override,var_to_bytes(node.multimesh.buffer) if node is MultiMeshInstance3D else PackedByteArray(),arrays])
 check(buildings==7 and walls==164,"All7existing houses and164source wall placements included")
 if active:
  var records=[]
  for row in other:records.append(scene_record(row[0]))
  records.sort_custom(func(a,b):return bytes_hash(var_to_bytes(a))<bytes_hash(var_to_bytes(b)));check(var_to_bytes(records)==FileAccess.get_file_as_bytes(dir+"Before/other-scenery.bin"),"All unrelated scenery matches the actual frozen original graphical baseline")
  var buildings_owner=load("res://scripts/forest/forest_venoa_buildings.gd")
  for mesh:Mesh in prepared.values():
   if not mesh.has_meta("native_roof_points"):continue
   var points:Array=mesh.get_meta("native_roof_points");var pixels:Array=mesh.get_meta("native_roof_profile");var error=0.
   for i in points.size():error=maxf(error,buildings_owner.project(points[i],mesh.get_meta("native_origin")).distance_to(Vector2(pixels[i][0],pixels[i][1])))
   check(error<.0001,"Actual native roof stations project back to original source pixels")
 if OS.get_cmdline_user_args().has("--freeze-native-height"):
  if FileAccess.file_exists(dir+"Before/physics.bin"):printerr("Preserve original Venoa baseline");quit(1);return
  var file=FileAccess.open(dir+"Before/physics.bin",FileAccess.WRITE);file.store_buffer(physics);file.close()
  var records=[]
  for row in other:records.append(scene_record(row[0]))
  records.sort_custom(func(a,b):return bytes_hash(var_to_bytes(a))<bytes_hash(var_to_bytes(b)));file=FileAccess.open(dir+"Before/other-scenery.bin",FileAccess.WRITE);file.store_buffer(var_to_bytes(records));file.close()
  print("VENOA_HEIGHT_FROZEN other_scenery=",records.size()," shapes=",prepared.size()," checks=",checks," failures=",failures);quit(1 if failures else 0);return
 for view in ([] if regression else [[Vector2(15,9),Vector2(-3,0)],[Vector2(0,9),Vector2(-3,0)],[Vector2(48,-9),Vector2(36,-36)]]):
  var point:Vector2=view[0];var toward:Vector2=view[1];var at=game.model.world_point(point,.15);check(game.army_runtime.native.can_reach(at,at,.35) and game.army_runtime.native.can_reach(game.model.world_point(Tour.Regions.entry_point("venoa"),.15),at,.35),"Original entry-connected camera position retains clearance")
  game.player.position=at;game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=at;game.world.sync(0)
  var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="village-angle%d"%(frames.size()/2+1)
  for node in nodes:
   if node is MeshInstance3D:node.mesh=old[node]
   else:node.multimesh.mesh=old[node]
  await normal_shot(label+"-before",yaw);check(var_to_bytes(physical_records())==physics,"All original collisions retained during before frame")
  for node in nodes:
   if node is MeshInstance3D:node.mesh=prepared[old[node]]
   else:node.multimesh.mesh=prepared[old[node]]
  await normal_shot(label+"-after",yaw);check(var_to_bytes(physical_records())==physics,"All original collisions retained during native frame")
  check(frames[-2].camera==frames[-1].camera and frames[-2].player==frames[-1].player,"Literal normal-camera/player pair")
 for row in placements:
  check(row[0].global_transform==row[1] and (var_to_bytes(row[0].multimesh.buffer)==row[2] if row[0] is MultiMeshInstance3D else true),"Original house/wall source root and instance placement retained")
 for row in other:
  var mesh:Mesh=row[0].mesh if row[0] is MeshInstance3D else row[0].multimesh.mesh;check(mesh==row[1] and row[0].global_transform==row[2] and row[0].material_override==row[3],"All other scenery mesh/root/material owners retained")
  if row[0] is MultiMeshInstance3D:check(var_to_bytes(row[0].multimesh.buffer)==row[4],"All other scenery instance buffers exact")
  for slot in row[5].size():check(var_to_bytes(mesh.surface_get_arrays(slot))==row[5][slot],"All other scenery geometry arrays exact")
 for node in nodes:
  if node is MeshInstance3D:node.mesh=current[node]
  else:node.multimesh.mesh=current[node]
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"active":active,"buildings":buildings,"wall_placements":walls,"unique_shapes":prepared.size(),"material_differences":material_differences,"geometry":rows,"captures":frames,"scope":"Native-height comparison for existing Venoa buildings/walls. Builders use native.045m/pixel stations then stretch to city frame; inverse removes only that stretch. XZ/UV/colour/topology/materials/roots/instance buffers/collision and all other scenery retained. Activation status recorded explicitly. No normal-input/FPS or whole-map acceptance."},"  "));f.close();print("VENOA_NATIVE_HEIGHT checks=",checks," failures=",failures);quit(1 if failures else 0)

func material_signature(material:Material,resolve_defaults:bool=false)->Array:
 if material==null:return []
 var values=[material.get_class(),material.render_priority]
 if material is ShaderMaterial:
  values.append(material.shader.code)
  for uniform in material.shader.get_shader_uniform_list():
   var value=material.get_shader_parameter(uniform.name)
   if resolve_defaults and value==null:value=RenderingServer.shader_get_parameter_default(material.shader.get_rid(),uniform.name)
   if value is Texture2D:value=[value.get_class(),value.resource_path] if not value.resource_path.is_empty() else [value.get_class(),bytes_hash(value.get_image().get_data())]
   elif value is Resource:value=[value.get_class(),value.resource_path]
   values.append([uniform.name,value])
 return values
func scene_record(node:GeometryInstance3D)->Array:
 var mesh:Mesh=node.mesh if node is MeshInstance3D else node.multimesh.mesh;var arrays=[];var materials=[]
 for slot in mesh.get_surface_count():arrays.append(var_to_bytes(mesh.surface_get_arrays(slot)));materials.append(material_signature(mesh.surface_get_material(slot)))
 return [node.get_class(),str(node.name) if not str(node.name).begins_with("@") else "anonymous",node.global_transform,arrays,materials,material_signature(node.material_override),var_to_bytes(node.multimesh.buffer) if node is MultiMeshInstance3D else PackedByteArray()]

func bytes_hash(value:PackedByteArray)->String:
 var context=HashingContext.new();context.start(HashingContext.HASH_SHA256);context.update(value);return context.finish().hex_encode()

func material_probe():
 print("SHADER_DEFAULT_API ",ClassDB.class_has_method("RenderingServer","shader_get_parameter_default"))
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/";var report=JSON.parse_string(FileAccess.get_file_as_string(dir+"Diagnostic/review.json"));var differences=[]
 for row in report.geometry:
  var before:Mesh=load(dir+"Before/"+row.sample_node+".res");var id=int(before.get_meta("original_graphic"));var owner=load("res://scripts/forest/forest_venoa_walls.gd" if id<11276 else "res://scripts/forest/forest_venoa_buildings.gd");var source:Mesh=owner.prepare(id);var actual:Mesh=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(source)
  for slot in before.get_surface_count():
   var a=material_signature(before.surface_get_material(slot),true);var b=material_signature(actual.surface_get_material(slot),true);var changed=[]
   for i in mini(a.size(),b.size()):
    if a[i]!=b[i]:changed.append({"field":i,"before":var_to_str(a[i]).substr(0,220),"after":var_to_str(b[i]).substr(0,220)})
   if not changed.is_empty():differences.append({"graphic":id,"surface":slot,"differences":changed})
   check(actual.surface_get_material(slot)==source.surface_get_material(slot),"Native height derivative keeps actual original source material object")
 var file=FileAccess.open(dir+"material-differences.json",FileAccess.WRITE);file.store_string(JSON.stringify(differences,"  "));file.close();print("MATERIAL_PROBE mismatches=",differences.size()," failures=",failures);quit(1 if failures else 0)
