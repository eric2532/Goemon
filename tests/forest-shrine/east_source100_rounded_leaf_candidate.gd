extends RefCounted
## One whole canopy fitted to the native crown span, with inferred inner branches.
const Whole=preload("res://tests/forest-shrine/east_source100_whole_canopy_candidate.gd")
const ROOT=Whole.ROOT+"Rounded Leaf Material Candidate/"
static var result:Mesh
static func mesh(serial:int)->Mesh:
 assert(serial==10074)
 if result!=null:return result
 var original:Mesh=Whole.mesh(serial);var arrays:Array=original.get_meta("east_cpu_arrays").duplicate(true)
 var g:Dictionary=Whole.Base.Art.data().graphics[str(serial)];var source_leaf:Array=arrays.back();var vertices:PackedVector3Array=source_leaf[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=source_leaf[Mesh.ARRAY_NORMAL]
 var low=INF;var high=-INF
 for point:Vector3 in vertices:
  var pixel=(point.z-point.x)*Whole.Base.Fit.FLOOR-point.y/Whole.Base.OWNER_HEIGHT_PER_PIXEL-float(g.origin[1]);low=minf(low,pixel);high=maxf(high,pixel)
 var ratio=235./(high-low);var bias=-low*ratio
 var shear=(1.-ratio)*Whole.Base.Fit.FLOOR*Whole.Base.OWNER_HEIGHT_PER_PIXEL
 var basis=Basis(Vector3(1.,-shear,0.),Vector3(0.,ratio,0.),Vector3(0.,shear,1.));var normal_basis=basis.inverse().transposed()
 var shift=Vector3(0.,(ratio-1.)*Whole.Base.OWNER_HEIGHT_PER_PIXEL*float(g.origin[1])-bias*Whole.Base.OWNER_HEIGHT_PER_PIXEL,0.)
 var fitted_low=INF;var fitted_high=-INF
 for i in vertices.size():
  var before=vertices[i];vertices[i]=basis*before+shift;normals[i]=(normal_basis*normals[i]).normalized()
  assert(vertices[i].x==before.x and vertices[i].z==before.z)
  var pixel=(vertices[i].z-vertices[i].x)*Whole.Base.Fit.FLOOR-vertices[i].y/Whole.Base.OWNER_HEIGHT_PER_PIXEL-float(g.origin[1]);fitted_low=minf(fitted_low,pixel);fitted_high=maxf(fitted_high,pixel)
 assert(absf(fitted_low)<.0001 and absf(fitted_high-235.)<.0001)
 source_leaf[Mesh.ARRAY_VERTEX]=vertices;source_leaf[Mesh.ARRAY_NORMAL]=normals
 result=ArrayMesh.new()
 for slot in arrays.size():
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays[slot]);result.surface_set_material(slot,original.surface_get_material(slot))
 result.set_meta("east_cpu_arrays",arrays)
 var paint:ShaderMaterial=original.surface_get_material(original.get_surface_count()-1).duplicate()
 var record:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"source.json"));var native=Whole.Native.data().graphics[str(serial)].native_leaf_mean_linear
 var mean=Vector3.ZERO;var count=0
 for color:Color in original.get_meta("east_cpu_arrays").back()[Mesh.ARRAY_COLOR]:mean+=Vector3(color.r,color.g,color.b);count+=1
 mean/=count;var sample=record.paint_mean_linear
 var tint=Vector3(native[0]/sample[0],native[1]/sample[1],native[2]/sample[2])/mean
 var image=Image.load_from_file(ROOT+"native-rounded-leaf.png");image.generate_mipmaps()
 paint.set_shader_parameter("source_paint",ImageTexture.create_from_image(image))
 paint.set_shader_parameter("source_cutout",true);paint.set_shader_parameter("calm_scenery",false)
 paint.set_shader_parameter("foliage_tint",tint)
 result.surface_set_material(result.get_surface_count()-1,paint)
 for slot in arrays.size()-1:assert(arrays[slot]==original.get_meta("east_cpu_arrays")[slot])
 assert(arrays.back()[Mesh.ARRAY_TEX_UV]==original.get_meta("east_cpu_arrays").back()[Mesh.ARRAY_TEX_UV]and arrays.back()[Mesh.ARRAY_INDEX]==original.get_meta("east_cpu_arrays").back()[Mesh.ARRAY_INDEX])
 var support=Whole.Base.structure();var start=Vector3(-.8203125,2.3175,.6796875);var fork=Vector3(-.6,4.2,.9)
 Whole.Native.Traced.tapered_limb(support,start,fork,.22,.13,false,false)
 Whole.Native.Traced.tapered_limb(support,fork,Vector3(-1.3,5.,1.2),.13,.065,false,true)
 Whole.Native.Traced.tapered_limb(support,fork,Vector3(.15,4.9,.6),.13,.06,false,true)
 var limbs:Mesh=support.finish();limbs.surface_set_material(0,original.surface_get_material(0));result=Whole.Base.combine([result,limbs])
 result.set_meta("private_rounded_leaf_material",true);result.set_meta("native_leaf_tint",tint);result.set_meta("native_crown_y_fit",ratio);result.set_meta("native_crown_span",Vector2(fitted_low,fitted_high));result.set_meta("original_wood_unchanged",true);result.set_meta("inferred_inner_branches",3);return result
