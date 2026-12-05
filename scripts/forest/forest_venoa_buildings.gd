extends RefCounted
## Native visible foundations, roof curves and roof furniture; no physics or frame work.
# shortcut: One source angle establishes visible stations; concealed depth and rear faces remain inferred.
const Data=preload("res://assets/maps/falan/venoa_buildings.gd")
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const Parts=preload("res://scripts/forest/forest_coastal_buildings.gd")
const Roofs=preload("res://scripts/forest/forest_tina_building_details.gd")
const Proportions=preload("res://scripts/forest/forest_falan_proportions.gd")
const Beams=preload("res://scripts/forest/forest_il_laruka_buildings.gd")
const Harbor=preload("res://scripts/forest/forest_tina_harbor_details.gd")
const HORIZONTAL=32.0/3.0
const PIXEL_HEIGHT=.045
static var meshes={}
static var cap_material:ShaderMaterial

static func v(p:Array)->Vector2:return Vector2(p[0],p[1])
static func project(p:Vector3,origin:Vector2)->Vector2:
 return origin+Vector2((p.x+p.z)*HORIZONTAL,(p.z-p.x)*8.0-p.y/PIXEL_HEIGHT)

static func at_height(pixel:Vector2,height:float,origin:Vector2)->Vector3:
 var u=(pixel.x-origin.x)/HORIZONTAL
 var w=(pixel.y-origin.y+height/PIXEL_HEIGHT)/8.0
 return Vector3((u-w)*.5,height,(u+w)*.5)

static func delta(pixel:Vector2)->Vector3:
 return Vector3((pixel.x/HORIZONTAL-pixel.y/8.0)*.5,0,(pixel.x/HORIZONTAL+pixel.y/8.0)*.5)

static func on_plane(pixel:Vector2,a:Vector3,b:Vector3,origin:Vector2)->Vector3:
 var pa=project(Vector3(a.x,0,a.z),origin);var pb=project(Vector3(b.x,0,b.z),origin)
 var p=a.lerp(b,inverse_lerp(pa.x,pb.x,pixel.x))
 p.y=(project(Vector3(p.x,0,p.z),origin).y-pixel.y)*PIXEL_HEIGHT
 return p

static func roof_quads(profile:Array,rear:Vector3,back:Array=[])->Array:
 var result=[]
 for i in profile.size()-1:
  var quad=[profile[i],profile[i]+rear if back.is_empty() else back[i],profile[i+1]+rear if back.is_empty() else back[i+1],profile[i+1]]
  if (quad[2]-quad[0]).cross(quad[1]-quad[0]).y<0:quad.reverse()
  result.append(quad)
 return result

static func surface_point(pixel:Vector2,quads:Array,origin:Vector2)->Vector3:
 var result=Vector3.INF;var nearest=-INF
 for quad in quads:
  for triangle in [[0,1,2],[0,2,3]]:
   var a:Vector3=quad[triangle[0]];var b:Vector3=quad[triangle[1]];var c:Vector3=quad[triangle[2]]
   var pa=project(a,origin);var u=project(b,origin)-pa;var w=project(c,origin)-pa
   var det=u.cross(w)
   if absf(det)<.00001:continue
   var d=pixel-pa;var s=d.cross(w)/det;var t=u.cross(d)/det
   if s<-.001 or t<-.001 or s+t>1.001:continue
   var p=a+(b-a)*s+(c-a)*t
   var depth=p.dot(Vector3(-1.0,16.0*PIXEL_HEIGHT,1.0))
   if depth>nearest:result=p;nearest=depth
 assert(result.is_finite(),"A native roof fixture must meet its actual roof: "+str(pixel))
 return result

static func hull(points:Array,origin:Vector2)->PackedVector2Array:
 var pixels=PackedVector2Array()
 for p:Vector3 in points:pixels.append(project(p,origin))
 var polygon=Geometry2D.convex_hull(pixels)
 if polygon.size()>1 and polygon[0].is_equal_approx(polygon[-1]):polygon.remove_at(polygon.size()-1)
 return polygon

