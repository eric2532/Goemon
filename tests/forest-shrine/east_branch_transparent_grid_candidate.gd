extends RefCounted
## Private preparation only: omit alpha-empty fine-grid cells; retain exact surviving arrays.
const ROOT="res://build/Other Files/Asset Toolkit/East Gate Region/Runtime Audit/Source100 Missing13/Tree Whole Canopy Candidate/Rounded Leaf Material Candidate/Transparent Branch Grid Study/"
const RULE="pad16_and_hypothetical_mips_union"
static var catalog:Dictionary={}
static var meshes:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():
  catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"study.json"))
  for path:String in catalog.source_hashes:
   assert(FileAccess.get_sha256("res://"+path)==catalog.source_hashes[path],"Regenerate private alpha-grid study after source changes: "+path)
 return catalog
static func owns(serial:int)->bool:return data().records.has(str(serial))and data().records[str(serial)].kind!="basin_tree"
static func mesh(serial:int,original:Mesh)->Mesh:
 if meshes.has(serial):return meshes[serial]
 assert(owns(serial));var record:Dictionary=data().records[str(serial)]
 assert(FileAccess.get_sha256("res://"+record.source)==record.png_sha256,"Private alpha-grid PNG source changed")
 assert(FileAccess.get_sha256("res://"+record.source+".import")==record.import_sha256,"Recheck actual mip/filter assumptions after import changes")
 assert(not record.import_mipmap_generate,"This private candidate has not passed an actual imported-mip proof")
 var source_arrays:Array=original.get_meta("east_cpu_arrays");assert(source_arrays.size()>=3)
 var fine:Array=source_arrays[2];var vertices:PackedVector3Array=fine[Mesh.ARRAY_VERTEX]
 assert(vertices.size()==int(record.full_grid_cells)*12,"Private branch filter requires the unchanged8pixel front/back grid in surface2")
 assert(fine[Mesh.ARRAY_INDEX]==null or fine[Mesh.ARRAY_INDEX].is_empty(),"Keep original unindexed grid vertex order")
 var keep:Array=record.candidate_cells[RULE];assert(not keep.is_empty())
 var width=ceili(float(record.size[0])/8.);var offsets=[]
 for cell:Array in keep:offsets.append((int(cell[1])*width+int(cell[0]))*12)
 var trimmed=fine.duplicate()
 for channel in Mesh.ARRAY_MAX:
  if channel==Mesh.ARRAY_INDEX or fine[channel]==null:continue
  var values=fine[channel]
  if values.is_empty():continue
  assert(values.size()%vertices.size()==0,"Preserve exact per-vertex attribute layout")
  var stride=int(values.size()/vertices.size());var retained=values.slice(0,0)
  for offset:int in offsets:retained.append_array(values.slice(offset*stride,(offset+12)*stride))
  trimmed[channel]=retained
 var result=ArrayMesh.new();var arrays=source_arrays.duplicate();arrays[2]=trimmed
 for surface in original.get_surface_count():
  result.add_surface_from_arrays(original.surface_get_primitive_type(surface),arrays[surface]);result.surface_set_material(surface,original.surface_get_material(surface))
 for key in original.get_meta_list():result.set_meta(key,original.get_meta(key))
 result.set_meta("east_cpu_arrays",arrays);result.custom_aabb=original.get_aabb()
 result.set_meta("private_alpha_grid",{"rule":RULE,"original_cells":record.full_grid_cells,"retained_cells":keep.size(),"source_png_sha256":record.png_sha256,"source_import_sha256":record.import_sha256,"only_changed_surface":2,"bounds_preserved":true})
 meshes[serial]=result;return result
