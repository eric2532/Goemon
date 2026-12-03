extends RefCounted
## Original three feeding bays; cached static scenery, no animal or gameplay owner.
const East=preload("res://scripts/forest/forest_east_region_art.gd")
const ATLAS=preload("res://assets/maps/falan/east_region/stable_stalls/surfaces.png")
const BUCKETS=[[67,229,17,27],[151,293,16,27],[236,356,15,27]]
const HEADS=[[[53,160],[59,163],[63,166],[68,166],[73,169],[80,174],[81,180],[77,186],[70,191],[64,191],[59,187],[60,182],[64,176],[63,172],[57,170],[53,167]],
 [[147,229],[153,232],[160,234],[165,239],[166,244],[163,250],[157,255],[153,257],[148,253],[145,249],[147,243],[150,237]],
 [[235,298],[243,301],[247,306],[250,314],[248,319],[242,324],[237,326],[231,322],[228,318],[231,312],[234,307]]]
static var sphere_arrays:Array=[]
static func skin():
 var result=East.structure();result.texture=ATLAS;result.tiles=result.tiles.duplicate()
 result.tiles.pail=result.tiles.window;result.tiles.brown=result.tiles.tree_window;result.tiles.black=result.tiles.palace_window
 return result
static func point(pixel:Vector2,height:float,g:Dictionary)->Vector3:
 var p=East.point(pixel,height/East.OWNER_Y_SCALE,g);p.y=height;return p
static func oval(target,center:Vector3,size_:Vector3,axis:Vector3,part:String):
 if sphere_arrays.is_empty():East.Harbor.Parts.prepare_primitives();sphere_arrays=East.Harbor.Parts.sphere.surface_get_arrays(0)
 var pose=Transform3D(Basis(Quaternion(Vector3.BACK,axis)).scaled_local(size_),center);var normal=pose.basis.inverse().transposed()
 for index in sphere_arrays[Mesh.ARRAY_INDEX]:
  target.surface.set_normal((normal*sphere_arrays[Mesh.ARRAY_NORMAL][index]).normalized());target.surface.set_uv(sphere_arrays[Mesh.ARRAY_TEX_UV][index]);target.surface.set_uv2(target.tiles[part]);target.surface.add_vertex(pose*sphere_arrays[Mesh.ARRAY_VERTEX][index])
