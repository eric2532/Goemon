extends SceneTree
const Models=preload("res://scripts/forest/forest_east_minokia_arch_gates.gd")
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Canal Props/preparation.json"
func _initialize():run.call_deferred()
func run():
 Maps.state(43500);var inputs={};var records=[]
 for path in [get_script().resource_path,"res://scripts/forest/forest_east_minokia_arch_gates.gd","res://scripts/forest/forest_east_il_gate_parts.gd","res://tools/prepare_east_minokia_arch_gates.py",Models.ROOT+"data.json","res://scripts/forest/forest_east_region_art.gd","res://scripts/forest/forest_falan_building_shapes.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_stone_fort.gd","res://assets/materials/forest_stone.gdshader","res://assets/textures/edo/rock.png"]:inputs[path]=FileAccess.get_sha256(path)
 for name in DirAccess.get_files_at(Models.ROOT):
  if name.get_extension()=="png":inputs[Models.ROOT+name]=FileAccess.get_sha256(Models.ROOT+name)
 for serial in Models.IDS:
  var mesh=Models.build(serial);var row:Dictionary=Models.data().graphics[str(serial)];var g:Dictionary=Maps.Art.data().graphics[str(serial)]
  assert(mesh.get_surface_count()==(3 if serial in [11331,11332]else 9),"Every physical/top/paint surface compiled successfully")
  assert(row.source_rgba_sha256==g.rgba_sha256 and row.origin==g.origin and row.footprint==g.footprint)
  var arrays:Array=mesh.get_meta("east_cpu_arrays");var triangles=0
  for part:Array in arrays:
   for p:Vector3 in part[Mesh.ARRAY_VERTEX]:assert(p.is_finite())
   triangles+=part[Mesh.ARRAY_VERTEX].size()/3
  assert(mesh.get_aabb().size.y>3. and mesh.get_aabb().size.z>.2,"Arch and leaf sections have real depth")
  mesh.set_meta("native_minokia_arch_gate",serial);mesh.set_meta("source_rgba_sha256",g.rgba_sha256);mesh.set_meta("source_inputs",inputs);mesh.set_meta("source_origin",row.origin);mesh.set_meta("height_frame","original-owner")
  var path=Models.ROOT+str(serial)+".res";assert(ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)==OK)
  var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
  assert(saved.get_aabb().is_equal_approx(mesh.get_aabb())and saved.get_meta("source_inputs")==inputs and var_to_bytes(saved.get_meta("east_cpu_arrays"))==var_to_bytes(arrays),"Prepared geometry arrays survive save/reload exactly")
  records.append({"serial":serial,"triangles":triangles,"surfaces":mesh.get_surface_count(),"bounds":str(mesh.get_aabb()),"source_rgba_sha256":g.rgba_sha256,"resource_sha256":FileAccess.get_sha256(path)})
 var f=FileAccess.open(OUT,FileAccess.WRITE);f.store_string(JSON.stringify({"checks":16,"failures":0,"assets":records,"source_hashes":inputs,"scope":"Offline source identity/finite geometry/real section depth/exact save+reload only. Studio, physical closure, original path clearance and matched actual-map review remain required."},"  "));f.close();print("MINOKIA_ARCH_GATES_PREPARED checks=16 failures=0");quit()
