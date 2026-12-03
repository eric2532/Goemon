extends RefCounted
## East-only source fits reuse whole Meadow trees; all resources are prepared once per ID.
const Base=preload("res://scripts/forest/forest_east_region_art.gd")
const Traced=preload("res://scripts/forest/forest_east_tree_families.gd")
const ROOT="res://assets/maps/falan/east_region/native_trees/"
static var catalog:Dictionary={}
static var masters:Dictionary={}
static var source_points:Dictionary={}
static var canopy_surfaces:Dictionary={}
static var meshes:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
static func owns(serial:int)->bool:return data().graphics.has(str(serial))
static func master(asset:String)->Mesh:
 if masters.has(asset):return masters[asset]
 var parts=[];var points:Array[Vector3]=[];var roles=[]
 for part in Base.Meadow.source(asset):
  var mesh:Mesh=Base.transformed_existing(part.mesh,part.transform,part.material)
  for arrays:Array in mesh.get_meta("east_cpu_arrays"):
   for p:Vector3 in arrays[Mesh.ARRAY_VERTEX]:points.append(p)
   roles.append(part.name=="Canopy")
  parts.append(mesh)
 masters[asset]=Base.combine(parts);source_points[asset]=points;canopy_surfaces[asset]=roles
 return masters[asset]
static func mesh(serial:int,g:Dictionary)->Mesh:
 if meshes.has(serial):return meshes[serial]
 var spec:Dictionary=data().graphics[str(serial)]
 assert(spec.source_rgba_sha256==g.rgba_sha256 and spec.origin==g.origin and spec.footprint==g.footprint,"Regenerate source-native tree bindings")
 if serial==10074:
  var rounded=Traced.compact_branch_grid(rounded_broadleaf_10074(g,spec),g,spec);rounded.set_meta("east_source_graphic",serial);rounded.set_meta("east_native_tree_fit",true)
  meshes[serial]=rounded;return rounded
 if spec.get("kind","")=="native_canopy_tree":
  var traced:Mesh=Traced.compact_branch_grid(Base.owner_frame(Traced.native_canopy(g,spec)),g,spec);traced.set_meta("east_source_graphic",serial);traced.set_meta("east_native_tree_fit",true)
  meshes[serial]=traced;return traced
 var original:Mesh=master(spec.asset);var turn=Transform3D(Basis(Vector3.UP,-PI*.25),Vector3.ZERO);var points:Array[Vector3]=[]
 for p:Vector3 in source_points[spec.asset]:points.append(turn*p)
 var b:Array=spec.visible;var target=Rect2(float(g.origin[0])+b[0],float(g.origin[1])+b[1],b[2]-b[0],b[3]-b[1])
 var source_fit:Transform3D=Base.Fit.measure(points,"",Basis(Vector3.UP,PI*.5),target)*turn
 var result:Mesh=Base.owner_frame(Base.transformed_existing(original,source_fit))
 for slot in result.get_surface_count():
  var material:Material=result.surface_get_material(slot)
  if material is StandardMaterial3D:
   var paint:StandardMaterial3D=material.duplicate()
   var canopy:bool=canopy_surfaces[spec.asset][slot]
   var rgb:Array=spec.foliage_tint if canopy else spec.bark_tint
   if canopy:
    var leaves=ShaderMaterial.new();leaves.shader=Base.Meadow.WIND
    leaves.set_shader_parameter("tree",true);leaves.set_shader_parameter("canopy",true);leaves.set_shader_parameter("strength",.025)
    leaves.set_shader_parameter("use_source_paint",true);leaves.set_shader_parameter("source_paint",paint.albedo_texture);leaves.set_shader_parameter("source_cutout",true)
    leaves.set_shader_parameter("foliage_tint",Vector3(rgb[0],rgb[1],rgb[2]));result.surface_set_material(slot,leaves)
   else:
    paint.albedo_color=Color(rgb[0],rgb[1],rgb[2])*paint.albedo_color;result.surface_set_material(slot,paint)
 result.set_meta("east_source_graphic",serial);result.set_meta("east_native_tree_fit",true);result.set_meta("east_tree_source_fit",source_fit)
 result.set_meta("east_tree_target",target);meshes[serial]=result;return result

