extends SceneTree
const Gate=preload("res://scripts/forest/forest_east_native_gateways.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
var checks=0
var failures=0
func check(value:bool,label:String):
 checks+=1
 if not value:failures+=1;push_error(label)
func digest(bytes:PackedByteArray)->String:
 var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(bytes);return hash_.finish().hex_encode()
func edge_key(a:Vector3,b:Vector3)->String:
 var x="%.4f,%.4f,%.4f"%[a.x,a.y,a.z];var y="%.4f,%.4f,%.4f"%[b.x,b.y,b.z]
 return x+":"+y if x<y else y+":"+x
func _initialize():
 var rows=[]
 for serial in Gate.IDS:
  var g:Dictionary=Art.data().graphics[str(serial)];var image=Image.load_from_file(Gate.ROOT+str(serial)+".png");image.convert(Image.FORMAT_RGBA8)
  check(digest(image.get_data())==g.rgba_sha256,"Native RGBA is exact "+str(serial))
  var mesh=Gate.mesh(serial,g);var bounds=mesh.get_aabb();var triangles=0;var open_counts=[]
  check(Gate.mesh(serial,g)==mesh,"One cached whole mesh per gateway graphic")
  check(mesh.get_surface_count()==4 and mesh.get_meta("native_gateway_axis","")=="z","Separate solid posts/header and original native visible faces")
  check(bounds.position.y>=-.001 and bounds.end.y<14.,"Posts grounded and header no longer stretched to20.6m")
  for part in mesh.get_surface_count():
   var arrays=mesh.surface_get_arrays(part);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array();var edge_counts={};var count_=indices.size()if not indices.is_empty()else vertices.size()
   triangles+=count_/3
   for t in range(0,count_,3):
    var a=vertices[indices[t]if not indices.is_empty()else t];var b=vertices[indices[t+1]if not indices.is_empty()else t+1];var c=vertices[indices[t+2]if not indices.is_empty()else t+2]
    check(a.is_finite()and b.is_finite()and c.is_finite(),"Finite source geometry")
    if (b-a).cross(c-a).length_squared()<.000000001:continue
    for edge in [[a,b],[b,c],[c,a]]:
     var key=edge_key(edge[0],edge[1]);edge_counts[key]=int(edge_counts.get(key,0))+1
   var open_=edge_counts.values().filter(func(value):return value!=2).size();open_counts.append(open_)
   if part in [0,2]:check(open_==0,"Closed physical post/header; native face paint is a separate overlay")
   if part in [1,3]:check(mesh.surface_get_material(part).get_shader_parameter("base_texture").resource_path==Gate.ROOT+str(serial)+".png","Each graphic keeps its own original post/header paint")
  rows.append({"serial":serial,"bounds":var_to_str(bounds),"triangles":triangles,"surfaces":mesh.get_surface_count(),"nonmanifold_edges_by_surface":open_counts})
 check(is_equal_approx(Maps.ceiling_height(44000),Gate.mesh(10047,Art.data().graphics["10047"]).get_aabb().end.y+1.5),"Volcano roof uses existing source-landmark headroom rule")
 check(is_equal_approx(Maps.ceiling_height(43500),8.5),"Unrelated source ceiling rule remains unchanged")
 var path="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Gateway10047 Source/candidate-preflight.json"
 var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures,"rows":rows,"scope":"Source/geometry only. Does not establish image quality, normal crossings or activation."},"  "));file.close()
 print("NATIVE_GATEWAY_PREFLIGHT checks=",checks," failures=",failures);quit(1 if failures else 0)
