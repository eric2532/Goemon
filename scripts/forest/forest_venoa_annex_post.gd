extends RefCounted
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Harbor=preload("res://scripts/forest/forest_tina_harbor_details.gd")
const Fit=preload("res://scripts/forest/forest_falan_proportions.gd")
const IDS=[16814]
const TOP_PIXELS=[Vector2(14,2),Vector2(19.5,8),Vector2(28,6),Vector2(35,14)]
static var prepared:Mesh
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial==16814 and g.origin==[-15.,-80.] and g.footprint==[1.,1.] and g.rgba_sha256=="4a9b80152ea261030b91ba30511b835b64b229a2f363c8bb71b0149a40ade765","Review changed original bound-upright source")
 if prepared!=null:return prepared
 var wood=Harbor.structure();var rope=Harbor.structure();var iron=Harbor.structure();var ends:Array[Vector3]=[];var starts:Array[Vector3]=[]
 wood.part="tina_box_plank";wood.box(AABB(Vector3(-.9,0,-.5),Vector3(1.2,.16,1.2)))
 for i in TOP_PIXELS.size():
  var pixel:Vector2=TOP_PIXELS[i];var sum_=(pixel.x+g.origin[0])*3./32.;var end=Vector3(0,(-g.origin[1]+sum_*8.-pixel.y)*.045,sum_)
  var start=Vector3((i%2-.5)*.16,.16,(i/2-.5)*.12);ends.append(end);starts.append(start);append_timber(wood,start,end,.15)
 var left=starts[0].lerp(ends[0],.75);var right=starts[3].lerp(ends[3],.75);var across=(right-left).normalized()
 append_timber(wood,left-across*.55,right+across*.7,.105)
 # The original shows a narrow bound shaft; infer its hidden rope wrap around the four real poles.
 var previous=Vector3.ZERO
 for i in 33:
  var height=.25+i/32.*1.45;var center=Vector3.ZERO;var points:Array[Vector3]=[]
  for j in ends.size():
   var point=starts[j].lerp(ends[j],(height-starts[j].y)/(ends[j].y-starts[j].y));points.append(point);center+=point
  center/=points.size();var radius=.15
  for point:Vector3 in points:radius=maxf(radius,Vector2(point.x-center.x,point.z-center.z).length()+.15)
  var angle=i*TAU/8.;var point=center+Vector3(cos(angle)*radius,0,sin(angle)*radius)
  if i>0:Harbor.rod(rope,previous,point,.035,"tina_fence_rope")
  previous=point
 iron.part="tina_barrel_hoop"
 for i in [1,2]:
  var a=starts[i].lerp(ends[i],.48);var b=starts[i].lerp(ends[i],.68)
  iron.box(AABB(Vector3(a.x-.20,a.y,minf(a.z,b.z)),Vector3(.06,b.y-a.y,absf(b.z-a.z)+.08)))
 var result=ArrayMesh.new()
 for part in [wood,rope,iron]:
  var raw:Mesh=part.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,raw.surface_get_arrays(0));result.surface_set_material(result.get_surface_count()-1,load("res://scripts/forest/forest_ruby_region_art.gd").annex_fence_surface(raw.surface_get_material(0)))
 result.surface_set_material(1,Forms.Fort.material(Color("c5bda5"),false))
 result.surface_set_material(2,Forms.Fort.material(Color("67736b"),false))
 result.set_meta("source_bound_uprights",4);result.set_meta("native_top_centres",ends);result.set_meta("height_frame","original-owner");prepared=result
 return prepared
static func append_timber(target,a:Vector3,b:Vector3,radius:float):
 var skin=Harbor.structure();Forms.Tina.timber_log(skin,Vector3.ZERO,Vector3.BACK,a.distance_to(b),radius,"tina_hollow_bark","tina_log_end")
 Forms.append(target,skin.finish(),Transform3D(Basis(Quaternion(Vector3.BACK,(b-a).normalized())),(a+b)*.5))