static func rounded_broadleaf_10074(g:Dictionary,spec:Dictionary)->Mesh:
 # Original source wood and one whole compatible canopy; hidden leaves/inner limbs are inferred.
 var pieces=[]
 for part:Dictionary in Base.Meadow.source("crossgate_flora/cg_woodland"):
  if part.name=="Canopy":pieces.append(Base.transformed_existing(part.mesh,part.transform,part.material))
 var master:Mesh=Base.combine(pieces);assert(master.get_surface_count()==1)
 var right=Vector3(1,0,1).normalized();var width=Vector2(INF,-INF);var mean=Vector3.ZERO;var count=0
 for arrays:Array in master.get_meta("east_cpu_arrays"):
  for point:Vector3 in arrays[Mesh.ARRAY_VERTEX]:width.x=minf(width.x,point.dot(right));width.y=maxf(width.y,point.dot(right))
  for color:Color in arrays[Mesh.ARRAY_COLOR]:mean+=Vector3(color.r,color.g,color.b);count+=1
 mean/=count
 var scale_=float(g.rect[2])/(sqrt(2.)*Base.Fit.HORIZONTAL)/(width.y-width.x);var bounds=master.get_aabb()
 var junction=Base.projected(Vector2(112.5,235.),g,0.,float(spec.ground_offset));junction.y*=Base.OWNER_Y_SCALE
 var center=bounds.get_center()*scale_;var shift=Vector3(junction.x-center.x,junction.y-.25-bounds.position.y*scale_,junction.z-center.z)
 var canopy:Mesh=Base.transformed_existing(master,Transform3D(Basis.from_scale(Vector3.ONE*scale_),shift))
 var low=INF;var high=-INF
 for arrays:Array in canopy.get_meta("east_cpu_arrays"):
  for point:Vector3 in arrays[Mesh.ARRAY_VERTEX]:
   var pixel=(point.z-point.x)*Base.Fit.FLOOR-point.y/Base.OWNER_HEIGHT_PER_PIXEL-float(g.origin[1]);low=minf(low,pixel);high=maxf(high,pixel)
 var ratio=235./(high-low);var bias=-low*ratio;var shear=(1.-ratio)*Base.Fit.FLOOR*Base.OWNER_HEIGHT_PER_PIXEL
 var fit=Basis(Vector3(1.,-shear,0.),Vector3(0.,ratio,0.),Vector3(0.,shear,1.))
 canopy=Base.transformed_existing(canopy,Transform3D(fit,Vector3(0.,(ratio-1.)*Base.OWNER_HEIGHT_PER_PIXEL*float(g.origin[1])-bias*Base.OWNER_HEIGHT_PER_PIXEL,0.)))
 var record:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"10074-rounded-leaf.json"))
 assert(record.source_rgba_sha256==g.rgba_sha256,"Regenerate the prepared10074leaf from its preserved source")
 var native:Array=spec.native_leaf_mean_linear;var sample:Array=record.paint_mean_linear;var tint=Vector3(native[0]/sample[0],native[1]/sample[1],native[2]/sample[2])/mean
 var paint=ShaderMaterial.new();paint.shader=Base.Meadow.WIND;paint.set_shader_parameter("tree",true);paint.set_shader_parameter("canopy",true);paint.set_shader_parameter("strength",.025)
 paint.set_shader_parameter("use_source_paint",true);paint.set_shader_parameter("source_paint",load(ROOT+"10074-rounded-leaf.png"));paint.set_shader_parameter("source_cutout",true);paint.set_shader_parameter("foliage_tint",tint)
 canopy.surface_set_material(0,paint)
 var wood:Mesh=Base.owner_frame(Traced.native_branches(g,spec));var support=Base.structure();var start=Vector3(-.8203125,2.3175,.6796875);var fork=Vector3(-.6,4.2,.9)
 Traced.tapered_limb(support,start,fork,.22,.13,false,false)
 Traced.tapered_limb(support,fork,Vector3(-1.3,5.,1.2),.13,.065,false,true)
 Traced.tapered_limb(support,fork,Vector3(.15,4.9,.6),.13,.06,false,true)
 var limbs:Mesh=support.finish();limbs.surface_set_material(0,wood.surface_get_material(0))
 var result=Base.combine([wood,canopy,limbs]);result.set_meta("east_rounded_leaf_volume",true);result.set_meta("east_crown_native_span",Vector2(0.,235.));result.set_meta("east_crown_native_y_fit",ratio);result.set_meta("east_inferred_inner_branches",3)
 return result
