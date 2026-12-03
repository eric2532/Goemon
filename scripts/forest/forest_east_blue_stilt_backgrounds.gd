extends RefCounted
## Exact original blue family; retained background geometry stays on the CPU.
const Gold=preload("res://scripts/forest/forest_east_stilt_backgrounds.gd")
const Art=Gold.Art
const Forms=Gold.Forms
const Source=Gold.Source
const Cottages=preload("res://scripts/forest/forest_east_blue_stilt_compound.gd")
const ROOT="res://assets/maps/falan/east_region/blue_stilt_study/"
const CLEAN=preload("res://assets/maps/falan/east_region/blue_stilt_study/atlas-0.png")
const WATER=preload("res://assets/maps/falan/east_region/blue_stilt_study/inferred-water-atlas-0.png")
var houses:Dictionary={}
var data:Dictionary
var pool_data:Dictionary
var backgrounds:Dictionary={}
var water:Dictionary={}

func _init(row:Dictionary):
 data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 pool_data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"pool-water.json"))
 assert(row.size==Vector2i(200,200)and Gold.digest(row.raw)==data.source_raw_sha256 and Gold.digest(row.bits)==data.source_walk_sha256,"Blue compound original map/walk changed")
 assert(pool_data.source_raw_sha256==data.source_raw_sha256 and pool_data.source_walk_sha256==data.source_walk_sha256,"Blue pool and building must use the same original source")
 var cells:int=row.size.x*row.size.y
 for item:Dictionary in data.houses:
  var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x
  assert(not houses.has(cell)and row.raw.decode_u16(20+(cells+index)*2)==int(item.native_graphic),"Exact original blue roof tuple changed")
  assert(Art.data().graphics["1233286"].rgba_sha256==item.rgba_sha256,"Original blue foreground pixels changed")
  houses[cell]=true
 for item:Dictionary in data.backgrounds:
  var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x;var g:Dictionary=Art.data().graphics[str(int(item.graphic))]
  assert(not backgrounds.has(cell)and index==int(item.placement_index)and row.raw.decode_u16(20+index*2)==int(item.native_graphic),"Exact blue background tuple changed")
  assert(g.rgba_sha256==item.rgba_sha256 and not g.has("cut")and Vector2(g.footprint[0],g.footprint[1])==Vector2.ONE,"Original blue background graphic changed")
  backgrounds[cell]=item
 for lot:Dictionary in pool_data.lots:
  assert(Vector2i(lot.house_cell[0],lot.house_cell[1])!=Vector2i(61,177),"Disconnected southern water remains under its original owner")
  for item:Dictionary in lot.tuples:
   var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x;var g:Dictionary=Art.data().graphics[str(int(item.graphic))]
   assert(not water.has(cell)and not backgrounds.has(cell)and not(row.bits[index>>3]&(1<<(index&7))),"Keep only disjoint closed blue-pool BG tuples")
   assert(row.raw.decode_u16(20+index*2)==int(item.native_graphic)and row.raw.decode_u16(20+(cells+index)*2)==int(item.original_pg1),"Exact blue pool BG/PG1 tuple changed")
   assert(int(item.graphic)in range(5000,5009)and g.rgba_sha256==item.rgba_sha256,"Original blue pool pixels changed")
   water[cell]=item
 assert(houses.size()==4 and backgrounds.size()==166 and water.size()==332,"Keep exactly four blue cottages,166BG and332closed native-water BG cells")
 for item:Dictionary in data.retained_native_water_exceptions:
  var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x
  assert(not backgrounds.has(cell)and row.raw.decode_u16(20+index*2)==int(item.native_graphic),"Retain genuine native water instead of clearing mismatched blue BG")

func owns_roof(cell:Vector2i,serial:int)->bool:return houses.has(cell)and serial==1233286
func owns_background(cell:Vector2i,serial:int)->bool:
 return backgrounds.has(cell)and int(backgrounds[cell].graphic)==serial or water.has(cell)and int(water[cell].graphic)==serial

