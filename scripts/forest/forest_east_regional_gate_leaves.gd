extends RefCounted
## Source PG1 gate leaves only; shared saved meshes and unchanged gameplay ownership.
const ROOT="res://assets/maps/falan/east_region/regional_gate_leaves/"
const MODELS="res://assets/maps/falan/east_region/il_gate_parts/"
const SOURCES=[33000,33298,33500,43000,43600,43700]
static var catalog:Dictionary={}
static var meshes:Dictionary={}
var cells:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
func _init(source:int,row:Dictionary):
 var spec:Dictionary=data().maps[str(source)];assert(row.size==Vector2i(spec.size[0],spec.size[1]),"Original gate map size")
 for item in [[row.raw,spec.source_raw_sha256],[row.bits,spec.source_walk_sha256]]:
  var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(item[0]);assert(h.finish().hex_encode()==item[1],"Original gate map/walk")
 for p:Dictionary in spec.placements:
  var cell=Vector2i(p.cell[0],p.cell[1]);var serial=int(p.serial);assert(not cells.has(cell));var index=cell.y*row.size.x+cell.x
  assert(row.raw.decode_u16(20+(row.size.x*row.size.y+index)*2)==serial,"Original gate PG1tuple");cells[cell]=serial
func owns(cell:Vector2i,serial:int)->bool:return cells.get(cell,-1)==serial
static func mesh(serial:int,g:Dictionary)->Mesh:
 if meshes.has(serial):return meshes[serial]
 var spec:Dictionary=data().graphics[str(serial)]
 assert(g.rgba_sha256==spec.native_rgba_sha256 and Vector2(g.origin[0],g.origin[1])==Vector2(spec.origin[0],spec.origin[1])and Vector2(g.footprint[0],g.footprint[1])==Vector2(spec.footprint[0],spec.footprint[1]),"Original gate crop/frame")
 var result:Mesh=load(MODELS+str(serial)+".res");assert(result.get_meta("native_regional_gate_leaf",0)==serial and result.get_meta("source_rgba_sha256")==g.rgba_sha256)
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale gate leaf: "+path)
 meshes[serial]=result;return result
