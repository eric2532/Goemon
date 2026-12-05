extends RefCounted
## Scene-only11145 study using original stone sections and existing closed log primitives.
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Village=preload("res://scripts/forest/forest_east_village_props.gd")
static func build(g:Dictionary)->Mesh:
 var raw:Mesh=Forms.Street.wall_mesh(11145,g);var measured:Mesh=Village.village_measured(raw);var split:Mesh=Village.rounded_stockade(11145,measured)
 var offset=1.03125;var low=INF
 for pixel:Array in Forms.Street.wall_outlines["11145"].outline:
  var across=(float(pixel[0])+float(g.origin[0]))*3./32.-offset
  low=minf(low,(-float(g.origin[1])+(offset-across)*8.-float(pixel[1]))*.1)
 var seam=(-float(g.origin[1])+(offset-((30.+float(g.origin[0]))*3./32.-offset))*8.-60.)*.045-low*.45
 var native_arrays:Array=split.surface_get_arrays(0);var native_stone=SurfaceTool.new();native_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(0,native_arrays[Mesh.ARRAY_VERTEX].size(),3):
  var keep=true
  for j in 3:keep=keep and native_arrays[Mesh.ARRAY_VERTEX][i+j].y<=seam+.0001
  if not keep:continue
  for j in 3:
   native_stone.set_normal(native_arrays[Mesh.ARRAY_NORMAL][i+j]);native_stone.set_uv(native_arrays[Mesh.ARRAY_TEX_UV][i+j]);native_stone.add_vertex(native_arrays[Mesh.ARRAY_VERTEX][i+j])
 var stone:Mesh=native_stone.commit();stone.surface_set_material(0,split.surface_get_material(0))
 var wood=Forms.Street.Harbor.structure();var native=Forms.Street.Harbor.skin(g);var cuts=[]
 for pixel:Vector2 in [Vector2(16.5,20.),Vector2(28.5,25.),Vector2(36.5,4.)]:
  var center=Vector3((pixel.x+float(g.origin[0]))*3./32.-(offset-.55),0.,offset-.55)
  var high=(-float(g.origin[1])+(center.z-center.x)*8.-pixel.y)*.045-low*.45
  var log_skin=Forms.Street.Harbor.structure();Forms.Tina.timber_log(log_skin,Vector3.ZERO,Vector3.BACK,high-seam,.40,"tina_hollow_bark","tina_log_end")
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
 var result=ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,stone.surface_get_arrays(0));result.surface_set_material(0,stone.surface_get_material(0))
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,split.surface_get_arrays(1));result.surface_set_material(1,split.surface_get_material(1))
 for piece:Mesh in [wood.finish(),native.finish()]:
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,piece.surface_get_arrays(0));result.surface_set_material(result.get_surface_count()-1,piece.surface_get_material(0))
 result.set_meta("source_round_timber_count",3);result.set_meta("native_cut_centers",cuts);result.set_meta("stone_seam",seam);result.set_meta("scene_only",true)
 return result
