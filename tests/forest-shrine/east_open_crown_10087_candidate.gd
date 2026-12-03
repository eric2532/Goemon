extends RefCounted
## Private native-shape study using intact existing leaf-card topology.
const Native=preload("res://scripts/forest/forest_east_native_trees.gd")
const Base=Native.Base
const ROOT="res://build/Other Files/Asset Toolkit/East Gate Region/Runtime Audit/Open Crown10087 Candidate/"
static var result:Mesh
static func mesh(serial:int)->Mesh:
 assert(serial==10087)
 if result!=null:return result
 Base.Art.load_east()
 var g:Dictionary=Base.Art.data().graphics[str(serial)];var spec:Dictionary=Native.data().graphics[str(serial)]
 var record:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"source.json"));var points:Array=record.points
 var source:Mesh
 for part:Dictionary in Base.Meadow.source(spec.asset):
  if part.name=="Canopy":source=Base.transformed_existing(part.mesh,part.transform,part.material)
 assert(source!=null and source.get_surface_count()==1)
 var arrays:Array=source.get_meta("east_cpu_arrays")[0].duplicate(true)
 var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 assert(vertices.size()%4==0)
 var sample:Array=record.paint_mean_linear;var ray=Vector3(-1./16.,Base.OWNER_HEIGHT_PER_PIXEL,1./16.).normalized()
 var max_error=0.;var depth_low=INF;var depth_high=-INF
 for card in int(vertices.size()/4):
  var row:Array=points[(card*1597)%points.size()];var pixel=Vector2(row[0],row[1])
  var point:Vector3=Base.projected(pixel,g,0.,float(spec.ground_offset));point.y*=Base.OWNER_Y_SCALE
  var center_x=(float(row[5])+float(row[6]))*.5;var radius=(float(row[6])-float(row[5]))*.5
  var section=sqrt(maxf(0.,radius*radius-pow(pixel.x-center_x,2.)))/(sqrt(2.)*Base.Fit.HORIZONTAL)
  var depth=(fmod(float(card)*.61803398875,1.)*2.-1.)*section*.85
  point+=ray*depth;depth_low=minf(depth_low,depth);depth_high=maxf(depth_high,depth)
  max_error=maxf(max_error,absf((point.z-point.x)*Base.Fit.FLOOR-point.y/Base.OWNER_HEIGHT_PER_PIXEL-float(g.origin[1])-pixel.y))
  var first=card*4;var old_u=(vertices[first+1]-vertices[first]).normalized();var old_v=(vertices[first+3]-vertices[first]).normalized()
  # Native10087 has hanging pointed leaves; the woodland master card poses are broad/horizontal.
  var v=(Vector3.UP+old_v*.35).normalized();var u=(old_u-v*old_u.dot(v)).normalized()
  var normal=u.cross(v)*signf(normals[first].dot(old_u.cross(old_v)))
  var width=.39+fmod(float(card)*.41421356237,1.)*.14;var height=width*1.75
  for corner in 4:
   vertices[first+corner]=point+u*width*([-.5,.5,.5,-.5][corner])+v*height*([-.5,-.5,.5,.5][corner])
   normals[first+corner]=normal
   colors[first+corner]=Color(float(row[2])/sample[0],float(row[3])/sample[1],float(row[4])/sample[2],1.)
 arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_NORMAL]=normals
 var canopy=ArrayMesh.new();canopy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);canopy.set_meta("east_cpu_arrays",[arrays])
 var image=Image.load_from_file(ROOT+"10087-pointed-leaf.png");image.generate_mipmaps()
 var paint=ShaderMaterial.new();paint.shader=Base.Meadow.WIND;paint.set_shader_parameter("tree",true);paint.set_shader_parameter("canopy",true);paint.set_shader_parameter("strength",.025)
 paint.set_shader_parameter("use_source_paint",true);paint.set_shader_parameter("source_paint",ImageTexture.create_from_image(image));paint.set_shader_parameter("source_cutout",true)
 canopy.surface_set_material(0,paint)
 var wood:Mesh=Base.owner_frame(Native.Traced.native_branches(g,spec));var inner=Base.structure()
 for path:Array in record.source_branch_paths:
  for i in path.size()-1:
   var a:Array=path[i];var b:Array=path[i+1]
   Native.Traced.tapered_limb(inner,Native.Traced.branch_point(Vector2(a[0],a[1]),g,spec),Native.Traced.branch_point(Vector2(b[0],b[1]),g,spec),float(a[2])/(sqrt(2.)*Base.Fit.HORIZONTAL),float(b[2])/(sqrt(2.)*Base.Fit.HORIZONTAL),false,i==path.size()-2)
 var limbs:Mesh=Base.owner_frame(inner.finish());limbs.surface_set_material(0,wood.surface_get_material(0))
 result=Base.combine([wood,canopy,limbs]);result.set_meta("native_leaf_cards",vertices.size()/4);result.set_meta("native_center_projection_error",max_error);result.set_meta("inferred_depth_range",Vector2(depth_low,depth_high));result.set_meta("source_fork_paths",record.source_branch_paths.size())
 assert(max_error<.0001)
 return result
