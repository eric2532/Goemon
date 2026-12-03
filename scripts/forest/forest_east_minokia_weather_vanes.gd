extends RefCounted
## Source-matched metal cutouts on round posts; immutable masters are prepared offline.
const ROOT="res://assets/maps/falan/east_region/native_signs/"
const DATA="res://assets/maps/falan/east_region/classic_architecture/posts/data.json"
const IDS=[10718,10719,10720,10721]
static var meshes:Dictionary={}
static func mesh(serial:int,g:Dictionary)->Mesh:
 if meshes.has(serial):return meshes[serial]
 assert(serial in IDS,"Only the four reviewed native weather-vane drawings")
 var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DATA)).graphics[str(serial)]
 assert(g.rgba_sha256==spec.source_rgba_sha256 and Vector2(g.origin[0],g.origin[1])==Vector2(spec.origin[0],spec.origin[1])and Vector2(g.footprint[0],g.footprint[1])==Vector2.ONE and int(g.ground)==0,"Preserve the original native vane image and foot")
 var result:Mesh=load(ROOT+str(serial)+"-post.res")
 assert(result.get_meta("minokia_native_post",0)==serial and result.get_meta("source_rgba_sha256","")==g.rgba_sha256,"Prepared weather vane must match native source")
 for path in result.get_meta("source_inputs"):
  assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale prepared weather vane: "+path)
 meshes[serial]=result;return result
