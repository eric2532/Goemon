extends RefCounted
## Offline Ghana11145 master: original stone sections and existing closed log primitives.
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Village=preload("res://scripts/forest/forest_east_village_props.gd")
static func build(g:Dictionary,row:Dictionary)->Mesh:
 if int(row.get("serial",11145))!=11145:return build_section(g,row)
 return build_11145(g,row)
static func build_11145(g:Dictionary,row:Dictionary)->Mesh:
 var raw:Mesh=Forms.Street.wall_mesh(11145,g);var measured:Mesh=Village.village_measured(raw);var split:Mesh=Village.rounded_stockade(11145,measured)
 var offset=float(row.wall_offset);var depth=float(row.depth);var low=INF
 for pixel:Array in Forms.Street.wall_outlines["11145"].outline:
  var across=(float(pixel[0])+float(g.origin[0]))*3./32.-offset
  low=minf(low,(-float(g.origin[1])+(offset-across)*8.-float(pixel[1]))*.1)
 var seam=(-float(g.origin[1])+(offset-((float(row.stone_seam_pixel[0])+float(g.origin[0]))*3./32.-offset))*8.-float(row.stone_seam_pixel[1]))*.045-low*.45
 var native_arrays:Array=split.surface_get_arrays(0);var native_stone=SurfaceTool.new();native_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(0,native_arrays[Mesh.ARRAY_VERTEX].size(),3):
  var keep=true
  for j in 3:keep=keep and native_arrays[Mesh.ARRAY_VERTEX][i+j].y<=seam+.0001
  if not keep:continue
  for j in 3:
   native_stone.set_normal(native_arrays[Mesh.ARRAY_NORMAL][i+j]);native_stone.set_uv(native_arrays[Mesh.ARRAY_TEX_UV][i+j]);native_stone.add_vertex(native_arrays[Mesh.ARRAY_VERTEX][i+j])
 var stone:Mesh=native_stone.commit();stone.surface_set_material(0,split.surface_get_material(0))
 var wood=Forms.Street.Harbor.structure();var native=Forms.Street.Harbor.skin(g);var cuts=[];var centers=[];var lowest=INF
 for cut:Array in row.cut_centers:
  var pixel=Vector2(cut[0],cut[1])
  var center=Vector3((pixel.x+float(g.origin[0]))*3./32.-(offset-depth*.5),0.,offset-depth*.5)
  var high=(-float(g.origin[1])+(center.z-center.x)*8.-pixel.y)*.045-low*.45
  centers.append(center);lowest=minf(lowest,high)
  var log_skin=Forms.Street.Harbor.structure();Forms.Tina.timber_log(log_skin,Vector3.ZERO,Vector3.BACK,high-seam,float(row.radius),"tina_hollow_bark","tina_log_end")
  var placed=Transform3D(Basis(Quaternion(Vector3.BACK,Vector3.UP)),center+Vector3.UP*(seam+high)*.5)
  var mesh:Mesh=log_skin.finish();Forms.append(wood,mesh,placed);cuts.append({"native_pixel":pixel,"world_center":Vector3(center.x,high,center.z)})
  var a:Array=mesh.surface_get_arrays(0)
  for i in range(0,a[Mesh.ARRAY_VERTEX].size(),3):
   var n:Vector3=placed.basis*a[Mesh.ARRAY_NORMAL][i]
   if n.z<.15:continue
   for j in 3:
    var at:Vector3=placed*a[Mesh.ARRAY_VERTEX][i+j];var normal:Vector3=placed.basis*a[Mesh.ARRAY_NORMAL][i+j]
    var source=Vector2(-float(g.origin[0])+(at.x+at.z)*32./3.,-float(g.origin[1])+(at.z-at.x)*8.-(at.y+low*.45)/.045)
    source=source.clamp(Vector2(.5,.5),Vector2(g.rect[2]-.5,g.rect[3]-.5))
    native.surface.set_normal(normal);native.surface.set_uv((Vector2(g.rect[0],g.rect[1])+source)/native.texture.get_size());native.surface.add_vertex(at+normal*.003)
 for fraction in [.42,.69]:
  var a:Vector3=centers[0]+Vector3.FORWARD*(float(row.radius)+.03);var b:Vector3=centers[-1]+Vector3.FORWARD*(float(row.radius)+.03)
  a.y=lerpf(seam,lowest,fraction);b.y=a.y;Forms.Street.Harbor.rod(wood,a,b,.035,"tina_fence_rope")
 return finish(stone,split,wood,native,cuts,seam,low)

