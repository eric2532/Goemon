extends RefCounted
const IDS=[10466,10469,10470,10471]
const SOURCES=[33500,43000,43100,43141,43700,45013,46005,46010,46026,51002]
const ROOT="res://assets/maps/falan/east_region/native_hedges/variants/"
static var prepared:Dictionary={}
static func owns(source:int,serial:int)->bool:return source in SOURCES and serial in IDS
static func mesh(serial:int,g:Dictionary)->Mesh:
 var result:Mesh=prepared[serial]if prepared.has(serial)else load(ROOT+str(serial)+".res")
 assert(result.get_meta("native_hedge_variant",0)==serial and result.get_meta("source_origin")==g.origin and result.get_meta("source_rgba_sha256")==g.rgba_sha256,"Keep exact original hedge variant and source frame")
 if prepared.has(serial):return result
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale native hedge variant: "+path)
 prepared[serial]=result;return result
