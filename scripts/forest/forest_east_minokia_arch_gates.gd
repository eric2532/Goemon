extends RefCounted
## Five original scenery placements; the existing map retains collision and travel.
const East=preload("res://scripts/forest/forest_east_region_art.gd")
const Gates=preload("res://scripts/forest/forest_east_il_gate_parts.gd")
const Shapes=preload("res://scripts/forest/forest_falan_building_shapes.gd")
const Fort=preload("res://scripts/forest/forest_stone_fort.gd")
const ROOT="res://assets/maps/falan/east_region/minokia_arch_gates/"
const IDS=[11331,11332,11075,11076]
static var catalog:Dictionary={}
static var meshes:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
static func validate(row:Dictionary):
 assert(row.size==Vector2i(200,200),"Only original complete Minokia source")
 for item in [[row.raw,data().source_raw_sha256],[row.bits,data().source_walk_sha256]]:
  var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(item[0]);assert(hash_.finish().hex_encode()==item[1],"Original arch/gate map and walk remain exact")
 for item:Dictionary in data().placements:
  var index=int(item.cell[1])*row.size.x+int(item.cell[0]);assert(row.raw.decode_u16(20+(row.size.x*row.size.y+index)*2)==int(item.serial),"Original five arch/gate PG1 tuples remain exact")
static func owns(cell:Vector2i,serial:int)->bool:
 for item:Dictionary in data().placements:
  if int(item.serial)==serial and cell==Vector2i(item.cell[0],item.cell[1]):return true
 return false
static func mesh(serial:int,g:Dictionary)->Mesh:
 if meshes.has(serial):return meshes[serial]
 var row:Dictionary=data().graphics[str(serial)]
 assert(serial in IDS and g.rgba_sha256==row.source_rgba_sha256 and g.origin==row.origin and g.footprint==row.footprint,"Original Minokia arch/gate source identity")
 var result:Mesh=load(ROOT+str(serial)+".res")
 assert(result.get_meta("native_minokia_arch_gate",0)==serial and result.get_meta("source_rgba_sha256")==g.rgba_sha256)
 assert(result.get_surface_count()==(3 if serial in [11331,11332]else 9),"Prepared arch/gate has all physical and painted surfaces")
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale Minokia arch/gate: "+path)
 meshes[serial]=result;return result
static func build(serial:int)->Mesh:
 var row:Dictionary=data().graphics[str(serial)]
 if serial in [11075,11076]:return Gates.build(serial,row,ROOT)
 var image=Image.load_from_file(ROOT+str(serial)+"-face-mask.png");var mask=BitMap.new();mask.create(image.get_size())
 for y in image.get_height():
  for x in image.get_width():mask.set_bit(x,y,image.get_pixel(x,y).r>.5)
 var best=PackedVector2Array();var area=0.
 for polygon:PackedVector2Array in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,image.get_size()),1.2):
  var value=0.
  for i in polygon.size():value+=polygon[i].cross(polygon[(i+1)%polygon.size()])
  if absf(value)>area:area=absf(value);best=polygon
 assert(best.size()>8,"Source inverse extrusion retains the arch opening and stepped crown")
 var profile=PackedVector2Array()
 for p:Vector2 in best:
  var x=(p.x+float(row.origin[0]))*3./32.-float(row.front_z)
  profile.append(Vector2(x,((float(row.front_z)-x)*8.-p.y-float(row.origin[1]))*.045))
 # The independently drawn halves leave a short crown gap; infer bedding only at their terminal stones.
 var end=INF if serial==11331 else -INF
 for p:Vector2 in profile:end=minf(end,p.x)if serial==11331 else maxf(end,p.x)
 for i in profile.size():
  if absf(profile[i].x-end)<.65:profile[i].x+=-.45 if serial==11331 else .45
 var raw=Shapes.extrude(profile,float(row.depth)).surface_get_arrays(0);var points:PackedVector3Array=raw[Mesh.ARRAY_VERTEX]
 for i in points.size():points[i].z+=float(row.front_z)-float(row.depth)*.5
 raw[Mesh.ARRAY_VERTEX]=points
 var material=Fort.material(Color("786b52"),true).duplicate();material.set_shader_parameter("masonry_tile",Vector2(1.4,.72));material.set_shader_parameter("weathered_masonry",true);material.set_shader_parameter("weathered_masonry_strength",.35)
 var front=East.PreparedSkin.new([Rect2(0,0,row.size[0],row.size[1]),-Vector2(row.origin[0],row.origin[1]),Vector2.ONE,0],load(ROOT+str(serial)+"-front.png"),.045)
 var eye=Vector3(-1,.72,1).normalized()
 var stone=[];stone.resize(Mesh.ARRAY_MAX);var caps=[];caps.resize(Mesh.ARRAY_MAX)
 for arrays:Array in [stone,caps]:
  arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array();arrays[Mesh.ARRAY_NORMAL]=PackedVector3Array()
 var cap_paint=East.Source.material(load(ROOT+str(serial)+"-moss.png")).duplicate();cap_paint.set_shader_parameter("original_palette",false);cap_paint.set_shader_parameter("alpha_cutout",false);cap_paint.set_shader_parameter("base_color",Color(.72,.78,.62))
 var cap_uv=PackedVector2Array()
 for i in points.size():
  var n:Vector3=raw[Mesh.ARRAY_NORMAL][i]
  var first=i-i%3;var lowest=minf(points[first].y,minf(points[first+1].y,points[first+2].y))
  var top=n.y>.3 and lowest>(5.1 if serial==11331 else 6.1)
  for attribute in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
   if top:caps[attribute].append(raw[attribute][i])
   else:stone[attribute].append(raw[attribute][i])
  if top:cap_uv.append(Vector2(points[i].x,points[i].z)/.65)
  elif n.dot(eye)>.5:front.projected_vertex(points[i]+n*.004,n,points[i])
 caps[Mesh.ARRAY_TEX_UV]=cap_uv
 var paint=front.finish();var result=ArrayMesh.new();var parts=[stone,caps,paint.get_meta("east_cpu_arrays")[0]];var materials=[material,cap_paint,paint.surface_get_material(0)]
 for i in parts.size():result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts[i]);result.surface_set_material(i,materials[i])
 result.set_meta("east_cpu_arrays",parts);result.set_meta("physical_surface_count",2)
 return result
