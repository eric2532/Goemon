extends RefCounted
## Native low brick beds reuse the complete, source-matched Falan masters.
const IDS=[10427,10452,10453]
const SOURCES=[32234,33000,33200,33219,33222,33298,33500,41019,41022,43000,43100,43130,43135,43175,43500,43900,45013,45014,46005,46009,46010,46026]
const ROOT="res://assets/maps/falan/east_region/native_planters/"
static var prepared:Dictionary={}
static func owns(source:int,serial:int)->bool:return source in SOURCES and serial in IDS
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial in IDS,"Only the three measured original low brick bed families")
 var result:Mesh=prepared[serial]if prepared.has(serial)else load(ROOT+str(serial)+".res")
 assert(result.get_meta("minokia_native_planter",0)==serial and result.get_meta("source_rgba_sha256")==g.rgba_sha256 and result.get_meta("source_origin")==g.origin,"Preserve exact original planter art, origin and placement frame")
 if prepared.has(serial):return result
 for path in result.get_meta("source_inputs"):
  assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale reused Minokia planter: "+path)
 prepared[serial]=result
 return result
