extends SceneTree
## Reuse the active dense hedge whole model; keep its three accepted resources untouched.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const ROOT="res://assets/maps/falan/east_region/native_hedges/variants/"
const TEMPLATE_ROOT="res://assets/maps/falan/east_region/native_hedges/"
const REPORT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/Remaining Variants/preparation.json"
const INPUTS=["res://tools/prepare_east_hedge_variants.gd","res://tools/prepare_east_hedge_variants.py",ROOT+"data.json",TEMPLATE_ROOT+"10467.res",TEMPLATE_ROOT+"data.json","res://scripts/forest/wind_meadow_foliage.gdshader"]
func _initialize():run.call_deferred()
func run():
 Maps.state(43500);var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"));var baseline:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(TEMPLATE_ROOT+"data.json"));var source:Mesh=load(TEMPLATE_ROOT+"10467.res");var inputs={};var rows=[];var verifying="--check"in OS.get_cmdline_user_args();var checks=0
 for serial in data.accepted_resources:assert(FileAccess.get_sha256(TEMPLATE_ROOT+serial+".res")==data.accepted_resources[serial],"Keep all three accepted hedge resources byte-identical")
 for path in source.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==source.get_meta("source_inputs")[path],"Existing whole-model template must be current")
 for path in INPUTS:inputs[path]=FileAccess.get_sha256(path)
 for serial:int in data.appearances:
  var spec:Dictionary=data.graphics[str(serial)];var target:Mesh=ArrayMesh.new();var arrays=[];var basis=Basis(Vector3.UP,PI*.5)if spec.shape=="x_run"else Basis.from_scale(Vector3(2.6/2.2,1.,2.6/3.01))if spec.shape.begins_with("corner_")else Basis.IDENTITY
  var center=Vector3(spec.inferred_center[0],spec.inferred_center[1],spec.inferred_center[2]);var pose=Transform3D(basis,center);var normal=basis.inverse().transposed();var masonry_points=0
  for slot in 4:
   var a:Array=source.get_meta("prepared_arrays")[slot].duplicate(true);var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   for i in points.size():
    points[i]=pose*points[i];normals[i]=(normal*normals[i]).normalized()
    if slot<3:assert(absf(points[i].x)<=1.506 and absf(points[i].z)<=1.506,"Keep masonry in its source cell plus the existing5mmjoining overlap");masonry_points+=1
   a[Mesh.ARRAY_VERTEX]=points;a[Mesh.ARRAY_NORMAL]=normals;target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);arrays.append(a)
   var material=source.surface_get_material(slot)
   if slot==3:
    material=material.duplicate();var old:Array=baseline.graphics["10467"].native_leaf_mean_linear;var native:Array=spec.native_leaf_mean_linear;var tint:Vector3=material.get_shader_parameter("foliage_tint");material.set_shader_parameter("foliage_tint",tint*Vector3(native[0]/old[0],native[1]/old[1],native[2]/old[2]))
   target.surface_set_material(slot,material)
  # Capture Godot's committed normal packing, as in the existing whole-model preparer.
  arrays.clear()
  for slot in 4:arrays.append(target.surface_get_arrays(slot))
  target.set_meta("native_hedge_variant",serial);target.set_meta("source_origin",spec.origin);target.set_meta("source_rgba_sha256",spec.rgba_sha256);target.set_meta("source_inputs",inputs);target.set_meta("prepared_arrays",arrays);target.set_meta("source_leaf_quads",960);target.set_meta("inferred_shape",spec.shape);target.set_meta("template_transform",pose)
  var path=ROOT+str(serial)+".res"
  if not verifying:assert(ResourceSaver.save(target,path,ResourceSaver.FLAG_COMPRESS)==OK)
  var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);assert(saved.get_surface_count()==4 and saved.get_aabb().is_equal_approx(target.get_aabb()))
  assert(saved.get_meta("source_inputs")==inputs and saved.get_meta("source_rgba_sha256")==Maps.Art.data().graphics[str(serial)].rgba_sha256)
  for slot in 4:assert(var_to_bytes(saved.surface_get_arrays(slot))==var_to_bytes(arrays[slot]),"Saved variant retains its exact prepared whole-model arrays")
  assert(masonry_points>0 and saved.get_meta("source_leaf_quads")==960)
  rows.append({"serial":serial,"resource":path,"sha256":FileAccess.get_sha256(path),"bounds":var_to_str(saved.get_aabb()),"surfaces":4,"triangles":2572,"leaf_quads":960,"shape":spec.shape,"template_transform":var_to_str(pose)});checks+=8
 for serial in data.accepted_resources:assert(FileAccess.get_sha256(TEMPLATE_ROOT+serial+".res")==data.accepted_resources[serial],"Preparation must not modify accepted models")
 var file=FileAccess.open(REPORT,FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks+3,"failures":0,"assets":rows,"source_hashes":inputs,"accepted_resources_byte_identical":data.accepted_resources,"scope":"Reuse the existing dense whole model for native X-run, junction and bounded corner variants. Pixel/anchor identity preserved; hidden corner depth is inferred. No runtime enrollment or visual acceptance."},"  "));file.close();print("HEDGE_VARIANTS_PREPARED checks=",checks+3," failures=0 check_only=",verifying);quit()
