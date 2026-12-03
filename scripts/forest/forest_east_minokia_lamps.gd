extends RefCounted
## Reuse the complete matching lamp master only at the original Minokia placements.
const Posts=preload("res://scripts/forest/forest_east_architecture_posts.gd")
const ROOT="res://assets/maps/falan/east_region/classic_architecture/posts/"
static var prepared:Mesh
static func mesh(g:Dictionary)->Mesh:
 if prepared!=null:return prepared
 var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json")).graphics["10424"]
 assert(g.rgba_sha256==spec.source_rgba_sha256 and Vector2(g.origin[0],g.origin[1])==Vector2(spec.origin[0],spec.origin[1])and Vector2(g.footprint[0],g.footprint[1])==Vector2.ONE and int(g.ground)==0,"Preserve the exact original10424 lamp drawing and anchor")
 prepared=load("res://assets/maps/falan/east_region/native_signs/10424-lamp.res")
 assert(prepared.get_meta("source_rgba_sha256")==g.rgba_sha256,"Prepared lamp must retain original source art")
 for path in prepared.get_meta("source_inputs"):
  assert(FileAccess.get_sha256(path)==prepared.get_meta("source_inputs")[path],"Rebuild stale prepared lamp: "+path)
 return prepared
