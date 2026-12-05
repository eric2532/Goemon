extends RefCounted
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Harbor=preload("res://scripts/forest/forest_tina_harbor_details.gd")
const IDS=[11141,11149]
# Cut centres are measured; base centres/hidden cross-sections follow the visible masonry feet.
const SPECS={
 11141:{"hash":"4d1c06933a2111a48cae13a5f130d60dc287190d4f395531b00581aa0c46f4a3","origin":[-26.,-90.],"cuts":[Vector2(10.5,5.5),Vector2(22.5,5.5),Vector2(31.5,17.)],"feet":[Vector2(10.5,85),Vector2(22.5,94),Vector2(31.5,102)],"seams":[38.,48.,61.],"radius":[.43,.43,.40],"base":Vector2(.78,.45),"bands":[2.835,2.61]},
 11149:{"hash":"169b1bbf7521387cf2b378dc6a7a1929a1de4b78310f65ec121530c6929b8570","origin":[-23.,-79.],"cuts":[Vector2(15.,5.),Vector2(28.,17.)],"feet":[Vector2(15.,86),Vector2(28.,86)],"seams":[50.5,52.],"radius":[.46,.43],"base":Vector2(.64,.61),"bands":[2.565,2.295]}}
static var meshes={}
static func ground(pixel:Vector2,g:Dictionary)->Vector3:
 var sum_=(pixel.x+g.origin[0])*3./32.;var difference=(pixel.y+g.origin[1])/8.
 return Vector3((sum_-difference)*.5,0,(sum_+difference)*.5)
static func mesh(serial:int,g:Dictionary)->Mesh:
 var spec:Dictionary=SPECS[serial];assert(g.rgba_sha256==spec.hash and g.origin==spec.origin and g.footprint==[1.,1.],"Review changed original log cluster source")
 if meshes.has(serial):return meshes[serial]
 var stone=Harbor.structure();var wood=Harbor.structure();var rope=Harbor.structure();var facing=SurfaceTool.new();facing.begin(Mesh.PRIMITIVE_TRIANGLES);var ends=[];var feet=[];var hull_points=PackedVector2Array()
 var atlas:Texture2D=load("res://assets/maps/falan/black_prayer/undersea-annex.png");var mask:Texture2D=load("res://assets/maps/falan/black_prayer/undersea-annex-mask.png");var rect=Rect2i(g.rect[0],g.rect[1],g.rect[2],g.rect[3]);var image=atlas.get_image().get_region(rect);var alpha=mask.get_image().get_region(rect)
 for y in rect.size.y:
  for x in rect.size.x:
   var color=image.get_pixel(x,y);color.a=alpha.get_pixel(x,y).r;image.set_pixel(x,y,color)
 for i in spec.cuts.size():
  var foot=ground(spec.feet[i],g);var high=(spec.feet[i].y-spec.cuts[i].y)*.045;var seam=(spec.feet[i].y-spec.seams[i])*.045;var radius:float=spec.radius[i];feet.append(foot);ends.append(foot+Vector3.UP*high)
  var courses=ceili(seam/.38);var course_height=seam/courses
  for j in courses:
   for brick in 6:
    var polygon=PackedVector2Array([Vector2.ZERO]);var phase=(j%2)*PI/6.;var a=brick*TAU/6.+phase+.018;var b=(brick+1)*TAU/6.+phase-.018
    for step in 4:
     var angle=lerpf(a,b,step/3.);polygon.append(Vector2(cos(angle)*spec.base.x,-sin(angle)*spec.base.y))
    var raw:Mesh=Forms.Shapes.extrude(polygon,course_height-.012)
    var pose=Transform3D(Basis(Quaternion(Vector3.BACK,Vector3.UP)),foot+Vector3.UP*(j*course_height+(course_height-.012)*.5))
    stone.part="tina_ruin_stone";stone.surface.set_color(Color("617fa3").lightened(.035*sin(j*2.4+brick*1.7)).srgb_to_linear());Forms.append(stone,raw,pose)
  var part=Harbor.structure();Forms.Tina.timber_log(part,Vector3.ZERO,Vector3.BACK,high-seam+.012,radius,"tina_hollow_bark","tina_log_end")
  var raw:Mesh=part.finish();var pose=Transform3D(Basis(Quaternion(Vector3.BACK,Vector3.UP)),foot+Vector3.UP*(high+seam-.012)*.5)
  Forms.append(wood,raw,pose);paint_endgrain(facing,raw,pose,g,image)
  for k in 16:
   var angle=k*TAU/16.;hull_points.append(Vector2(foot.x,foot.z)+Vector2(cos(angle),sin(angle))*(radius+.006))
 var hull=Geometry2D.convex_hull(hull_points)
 for y in spec.bands:
  for i in hull.size()-1:Harbor.rod(rope,Vector3(hull[i].x,y,hull[i].y),Vector3(hull[i+1].x,y,hull[i+1].y),.022,"tina_fence_rope")
 var result=ArrayMesh.new();var owner=load("res://scripts/forest/forest_ruby_region_art.gd")
 for part in [stone,wood,rope]:
  var raw:Mesh=part.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,raw.surface_get_arrays(0));result.surface_set_material(result.get_surface_count()-1,owner.annex_fence_surface(raw.surface_get_material(0)))
 var masonry=ShaderMaterial.new();masonry.shader=Forms.Source.Paint.SURFACE;masonry.set_shader_parameter("brush_texture",Forms.Source.Paint.BRUSH);masonry.set_shader_parameter("base_color",Color.WHITE);masonry.set_shader_parameter("surface_kind",1.);masonry.set_shader_parameter("use_vertex_color",true);result.surface_set_material(0,masonry);result.surface_set_material(2,Forms.Fort.material(Color("c7c3ac"),false))
 var front:Mesh=facing.commit();image.generate_mipmaps();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,front.surface_get_arrays(0));result.surface_set_material(3,owner.annex_fence_surface(Forms.Source.material(ImageTexture.create_from_image(image))))
 result.set_meta("height_frame","original-owner");result.set_meta("source_footprint",g.footprint);result.set_meta("source_round_timber_count",ends.size());result.set_meta("native_cut_centres",ends);result.set_meta("inferred_base_centres",feet);meshes[serial]=result
 return result
static func paint_endgrain(target:SurfaceTool,raw:Mesh,pose:Transform3D,g:Dictionary,image:Image):
 var arrays=raw.surface_get_arrays(0);var normal=pose.basis.inverse().transposed();var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 for start in range(0,vertices.size(),3):
  var points=[];var normals=[];var pixels=[];var good=true
  for j in 3:
   var p:Vector3=pose*vertices[start+j];var n:Vector3=(normal*arrays[Mesh.ARRAY_NORMAL][start+j]).normalized();var pixel=Vector2((p.x+p.z)*32./3.-g.origin[0],(p.z-p.x)*8.-p.y/.045-g.origin[1]);points.append(p);normals.append(n);pixels.append(pixel)
   if not Rect2(Vector2.ZERO,Vector2(image.get_size())-Vector2.ONE).has_point(pixel):good=false;continue
   var color=image.get_pixelv(Vector2i(pixel))
   if color.a<.99 or n.y<.99:good=false
  var n:Vector3=normals[0]
  if not good:continue
  for j in 3:target.set_normal(normals[j]);target.set_uv(pixels[j]/Vector2(image.get_size()));target.add_vertex(points[j]+normals[j]*.002)
