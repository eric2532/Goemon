extends SceneTree
## Offline assembly of existing bevelled coping parts; no runtime geometry owner.
const Posts=preload("res://scripts/forest/forest_east_architecture_posts.gd")
const Fort=preload("res://scripts/forest/forest_falan_fort_parts.gd")
const DATA="res://assets/maps/falan/east_region/native_signs/vane-base.json"
const PAINT="res://assets/maps/falan/east_region/native_signs/vane-base-front.png"
static var master:Mesh
static func specification(original:Dictionary)->Dictionary:
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DATA));var result=original.duplicate(true)
 var changes:Dictionary=data.corrections.get(str(int(original.serial)),{})
 for key in changes:result[key]=changes[key]
 if int(original.serial)==10718:assert(int(result.ornament_cut_y)==79,"Restore all crescent arrow rows before building the shaft")
 return result
static func select(arrays:Array,ids:Array)->Array:
 var result=arrays.duplicate(true);var count_=arrays[Mesh.ARRAY_VERTEX].size()
 for attribute in Mesh.ARRAY_MAX:
  if arrays[attribute]==null or arrays[attribute].is_empty():continue
  assert(attribute!=Mesh.ARRAY_INDEX and arrays[attribute].size()%count_==0,"Keep complete unindexed vertex records")
  var stride=arrays[attribute].size()/count_;var values=arrays[attribute].duplicate();values.resize(0)
  for i in ids:
   for component in stride:values.append(arrays[attribute][i*stride+component])
  result[attribute]=values
 return result
static func join(a:Array,b:Array)->Array:
 var result=a.duplicate(true)
 for attribute in Mesh.ARRAY_MAX:
  if a[attribute]==null or a[attribute].is_empty():
   assert(b[attribute]==null or b[attribute].is_empty(),"Both joined surfaces keep the same vertex format");continue
  assert(b[attribute]!=null and not b[attribute].is_empty(),"Both joined surfaces keep the same vertex format")
  var values=a[attribute].duplicate();values.append_array(b[attribute]);result[attribute]=values
 return result
static func common_base(data:Dictionary)->Mesh:
 if master!=null:return master
 var root=Node3D.new();var stone=Posts.Lamps.Fort.material(Color("8b9386"),false);var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var center=Vector3(data.center[0],0,data.center[1])
 for row:Dictionary in data.parts:
  var node=Fort.gallery_coping(root,center+Vector3.UP*float(row.center_y),Vector3(row.width,row.height,row.width),stone)
  var arrays=node.mesh.surface_get_arrays(0);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var normal_pose=node.basis.inverse().transposed()
  for first in range(0,points.size(),3):
   for corner in ([0,2,1]if node.basis.determinant()<0 else[0,1,2]):
    var i=first+corner;tool.set_normal((normal_pose*normals[i]).normalized());tool.add_vertex(node.transform*points[i])
 root.free();var solid=tool.commit();solid.surface_set_material(0,stone)
 var native=Posts.Source.new([Rect2(0,0,56,48),Vector2(data.frame_offset[0],data.frame_offset[1]),Vector2.ONE,0],load(PAINT),.045)
 var arrays=solid.surface_get_arrays(0)
 for first in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
  if arrays[Mesh.ARRAY_NORMAL][first].dot(Vector3(-1,1,1))<=.01:continue
  for corner in 3:
   var i=first+corner;var p:Vector3=arrays[Mesh.ARRAY_VERTEX][i];var n:Vector3=arrays[Mesh.ARRAY_NORMAL][i];native.projected_vertex(p+n*.005,n,p)
 var paint=native.finish();master=ArrayMesh.new()
 master.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);master.surface_set_material(0,stone)
 master.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,paint.surface_get_arrays(0));master.surface_set_material(1,paint.surface_get_material(0))
 return master
static func build(original:Mesh,spec:Dictionary,texture:Texture2D)->Mesh:
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DATA));assert(spec.serial in data.source_serials,"Only the four identical native bases")
 assert(Vector2(spec.center[0],spec.center[1]).is_equal_approx(Vector2(data.center[0],data.center[1])),"Preserve original post center")
 var cut=0.;var profile=[]
 for row:Array in spec.profile:
  if float(row[1])>=float(data.collar_bottom):profile.append(Vector2(row[0],row[1]))
  if float(row[1])>=float(data.replace_below):cut=float(row[1]);break
 assert(cut>=1.125 and cut<=1.18,"Join the unchanged source socket at its original ring")
 profile.push_front(Vector2(profile[0].x,float(data.collar_bottom)));profile.push_front(Vector2(0,float(data.collar_bottom)))
 var collar=Posts.Source.new([],texture,.045);collar.tiles={"metal":Vector2.ZERO};collar.part="metal"
 Posts.Round.kili_round(collar,Vector3(spec.center[0],0,spec.center[1]),profile)
 var collar_mesh=collar.finish();var collar_arrays=collar_mesh.surface_get_arrays(0)
 var face=Posts.Source.new([Rect2(0,0,spec.size[0],spec.size[1]),-Vector2(spec.origin[0],spec.origin[1]),Vector2.ONE,0],texture,.045)
 for first in range(0,collar_arrays[Mesh.ARRAY_VERTEX].size(),3):
  if collar_arrays[Mesh.ARRAY_NORMAL][first].dot(Vector3(-1,0,1))<=.01:continue
  for corner in 3:
   var i=first+corner;var p:Vector3=collar_arrays[Mesh.ARRAY_VERTEX][i];var n:Vector3=collar_arrays[Mesh.ARRAY_NORMAL][i];face.projected_vertex(p+n*.005,n,p)
 var face_mesh=face.finish();var result=ArrayMesh.new();var retained=[]
 for slot in 2:
  var arrays=original.surface_get_arrays(slot);var ids=[]
  for first in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
   var keep=true
   for corner in 3:
    var i=first+corner;var p:Vector3=arrays[Mesh.ARRAY_VERTEX][i]
    if slot==1:p-=arrays[Mesh.ARRAY_NORMAL][i]*.005
    keep=keep and p.y>=cut-.0001
   if keep:ids.append_array([first,first+1,first+2])
  var added:Array=collar_arrays if slot==0 else face_mesh.surface_get_arrays(0);var merged=join(select(arrays,ids),added)
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,merged);result.surface_set_material(slot,original.surface_get_material(slot));retained.append(merged)
 var base=common_base(data)
 for slot in 2:
  var arrays=base.surface_get_arrays(slot);result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);result.surface_set_material(slot+2,base.surface_get_material(slot));retained.append(arrays)
 for key in original.get_meta_list():
  if key!="prepared_arrays":result.set_meta(key,original.get_meta(key))
 result.set_meta("prepared_arrays",retained);result.set_meta("minokia_vane_square_base",true);result.set_meta("base_cut_y",cut);result.set_meta("base_master",DATA)
 return result
func _initialize():run.call_deferred()
func run():
 var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/east_region/classic_architecture/posts/data.json")).graphics["10721"]
 var original:Mesh=load("res://assets/maps/falan/east_region/native_signs/10721-post.res")
 var result=build(original,spec,load("res://assets/maps/falan/east_region/classic_architecture/posts/10721-front.png"))
 assert(ResourceSaver.save(result,"res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Stepped Bases/10721-candidate.res",ResourceSaver.FLAG_COMPRESS)==OK)
 print("VANE_BASE_CANDIDATE surfaces=",result.get_surface_count()," cut=",result.get_meta("base_cut_y"));quit()
