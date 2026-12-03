extends RefCounted
## Source-specific ivy over a brick plinth/column; original map owns anchors and collision.
const IDS=[10464]
const SOURCES=[33500,46010,51002]
const ROOT="res://assets/maps/falan/east_region/native_topiary/"
static var prepared:Mesh
static func owns(source:int,serial:int)->bool:return source in SOURCES and serial==10464
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial==10464)
 if prepared!=null:return prepared
 var result:Mesh=load(ROOT+"10464.res")
 assert(result!=null and result.get_meta("native_topiary",0)==serial and result.get_meta("source_rgba_sha256")==g.rgba_sha256 and result.get_meta("source_origin")==g.origin and result.get_meta("source_masonry_base",false)and not result.get_meta("invented_wood_roots",true),"Preserve original ivy/masonry source identity")
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale source topiary: "+path)
 prepared=result
 return prepared