static func refine(original:Mesh,g:Dictionary,spec:Dictionary)->Mesh:
 var result=ArrayMesh.new();var retained=[];var materials={}
 var left=point(East.v(spec.feet[0]),0,g);var near=point(East.v(spec.feet[1]),0,g);var right=point(East.v(spec.feet[2]),0,g)
 var tangent=(near-left).normalized();var inward=(right-near).normalized();var outward=tangent.cross(Vector3.UP).normalized()
 if outward.dot(inward)>0:outward=-outward
 for slot in original.get_surface_count():
  # Slot4 is the old rectangle of horse, bucket, rail and floor pictures.
  if slot==4:continue
  var arrays:Array=original.get_meta("east_cpu_arrays")[slot].duplicate(true);var material:ShaderMaterial=original.surface_get_material(slot)
  if material.get_shader_parameter("base_texture")==East.Atlas:
   var key=material.get_instance_id()
   if not materials.has(key):materials[key]=material.duplicate();materials[key].set_shader_parameter("base_texture",ATLAS)
   material=materials[key]
  if slot==0:
   # The unobserved short end used reflected source fragments; continue its timber instead.
   var uv=PackedVector2Array();var tiles=PackedVector2Array()
   for p:Vector3 in arrays[Mesh.ARRAY_VERTEX]:uv.append(Vector2(p.dot(inward),-p.y)/1.5);tiles.append(East.Surfaces.TILES.timber)
   arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_TEX_UV2]=tiles;material=East.Source.material(ATLAS,true)
  if slot==5:
   var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
   for i in uv.size():
    var at:Vector3=arrays[Mesh.ARRAY_VERTEX][i]-left;uv[i]=Vector2(at.dot(tangent),-at.dot(inward))/1.2
   arrays[Mesh.ARRAY_TEX_UV]=uv
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);result.surface_set_material(result.get_surface_count()-1,material);retained.append(arrays)
 result.set_meta("east_cpu_arrays",retained)
 var wood=skin();var metal=skin();var horses=skin();var native=East.native_skin(g);native.pixel_height=.045
 var bucket_centers=[]
 for row in BUCKETS:
  var at=point(Vector2(row[0],row[1]),0,g);var radius=float(row[2])/(East.Fit.HORIZONTAL*sqrt(2.));var h=float(row[3])*.045;bucket_centers.append(at)
  wood.part="pail";East.Parts.kili_round(wood,at,[Vector2(0,0),Vector2(radius*.88,0),Vector2(radius,.12*h),Vector2(radius*1.04,h),Vector2(radius*.86,h),Vector2(radius*.80,.18*h),Vector2(0,.18*h)])
  metal.part="metal_dark"
  for band in [.12,.94]:
   var r=radius*lerpf(.99,1.07,band);var y=band*h
   East.Parts.kili_round(metal,at,[Vector2(r,y),Vector2(r,y+.09),Vector2(r-.05,y+.09),Vector2(r-.05,y),Vector2(r,y)])
  wood.part="thatch";East.Parts.kili_round(wood,at,[Vector2(0,h*.55),Vector2(radius*.79,h*.55),Vector2(radius*.68,h*.71),Vector2(radius*.30,h*.77),Vector2(0,h*.72)])
  for i in 12:
   var angle=TAU*i/12.;var radial=Vector3(cos(angle),0,sin(angle));East.rod(wood,at+radial*radius*.98+Vector3.UP*.18,at+radial*radius*1.045+Vector3.UP*(h-.09),.018,"dark")
 for i in 3:
  var a=point(East.v(spec.post_pixels[i]),0,g);var b=point(East.v(spec.post_pixels[i+1]),0,g)
  for h in [.75,2.15]:East.rod(wood,a+Vector3.UP*h,b+Vector3.UP*h,.075,"timber")
  for p in [a,b]:
   East.rod(wood,p,p+Vector3.UP*4.905,.21,"timber");East.rod(metal,p,p+Vector3.UP*.27,.25,"metal_dark")
  var shift=Vector2(0,0)if i==0 else Vector2(87,63)if i==1 else Vector2(171,126);var coat="black"if i==2 else "brown"
  var hoof=Vector2(53,222)+shift;var slope=20./46.;var offset=hoof.y-slope*hoof.x+float(g.origin[1])-slope*float(g.origin[0])
  var body_pixel=Vector2(97,202)+shift;var height=(slope*(body_pixel.x+float(g.origin[0]))+offset-body_pixel.y-float(g.origin[1]))*.045
  var center=point(body_pixel,height,g);oval(horses,center,Vector3(1.45,2.0,3.45),tangent,coat)
  for leg_pixel in [Vector2(53,222),Vector2(99,242)]:
   var foot=point(leg_pixel+shift,0,g)
   for depth in [0.,.72]:
    var p=foot+inward*depth;East.rod(horses,p+Vector3.UP*.15,p+Vector3.UP*1.9,.12,coat);East.rod(horses,p,p+Vector3.UP*.18,.16,"dark")
  var polygon=PackedVector2Array();var front=[];var back=[];var middle=Vector3.ZERO
  for pixel in HEADS[i]:
   polygon.append(East.v(pixel));var p=East.projected(East.v(pixel),g,slope,offset);p.y*=East.OWNER_Y_SCALE;front.append(p);middle+=p/HEADS[i].size()
  for p:Vector3 in front:back.append(middle+(p-middle)*.82-outward*.85)
  var triangles=Geometry2D.triangulate_polygon(polygon);assert(not triangles.is_empty(),"Observed horse head contour must triangulate")
  for first in range(0,triangles.size(),3):
   var ids=[triangles[first],triangles[first+1],triangles[first+2]]
   if(front[ids[2]]-front[ids[0]]).cross(front[ids[1]]-front[ids[0]]).dot(outward)<0:ids.reverse()
   for index in ids:native.projected_vertex(front[index],outward,front[index])
  horses.part=coat
  for j in front.size():
   var next=(j+1)%front.size();horses.quad(front[j],back[j],back[next],front[next]);horses.quad(back[next],middle-outward*.85,back[j],back[j])
  East.rod(horses,middle-outward*.5,center-tangent*.9+Vector3.UP*.35,.40,coat)
 var detail=East.combine([wood.finish(),metal.finish(),horses.finish(),native.finish()]);var mesh=East.combine([result,detail])
 mesh.set_meta("minokia_stable",11082);mesh.set_meta("source_rgba_sha256",g.rgba_sha256);mesh.set_meta("ridge_axis",1);mesh.set_meta("owner_y_conversions",1)
 mesh.set_meta("stable_stall_buckets",bucket_centers);mesh.set_meta("stable_horse_heads",3);mesh.set_meta("stable_head_depth",.85);mesh.set_meta("stable_rectangular_detail_cards",0);mesh.set_meta("retained_shell_surfaces",result.get_surface_count());mesh.set_meta("original_core_surface_count",original.get_surface_count())
 mesh.set_meta("foundation_surface",4)
 return mesh
