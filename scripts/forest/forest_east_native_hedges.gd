extends RefCounted
## Complete prepared crowns and separate masonry; original maps retain all gameplay ownership.
const IDS=[10465,10467,10468]
const SOURCES=[33500,43000,43100,43500,43700,45013,46005,46010,46026,51002]
const ROOT="res://assets/maps/falan/east_region/native_hedges/"
static var prepared:Dictionary={}
static func owns(source:int,serial:int)->bool:return source in SOURCES and serial in IDS
static func mesh(serial:int,g:Dictionary)->Mesh:
 var result:Mesh=prepared[serial]if prepared.has(serial)else load(ROOT+str(serial)+".res")
 assert(result.get_meta("native_hedge",0)==serial and result.get_meta("source_origin")==g.origin and result.get_meta("source_rgba_sha256")==g.rgba_sha256,"Preserve original native hedge identity and anchor")
 if prepared.has(serial):return result
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale native hedge: "+path)
 prepared[serial]=result;return result
