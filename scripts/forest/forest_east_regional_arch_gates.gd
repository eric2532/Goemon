extends RefCounted
## Original PG1tuples only; reuse the four unchanged prepared Minokia masters.
const Models=preload("res://scripts/forest/forest_east_minokia_arch_gates.gd")
const ROOT="res://assets/maps/falan/east_region/regional_arch_gates/"
const SOURCES=[33000,33200,33219,33220,33298,33500,40000,40001,40002,40003,40004,40005,40006,43000,43100,43700,43900,44000,45013,46005,46026,59001]
static var catalog:Dictionary={}
var cells:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
func _init(source:int,row:Dictionary):
 var spec:Dictionary=data().maps[str(source)];assert(row.size==Vector2i(spec.size[0],spec.size[1]),"Original regional arch/gate map size")
 for item in [[row.raw,spec.source_raw_sha256],[row.bits,spec.source_walk_sha256]]:
  var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(item[0]);assert(h.finish().hex_encode()==item[1],"Original regional arch/gate raw/walk")
 for p:Dictionary in spec.placements:
  var cell=Vector2i(p.cell[0],p.cell[1]);var serial=int(p.serial);assert(not cells.has(cell));var index=cell.y*row.size.x+cell.x
  assert(row.raw.decode_u16(20+(row.size.x*row.size.y+index)*2)==serial,"Original regional arch/gate PG1tuple");cells[cell]=serial
func owns(cell:Vector2i,serial:int)->bool:return cells.get(cell,-1)==serial
func mesh(serial:int,g:Dictionary)->Mesh:return Models.mesh(serial,g)
