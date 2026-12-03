extends RefCounted
## Bounded native-water datum owner; source alpha, UVs, footprint and gameplay stay intact.
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const CONTRACT="res://assets/maps/falan/east_region/stilt_bg_pilot/pilot-water-datum.json"
var data:Dictionary
var tuples:Dictionary={}
func _init(row:Dictionary):
 data=JSON.parse_string(FileAccess.get_file_as_string(CONTRACT));var cells:int=row.size.x*row.size.y
 assert(row.size==Vector2i(200,200),"Minokia pilot-water frame changed")
 var raw_hash=HashingContext.new();raw_hash.start(HashingContext.HASH_SHA256);raw_hash.update(row.raw)
 assert(raw_hash.finish().hex_encode()==data.source_raw_sha256,"Minokia pilot-water raw source changed")
 var walk_hash=HashingContext.new();walk_hash.start(HashingContext.HASH_SHA256);walk_hash.update(row.bits)
 assert(walk_hash.finish().hex_encode()==data.source_walk_sha256,"Minokia pilot-water walk source changed")
 for item:Dictionary in data.tuples:
  var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x;var g:Dictionary=Art.data().graphics[str(int(item.graphic))]
  assert(not(row.bits[index>>3]&(1<<(index&7)))and row.raw.decode_u16(20+index*2)==int(item.native_graphic)and row.raw.decode_u16(20+(cells+index)*2)==int(item.original_pg1),"Exact closed pilot-water tuple changed")
  assert(int(item.graphic)in range(5000,5009)and g.rgba_sha256==item.rgba_sha256,"Native pilot-water pixels changed")
  tuples[cell]=item
 assert(tuples.size()==161,"Keep only the diagnosed161closed native water cells")
func owns(cell:Vector2i,serial:int)->bool:return tuples.has(cell)and int(tuples[cell].graphic)==serial
func build(root:Node3D,row:Dictionary):
 var begin=Time.get_ticks_usec();var tools={};var textures={};var triangles=0;var vertices=0
 for cell:Vector2i in tuples:
  var item:Dictionary=tuples[cell];var serial=int(item.graphic);var g:Dictionary=Art.data().graphics[str(serial)];var page=int(g.page);var texture:Texture2D=Art.page_texture(page)
  if not tools.has(page):
   var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES);tools[page]=tool;textures[page]=texture
  var original=Forms.mesh(serial,"water",g,texture,false,false);var arrays:Array=original.get_meta("source_surface_arrays");var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var ids:Variant=arrays[Mesh.ARRAY_INDEX];var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size();var offset=Vector3(row.origin.x+cell.x*3.,float(data.translation),row.origin.y+cell.y*3.)
  for index in count_:
   var id_:int=ids[index]if ids is PackedInt32Array and not ids.is_empty()else index
   assert(is_equal_approx(points[id_].y,float(data.original_y)),"Native pure-water datum changed")
   tools[page].set_normal(normals[id_]);tools[page].set_uv(uvs[id_]);tools[page].add_vertex(points[id_]+offset)
  triangles+=count_/3;vertices+=count_
 for page:int in tools:
  var node=MeshInstance3D.new();node.name="MinokiaPilotNativeWaterDatum";node.mesh=tools[page].commit();node.material_override=Source.material(textures[page]);root.add_child(node)
 root.set_meta("minokia_pilot_water_datum",{"source":43500,"source_bounds":data.source_bounds,"pure_water_cells":tuples.size(),"original_floor_triangles":triangles,"vertices":vertices,"meshes":tools.size(),"original_y":data.original_y,"candidate_y":data.candidate_y,"vertical_translation":data.translation,"same_source_uv_rgba_xz":true,"no_gpu_readback":true,"movement_or_native_changes":false,"setup_ms":(Time.get_ticks_usec()-begin)/1000.})