static func roof_base(p:Vector3,quads:Array)->Vector3:
 var height=-INF
 for quad in quads:
  for triangle in [[0,1,2],[0,2,3]]:
   var a:Vector3=quad[triangle[0]];var b:Vector3=quad[triangle[1]];var c:Vector3=quad[triangle[2]]
   var u=Vector2(b.x-a.x,b.z-a.z);var v=Vector2(c.x-a.x,c.z-a.z);var delta=Vector2(p.x-a.x,p.z-a.z);var det=u.cross(v)
   if absf(det)<.000001:continue
   var s=delta.cross(v)/det;var t=u.cross(delta)/det
   if minf(s,minf(t,1.-s-t))<-.0001:continue
   height=maxf(height,a.y+(b.y-a.y)*s+(c.y-a.y)*t)
 var result=Vector3(p.x,height,p.z)
 assert(result.is_finite(),"A source dormer must remain over its original main roof: "+str(p))
 return result

static func base_point(p:Vector3,base:float,eaves:Array=[],support:Array=[])->Vector3:
 if not support.is_empty():return roof_base(p,support)
 if eaves.is_empty():return Vector3(p.x,base,p.z)
 var across=Vector2(eaves[1].x-eaves[0].x,eaves[1].z-eaves[0].z)
 var along=Vector2(eaves[2].x-eaves[0].x,eaves[2].z-eaves[0].z)
 var delta=Vector2(p.x-eaves[0].x,p.z-eaves[0].z);var det=across.cross(along)
 assert(absf(det)>.00001,"Source eaves must enclose a roof footprint")
 var u=delta.cross(along)/det;var w=across.cross(delta)/det
 return Vector3(p.x,lerpf(lerpf(eaves[0].y,eaves[1].y,u),lerpf(eaves[2].y,eaves[3].y,u),w),p.z)

static func door_plane(row:Dictionary,feet:Array,origin:Vector2,stair:int)->Array:
 # Keep the broad wall direction and anchor each door's depth to its unchanged top stair.
 var anchor=at_height(v(row.stairs[stair][0]),float(row.bottom),origin)
 return [anchor,anchor+feet[2]-feet[1]]

static func wall_quad(skin,points:Array,origin:Vector2,cutouts:Array=[]):
 if cutouts.is_empty():
  skin.quad(points[0],points[1],points[2],points[3]);return
 var pixels=[]
 for point:Vector3 in points:pixels.append(project(point,origin))
 Roofs.roof_quad(skin,points,pixels,cutouts)

static func gable_face(skin,profile:Array,base:float,eaves:Array,limits:Array=[],origin:Vector2=Vector2.ZERO,cutouts:Array=[],support:Array=[]):
 # Clip against the original wall top: a decorative cap can sink into the main roof at its tips.
 for i in profile.size()-1:
  var a:Vector3=profile[i];var b:Vector3=profile[i+1]
  if not limits.is_empty():
   var axis:Vector3=limits[1]-limits[0];var u=(a-limits[0]).dot(axis)/axis.length_squared();var v=(b-limits[0]).dot(axis)/axis.length_squared();var span=v-u
   if absf(span)<.00001:
    if u<0. or u>1.:continue
   else:
    var first=maxf(0.,minf(-u/span,(1.-u)/span));var last=minf(1.,maxf(-u/span,(1.-u)/span))
    if last<=first:continue
    var start=a;a=start.lerp(b,first);b=start.lerp(b,last)
  var low_a=base_point(a,base,eaves,support);var low_b=base_point(b,base,eaves,support)
  var da=a.y-low_a.y;var db=b.y-low_b.y
  if da<=0. and db<=0.:continue
  if da<0.:
   var t=da/(da-db);a=a.lerp(b,t);low_a=low_a.lerp(low_b,t)
  elif db<0.:
   var t=da/(da-db);b=a.lerp(b,t);low_b=low_a.lerp(low_b,t)
  wall_quad(skin,[a,b,low_b,low_a],origin,cutouts)

