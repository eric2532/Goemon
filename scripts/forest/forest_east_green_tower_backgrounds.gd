extends RefCounted
## Exact northern source compounds; share the existing retained-floor builder with blue cottages.
const Base=preload("res://scripts/forest/forest_east_blue_stilt_backgrounds.gd")
const Art=Base.Art
const Cottages=preload("res://scripts/forest/forest_east_green_tower_stilt.gd")
const ROOT=Cottages.ROOT
const CLEAN=preload("res://assets/maps/falan/east_region/green_tower_stilt/atlas-0.png")
const WATER=preload("res://assets/maps/falan/east_region/green_tower_stilt/inferred-water-atlas-0.png")
var houses:Dictionary={}
var backgrounds:Dictionary={}
var water:Dictionary={}
var data:Dictionary
var pool_data:Dictionary
func _init(row:Dictionary):
 data=Cottages.data();pool_data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"pool-water.json"))
 assert(row.size==Vector2i(200,200)and Base.Gold.digest(row.raw)==data.source_raw_sha256 and Base.Gold.digest(row.bits)==data.source_walk_sha256,"Keep original green-tower source map and walk mask")
 assert(pool_data.source_raw_sha256==data.source_raw_sha256 and pool_data.source_walk_sha256==data.source_walk_sha256,"Building and water use the same original source")
 var cells:int=row.size.x*row.size.y
 for item:Dictionary in data.houses:
  var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x
  assert(not houses.has(cell)and row.raw.decode_u16(20+(cells+index)*2)==int(item.native_graphic)and Art.data().graphics["1233287"].rgba_sha256==item.rgba_sha256,"Original northern green-tower roof tuple and pixels remain exact")
  houses[cell]=true
 for item:Dictionary in data.backgrounds:
  var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x;var g:Dictionary=Art.data().graphics[str(int(item.graphic))]
  assert(not backgrounds.has(cell)and index==int(item.placement_index)and row.raw.decode_u16(20+index*2)==int(item.native_graphic),"Exact original green-tower BG tuple")
  assert(g.rgba_sha256==item.rgba_sha256 and not g.has("cut")and Vector2(g.footprint[0],g.footprint[1])==Vector2.ONE,"Keep original non-CUT BG pixels and footprint")
  backgrounds[cell]=item
 for lot:Dictionary in pool_data.lots:
  for item:Dictionary in lot.tuples:
   var cell=Vector2i(item.cell[0],item.cell[1]);var index=cell.y*row.size.x+cell.x;var g:Dictionary=Art.data().graphics[str(int(item.graphic))]
   assert(not water.has(cell)and not backgrounds.has(cell)and not(row.bits[index>>3]&(1<<(index&7))),"Only disjoint closed original water cells")
   assert(row.raw.decode_u16(20+index*2)==int(item.native_graphic)and row.raw.decode_u16(20+(cells+index)*2)==int(item.original_pg1)and g.rgba_sha256==item.rgba_sha256,"Original water/PG1 tuples and source pixels remain exact")
   water[cell]=item
 assert(houses.size()==3 and backgrounds.size()==int(data.changed_tuple_count)and water.size()==313 and not houses.has(Vector2i(58,191)),"Only three matching northern compounds and313audited water cells; southern different layout retained")
func owns_roof(cell:Vector2i,serial:int)->bool:return houses.has(cell)and serial==1233287
func owns_background(cell:Vector2i,serial:int)->bool:return backgrounds.has(cell)and int(backgrounds[cell].graphic)==serial or water.has(cell)and int(water[cell].graphic)==serial
func build(root:Node3D,row:Dictionary):
 var proof=Base.build_floor_meshes(root,row,backgrounds,water,pool_data,CLEAN,WATER,"MinokiaGreenTower")
 proof.merge({"houses":houses.size(),"southern_source_unchanged":true})
 root.set_meta("minokia_green_tower_compounds",proof)
