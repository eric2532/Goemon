extends RefCounted
## Source-specific11080uses the existing arched timber/stone/metal construction.
const Parts=preload("res://scripts/forest/forest_east_il_gate_parts.gd")
const ROOT="res://assets/maps/falan/east_region/native_gate_11080/"
static var catalog:Dictionary={}
static var prepared:Mesh
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
static func mesh(g:Dictionary)->Mesh:
 if prepared!=null:return prepared
 var spec=data()
 assert(g.rgba_sha256==spec.source_rgba_sha256 and Vector2(g.origin[0],g.origin[1])==Vector2(spec.origin[0],spec.origin[1])and Vector2(g.footprint[0],g.footprint[1])==Vector2(spec.footprint[0],spec.footprint[1]),"Original11080native identity/frame")
 var result:Mesh=load(ROOT+"11080.res");assert(result.get_meta("native_arched_gate",0)==11080)
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale native11080: "+path)
 prepared=result;return result
static func build()->Mesh:return Parts.build(11080,data(),ROOT)
