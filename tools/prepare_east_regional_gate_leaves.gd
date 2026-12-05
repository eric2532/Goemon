extends SceneTree
const Gates=preload("res://scripts/forest/forest_east_il_gate_parts.gd")
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Gate Leaves/"
var checks=0
func verify(ok:bool,message:String):
 checks+=1
 assert(ok,message)
func _initialize():run.call_deferred()
func run():
 Maps.state(43600);var hashes={};var records=[]
 for path in [get_script().resource_path,"res://tools/prepare_east_regional_gate_leaves.py","res://scripts/forest/forest_east_il_gate_parts.gd","res://scripts/forest/forest_east_region_art.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_falan_interior_furniture.gd","res://scripts/forest/forest_falan_building_shapes.gd","res://scripts/forest/forest_stone_fort.gd","res://assets/materials/forest_stone.gdshader"]:hashes[path]=FileAccess.get_sha256(path)
 for name in DirAccess.get_files_at(Gates.ROOT):
  if name.get_extension()in["json","png"]:hashes[Gates.ROOT+name]=FileAccess.get_sha256(Gates.ROOT+name)
 for serial in [11077,11078]:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var spec:Dictionary=Gates.data().graphics[str(serial)];var mesh=Gates.mesh(serial)
  verify(g.rgba_sha256==spec.native_rgba_sha256 and g.origin==spec.origin and g.footprint==spec.footprint,"Intact original native gate identity")
  verify(mesh.get_surface_count()==9 and mesh.get_aabb().size.y>5. and mesh.get_aabb().size.y<7.5,"Original-owner gate frame and separate surfaces")
  var arrays:Array=mesh.get_meta("east_cpu_arrays");var finite=true;var triangles=0;var edges={}
  for slot in arrays.size():
   var points:PackedVector3Array=arrays[slot][Mesh.ARRAY_VERTEX];triangles+=points.size()/3
   for point:Vector3 in points:finite=finite and point.is_finite()
   if slot not in [0,2,3]:continue
   for i in range(0,points.size(),3):
    if(points[i+1]-points[i]).cross(points[i+2]-points[i]).length_squared()<.000000001:continue
    for j in 3:
     var a=str(Vector3i((points[i+j]*10000.).round()));var b=str(Vector3i((points[i+(j+1)%3]*10000.).round()));var key=a+":"+b if a<b else b+":"+a;edges[key]=int(edges.get(key,0))+1
  verify(finite,"Finite gate geometry");var closed=true
  for count_ in edges.values():closed=closed and count_%2==0
  verify(closed and not edges.is_empty(),"Closed leaf front/reverse/rim physical section")
  mesh.set_meta("native_regional_gate_leaf",serial);mesh.set_meta("source_rgba_sha256",g.rgba_sha256);mesh.set_meta("source_inputs",hashes)
  var path=Gates.ROOT+str(serial)+".res";verify(ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)==OK,"Saved reusable Il gate master")
  var loaded:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);verify(var_to_bytes(loaded.get_meta("east_cpu_arrays"))==var_to_bytes(arrays)and loaded.get_aabb().is_equal_approx(mesh.get_aabb()),"Exact gate arrays/bounds after save and reload")
  records.append({"serial":serial,"triangles":triangles,"surfaces":9,"bounds":var_to_str(mesh.get_aabb()),"closed_physical_slots":[0,2,3],"resource_sha256":FileAccess.get_sha256(path)})
 var f=FileAccess.open(OUT+"preparation.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":0,"assets":records,"source_hashes":hashes,"scope":"Reuse unchanged two Il masters; native identity, original0.045height frame, finite geometry, closed physical leaf sections and exact save/reload. Original raw paths/NPCs/collision and actual map views still require verification."},"  "));f.close();print("REGIONAL_GATE_LEAVES_PREPARED checks=",checks," failures=0");quit()