static func loft(skin,profile:Array,rear:Vector3,base:float,origin:Vector2,cutouts:Array=[],back_profile:Array=[],caps=null,eaves:Array=[],inset_front:Array=[],front_limits:Array=[],roof_thickness:float=0.,wall_cutouts:Array=[],back_skin=null,roof_support:Array=[]):
 var back=back_profile
 if back.is_empty():
  back=[]
  for p:Vector3 in profile:back.append(p+rear)
 for quad in roof_quads(profile,rear,back):
  var pixels=[]
  for p in quad:pixels.append(project(p,origin).clamp(Vector2.ONE*.5,skin.graphic[0].size-Vector2.ONE*.5))
  Roofs.roof_quad(skin,quad,pixels,cutouts)
  if roof_thickness>0. and caps!=null:
   var down=Vector3.DOWN*roof_thickness
   caps.quad(quad[3]+down,quad[2]+down,quad[1]+down,quad[0]+down)
 if not roof_support.is_empty():
  gable_face(skin,profile,base,eaves,[],origin,[],roof_support)
  var reversed=back.duplicate();reversed.reverse();gable_face(back_skin,reversed,base,eaves,[],origin,[],roof_support)
 elif not inset_front.is_empty():gable_face(skin,inset_front,base,eaves,front_limits,origin,wall_cutouts)
 for i in profile.size()-1:
  var a:Vector3=profile[i];var b:Vector3=profile[i+1]
  if roof_support.is_empty():
   if inset_front.is_empty():skin.quad(a,b,base_point(b,base,eaves),base_point(a,base,eaves))
   elif caps!=null:caps.quad(a-Vector3.UP*.12,a,b,b-Vector3.UP*.12)
  var back_a:Vector3=back[i];var back_b:Vector3=back[i+1]
  if roof_support.is_empty():skin.quad(back_b,back_a,base_point(back_a,base,eaves),base_point(back_b,base,eaves))
 for i in [0,profile.size()-1]:
  var p:Vector3=profile[i];var q:Vector3=back[i]
  if not roof_support.is_empty():
   gable_face(caps,[q,p] if i==0 else [p,q],base,eaves,[],origin,[],roof_support);continue
  var corners=[p,base_point(p,base,eaves),base_point(q,base,eaves),q]
  if i>0:corners.reverse()
  var owner=skin if caps==null else caps
  owner.quad(corners[0],corners[1],corners[2],corners[3])
 if caps!=null and roof_support.is_empty():
  # Close the overhang beneath the existing roof stations, without painting facade signs onto it.
  var underside=[base_point(profile[0],base,eaves),base_point(back[0],base,eaves),base_point(back[-1],base,eaves),base_point(profile[-1],base,eaves)]
  if (underside[2]-underside[0]).cross(underside[1]-underside[0]).y>0:underside.reverse()
  caps.quad(underside[0],underside[1],underside[2],underside[3])

static func opening(skin,center:Vector3,width:float,pixel:Vector2):
 # Reuse the original flue's dark interior pigment below the solid rim.
 var points=[center+Vector3(-width*.5,0,-width*.5),center+Vector3(width*.5,0,-width*.5),center+Vector3(width*.5,0,width*.5),center+Vector3(-width*.5,0,width*.5)]
 Roofs.painted_quad(skin,points[0],points[3],points[2],points[1],[pixel,pixel,pixel,pixel])

