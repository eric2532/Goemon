extends SceneTree
## Bake the existing matching master offline; gameplay does not read uploaded meshes.
const Posts=preload("res://scripts/forest/forest_east_architecture_posts.gd")
const ROOT="res://assets/maps/falan/east_region/classic_architecture/posts/"
const OUT="res://assets/maps/falan/east_region/native_signs/10424-lamp.res"
func _initialize():run.call_deferred()
func prepare(serial:int)->Dictionary:
 var output=OUT if serial==10424 else "res://assets/maps/falan/east_region/native_signs/%d-post.res"%serial
 var expected_surfaces=4 if serial==10424 else 2
 var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json")).graphics[str(serial)]
 var inputs={}
 for path in ["res://scripts/forest/forest_east_architecture_posts.gd","res://scripts/forest/forest_falan_lamps.gd","res://scripts/forest/forest_falan_proportions.gd","res://scripts/forest/forest_coastal_buildings.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_falan_building_shapes.gd",ROOT+"data.json",ROOT+str(serial)+"-front.png",ROOT+str(serial)+"-surfaces.png"]:inputs[path]=FileAccess.get_sha256(path)
 var mesh=Posts.mesh(spec,load(ROOT+str(serial)+"-front.png"),load(ROOT+str(serial)+"-surfaces.png"));var arrays=[]
 for slot in mesh.get_surface_count():arrays.append(mesh.surface_get_arrays(slot))
 assert(arrays.size()==expected_surfaces,"Keep complete stone, metal, glass and original front-paint surfaces")
 mesh.set_meta("minokia_native_lamp"if serial==10424 else"minokia_native_post",serial);mesh.set_meta("source_rgba_sha256",spec.source_rgba_sha256);mesh.set_meta("source_inputs",inputs);mesh.set_meta("prepared_arrays",arrays)
 assert(ResourceSaver.save(mesh,output,ResourceSaver.FLAG_COMPRESS)==OK,"Save matching existing model as a setup-ready resource")
 var saved:Mesh=ResourceLoader.load(output,"",ResourceLoader.CACHE_MODE_IGNORE)
 assert(saved.get_surface_count()==expected_surfaces and saved.get_aabb().is_equal_approx(mesh.get_aabb()),"Saved lamp keeps all surfaces and bounds")
 for slot in expected_surfaces:assert(var_to_bytes(saved.surface_get_arrays(slot))==var_to_bytes(arrays[slot]),"Saved lamp preserves all original model arrays")
 return {"checks":3+expected_surfaces,"failures":0,"source_inputs":inputs,"output":output,"sha256":FileAccess.get_sha256(output),"source_rgba_sha256":spec.source_rgba_sha256,"serial":serial,"surfaces":expected_surfaces}
func run():
 var vanes="--vanes"in OS.get_cmdline_user_args();var rows=[];var checks=0
 for serial in ([10718,10719,10720,10721]if vanes else[10424]):
  var row=prepare(serial);rows.append(row);checks+=int(row.checks)
 var report={"checks":checks,"failures":0,"assets":rows,"scope":"Offline preparation of existing measured masters; saved arrays/bounds/materials retained. No geometry redesign, source map edit or runtime activation."}
 var path="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/"+("vanes-preparation.json"if vanes else"lamp-preparation.json")
 var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("MINOKIA_POSTS_PREPARED ",JSON.stringify(report));quit()
