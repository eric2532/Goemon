extends RefCounted
## One prepared master at original Ghana PG1anchors; no gameplay ownership.
const ROOT="res://assets/maps/falan/east_region/ghana_stockade/"
static var catalog:Dictionary={}
static var prepared:Mesh
static var cells:Dictionary={}
static var shapes:Dictionary={}
static var variants:Dictionary={}
static var shape_cells:Dictionary={}
static func shape_data()->Dictionary:
 if shapes.is_empty():
  shapes=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"shapes.json"))
  for p:Dictionary in shapes.placements:shape_cells[Vector2i(p.cell[0],p.cell[1])]=int(p.serial)
 return shapes
static func data()->Dictionary:
 if catalog.is_empty():
  catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
  for p:Dictionary in catalog.placements:cells[Vector2i(p.cell[0],p.cell[1])]=true
 return catalog
static func validate(row:Dictionary):
 var source=data();assert(row.size==Vector2i(source.size[0],source.size[1]))
 for item in [[row.raw,source.source_raw_sha256],[row.bits,source.source_walk_sha256]]:
  var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(item[0]);assert(h.finish().hex_encode()==item[1],"Original Ghana stockade map/walk")
 for cell:Vector2i in cells:
  var i=cell.y*row.size.x+cell.x;assert(row.raw.decode_u16(20+(row.size.x*row.size.y+i)*2)==11145,"Original Ghana11145PG1tuple")
 var additions=shape_data();assert(additions.source_raw_sha256==source.source_raw_sha256 and additions.source_walk_sha256==source.source_walk_sha256 and additions.size==source.size)
 for cell:Vector2i in shape_cells:
  var i=cell.y*row.size.x+cell.x;assert(row.raw.decode_u16(20+(row.size.x*row.size.y+i)*2)==shape_cells[cell],"Original Ghana stockade shape PG1tuple")
static func owns(cell:Vector2i,serial:int)->bool:return cells.has(cell)if serial==11145 else shape_cells.get(cell,0)==serial
static func mesh(g:Dictionary,serial:int=11145)->Mesh:
 if serial!=11145:
  if variants.has(serial):return variants[serial]
  var spec:Dictionary=shape_data().graphics[str(serial)];assert(g.rgba_sha256==spec.source_rgba_sha256 and g.origin==spec.origin and g.footprint==spec.footprint)
  var result:Mesh=load(ROOT+str(serial)+".res");assert(result.get_meta("native_ghana_stockade",0)==serial and result.get_meta("source_rgba_sha256")==g.rgba_sha256)
  for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale stockade shape: "+path)
  variants[serial]=result;return result
 if prepared!=null:return prepared
 var row:Dictionary=data().graphics["11145"];assert(g.rgba_sha256==row.source_rgba_sha256 and g.origin==row.origin and g.footprint==row.footprint)
 prepared=load(ROOT+"11145.res");assert(prepared.get_meta("native_ghana_stockade",0)==11145 and prepared.get_meta("source_rgba_sha256")==g.rgba_sha256)
 for path in prepared.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==prepared.get_meta("source_inputs")[path],"Rebuild stale Ghana stockade: "+path)
 return prepared