static func prepare(serial:int)->Mesh:
 if meshes.has(serial):return meshes[serial]
 var row:Dictionary=Data.FORMS[serial]
 var r:Array=row.rect;var rect=Rect2(r[0],r[1],r[2],r[3]);var origin=v(row.origin)
 var skin=Source.new([rect,origin,Vector2.ONE,0],Data.ATLAS,PIXEL_HEIGHT)
 # These source facades lean slightly in plan; a minor normal component is not a rear face.
 if serial in [11276,11284]:skin.reflection_threshold=.1
 var caps=Source.new([rect,origin,Vector2.ONE,0],Parts.SurfaceAtlas,PIXEL_HEIGHT)
 caps.tiles=Parts.Surfaces.TILES;caps.part="timber"
 var feet=[]
 for pixel in row.floor:feet.append(at_height(v(pixel),0,origin))
 feet.append(feet[0]+feet[2]-feet[1])
 skin.projection_center=(feet[0]+feet[1]+feet[2]+feet[3])*.25
 var edge=[feet[0],feet[1]] if row.end=="left" else [feet[1],feet[2]]
 var axis:Vector3=edge[1]-edge[0];var normal=Vector3(-axis.z,0,axis.x).normalized()
 var face_offset=.35
 if serial in [11280,11283]:
  # Infer depth along the source view ray so the measured left eave covers its original wall.
  var left=feet[1]-feet[0];var outward=Vector3(-left.z,0,left.x).normalized()
  var a=on_plane(v(row.roof[0]),edge[0]+normal*face_offset,edge[1]+normal*face_offset,origin)
  var b=on_plane(v(row.roof[0]),edge[0]+normal*(face_offset+1.),edge[1]+normal*(face_offset+1.),origin)
  var clearance=(a-feet[0]).dot(outward);var gain=(b-a).dot(outward)
  assert(gain>.5,"Source roof plane must support the original facade")
  face_offset+=maxf(0.,(.25-clearance)/gain)
 var profile=[]
 for pixel in row.roof:profile.append(on_plane(v(pixel),edge[0]+normal*face_offset,edge[1]+normal*face_offset,origin))
 var rear=delta(v(row.rear)-v(row.roof[row.peak]))
 var back_profile=[]
 if row.has("back_roof"):
  if serial in [11280,11283]:
   var back_axis:Vector3=feet[0]-feet[3];var back_outward=Vector3(-back_axis.z,0,back_axis.x).normalized()
   for pixel in row.back_roof:back_profile.append(on_plane(v(pixel),feet[3]+back_outward*.35,feet[0]+back_outward*.35,origin))
   rear=back_profile[row.peak]-profile[row.peak]
  else:
   for pixel in row.back_roof:back_profile.append(on_plane(v(pixel),edge[0]+normal*.35+rear,edge[1]+normal*.35+rear,origin))
 var quads=roof_quads(profile,rear,back_profile)
 var body_height=minf(profile[0].y,profile[-1].y)
 var eaves=[profile[0],profile[-1],profile[0]+rear,profile[-1]+rear] if serial in [11280,11283,11284] else []
 if serial in [11280,11283]:eaves=[profile[0],profile[-1],back_profile[0],back_profile[-1]]
 var bottom:float=row.get("bottom",0.0)
 assert(body_height>bottom,"The native facade must have positive wall height")
 var body_tops=[]
 for foot:Vector3 in feet:body_tops.append(base_point(foot,body_height,eaves))
 var infill=null
 if serial==11283:
  infill=Source.new([],Parts.SurfaceAtlas,PIXEL_HEIGHT);infill.tiles=Parts.Surfaces.TILES;infill.part="plaster"
 var doorway_cutouts=[]
 for door in row.get("doorways",[]):
  var pixels=PackedVector2Array()
  for pixel in door.pixels:pixels.append(v(pixel))
  doorway_cutouts.append(pixels)
 for i in 4:
  var a:Vector3=feet[i];var b:Vector3=feet[(i+1)%4]
  var face=infill if serial==11283 and i==1 else skin
  if serial==11284 and i==1:wall_quad(face,[a+Vector3.UP*bottom,body_tops[i],body_tops[(i+1)%4],b+Vector3.UP*bottom],origin,doorway_cutouts)
  else:face.quad(a+Vector3.UP*bottom,body_tops[i],body_tops[(i+1)%4],b+Vector3.UP*bottom)
 skin.quad(body_tops[0],body_tops[3],body_tops[2],body_tops[1])
 var cutouts=[];var raised=[]
 var features:Array=row.get("dormers",[]).duplicate()
 features.append_array(row.get("porches",[]))
 if row.has("bell"):features.append(row.bell)
 for feature in features:
  var face=[feet[0],feet[1]] if feature.face=="left" else [feet[1],feet[2]]
  var roof_support=[]
  if feature.has("roof_contacts"):
   face=[surface_point(v(feature.roof_contacts[0]),quads,origin),surface_point(v(feature.roof_contacts[1]),quads,origin)];roof_support=quads
  var along:Vector3=face[1]-face[0];var outward=Vector3(-along.z,0,along.x).normalized()
  var station=face[0] if feature.has("roof_contacts") else on_plane(v(feature.anchor),face[0],face[1],origin) if feature in row.get("porches",[]) else surface_point(v(feature.anchor),quads,origin)
  var tangent=Vector3.UP.cross(outward)
  var front=[];var inset_front=[]
  for pixel in feature.roof:
   if serial==11284 and feature in row.get("porches",[]):
    inset_front.append(on_plane(v(pixel),station-tangent,station+tangent,origin))
    front.append(on_plane(v(pixel),station-tangent+outward*.35,station+tangent+outward*.35,origin))
   else:front.append(on_plane(v(pixel),station-tangent,station+tangent,origin))
  var back=delta(v(feature.rear)-v(feature.roof[feature.peak]))
  if not inset_front.is_empty():
   # A gable meets the actual roof extrusion at its wall plane, behind the separate eave.
   var depth=-.35/back.dot(outward)
   assert(depth>0. and depth<1.,"Shop cap must extend behind its source facade")
   for i in front.size():inset_front[i]=front[i]+back*depth
  var base=station.y-.08
  for p in front:base=minf(base,p.y-.08)
  var bounds=front.duplicate()
  for p:Vector3 in front:bounds.append(p+back);bounds.append(base_point(p,base,[],roof_support));bounds.append(base_point(p+back,base,[],roof_support))
  cutouts.append(hull(bounds,origin));raised.append([front,back,base,feature,station,inset_front,roof_support])
 var stacks=[]
 for spec in row.get("flues",[]):
  var station=surface_point(v(spec[0]),quads,origin)
  var height=(spec[0][1]-spec[1][1])*PIXEL_HEIGHT
  stacks.append([station,height,float(spec[2]),v(spec[3]),false,{}])
 for spec in row.get("pots",[]):
  var station=at_height(v(spec.base),0,origin) if spec.get("ground",false) else surface_point(v(spec.base),quads,origin)
  var height=(spec.base[1]-spec.top[1])*PIXEL_HEIGHT
  stacks.append([station,height,float(spec.width),v(spec.top),true,spec])
 for stack in stacks:
  var p:Vector3=stack[0];var height:float=stack[1];var width:float=stack[2]
  var points=[]
  for x in [-1,1]:
   for z in [-1,1]:
    for y in [0.0,height]:points.append(p+Vector3(x*width*.5,y,z*width*.5))
  cutouts.append(hull(points,origin))
 var inset_end=[]
 if serial==11284:
  # End-wall windows continue up the original wall plane; the roof retains its separate overhang.
  var depth=-face_offset/rear.dot(normal)
  assert(depth>0. and depth<1.,"Raised shop roof must extend behind its source end wall")
  for point:Vector3 in profile:inset_end.append(point+rear*depth)
 loft(skin,profile,rear,body_height,origin,cutouts,back_profile,caps,eaves,inset_end,edge if serial==11284 else [],.12 if serial==11284 else 0.)
 for item in raised:
  if not item[6].is_empty():loft(skin,item[0],item[1],item[2],origin,[],[],caps,[],[],[],.12,[],caps,item[6])
  elif not item[5].is_empty():loft(skin,item[0],item[1],body_height,origin,[],[],caps,eaves,item[5],[],.12,doorway_cutouts)
  else:loft(skin,item[0],item[1],item[2],origin,[],[],caps)
  if item[3].has("center"):
   var station:Vector3=item[4];var tangent=Vector3.FORWARD
   var center=on_plane(v(item[3].center),station-tangent,station+tangent,origin)
   Parts.kili_round(skin,center-Vector3.UP*.35,[Vector2(.55,0),Vector2(.57,.10),Vector2(.40,.24),Vector2(.28,.65),Vector2(.10,.90)])
   for z in [-.85,.85]:skin.box(AABB(station+Vector3(-.10,0,z-.10),Vector3(.20,2.7,.20)))
 for door in row.get("doorways",[]):
  var line=door_plane(row,feet,origin,int(door.stair));var along:Vector3=line[1]-line[0];var outward=Vector3(-along.z,0,along.x).normalized();var points=[];var pixels=[]
  for pixel in door.pixels:
   pixels.append(v(pixel));points.append(on_plane(v(pixel),line[0],line[1],origin))
  Roofs.outward_quad(skin,points.duplicate(),pixels.duplicate(),outward)
  var back=[]
  for point:Vector3 in points:back.append(point-outward*.06)
  caps.quad(back[3],back[2],back[1],back[0])
  for i in 4:
   var j=(i+1)%4;var side=[points[i],points[j],back[j],back[i]];var centre:Vector3=(points[0]+points[1]+points[2]+points[3])*.25-outward*.03;var middle:Vector3=(side[0]+side[1]+side[2]+side[3])*.25
   if (side[2]-side[0]).cross(side[1]-side[0]).dot(middle-centre)<0:side.reverse()
   caps.quad(side[0],side[1],side[2],side[3])
 for stack in stacks:
  var p:Vector3=stack[0];var height:float=stack[1];var width:float=stack[2]
  var shaft=width*.76
  skin.box(AABB(p+Vector3(-shaft*.5,-.15,-shaft*.5),Vector3(shaft,height+(.15 if stack[4] else -.25),shaft)))
  if stack[4]:
   skin.box(AABB(p+Vector3(-width*.5,height-.22,-width*.5),Vector3(width,.24,width)))
   for hole in stack[5].holes:
    var top=at_height(v(hole),p.y+height+1.6,origin)
    var foot=Vector3(top.x,p.y+height,top.z)
    Parts.kili_round(skin,foot,[Vector2(.45,0),Vector2(.48,1.42),Vector2(.55,1.49),Vector2(.55,1.60),Vector2(.38,1.60),Vector2(.38,1.10)])
    opening(skin,foot+Vector3.UP*1.09,.69,v(hole))
  else:
   var rim=.28
   for side in [-1,1]:
    skin.box(AABB(p+Vector3(-width*.5,height-.20,side*(width-rim)*.5-rim*.5),Vector3(width,.30,rim)))
    skin.box(AABB(p+Vector3(side*(width-rim)*.5-rim*.5,height-.20,-width*.5+rim),Vector3(rim,.30,width-rim*2)))
   opening(skin,p+Vector3.UP*(height-.21),shaft*.94,stack[3])
 for foot in row.get("supports",[]):
  var p=at_height(v(foot),0,origin)
  skin.box(AABB(p+Vector3(-.28,0,-.28),Vector3(.56,bottom+.18,.56)))
  for y in [.12,bottom-.12]:skin.box(AABB(p+Vector3(-.43,y,-.43),Vector3(.86,.20,.86)))
 for stair in row.get("stairs",[]):
  var upper_a=at_height(v(stair[0]),bottom,origin);var upper_b=at_height(v(stair[1]),bottom,origin)
  var lower_a=at_height(v(stair[3]),0,origin);var lower_b=at_height(v(stair[2]),0,origin)
  for step in 8:
   var t=step/8.0;var next=(step+1)/8.0;var height=bottom*(1-t)
   var a=upper_a.lerp(lower_a,t);var b=upper_b.lerp(lower_b,t)
   var c=upper_b.lerp(lower_b,next);var d=upper_a.lerp(lower_a,next)
   a.y=height;b.y=height;c.y=height;d.y=height
   skin.quad(a,b,c,d)
   skin.quad(d,c,Vector3(c.x,height-bottom/8,c.z),Vector3(d.x,height-bottom/8,d.z))
 for i in maxi(0,row.get("yard",[]).size()-1):
  var a=at_height(v(row.yard[i]),0,origin);var b=at_height(v(row.yard[i+1]),0,origin)
  var offset=Vector3(-(b-a).z,0,(b-a).x).normalized()*.20
  var up=Vector3.UP*3.4
  skin.quad(a+offset,a+offset+up,b+offset+up,b+offset)
  skin.quad(b-offset,b-offset+up,a-offset+up,a-offset)
  skin.quad(a+offset+up,a-offset+up,b-offset+up,b+offset+up)
  skin.quad(a-offset,a-offset+up,a+offset+up,a+offset)
  skin.quad(b+offset,b+offset+up,b-offset+up,b-offset)
 if row.has("yard_post"):
  var foot=at_height(v(row.yard_post),0,origin)
  Parts.kili_round(skin,foot,[Vector2(0,0),Vector2(.44,0),Vector2(.44,4.9),Vector2(.52,4.95),Vector2(.52,5.08),Vector2(.28,5.12),Vector2(.52,5.35),Vector2(.55,5.55),Vector2(.40,5.78),Vector2(0,5.9)])
 var foundation=null
 if serial==11283:
  foundation=Source.new([],Parts.SurfaceAtlas,PIXEL_HEIGHT);foundation.tiles=Parts.Surfaces.TILES;foundation.part="stone"
  var tops=[]
  for i in row.porch_posts.size():
   var pixel:Array=row.porch_posts[i];var foot=at_height(v(pixel),0.,origin);var top=foot+Vector3.UP*(pixel[1]-row.porch_heads[i][1])*PIXEL_HEIGHT;tops.append(top)
   Beams.bar(caps,foot+Vector3.UP*.16,top,.44)
   var back=top-normal*(foot-edge[0]).dot(normal);Beams.bar(caps,back,top,.24)
   foundation.box(AABB(foot+Vector3(-.38,0.,-.38),Vector3(.76,.18,.76)))
   foundation.box(AABB(foot+Vector3(-.29,.18,-.29),Vector3(.58,.13,.58)))
  Beams.bar(caps,tops[0],tops[1],.38)
  # The observed upper window belongs to the forward gable, not this wall behind the porch.
  for edge_points in [[feet[1],body_tops[1]],[feet[2],body_tops[2]],[body_tops[1],body_tops[2]],[feet[1]+Vector3.UP*.85,feet[2]+Vector3.UP*.85]]:Beams.bar(caps,edge_points[0],edge_points[1],.18)
  var middle:Vector3=feet[1].lerp(feet[2],.5);var upper:Vector3=body_tops[1].lerp(body_tops[2],.5);Beams.bar(caps,middle,upper,.18)
  Beams.bar(caps,feet[1]+Vector3.UP*.85,upper,.15);Beams.bar(caps,middle+Vector3.UP*.85,body_tops[2],.15)
 var frame=Proportions.native_coastal_frame()
 var raw:ArrayMesh=skin.finish();var lining=caps.finish()
 if cap_material==null:
  cap_material=lining.surface_get_material(0).duplicate();cap_material.set_shader_parameter("original_palette",false);cap_material.set_shader_parameter("base_color",Color(.55,.48,.40))
 raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,lining.surface_get_arrays(0));raw.surface_set_material(1,cap_material)
 if foundation!=null:
  var base_mesh=foundation.finish();var material:ShaderMaterial=base_mesh.surface_get_material(0).duplicate();material.set_shader_parameter("original_palette",false);material.set_shader_parameter("base_color",Color("d5cbb6"));raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base_mesh.surface_get_arrays(0));raw.surface_set_material(raw.get_surface_count()-1,material)
 if serial in [11280,11283,11284]:
  # Projected chimney/dormer silhouettes must not become physical roof holes in side views.
  var crop=Vector2(70,140) if serial==11280 else Vector2(180,320) if serial==11284 else Vector2(60,145)
  var backing=Source.new([],Data.ATLAS,PIXEL_HEIGHT);backing.tiles={"native_roof":Vector2(r[0],r[1])+crop};backing.part="native_roof";backing.pitches.native_roof=2.
  for quad in quads:backing.quad(quad[0]-Vector3.UP*.003,quad[1]-Vector3.UP*.003,quad[2]-Vector3.UP*.003,quad[3]-Vector3.UP*.003)
  var roof=backing.finish();var material:ShaderMaterial=roof.surface_get_material(0).duplicate();material.set_shader_parameter("atlas_tile_pixels",48.)
  raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,roof.surface_get_arrays(0));raw.surface_set_material(raw.get_surface_count()-1,material)
 if infill!=null:
  var wall=infill.finish();var material:ShaderMaterial=wall.surface_get_material(0).duplicate();material.set_shader_parameter("original_palette",false);material.set_shader_parameter("base_color",Color("8f9973"));raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,wall.surface_get_arrays(0));raw.surface_set_material(raw.get_surface_count()-1,material)
 if serial==11283:
  var cargo=Harbor.structure();var barrel:Dictionary=row.porch_cargo.barrel;var barrel_height=(barrel.foot[1]-barrel.top[1])*PIXEL_HEIGHT;var base=at_height(v(barrel.foot),0.,origin)
  Harbor.cask(cargo,base+Vector3.UP*barrel_height*.5,Vector3.UP,barrel_height,float(barrel.radius))
  var crate:Mesh=load("res://assets/maps/falan/east_region/minokia_crates/11018.res");assert(crate.get_meta("native_minokia_crate")==11018,"Reuse the accepted closed crate master")
  for path in crate.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==crate.get_meta("source_inputs")[path],"Rebuild stale crate master: "+path)
  var physical:PackedVector3Array=crate.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var bounds=AABB(physical[0],Vector3.ZERO)
  for point:Vector3 in physical:bounds=bounds.expand(point)
  for item in row.porch_cargo.crates:
   var corners=[]
   for pixel in item.feet:corners.append(at_height(v(pixel),float(item.base),origin))
   var pose=Basis((corners[2]-corners[1])/bounds.size.x,Vector3.UP*float(item.height)/bounds.size.y,(corners[1]-corners[0])/bounds.size.z)
   cargo.surface.append_from(crate,0,Transform3D(pose,corners[0]-pose*bounds.position))
  var props=cargo.finish();var material:ShaderMaterial=props.surface_get_material(0).duplicate();material.set_shader_parameter("original_palette",false);material.set_shader_parameter("base_color",Color("bda27d"));raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,props.surface_get_arrays(0));raw.surface_set_material(raw.get_surface_count()-1,material)
 var mesh=Proportions.transformed(raw,frame);mesh.set_meta("original_graphic",serial)
 for i in profile.size():profile[i]=frame*profile[i]
 rear=frame.basis*rear
 for quad in quads:
  for i in quad.size():quad[i]=frame*quad[i]
 mesh.set_meta("native_foundation",row.floor);mesh.set_meta("native_roof_profile",row.roof)
 mesh.set_meta("native_roof_points",profile);mesh.set_meta("native_roof_rear",rear)
 mesh.set_meta("native_roof_quads",quads);mesh.set_meta("native_origin",origin)
 for i in body_tops.size():body_tops[i]=frame*body_tops[i]
 for i in eaves.size():eaves[i]=frame*eaves[i]
 mesh.set_meta("native_body_tops",body_tops);mesh.set_meta("native_eave_surface",eaves)
 if serial in [11280,11283]:
  for i in back_profile.size():back_profile[i]=frame*back_profile[i]
  mesh.set_meta("native_back_roof_points",back_profile)
  mesh.set_meta("source_eave_correction",{"end_offset":face_offset,"minimum_left_overhang":.25} if serial==11280 else {"end_offset":face_offset,"porch_source_posts":row.porch_posts})
 meshes[serial]=mesh
 return mesh
