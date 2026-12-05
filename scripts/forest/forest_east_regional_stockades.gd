extends RefCounted
## Only original PG1placements; five shared saved meshes, no gameplay ownership.
const Models=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const ROOT="res://assets/maps/falan/east_region/regional_stockades/"
const SOURCES=[16503,16519,31917,31954,32087,32276,33000,33200,33219,33234,33235,33236,33237,33238,33298,40000,40001,40002,40003,40004,40005,40006,43000,43600,43700,43900,59001]
static var catalog:Dictionary={}
var cells:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
func _init(source:int,row:Dictionary):
 var spec:Dictionary=data().maps[str(source)];assert(row.size==Vector2i(spec.size[0],spec.size[1]),"Original regional stockade map size")
 for item in [[row.raw,spec.source_raw_sha256],[row.bits,spec.source_walk_sha256]]:
  var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(item[0]);assert(hash_.finish().hex_encode()==item[1],"Original regional stockade raw/walk")
 for p:Dictionary in spec.placements:
  var cell=Vector2i(p.cell[0],p.cell[1]);var serial=int(p.serial);assert(not cells.has(cell));var i=cell.y*row.size.x+cell.x
  assert(row.raw.decode_u16(20+(row.size.x*row.size.y+i)*2)==serial,"Original regional stockade PG1tuple");cells[cell]=serial
func owns(cell:Vector2i,serial:int)->bool:return cells.get(cell,-1)==serial
func mesh(serial:int,g:Dictionary)->Mesh:return Models.mesh(g,serial)
