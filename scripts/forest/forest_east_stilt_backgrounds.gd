extends RefCounted
## Exact gold-cottage BG/PG owner. Native movement and all other source tuples stay intact.
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const Cottages=preload("res://scripts/forest/forest_east_stilt_compounds.gd")
const Pool=preload("res://scripts/forest/forest_east_minokia_pool_water.gd")
const ROOT="res://assets/maps/falan/east_region/stilt_bg_pilot/"
const CLEAN=preload("res://assets/maps/falan/east_region/stilt_bg_pilot/atlas-0.png")
const WATER=preload("res://assets/maps/falan/east_region/stilt_bg_pilot/gold-water-atlas-0.png")
var data:Dictionary
var backgrounds:Dictionary={}
var houses:Dictionary={}
var pool

static func digest(bytes:PackedByteArray)->String:
 var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(bytes);return hash_.finish().hex_encode()

func _init(row:Dictionary):
 data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"gold-family.json"))
 assert(row.size==Vector2i(200,200)and digest(row.raw)==data.source_raw_sha256 and digest(row.bits)==data.source_walk_sha256,"Gold cottage source map/walk changed; revalidate the exact compound contract")
 var cells:int=row.size.x*row.size.y
 for item:Dictionary in data.houses:
  var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x
  assert(row.raw.decode_u16(20+(cells+index)*2)==int(item.native_graphic),"Exact gold-cottage PG1 tuple changed")
  assert(Art.data().graphics[str(int(item.graphic))].rgba_sha256==item.rgba_sha256,"Original gold-cottage roof pixels changed")
  houses[cell]=true
 for item:Dictionary in data.backgrounds:
  var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x;var graphic:Dictionary=Art.data().graphics[str(int(item.graphic))]
  assert(index==int(item.placement_index)and row.raw.decode_u16(20+index*2)==int(item.native_graphic),"Exact gold-cottage BG tuple changed")
  assert(not backgrounds.has(cell)and graphic.rgba_sha256==item.rgba_sha256 and not graphic.has("cut")and Vector2(graphic.footprint[0],graphic.footprint[1])==Vector2.ONE,"Gold-cottage original non-CUT floor contract changed")
  backgrounds[cell]=item
 assert(houses.size()==4 and backgrounds.size()==168,"Keep exactly four gold cottages and their168 changed floor tuples")
 pool=Pool.new(row)

func owns_roof(cell:Vector2i,serial:int)->bool:return serial==1233284 and houses.has(cell)
func owns_background(cell:Vector2i,serial:int)->bool:return backgrounds.has(cell)and int(backgrounds[cell].graphic)==serial or pool.owns(cell,serial)

func build(root:Node3D,row:Dictionary):
 var begin=Time.get_ticks_usec();var retained=SurfaceTool.new();var hidden=SurfaceTool.new();retained.begin(Mesh.PRIMITIVE_TRIANGLES);hidden.begin(Mesh.PRIMITIVE_TRIANGLES)
 var triangles=0
 for cell:Vector2i in backgrounds:
  var item:Dictionary=backgrounds[cell];var serial=int(item.graphic);var g:Dictionary=Art.data().graphics[str(serial)];var texture:Texture2D=Art.page_texture(int(g.page))
  # These immutable arrays are retained at preparation; never read an uploaded ground batch.
  var original=Forms.mesh(serial,"floor",g,texture,false,false);var arrays:Array=original.get_meta("source_surface_arrays")
  var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
  var ids:Variant=arrays[Mesh.ARRAY_INDEX];var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size()
  var offset=Vector3(row.origin.x+cell.x*3.,0,row.origin.y+cell.y*3.)
  for index in count_:
   var id_:int=ids[index]if ids is PackedInt32Array and not ids.is_empty()else index
   var pixel=uvs[id_]*Vector2(texture.get_size())-Vector2(g.rect[0],g.rect[1])
   retained.set_normal(normals[id_]);retained.set_uv((Vector2(item.rect[0],item.rect[1])+pixel)/Vector2(CLEAN.get_size()));retained.add_vertex(points[id_]+offset)
   hidden.set_normal(normals[id_]);hidden.set_uv((Vector2(item.water_rect[0],item.water_rect[1])+pixel)/Vector2(WATER.get_size()));hidden.add_vertex(points[id_]+offset-Vector3.UP*.006)
  triangles+=count_/3
 var floor_=MeshInstance3D.new();floor_.name="MinokiaGoldRetainedBG";floor_.mesh=retained.commit();floor_.material_override=Source.material(CLEAN);root.add_child(floor_)
 var water=MeshInstance3D.new();water.name="MinokiaGoldInferredHiddenWater";water.mesh=hidden.commit();water.material_override=Source.material(WATER);water.set_meta("inferred_hidden_water",true);root.add_child(water)
 root.set_meta("minokia_gold_compounds",{"houses":houses.size(),"exact_context_tuples":int(data.exact_context_tuple_count),"changed_bg_tuples":backgrounds.size(),"original_floor_triangles":triangles,"unchanged_original_floor_geometry":true,"no_gpu_readback":true,"setup_ms":(Time.get_ticks_usec()-begin)/1000.,"source_raw_sha256":data.source_raw_sha256,"source_walk_sha256":data.source_walk_sha256,"hidden_water_inferred":true})

 pool.build(root,row)
