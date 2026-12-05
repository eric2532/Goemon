extends RefCounted
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Fit=preload("res://scripts/forest/forest_falan_proportions.gd")
const IDS=[11325]
static var prepared:Mesh
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial==11325 and g.origin==[-25.,-113.] and g.footprint==[1.,1.] and g.rgba_sha256=="17477b01dcafdbc882780a97ec2edcf847c755c47a5915c4cfa7d9be97767de3","Review changed original column source")
 if prepared!=null:return prepared
 var owner=load("res://scripts/forest/forest_ruby_region_art.gd");var city:Mesh=owner.annex_meshes[serial]
 assert(city.get_surface_count()==1 and city.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==90,"Review changed three-part legacy column")
 var native:Mesh=Fit.transformed(city,Fit.native_coastal_frame().affine_inverse());var bounds=native.get_aabb();var center=bounds.get_center();var height=bounds.end.y
 var body_center=Vector3(center.x-.09375,0,center.z-.09375)
 var parts=[AABB(body_center+Vector3(-1.40625,.18,-.796875),Vector3(2.8125,height-.63,1.59375)),AABB(body_center+Vector3(-1.45,0,-.825),Vector3(2.9,.18,1.65)),AABB(Vector3(center.x-1.5,height-.45,center.z-.984375),Vector3(3.,.45,1.96875))]
 var materials=[null,Forms.Fort.material(Color("4e6575"),false),Forms.Fort.material(Color("a3b6c0"),false)]
 var result=ArrayMesh.new()
 for i in parts.size():
  var box=BoxMesh.new();box.size=parts[i].size;var arrays=box.surface_get_arrays(0);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  for j in vertices.size():vertices[j]+=parts[i].get_center()
  if i==0:
   var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var body:AABB=parts[0]
   for j in vertices.size():
    var p:Vector3=vertices[j];var n:Vector3=normals[j];var u=(p.x-body.position.x)/body.size.x if n.z>=.5 else (body.end.x-p.x)/body.size.x if n.z<=-.5 else (p.z-body.position.z)/body.size.x if n.x<0 else (body.end.z-p.z)/body.size.x;var v=(p.y-body.position.y)/body.size.y
    uv[j]=Vector2(19.+29.*u,120.-22.*u-74.*v)/Vector2(56,135)
   arrays[Mesh.ARRAY_TEX_UV]=uv
  arrays[Mesh.ARRAY_VERTEX]=vertices;result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);result.surface_set_material(i,materials[i])
 var atlas:Texture2D=load("res://assets/maps/falan/black_prayer/undersea-annex.png");var mask:Texture2D=load("res://assets/maps/falan/black_prayer/undersea-annex-mask.png")
 var rect=Rect2i(g.rect[0],g.rect[1],g.rect[2],g.rect[3]);var image=atlas.get_image().get_region(rect);var alpha=mask.get_image().get_region(rect)
 for y in rect.size.y:
  for x in rect.size.x:
   var color=image.get_pixel(x,y);color.a=alpha.get_pixel(x,y).r;image.set_pixel(x,y,color)
 image.generate_mipmaps()
 var top=Forms.Source.new([Rect2(0,0,rect.size.x,rect.size.y),-Vector2(g.origin[0],g.origin[1]),Vector2.ONE,0],ImageTexture.create_from_image(image),.045)
 var cap:AABB=parts[2];var y=height+.003
 top.quad(Vector3(cap.position.x,y,cap.position.z),Vector3(cap.end.x,y,cap.position.z),Vector3(cap.end.x,y,cap.end.z),Vector3(cap.position.x,y,cap.end.z))
 var face:Mesh=top.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,face.surface_get_arrays(0));result.surface_set_material(3,owner.annex_fence_surface(face.surface_get_material(0)))
 result.surface_set_material(0,result.surface_get_material(3))
 result.set_meta("height_frame","original-owner");result.set_meta("source_footprint",g.footprint);result.set_meta("closed_parts",parts);prepared=result
 return prepared