static func finish(stone:Mesh,split:Mesh,wood,native,cuts:Array,seam:float,low:float)->Mesh:
 var result=ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,stone.surface_get_arrays(0));result.surface_set_material(0,stone.surface_get_material(0))
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,split.surface_get_arrays(1));result.surface_set_material(1,split.surface_get_material(1))
 var timber:Mesh=wood.finish();var arrays:Array=timber.surface_get_arrays(0)
 for bark in [true,false]:
  var layer=SurfaceTool.new();layer.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
   if (arrays[Mesh.ARRAY_TEX_UV2][i]==Forms.BuildingData.TILES.tina_hollow_bark)!=bark:continue
   for j in 3:
    layer.set_normal(arrays[Mesh.ARRAY_NORMAL][i+j]);layer.set_uv(arrays[Mesh.ARRAY_TEX_UV][i+j])
    if not bark:layer.set_uv2(arrays[Mesh.ARRAY_TEX_UV2][i+j])
    layer.add_vertex(arrays[Mesh.ARRAY_VERTEX][i+j])
  var part:Mesh=layer.commit();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part.surface_get_arrays(0))
  result.surface_set_material(result.get_surface_count()-1,Forms.Street.Harbor.Paint.material(load("res://assets/maps/falan/flora/bark.png"))if bark else timber.surface_get_material(0))
 var facing:Mesh=native.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,facing.surface_get_arrays(0));result.surface_set_material(result.get_surface_count()-1,facing.surface_get_material(0))
 result.set_meta("source_round_timber_count",cuts.size());result.set_meta("native_cut_centers",cuts);result.set_meta("stone_seam",seam);result.set_meta("native_source_low_height",low*.45)
 return result
