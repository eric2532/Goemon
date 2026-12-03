extends RefCounted
## Original pig shed: reuse the measured stable shell, with its own native walls and roof vents.
const Stable=preload("res://scripts/forest/forest_east_minokia_stable.gd")
const East=Stable.East
const SPEC={"feet":[[44,224],[331,430],[428,369]],"eaves":[[1,123],[361,359],[466,291]],"ridge":[[59,2],[426,270]],"wall_pixels":103,"roof":"classic_wood_roof","roof_trim":"timber","wall":"classic_plaster","floor":"timber","post_pixels":[[44,224],[139,293],[331,430],[428,369]],"details":[[43,121,332,431]]}
const VENTS=[[[71,48],[91,35],[131,63],[113,77]],[[106,34],[123,15],[156,40],[137,60]],[[282,198],[302,184],[338,211],[318,230]],[[316,182],[334,165],[365,190],[347,209]]]
static var prepared:Mesh
static func mesh(g:Dictionary)->Mesh:
 if prepared!=null:return prepared
 assert(g.rgba_sha256=="7c7d3c9b7340994f92170b4b8ca3e39fd36cea4ac6207e0b84ce4bdb941a582a"and Vector2(g.footprint[0],g.footprint[1])==Vector2(3,9),"Preserve original11083 shed art and footprint")
 var shell=Stable.build(g,SPEC);var end=East.native_skin(g);var wood=East.structure();var native=East.native_skin(g)
 var near=East.point(East.v(SPEC.feet[1]),0.,g);var far=East.point(East.v(SPEC.feet[2]),0.,g);var h=float(SPEC.wall_pixels)/East.Fit.VERTICAL
 East.painted_quad(end,near,near+Vector3.UP*h,far+Vector3.UP*h,far)
 # Small raised slatted covers follow the native roof. Hidden side faces reuse wood.
 var eaves=[];var peaks=[]
 for pixel in SPEC.eaves:eaves.append(East.point(East.v(pixel),h,g))
 var sections=[(eaves[0]*2.+eaves[2]-eaves[1])*.5,(eaves[1]+eaves[2])*.5]
 for i in 2:peaks.append(((sections[i].z-sections[i].x)*8.-float(SPEC.ridge[i][1])-float(g.origin[1]))*.045)
 var vents=[];var line=East.v(SPEC.ridge[1])-East.v(SPEC.ridge[0])
 for outline in VENTS:
  var points=[];var center=Vector2.ZERO
  for row in outline:center+=East.v(row)/4.
  var along=clampf((center-East.v(SPEC.ridge[0])).dot(line)/line.length_squared(),0.,1.)
  var top=lerpf(peaks[0],peaks[1],along)+.20
  for row in outline:points.append(East.point(East.v(row),top/East.OWNER_Y_SCALE,g))
  if(points[2]-points[0]).cross(points[1]-points[0]).y<0:points.reverse()
  East.painted_quad(native,points[0],points[1],points[2],points[3]);wood.part="timber"
  for i in 4:wood.quad(points[i],points[i]-Vector3.UP*(.6/East.OWNER_Y_SCALE),points[(i+1)%4]-Vector3.UP*(.6/East.OWNER_Y_SCALE),points[(i+1)%4])
  vents.append(points)
 prepared=East.combine([shell,East.owner_frame(East.combine([end.finish(),native.finish(),wood.finish()]))])
 prepared.set_meta("minokia_livestock_shed",11083);prepared.set_meta("source_rgba_sha256",g.rgba_sha256);prepared.set_meta("raised_vent_panels",vents);prepared.set_meta("owner_y_conversions",1)
 return prepared
