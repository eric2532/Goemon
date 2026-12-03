extends RefCounted
## One cached source-sized brick pier; original map retains placement and collision.
const ROOT="res://assets/maps/falan/east_region/native_brick_piers/"
const SOURCES=[33000,33298,33500,43000,43100,45013,46005,46010,46026]
static var prepared:Mesh
static func mesh(g:Dictionary)->Mesh:
 if prepared!=null:return prepared
 var result:Mesh=load(ROOT+"10463.res")
 assert(result!=null and result.get_meta("native_brick_pier",0)==10463 and result.get_meta("source_rgba_sha256")==g.rgba_sha256 and result.get_meta("source_origin")==g.origin,"Preserve original brick pier paint/origin")
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale brick pier: "+path)
 prepared=result;return result
