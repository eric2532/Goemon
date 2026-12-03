extends RefCounted
## Complete source-sized Falan wood/metal boards; original map owner retains placement/physics.
const IDS=[10413,10415,10416]
const SOURCES=[33500,35007,43000,43500,43630,43700,43720,46038]
const ROOT="res://assets/maps/falan/east_region/native_noticeboards/"
static var prepared:Dictionary={}
static func owns(source:int,serial:int)->bool:return source in SOURCES and serial in IDS
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial in IDS)
 var result:Mesh=prepared[serial]if prepared.has(serial)else load(ROOT+str(serial)+".res")
 assert(result!=null and result.get_meta("native_noticeboard",0)==serial and result.get_meta("source_rgba_sha256")==g.rgba_sha256 and result.get_meta("source_origin")==g.origin,"Preserve exact native board/origin")
 if prepared.has(serial):return result
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale reused native board: "+path)
 prepared[serial]=result
 return result
