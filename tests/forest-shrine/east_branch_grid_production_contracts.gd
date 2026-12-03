extends SceneTree
## Canonical prepared resources must equal the reviewed mask applied to their full original grids.
const Native=preload("res://scripts/forest/forest_east_native_trees.gd")
const Nature=preload("res://scripts/forest/forest_east_nature.gd")
const Traced=preload("res://scripts/forest/forest_east_tree_families.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Runtime Audit/Source100 Missing13/Tree Whole Canopy Candidate/Rounded Leaf Material Candidate/Transparent Branch Grid Study/"
var checks=0;var failures=[];var families=[]
static func sampler_state(paint:ShaderMaterial)->Dictionary:
 var defaults={"uv_scale":[Vector2.ONE,"uniform vec2 uv_scale = vec2(1.0);"],"uv_offset":[Vector2.ZERO,"uniform vec2 uv_offset = vec2(0.0);"],"atlas_tile_pixels":[0.,"uniform float atlas_tile_pixels = 0.0;"],"archive_triplanar":[false,"uniform bool archive_triplanar = false;"],"falan_source_projection":[false,"uniform bool falan_source_projection = false;"]}
 var correct=true;var values={}
 for key:String in defaults:
  var value=paint.get_shader_parameter(key);var resolved=defaults[key][0]if value==null else value
  correct=correct and resolved==defaults[key][0]and paint.shader.code.contains(defaults[key][1])
  values[key]={"raw":var_to_str(value),"resolved":var_to_str(resolved),"declared_default_verified":paint.shader.code.contains(defaults[key][1])}
 return{"correct":correct,"values":values}
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 checks+=1
 if not ok:failures.append(message);printerr("PRODUCTION_GRID_FAIL ",message)
func full_mesh(serial:int,g:Dictionary)->Mesh:
 if Native.owns(serial):
  var spec:Dictionary=Native.data().graphics[str(serial)]
  return Native.rounded_broadleaf_10074(g,spec)if serial==10074 else Native.Base.owner_frame(Traced.native_canopy(g,spec))
 var spec:Dictionary=Nature.data().graphics[str(serial)];assert(spec.kind=="source_canopy_tree")
 var result=Nature.Base.combine([Traced.native_branches(g,spec),Nature.Base.foliage(g,load(Nature.ROOT+str(serial)+"-foliage.png"),[0,0,g.rect[2],g.rect[3]],float(spec.ground_offset))])
 return result if spec.get("height_frame","")=="original-owner"else Nature.Base.owner_frame(result)
func material_signature(material:ShaderMaterial)->Array:
 var result=[material.shader.resource_path]
 for parameter:Dictionary in material.shader.get_shader_uniform_list():
  var value=material.get_shader_parameter(parameter.name)
  result.append([parameter.name,value.resource_path if value is Resource else value])
 return result
func run():
 Art.load_east();var cache:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Traced.BRANCH_GRID_CACHE))
 for path:String in cache.records:
  var record:Dictionary=cache.records[path];var serial=int(record.serial);var g:Dictionary=Art.data().graphics[str(serial)];var original=full_mesh(serial,g);var prepared:Mesh=Native.mesh(serial,g)if Native.owns(serial)else Nature.mesh(serial,g)
  var a:Array=original.get_meta("east_cpu_arrays");var b:Array=prepared.get_meta("east_cpu_arrays");var exact=a.size()==b.size();var materials=true
  for surface in a.size():
   if surface!=2:exact=exact and var_to_bytes(a[surface])==var_to_bytes(b[surface])
   materials=materials and material_signature(original.surface_get_material(surface))==material_signature(prepared.surface_get_material(surface))
  check(exact and materials,"Canonical owner retains exact rods/projected paint/crown/support arrays and material parameters "+str(serial))
  var bits=Marshalls.base64_to_raw(record.mask);var offset=0;var kept=0;var uv_min=Vector2.INF;var uv_max=-Vector2.INF
  for cell in int(record.full_grid_cells):
   if not bits[cell>>3]&(1<<(cell&7)):continue
   kept+=1
   for channel in[Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:exact=exact and var_to_bytes(a[2][channel].slice(cell*12,cell*12+12))==var_to_bytes(b[2][channel].slice(offset,offset+12))
   offset+=12
  check(exact and offset==b[2][Mesh.ARRAY_VERTEX].size()and kept==int(record.retained_cells),"Canonical fine-grid surviving vertices/normals/UVs match full source byte-for-byte "+str(serial))
  var paint:ShaderMaterial=prepared.surface_get_material(2)
  for uv:Vector2 in b[2][Mesh.ARRAY_TEX_UV]:uv_min=uv_min.min(uv);uv_max=uv_max.max(uv)
  var half=Vector2(.5/float(record.size[0]),.5/float(record.size[1]));var inside=uv_min.x>=half.x-.000001 and uv_min.y>=half.y-.000001 and uv_max.x<=1.-half.x+.000001 and uv_max.y<=1.-half.y+.000001
  var sampler=sampler_state(paint)
  check(inside and sampler.correct,"Actual retained UVs stay inside texel centres with the original untransformed native-skin sampler "+str(serial))
  check(prepared.custom_aabb==original.get_aabb()and prepared.get_meta("east_branch_grid_compacted",{}).get("source_png_sha256","")==record.png_sha256,"Canonical preparation retains reviewed original culling override and exact source pin "+str(serial))
  families.append({"serial":serial,"full_cells":record.full_grid_cells,"retained_cells":kept,"uv_min":var_to_str(uv_min),"uv_max":var_to_str(uv_max),"texel_centres_min":var_to_str(half),"texel_centres_max":var_to_str(Vector2.ONE-half),"sampler":sampler})
 var untouched=Native.mesh(10058,Art.data().graphics["10058"])
 check(not untouched.has_meta("east_branch_grid_compacted"),"Unreviewed native10058retains the full existing grid")
 var file=FileAccess.open(OUT+"production-contracts.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures,"families":families,"cache_sha256":FileAccess.get_sha256(Traced.BRANCH_GRID_CACHE),"scope":"Canonical prepared meshes and material/UV/source/bounds preservation. Actual map loading, collision and normal input/angles remain separate; no frame-time claim."},"  "));file.close()
 print("EAST_BRANCH_GRID_PRODUCTION_CONTRACTS checks=",checks," failures=",failures.size());quit(1 if not failures.is_empty()else 0)
