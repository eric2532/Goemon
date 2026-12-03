extends RefCounted
## Reuse the native shelter with its long ridge and decorations on the observed stall plane.
const East=preload("res://scripts/forest/forest_east_region_art.gd")
const Stalls=preload("res://scripts/forest/forest_east_minokia_stalls.gd")
static var prepared:Mesh
static func mesh(g:Dictionary)->Mesh:
 if prepared!=null:return prepared
 var original:Dictionary=East.data().graphics["11082"]
 assert(g.rgba_sha256==original.native_rgba_sha256 and Vector2(g.footprint[0],g.footprint[1])==Vector2(3,8),"Keep original stable11082 art and footprint")
 prepared=Stalls.refine(build(g,original),g,original)
 return prepared
static func build(g:Dictionary,original:Dictionary)->Mesh:
 var spec:Dictionary=original.duplicate(true)
 spec.ridge_axis=1;spec.roof_faces_up=true;spec.details=[]
 var shell=East.shelter(g,spec);var details=East.native_skin(g)
 var a=Vector2(original.feet[0][0],original.feet[0][1]);var b=Vector2(original.feet[1][0],original.feet[1][1])
 var slope=(b.y-a.y)/(b.x-a.x);var offset=a.y-slope*a.x+float(g.origin[1])-slope*float(g.origin[0]);var detail_points=[]
 var stall=PackedVector2Array([a,b,b-Vector2(0,float(original.wall_pixels)),a-Vector2(0,float(original.wall_pixels))])
 for box:Array in original.details:
  var rectangle=PackedVector2Array([Vector2(box[0],box[1]),Vector2(box[2],box[1]),Vector2(box[2],box[3]),Vector2(box[0],box[3])])
  for polygon:PackedVector2Array in Geometry2D.intersect_polygons(rectangle,stall):
   var points=[]
   for pixel:Vector2 in polygon:points.append(East.projected(pixel,g,slope,offset))
   var indices=Geometry2D.triangulate_polygon(polygon);assert(not indices.is_empty(),"Stable detail stays a printable stall contour")
   var normal:Vector3=(points[2]-points[0]).cross(points[1]-points[0]).normalized()
   for triangle in range(0,indices.size(),3):
    for corner in [0,1,2]:details.projected_vertex(points[indices[triangle+corner]],normal,points[indices[triangle+corner]])
    for corner in [2,1,0]:details.projected_vertex(points[indices[triangle+corner]],-normal,points[indices[triangle+corner]])
   detail_points.append_array(points)
 # Native paving is visible below the stalls; continue it across the hidden interior.
 var floor_=East.structure();floor_.part=original.get("floor","classic_stone")
 var near=East.point(Vector2(original.feet[1][0],original.feet[1][1]),0.,g);var left=East.point(a,0.,g);var right=East.point(Vector2(original.feet[2][0],original.feet[2][1]),0.,g)
 var ring=[near,left,left+right-near,right];var top=[]
 for p:Vector3 in ring:top.append(p+Vector3.UP*(.025/East.OWNER_Y_SCALE))
 if(top[2]-top[0]).cross(top[1]-top[0]).y<0:floor_.quad(top[3],top[2],top[1],top[0])
 else:floor_.quad(top[0],top[1],top[2],top[3])
 for i in 4:
  var next=(i+1)%4;var bottom_a:Vector3=ring[i]-Vector3.UP*(.12/East.OWNER_Y_SCALE);var bottom_b:Vector3=ring[next]-Vector3.UP*(.12/East.OWNER_Y_SCALE)
  floor_.quad(top[i],bottom_a,bottom_b,top[next])
 var supports=East.structure()
 for pixel in original.post_pixels:
  var p=East.point(Vector2(pixel[0],pixel[1]),0.,g)
  East.rod(supports,p-Vector3.UP*(2.12/East.OWNER_Y_SCALE),p,.16,"timber")
 # The unseen back corner uses the same support depth as the observed posts.
 var hidden:Vector3=left+right-near
 East.rod(supports,hidden-Vector3.UP*(2.12/East.OWNER_Y_SCALE),hidden,.16,"timber")
 var result=East.owner_frame(East.combine([shell,details.finish(),floor_.finish(),supports.finish()]))
 result.set_meta("source_rgba_sha256",g.rgba_sha256);result.set_meta("ridge_axis",1);result.set_meta("detail_source_plane",Vector2(slope,offset));result.set_meta("unscaled_detail_points",detail_points);result.set_meta("owner_y_conversions",1);result.set_meta("stone_floor",original.get("floor","classic_stone")=="classic_stone")
 return result
