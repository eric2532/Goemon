extends SceneTree
const Model=preload("res://scripts/forest/forest_east_gate_11080.gd")
const Original=preload("res://scripts/forest/forest_original_map_art.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates/Legacy Gate Pair/preparation.json"
func _initialize():run.call_deferred()
func run():
 Original.load_east();var g:Dictionary=Original.data().graphics["11080"];var row=Model.data();assert(row.source_rgba_sha256==g.rgba_sha256)
 var inputs={}
 for path in [get_script().resource_path,"res://tools/prepare_east_gate_11080.py","res://scripts/forest/forest_east_gate_11080.gd","res://scripts/forest/forest_east_il_gate_parts.gd","res://scripts/forest/forest_east_region_art.gd","res://scripts/forest/forest_falan_interior_furniture.gd","res://scripts/forest/forest_falan_building_shapes.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_stone_fort.gd","res://assets/materials/forest_stone.gdshader"]:inputs[path]=FileAccess.get_sha256(path)
 for name in DirAccess.get_files_at(Model.ROOT):
  if name.get_extension()in["png","json"]:inputs[Model.ROOT+name]=FileAccess.get_sha256(Model.ROOT+name)
 var model=Model.build();var arrays:Array=model.get_meta("east_cpu_arrays");var triangles=0;var edges={}
 for slot in arrays.size():
  var points:PackedVector3Array=arrays[slot][Mesh.ARRAY_VERTEX];triangles+=points.size()/3
  for p:Vector3 in points:assert(p.is_finite())
  if slot not in[0,2,3]:continue
  for i in range(0,points.size(),3):
   if(points[i+1]-points[i]).cross(points[i+2]-points[i]).length_squared()<.000000001:continue
   for j in 3:
    var a=str(Vector3i((points[i+j]*10000.).round()));var b=str(Vector3i((points[i+(j+1)%3]*10000.).round()));var key=a+":"+b if a<b else b+":"+a;edges[key]=edges.get(key,0)+1
 assert(not edges.is_empty());for count_ in edges.values():assert(count_%2==0,"Closed native11080leaf section")
 assert(model.get_surface_count()==9 and model.get_aabb().size.y>3. and model.get_aabb().size.z>1.)
 model.set_meta("native_arched_gate",11080);model.set_meta("source_inputs",inputs);model.set_meta("source_rgba_sha256",g.rgba_sha256)
 var path=Model.ROOT+"11080.res";assert(ResourceSaver.save(model,path,ResourceSaver.FLAG_COMPRESS)==OK);var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
 assert(saved.get_aabb().is_equal_approx(model.get_aabb())and var_to_bytes(saved.get_meta("east_cpu_arrays"))==var_to_bytes(arrays))
 var file=FileAccess.open(OUT,FileAccess.WRITE);file.store_string(JSON.stringify({"checks":5,"failures":0,"serial":11080,"triangles":triangles,"surfaces":model.get_surface_count(),"bounds":var_to_str(model.get_aabb()),"closed_leaf_slots":[0,2,3],"source_hashes":inputs,"resource_sha256":FileAccess.get_sha256(path),"scope":"Original native identity, finite geometry, closed leaf/thickness, exact save/reload; studio and actual map review remain required."},"  "));file.close();print("NATIVE_GATE_11080_PREPARED checks=5 failures=0");quit()