static func build_section(g:Dictionary,row:Dictionary)->Mesh:
 var serial=int(row.serial);var raw:Mesh=Forms.Street.wall_mesh(serial,g);var measured:Mesh=Village.village_measured(raw);var split:Mesh=Village.rounded_stockade(serial,measured)
 var axis=Vector3.RIGHT if row.along_x else Vector3.BACK;var normal=axis.cross(Vector3.UP);var offset=float(row.wall_offset);var distance=offset if row.along_x else -offset;var low=INF
 for pixel:Array in Forms.Street.wall_outlines[str(serial)].outline:
  var across=(float(pixel[0])+float(g.origin[0]))*3./32.-offset;var p=axis*across+normal*distance
  low=minf(low,(-float(g.origin[1])+(p.z-p.x)*8.-float(pixel[1]))*.1)
 var seam_pixel=Vector2(row.stone_seam_pixel[0],row.stone_seam_pixel[1]);var seam_point=axis*((seam_pixel.x+float(g.origin[0]))*3./32.-offset)+normal*distance
 var seam=(-float(g.origin[1])+(seam_point.z-seam_point.x)*8.-seam_pixel.y)*.045-low*.45
 # Keep the original closed stone section; only11140's unseen back gains the depth shown by its five-log cluster.
 if not is_equal_approx(float(row.depth),1.1):
  var scale_=float(row.depth)/1.1;var basis=Basis.IDENTITY.scaled(Vector3(scale_,1,1)if not row.along_x else Vector3(1,1,scale_))
  split=Village.Fit.transformed(split,Transform3D(basis,normal*distance-basis*(normal*distance)))
 var native_arrays:Array=split.surface_get_arrays(0);var native_stone=SurfaceTool.new();native_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(0,native_arrays[Mesh.ARRAY_VERTEX].size(),3):
  var keep=true
  for j in 3:keep=keep and native_arrays[Mesh.ARRAY_VERTEX][i+j].y<=seam+.0001
  if not keep:continue
  for j in 3:
   native_stone.set_normal(native_arrays[Mesh.ARRAY_NORMAL][i+j]);native_stone.set_uv(native_arrays[Mesh.ARRAY_TEX_UV][i+j]);native_stone.add_vertex(native_arrays[Mesh.ARRAY_VERTEX][i+j])
 var stone:Mesh=native_stone.commit();stone.surface_set_material(0,split.surface_get_material(0))
 var wood=Forms.Street.Harbor.structure();var native=Forms.Street.Harbor.skin(g);var cuts=[];var centers=[];var lowest=INF
 for index in row.cut_centers.size():
  var cut:Array=row.cut_centers[index];var pixel=Vector2(cut[0],cut[1]);var inset=float(row.cut_depths[index])if row.has("cut_depths")else float(row.depth)*.5
  var center=normal*(distance-inset);center+=axis*((pixel.x+float(g.origin[0]))*3./32.-center.x-center.z)
  var high=(-float(g.origin[1])+(center.z-center.x)*8.-pixel.y)*.045-low*.45;var radius=float(row.radii[index])if row.has("radii")else float(row.radius)
  assert(high>seam+.5,"Each original stockade log has an exposed trunk")
  centers.append(center);lowest=minf(lowest,high)
  var log_skin=Forms.Street.Harbor.structure();Forms.Tina.timber_log(log_skin,Vector3.ZERO,Vector3.BACK,high-seam,radius,"tina_hollow_bark","tina_log_end")
  var placed=Transform3D(Basis(Quaternion(Vector3.BACK,Vector3.UP)),center+Vector3.UP*(seam+high)*.5)
  var mesh:Mesh=log_skin.finish();Forms.append(wood,mesh,placed);cuts.append({"native_pixel":pixel,"world_center":Vector3(center.x,high,center.z)})
  var arrays:Array=mesh.surface_get_arrays(0)
  for i in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
   var n:Vector3=placed.basis*arrays[Mesh.ARRAY_NORMAL][i]
   if n.dot(normal)<.15:continue
   for j in 3:
    var at:Vector3=placed*arrays[Mesh.ARRAY_VERTEX][i+j];var facing:Vector3=placed.basis*arrays[Mesh.ARRAY_NORMAL][i+j]
    var pixel_uv=Vector2(-float(g.origin[0])+(at.x+at.z)*32./3.,-float(g.origin[1])+(at.z-at.x)*8.-(at.y+low*.45)/.045)
    pixel_uv=pixel_uv.clamp(Vector2(.5,.5),Vector2(g.rect[2]-.5,g.rect[3]-.5))
    native.surface.set_normal(facing);native.surface.set_uv((Vector2(g.rect[0],g.rect[1])+pixel_uv)/native.texture.get_size());native.surface.add_vertex(at+facing*.003)
 if row.get("cluster",false):
  var points=PackedVector2Array();var middle=Vector2.ZERO
  for center:Vector3 in centers:points.append(Vector2(center.x,center.z));middle+=Vector2(center.x,center.z)
  middle/=centers.size();var hull=Geometry2D.convex_hull(points)
  for fraction in [.42,.69]:
   for i in range(hull.size()-1):
    var a=hull[i]+(hull[i]-middle).normalized()*(float(row.radius)+.03);var b=hull[i+1]+(hull[i+1]-middle).normalized()*(float(row.radius)+.03);var y=lerpf(seam,lowest,fraction)
    Forms.Street.Harbor.rod(wood,Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),.035,"tina_fence_rope")
 else:
  for fraction in [.42,.69]:
   var a:Vector3=centers[0]-normal*(float(row.radius)+.03);var b:Vector3=centers[-1]-normal*(float(row.radius)+.03)
   a.y=lerpf(seam,lowest,fraction);b.y=a.y;Forms.Street.Harbor.rod(wood,a,b,.035,"tina_fence_rope")
 return finish(stone,split,wood,native,cuts,seam,low)
