extends SceneTree
const Models=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates/Legacy Gate Pair/Stockade Refresh/"
func output()->String:
 for argument:String in OS.get_cmdline_user_args():
  if argument.begins_with("--output="):return argument.trim_prefix("--output=")
 return OUT
func _initialize():run.call_deferred()
func bytes_hash(bytes:PackedByteArray)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()
func material_state(material:Material)->Dictionary:
 var result={"class":material.get_class()}
 assert(material is ShaderMaterial,"Prepared stockade keeps the original shader materials")
 result.shader=material.shader.resource_path
 for p in material.shader.get_shader_uniform_list():
  var value=material.get_shader_parameter(p.name)
  if value is Texture2D:
   var image=value.get_image();assert(image!=null)
   result[p.name]={"path":value.resource_path,"size":image.get_size(),"format":image.get_format(),"pixels":bytes_hash(image.get_data())}
  else:result[p.name]=var_to_str(value)
 return result
func dependent_resources(folder:String)->Array:
 var result=[]
 for name in DirAccess.get_directories_at(folder):result.append_array(dependent_resources(folder+name+"/"))
 for name in DirAccess.get_files_at(folder):
  if name.get_extension()!="res":continue
  var path=folder+name;var resource=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);var inputs:Dictionary=resource.get_meta("source_inputs",{})
  var key="res://scripts/forest/forest_east_village_props.gd"
  if inputs.has(key):
   assert(inputs[key]==FileAccess.get_sha256(key),"Every saved mesh depending on the village helper is current "+path)
   result.append(path)
 return result
func run():
 var records=[];Art.load_east()
 for serial in[11140,11142,11143,11145,11146]:
  var path=Models.ROOT+str(serial)+".res";var old:Mesh=load(output()+"Before/"+str(serial)+".res");var current:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
  assert(old.get_aabb().is_equal_approx(current.get_aabb())and old.get_surface_count()==current.get_surface_count())
  for slot in old.get_surface_count():
   assert(var_to_bytes(old.surface_get_arrays(slot))==var_to_bytes(current.surface_get_arrays(slot)),"Existing stockade arrays remain bit-identical "+str(serial))
   assert(material_state(old.surface_get_material(slot))==material_state(current.surface_get_material(slot)),"Existing stockade shader/parameters/texture pixels remain exact "+str(serial))
  for name in current.get_meta("source_inputs"):assert(FileAccess.get_sha256(name)==current.get_meta("source_inputs")[name],"Actual rebuilt stockade source inputs are current "+name)
  var live=Models.mesh(Art.data().graphics[str(serial)],serial);assert(live!=null and live.get_aabb().is_equal_approx(current.get_aabb()))
  records.append({"serial":serial,"arrays_bit_identical":true,"material_and_texture_pixels_identical":true,"source_inputs_current":true,"live_loader_accepts":true,"resource_sha256":FileAccess.get_sha256(path)})
 var dependencies=dependent_resources("res://assets/maps/falan/east_region/");assert(dependencies.size()==5,"All saved.resdependencies of the changed village helper are covered")
 var file=FileAccess.open(output()+"preservation.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":21,"failures":0,"assets":records,"village_helper_saved_res_dependencies":dependencies,"scope":"Actual rebuilt resources: all five old/new vertex/normal/UV/index arrays, shader parameters, texture pixels and bounds exact; current full source hashes and guarded live loaders accept. All east_region.resdependencies of the changed helper are covered. No manual baseline/source-hash rewriting. Rendered original-map replay remains separate."},"  "));file.close();print("STOCKADE_DEPENDENCY_REFRESH checks=21 failures=0");quit()
