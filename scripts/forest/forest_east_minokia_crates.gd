extends RefCounted
## Original five shipping crates, with physical planks and source-sized frames.
const East=preload("res://scripts/forest/forest_east_region_art.gd")
const Parts=preload("res://scripts/forest/forest_il_laruka_buildings.gd")
const Tiles=preload("res://assets/maps/original_crossgate/building-surfaces.gd")
const ROOT="res://assets/maps/falan/east_region/minokia_crates/"
const IDS=[11016,11018]
static var catalog:Dictionary={}
static var meshes:Dictionary={}
class ClosedSkin extends East.PreparedSkin:
 func box(bounds:AABB):
  super.box(bounds)
  # The shared scenery box omits its underside; reachable reverse views need closed planks.
  var a=bounds.position;var b=bounds.end
  quad(Vector3(a.x,a.y,b.z),Vector3(b.x,a.y,b.z),Vector3(b.x,a.y,a.z),Vector3(a.x,a.y,a.z))
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
static func validate(row:Dictionary):
 assert(row.size==Vector2i(200,200))
 for item in [[row.raw,data().source_raw_sha256],[row.bits,data().source_walk_sha256]]:
  var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(item[0]);assert(h.finish().hex_encode()==item[1],"Original Minokia crate source/walk")
 for p:Dictionary in data().placements:
  var i=int(p.cell[1])*row.size.x+int(p.cell[0]);assert(row.raw.decode_u16(20+(row.size.x*row.size.y+i)*2)==int(p.serial))
static func owns(cell:Vector2i,serial:int)->bool:
 for p:Dictionary in data().placements:
  if int(p.serial)==serial and cell==Vector2i(p.cell[0],p.cell[1]):return true
 return false
static func mesh(serial:int,g:Dictionary)->Mesh:
 if meshes.has(serial):return meshes[serial]
 var row:Dictionary=data().graphics[str(serial)];assert(g.rgba_sha256==row.source_rgba_sha256 and g.origin==row.origin and g.footprint==row.footprint)
 var result:Mesh=load(ROOT+str(serial)+".res");assert(result.get_meta("native_minokia_crate",0)==serial and result.get_meta("source_rgba_sha256")==g.rgba_sha256)
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale crate: "+path)
 meshes[serial]=result;return result
static func build(serial:int)->Mesh:
 var row:Dictionary=data().graphics[str(serial)];var feet=[]
 for p:Array in row.feet:
  var u=float(p[0])+float(row.origin[0]);var v=float(p[1])+float(row.origin[1]);feet.append(Vector3(u*3./64.-v/16.,0,u*3./64.+v/16.))
 var x:Vector3=feet[2]-feet[1];var z:Vector3=feet[1]-feet[0];var w=x.length();var d=z.length();var h=float(row.height_pixels)*.045
 var pose=Transform3D(Basis(x.normalized(),Vector3.UP,z.normalized()),feet[0]);assert(pose.basis.determinant()>.95)
 var wood=ClosedSkin.new([],load("res://assets/maps/original_crossgate/building-surfaces.png"),.045);wood.tiles=Tiles.TILES;wood.part="tina_box_inner";wood.pitches={"tina_box_plank":1.4,"tina_crate_trim":1.4,"tina_box_inner":1.4}
 wood.box(AABB(Vector3(.07,.02,.07),Vector3(w-.14,h-.10,d-.14)))
 wood.part="tina_box_plank";var rows=maxi(4,roundi(h/.34));var step=(h-.12)/rows
 for j in rows:
  var y=.06+j*step
  for at in [0.,d-.075]:wood.box(AABB(Vector3(.08,y,at),Vector3(w-.16,step-.018,.075)))
  for at in [0.,w-.075]:wood.box(AABB(Vector3(at,y,.08),Vector3(.075,step-.018,d-.16)))
 var boards=maxi(4,roundi(d/.38));var span=d/boards
 for j in boards:wood.box(AABB(Vector3(0,h-.075,j*span+.009),Vector3(w,.075,span-.018)))
 wood.part="tina_crate_trim";var trim=.12 if serial==11018 else .17
 for a in [0.,w-trim]:
  for b in [0.,d-trim]:wood.box(AABB(Vector3(a,0,b),Vector3(trim,h,trim)))
 for y in [.03,h-trim]:
  for b in [0.,d-trim]:wood.box(AABB(Vector3(0,y,b),Vector3(w,trim,trim)))
  for a in [0.,w-trim]:wood.box(AABB(Vector3(a,y,0),Vector3(trim,trim,d)))
 for b in [-.02,d+.02]:Parts.bar(wood,Vector3(trim,trim,b),Vector3(w-trim,h-trim,b),trim*.65)
 for a in [-.02,w+.02]:Parts.bar(wood,Vector3(a,trim,trim),Vector3(a,h-trim,d-trim),trim*.65)
 Parts.bar(wood,Vector3(trim,h+.015,trim),Vector3(w-trim,h+.015,d-trim),trim*.6)
 var physical=East.transformed_existing(wood.finish(),pose)
 var paint=East.PreparedSkin.new([Rect2(0,0,row.size[0],row.size[1]),-Vector2(row.origin[0],row.origin[1]),Vector2.ONE,0],load(ROOT+str(serial)+"-paint.png"),.045)
 var arrays:Array=physical.get_meta("east_cpu_arrays")[0];var view=Vector3(-1,.72,1).normalized()
 for i in arrays[Mesh.ARRAY_VERTEX].size():
  var normal:Vector3=arrays[Mesh.ARRAY_NORMAL][i]
  if normal.dot(view)>.15:paint.projected_vertex(arrays[Mesh.ARRAY_VERTEX][i]+normal*.002,normal,arrays[Mesh.ARRAY_VERTEX][i])
 var result=East.combine([physical,paint.finish()]);result.set_meta("physical_surface_count",1);result.set_meta("observed_ground_corners",feet);result.set_meta("observed_height",h)
 return result
