extends RefCounted
## Original source placements share the three prepared gate/log-screen masters.
const Models=preload("res://scripts/forest/forest_east_minokia_timber.gd")
const ROOT="res://assets/maps/falan/east_region/regional_timber/"
const SOURCES=[16503,16519,31917,32087,32276,33000,33200,33219,33220,33234,33235,33236,33237,33238,33298,33500,40000,40001,40002,40003,40004,40005,40006,43000,43100,43500,43600,43700,43900,45013,46005,46026,59001]
static var catalog:Dictionary={}
var cells:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
func _init(source:int,row:Dictionary):
 assert(source in SOURCES and data().maps.size()==SOURCES.size(),"Only reconciled original regional timber maps")
 var spec:Dictionary=data().maps[str(source)];assert(row.size==Vector2i(spec.size[0],spec.size[1]),"Original regional timber map dimensions")
 for item in [[row.raw,spec.source_raw_sha256],[row.bits,spec.source_walk_sha256]]:
  var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(item[0]);assert(h.finish().hex_encode()==item[1],"Original regional timber map/walk hash "+str(source))
 for p:Dictionary in spec.placements:
  var cell=Vector2i(p.cell[0],p.cell[1]);var serial=int(p.serial);var index=cell.y*row.size.x+cell.x
  assert(serial in Models.IDS and not cells.has(cell)and row.raw.decode_u16(20+(row.size.x*row.size.y+index)*2)==serial,"Exact original timber PG1 tuple "+str(source))
  cells[cell]=serial
 if source in[33000,33298,33500]:
  var additions:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"gate_11080.json"));assert(additions.source_maps==3 and additions.placements==3)
  var gate:Dictionary=additions.maps[str(source)]
  assert(gate.size==spec.size and gate.source_raw_sha256==spec.source_raw_sha256 and gate.source_walk_sha256==spec.source_walk_sha256,"Original11080map/walk identity")
  for p:Dictionary in gate.placements:
   var cell=Vector2i(p.cell[0],p.cell[1]);var index=cell.y*row.size.x+cell.x
   assert(int(p.serial)==11080 and not cells.has(cell)and row.raw.decode_u16(20+(row.size.x*row.size.y+index)*2)==11080,"Exact additional11080PG1tuple")
   cells[cell]=11080
func owns(cell:Vector2i,serial:int)->bool:return cells.get(cell,0)==serial
func mesh(serial:int,g:Dictionary)->Mesh:
 if serial==11080:return load("res://scripts/forest/forest_east_gate_11080.gd").mesh(g)
 return Models.mesh(serial,g)
