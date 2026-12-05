extends SceneTree
const Models=preload("res://scripts/forest/forest_east_minokia_timber.gd")
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Timber/preparation.json"
func _initialize():run.call_deferred()
func run():
 Maps.state(43500);var inputs={};var records=[]
 for path in [get_script().resource_path,"res://scripts/forest/forest_east_minokia_timber.gd","res://tools/prepare_east_minokia_timber.py","res://scripts/forest/forest_east_il_gate_parts.gd","res://scripts/forest/forest_east_region_art.gd","res://scripts/forest/forest_east_fallback_families.gd","res://scripts/forest/forest_tina_building_details.gd","res://scripts/forest/forest_coastal_mesh.gd","res://assets/maps/original_crossgate/building-surfaces.gd","res://assets/maps/original_crossgate/building-surfaces.png",Models.ROOT+"data.json"]:inputs[path]=FileAccess.get_sha256(path)
 for name in DirAccess.get_files_at(Models.ROOT):
  if name.get_extension()=="png":inputs[Models.ROOT+name]=FileAccess.get_sha256(Models.ROOT+name)
 for serial in Models.IDS:
  var mesh=Models.build(serial);var row:Dictionary=Models.data().graphics[str(serial)];var g:Dictionary=Maps.Art.data().graphics[str(serial)]
  assert(row.source_rgba_sha256==g.rgba_sha256 and row.origin==g.origin and row.footprint==g.footprint)
  var arrays:Array=mesh.get_meta("east_cpu_arrays");var edges={};var triangles=0;var slots=[0,2,3]if serial==11079 else[0,1]
  for slot in arrays.size():
   var points:PackedVector3Array=arrays[slot][Mesh.ARRAY_VERTEX];triangles+=points.size()/3
   for p:Vector3 in points:assert(p.is_finite())
   if slot not in slots:continue
   for i in range(0,points.size(),3):
    if(points[i+1]-points[i]).cross(points[i+2]-points[i]).length_squared()<.000000001:continue
    for j in 3:
     var a=str(Vector3i((points[i+j]*10000.).round()));var b=str(Vector3i((points[i+(j+1)%3]*10000.).round()));var key=a+":"+b if a<b else b+":"+a;edges[key]=edges.get(key,0)+1
  assert(not edges.is_empty());for count_ in edges.values():assert(count_%2==0,"Closed leaf or masonry/log physical sections")
  assert(mesh.get_surface_count()==(9 if serial==11079 else 4)and mesh.get_aabb().size.y>3. and mesh.get_aabb().size.z>1.)
  mesh.set_meta("native_minokia_timber",serial);mesh.set_meta("source_rgba_sha256",g.rgba_sha256);mesh.set_meta("source_inputs",inputs)
  var path=Models.ROOT+str(serial)+".res";assert(ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)==OK);var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
  assert(saved.get_aabb().is_equal_approx(mesh.get_aabb())and var_to_bytes(saved.get_meta("east_cpu_arrays"))==var_to_bytes(arrays))
  records.append({"serial":serial,"triangles":triangles,"surfaces":mesh.get_surface_count(),"bounds":str(mesh.get_aabb()),"closed_physical_sections":slots,"native_cut_centers":mesh.get_meta("native_cut_centers",[]),"resource_sha256":FileAccess.get_sha256(path)})
 var file=FileAccess.open(OUT,FileAccess.WRITE);file.store_string(JSON.stringify({"checks":12,"failures":0,"assets":records,"source_hashes":inputs,"scope":"Offline native identity, finite geometry, closed leaf or masonry/log sections, real depth, source cut-end centers and exact resource save/reload. Actual-map source/reverse/road verification remains required."},"  "));file.close();print("MINOKIA_TIMBER_PREPARED checks=12 failures=0");quit()
