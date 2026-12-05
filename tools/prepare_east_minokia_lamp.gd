extends SceneTree
## Bake the existing matching master offline; gameplay does not read uploaded meshes.
const Posts=preload("res://scripts/forest/forest_east_architecture_posts.gd")
const VaneBases=preload("res://tools/prepare_east_vane_bases.gd")
const ROOT="res://assets/maps/falan/east_region/classic_architecture/posts/"
const OUT="res://assets/maps/falan/east_region/native_signs/10424-lamp.res"
func _initialize():run.call_deferred()
func finish_vane_reverse(original:Mesh,spec:Dictionary,texture:Texture2D)->Mesh:
 # Reuse the observed metal detail on the closed plate's reverse, keeping its thin geometry.
 var base:Array=original.surface_get_arrays(0);var front:Array=original.surface_get_arrays(1)
 var vertices:PackedVector3Array=base[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=base[Mesh.ARRAY_NORMAL]
 var kept_ids=[];var moved_ids=[];var plane=float(spec.center[1])+.06-.08
 var native=Posts.Source.new([Rect2(0,0,spec.size[0],spec.size[1]),-Vector2(spec.origin[0],spec.origin[1]),Vector2.ONE,0],texture,.045)
 for first in range(0,vertices.size(),3):
  var reverse=true
  for i in range(first,first+3):reverse=reverse and normals[i].z<-.9999 and absf(vertices[i].z-plane)<.0001
  for i in range(first,first+3):
   if reverse:
    moved_ids.append(i);native.projected_vertex(vertices[i],normals[i],vertices[i]+Vector3.BACK*.08)
   else:kept_ids.append(i)
 assert(moved_ids.size()==spec.ornament_runs.size()*6,"Move only complete original reverse-ornament faces")
 var retained:Array=base.duplicate(true)
 for attribute in Mesh.ARRAY_MAX:
  if base[attribute]==null or base[attribute].is_empty():continue
  assert(attribute!=Mesh.ARRAY_INDEX and base[attribute].size()%vertices.size()==0,"Preserve complete unindexed vertex attributes")
  var stride=base[attribute].size()/vertices.size()
  var values=base[attribute].duplicate();values.resize(0)
  for i in kept_ids:
   for component in stride:values.append(base[attribute][i*stride+component])
  retained[attribute]=values
 var paint=native.finish();var back:Array=paint.surface_get_arrays(0);var joined:Array=front.duplicate(true)
 for attribute in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:
  var values=front[attribute].duplicate();values.append_array(back[attribute]);joined[attribute]=values
 # RenderingServer supplies tangents after upload; preserve their full four-component records too.
 if front[Mesh.ARRAY_TANGENT]!=null and not front[Mesh.ARRAY_TANGENT].is_empty():
  var tangents=front[Mesh.ARRAY_TANGENT].duplicate();tangents.append_array(back[Mesh.ARRAY_TANGENT]);joined[Mesh.ARRAY_TANGENT]=tangents
 var result=ArrayMesh.new()
 for arrays:Array in [retained,joined]:result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 for slot in 2:result.surface_set_material(slot,original.surface_get_material(slot))
 result.set_meta("minokia_vane_reverse_paint",true);result.set_meta("reverse_metal_triangles",moved_ids.size()/3)
 return result
func prepare(serial:int)->Dictionary:
 var output=OUT if serial==10424 else "res://assets/maps/falan/east_region/native_signs/%d-post.res"%serial
 var expected_surfaces=4
 var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json")).graphics[str(serial)]
 var inputs={}
 for path in ["res://scripts/forest/forest_east_architecture_posts.gd","res://scripts/forest/forest_falan_lamps.gd","res://scripts/forest/forest_falan_proportions.gd","res://scripts/forest/forest_coastal_buildings.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_falan_building_shapes.gd",ROOT+"data.json",ROOT+str(serial)+"-front.png",ROOT+str(serial)+"-surfaces.png"]:inputs[path]=FileAccess.get_sha256(path)
 if serial!=10424:spec=VaneBases.specification(spec)
 var mesh=Posts.mesh(spec,load(ROOT+str(serial)+"-front.png"),load(ROOT+str(serial)+"-surfaces.png"));var arrays=[]
 if serial!=10424:
  inputs["res://tools/prepare_east_minokia_lamp.gd"]=FileAccess.get_sha256("res://tools/prepare_east_minokia_lamp.gd")
  mesh=finish_vane_reverse(mesh,spec,load(ROOT+str(serial)+"-front.png"))
  mesh=VaneBases.build(mesh,spec,load(ROOT+str(serial)+"-front.png"))
  for path in ["res://tools/prepare_east_vane_bases.gd","res://tools/prepare_east_vane_base_source.py",VaneBases.DATA,VaneBases.PAINT,"res://scripts/forest/forest_falan_fort_parts.gd","res://scripts/forest/forest_stone_fort.gd","res://scripts/geo.gd","res://assets/materials/forest_stone.gdshader","res://assets/textures/edo/rock.png"]:inputs[path]=FileAccess.get_sha256(path)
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
 var report={"checks":checks,"failures":0,"assets":rows,"scope":"Offline preparation for existing consumers. Lamp geometry unchanged; Minokia vanes use source-matched square bases and native reverse metal, including10718's corrected arrow/shaft split. Saved/reloaded arrays and bounds verified; no map/dispatcher/collision edit."}
 var path="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/"+("vanes-preparation.json"if vanes else"lamp-preparation.json")
 var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("MINOKIA_POSTS_PREPARED ",JSON.stringify(report));quit()
