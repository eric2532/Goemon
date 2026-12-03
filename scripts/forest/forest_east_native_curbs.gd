extends RefCounted
## Bounded Minokia UV repair; retain the existing parapet's exact solid geometry.
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const ROOT="res://assets/maps/falan/east_region/native_curbs/"
static var meshes:Dictionary={}
static var contract:Dictionary={}
static var paint:Material

static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial in [10627,10628])
 if meshes.has(serial):return meshes[serial]
 if contract.is_empty():contract=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 var native:Dictionary=contract.graphics[str(serial)]
 for key in ["rect","origin","footprint","rgba_sha256"]:assert(native[key]==g[key],"Regenerate source-pinned curb paint")
 var height=Forms.source_height(g)
 var skin=Source.new([Rect2(g.rect[0],g.rect[1],g.rect[2],g.rect[3]),-Vector2(g.origin[0],g.origin[1]),Vector2.ONE,0],Art.solid_texture(int(g.page)),.045)
 Forms.parapet(skin,serial,3.,3.,height,Vector3.ZERO)
 var original:Array=skin.surface.commit_to_arrays()
 var arrays:Array=original.duplicate(true)
 var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
 # The old isometric projection pasted the drawn side and dark back onto the cap.
 # Map each existing planar face to its own native brick or coping sample instead.
 for start in range(0,vertices.size(),6):
  var low=INF;var high=-INF;var across_low=INF;var across_high=-INF
  var side=absf(normals[start].y)<.5
  var tangent=Vector3.BACK if absf(normals[start].x)>.5 else Vector3.RIGHT
  for i in range(start,mini(start+6,vertices.size())):
   low=minf(low,vertices[i].y);high=maxf(high,vertices[i].y)
   across_low=minf(across_low,vertices[i].dot(tangent));across_high=maxf(across_high,vertices[i].dot(tangent))
  var brick=side and high<height*.80
  for i in range(start,mini(start+6,vertices.size())):
   var point:Vector3=vertices[i]
   var u=(point.dot(tangent)-across_low)/maxf(.001,across_high-across_low)
   var v=(high-point.y)/maxf(.001,high-low) if side else (point.z+1.5)/3.
   if not side:u=(point.x+1.5)/3.
   uv[i]=Vector2((1.+u*126.+(0. if brick else 128.))/256.,(1.+v*126.)/128.)
 arrays[Mesh.ARRAY_TEX_UV]=uv
 var result=ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 if paint==null:paint=Source.material(load(ROOT+"surfaces.png"))
 result.surface_set_material(0,paint)
 result.set_meta("native_curb_arrays",[Source.committed_arrays(arrays)])
 result.set_meta("native_curb_original_arrays",[Source.committed_arrays(original)])
 result.set_meta("native_curb_uv_only",serial)
 result.set_meta("source_rgba_sha256",g.rgba_sha256)
 meshes[serial]=result;return result
