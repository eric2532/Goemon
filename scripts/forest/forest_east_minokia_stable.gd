extends RefCounted
## Reuse the native shelter with its long ridge and decorations on the observed stall plane.
const East=preload("res://scripts/forest/forest_east_region_art.gd")
const Stalls=preload("res://scripts/forest/forest_east_minokia_stalls.gd")
static var prepared:Mesh
static func mesh(g:Dictionary)->Mesh:
 if prepared!=null:return prepared
 var original:Dictionary=East.data().graphics["11082"]
 assert(g.rgba_sha256==original.native_rgba_sha256 and Vector2(g.footprint[0],g.footprint[1])==Vector2(3,8),"Keep original stable11082 art and footprint")
 prepared=finish_roof(Stalls.refine(build(g,original),g,original),original)
 return prepared
static func finish_roof(original:Mesh,spec:Dictionary)->Mesh:
 # The hidden slope continues the observed planks/straw, without repeating a different roof tile.
 var source:Array=original.get_meta("east_cpu_arrays");var roof:Array=source[3];var front:Array=source[2]
 var vertices:PackedVector3Array=roof[Mesh.ARRAY_VERTEX];var roof_ids=[]
 for i in vertices.size():
  if roof[Mesh.ARRAY_TEX_UV2][i]==East.Surfaces.TILES[spec.roof]:roof_ids.append(i)
 assert(roof_ids.size()==60,"Stable roof retains its two original five-strip slopes")
 var axis=(vertices[roof_ids[1]]-vertices[roof_ids[0]]).normalized();var mapped=PackedVector2Array()
 for i in range(30,60):
  var at:Vector3=vertices[roof_ids[i]];var best=INF;var chosen=-1
  for j in 30:
   var candidate:Vector3=vertices[roof_ids[j]];var score=absf(candidate.y-at.y)*1000.+absf((candidate-at).dot(axis))
   if score<best:best=score;chosen=j
  assert(chosen>=0 and absf(vertices[roof_ids[chosen]].y-at.y)<.0001,"Reverse roof maps the same source layer height")
  mapped.append(front[Mesh.ARRAY_TEX_UV][chosen])
 var kept:Array=roof.duplicate(true);var reverse:Array=roof.duplicate(true);var reverse_ids=roof_ids.slice(30)
 for attribute in Mesh.ARRAY_MAX:
  if roof[attribute]==null or roof[attribute].is_empty():continue
  assert(roof[attribute].size()==vertices.size(),"Stable roof is an unindexed static surface")
  var remaining=roof[attribute].duplicate();remaining.resize(0)
  var moved=roof[attribute].duplicate();moved.resize(0)
  for i in vertices.size():
   if i in reverse_ids:moved.append(roof[attribute][i])
   else:remaining.append(roof[attribute][i])
  kept[attribute]=remaining;reverse[attribute]=moved
 reverse[Mesh.ARRAY_TEX_UV]=mapped;reverse[Mesh.ARRAY_TEX_UV2]=null
 var result=ArrayMesh.new();var retained=[]
 for slot in source.size():
  var arrays:Array=kept if slot==3 else source[slot]
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);result.surface_set_material(slot,original.surface_get_material(slot));retained.append(arrays)
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,reverse);result.surface_set_material(result.get_surface_count()-1,original.surface_get_material(2));retained.append(reverse)
 for name_ in original.get_meta_list():
  if name_!="east_cpu_arrays":result.set_meta(name_,original.get_meta(name_))
 result.set_meta("east_cpu_arrays",retained);result.set_meta("stable_reverse_roof_native",true)
 return result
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