func build(root:Node3D,row:Dictionary):
 var proof=build_floor_meshes(root,row,backgrounds,water,pool_data,CLEAN,WATER,"MinokiaBlue")
 proof.merge({"houses":houses.size(),"southern_water_unchanged":true,"retained_native_water_exceptions":data.retained_native_water_exceptions.size()})
 root.set_meta("minokia_blue_compounds",proof)

static func build_floor_meshes(root:Node3D,row:Dictionary,backgrounds:Dictionary,water:Dictionary,pool_data:Dictionary,clean_paint:Texture2D,water_paint:Texture2D,prefix:String)->Dictionary:
 var begin=Time.get_ticks_usec();var retained=SurfaceTool.new();var hidden=SurfaceTool.new();retained.begin(Mesh.PRIMITIVE_TRIANGLES);hidden.begin(Mesh.PRIMITIVE_TRIANGLES);var bg_triangles=0;var water_triangles=0
 for cell:Vector2i in backgrounds:
  var item:Dictionary=backgrounds[cell];var serial=int(item.graphic);var g:Dictionary=Art.data().graphics[str(serial)];var texture:Texture2D=Art.page_texture(int(g.page))
  var original=Forms.mesh(serial,"floor",g,texture,false,false);var arrays:Array=original.get_meta("source_surface_arrays")
  var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var ids:Variant=arrays[Mesh.ARRAY_INDEX]
  var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size();var offset=Vector3(row.origin.x+cell.x*3.,0,row.origin.y+cell.y*3.)
  bg_triangles+=count_/3
  for index in count_:
   var id_:int=ids[index]if ids is PackedInt32Array and not ids.is_empty()else index
   var pixel=uvs[id_]*Vector2(texture.get_size())-Vector2(g.rect[0],g.rect[1])
   retained.set_normal(normals[id_]);retained.set_uv((Vector2(item.rect[0],item.rect[1])+pixel)/Vector2(clean_paint.get_size()));retained.add_vertex(points[id_]+offset)
   hidden.set_normal(normals[id_]);hidden.set_uv((Vector2(item.water_rect[0],item.water_rect[1])+pixel)/Vector2(water_paint.get_size()));hidden.add_vertex(points[id_]+offset-Vector3.UP*.006)
 for entry:Array in [[prefix+"RetainedBG",retained,Source.material(clean_paint)],[prefix+"HiddenWater",hidden,Source.material(water_paint)]]:
  var node=MeshInstance3D.new();node.name=entry[0];node.mesh=entry[1].commit();node.material_override=entry[2];root.add_child(node)
 var tools={};var textures={}
 for cell:Vector2i in water:
  var item:Dictionary=water[cell];var serial=int(item.graphic);var g:Dictionary=Art.data().graphics[str(serial)];var page=int(g.page);var texture:Texture2D=Art.page_texture(page)
  if not tools.has(page):
   var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES);tools[page]=tool;textures[page]=texture
  var original=Forms.mesh(serial,"water",g,texture,false,false);var arrays:Array=original.get_meta("source_surface_arrays")
  var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var ids:Variant=arrays[Mesh.ARRAY_INDEX]
  var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size();var offset=Vector3(row.origin.x+cell.x*3.,float(pool_data.translation),row.origin.y+cell.y*3.)
  water_triangles+=count_/3
  for index in count_:
   var id_:int=ids[index]if ids is PackedInt32Array and not ids.is_empty()else index
   assert(is_equal_approx(points[id_].y,float(pool_data.original_y)),"Original blue-water datum changed")
   tools[page].set_normal(normals[id_]);tools[page].set_uv(uvs[id_]);tools[page].add_vertex(points[id_]+offset)
 for page:int in tools:
  var node=MeshInstance3D.new();node.name=prefix+"NativeWaterDatum";node.mesh=tools[page].commit();node.material_override=Source.material(textures[page]);root.add_child(node)
 return {"source":43500,"changed_bg_tuples":backgrounds.size(),"original_bg_triangles":bg_triangles,"native_water_cells":water.size(),"original_water_triangles":water_triangles,"no_gpu_ground_readback":true,"source_raw_sha256":pool_data.source_raw_sha256,"source_walk_sha256":pool_data.source_walk_sha256,"setup_ms":(Time.get_ticks_usec()-begin)/1000.}
