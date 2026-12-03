extends SceneTree
## Fit complete existing Falan masters once offline; keep their original materials and lettering.
const Details=preload("res://scripts/forest/forest_falan_street_details.gd")
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Fit=preload("res://scripts/forest/forest_falan_proportions.gd")
const ROOT="res://assets/maps/falan/east_region/native_noticeboards/"
const INPUTS=["res://tools/prepare_east_native_noticeboards.gd","res://tools/prepare_east_native_noticeboards.py",ROOT+"data.json","res://scripts/forest/forest_falan_street_details.gd","res://scripts/forest/forest_falan_lamps.gd","res://scripts/forest/forest_falan_proportions.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_falan_building_shapes.gd","res://assets/maps/falan/city_street_surfaces.gd","res://assets/maps/falan/city_street_surfaces.json","res://assets/maps/falan/city_street_surfaces.png"]
func _initialize():run.call_deferred()
func run():
 Maps.state(43500);var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"));var provenance:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/city_street_surfaces.json"))
 var inputs={};var rows=[];var checks=0;var verifying="--check"in OS.get_cmdline_user_args()
 for path in INPUTS:inputs[path]=FileAccess.get_sha256(path)
 for serial in [10413,10415,10416]:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var row:Dictionary=data.graphics[str(serial)];var original=Details.prepare(serial);var before=[]
  for slot in original.get_surface_count():before.append(original.surface_get_arrays(slot))
  assert(g.rgba_sha256==provenance.graphics[str(serial)].rgba_sha256 and g.rgba_sha256==row.source_rgba_sha256 and g.origin==row.origin and g.footprint==row.footprint,"Reuse only the same exact source graphic/origin/footprint")
  var feet=[]
  for pixel in row.feet_pixels:
   var u=(float(pixel[0])+float(row.origin[0]))/Fit.HORIZONTAL;var v=(float(pixel[1])+float(row.origin[1]))/Fit.FLOOR;feet.append(Vector2((u-v)*.5,(u+v)*.5))
  var center:Vector2=(feet[0]+feet[1])*.5;var span=absf(feet[1].x-feet[0].x)if row.source_axis=="x"else absf(feet[1].y-feet[0].y);var scale_xz=span/(1.58 if serial==10413 else 1.76)
  var master:Mesh=original
  if serial==10413:
   master=ArrayMesh.new()
   for slot in original.get_surface_count():
    var a=original.surface_get_arrays(slot).duplicate(true);var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
    var factor=(float(row.native_board_width_pixels)/Fit.HORIZONTAL)/(2.*scale_xz)if slot==0 else(float(row.native_poster_width_pixels)/Fit.HORIZONTAL)/(2.*scale_xz)
    for i in vertices.size():
     if slot==1 or vertices[i].y>1.25 and vertices[i].y<2.47:vertices[i].x*=factor
    a[Mesh.ARRAY_VERTEX]=vertices;master.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);master.surface_set_material(slot,original.surface_get_material(slot))
  var yaw=Transform3D(Basis(Vector3.UP,Details.yaw(serial)),Vector3.ZERO);var oriented=Fit.transformed(master,yaw);var ground=Transform3D(Basis.IDENTITY,Vector3.UP*-oriented.get_aabb().position.y);oriented=Fit.transformed(oriented,ground)
  var lines:Array[Vector2]=[]
  for point:Vector3 in oriented.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:lines.append(Vector2(((point.z-point.x)*scale_xz+center.y-center.x)*8.,point.y/.045))
  var target_top=float(row.origin[1])+float(row.visible[1]);var low=0.;var high=1.
  while Fit.vertical_bounds(lines,high).x>target_top:high*=2.;assert(high<16.,"Native source height remains bounded")
  for i in 48:
   var middle=(low+high)*.5
   if Fit.vertical_bounds(lines,middle).x>target_top:low=middle
   else:high=middle
  var pose=Transform3D(Basis.IDENTITY.scaled(Vector3(scale_xz,(low+high)*.5,scale_xz)),Vector3(center.x,0,center.y));var expected=Fit.transformed(oriented,pose)
  var foot_error=0.;var half_span=.79 if serial==10413 else .88
  for i in 2:
   var point=pose*ground*yaw*Vector3(-half_span if i==0 else half_span,original.get_aabb().position.y,0)
   var pixel=Vector2((point.x+point.z)*Fit.HORIZONTAL,(point.z-point.x)*8.-point.y/.045)-Vector2(row.origin[0],row.origin[1])
   foot_error=maxf(foot_error,pixel.distance_to(Vector2(row.feet_pixels[i][0],row.feet_pixels[i][1])))
  assert(foot_error<1.5,"Both ground contacts match original colored feet within source-pixel sampling precision")
  var top=INF
  for point:Vector3 in expected.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:top=minf(top,(point.z-point.x)*8.-point.y/.045)
  assert(absf(top-target_top)<.003,"Structural top matches original source without using shadow or transparent poster bounds")
  assert(expected.get_surface_count()==2 and expected.get_aabb().position.y>=-.001,"Closed grounded wood/metal support and separate original poster faces")
  var arrays=[];var triangles=0
  for slot in expected.get_surface_count():
   assert(var_to_bytes(original.surface_get_arrays(slot))==var_to_bytes(before[slot])and expected.surface_get_material(slot)==original.surface_get_material(slot),"Existing Falan model/lettering/materials remain unchanged")
   var a=expected.surface_get_arrays(slot);arrays.append(a);triangles+=(a[Mesh.ARRAY_INDEX].size()if a[Mesh.ARRAY_INDEX]is PackedInt32Array and not a[Mesh.ARRAY_INDEX].is_empty()else a[Mesh.ARRAY_VERTEX].size())/3
  expected.set_meta("native_noticeboard",serial);expected.set_meta("source_rgba_sha256",g.rgba_sha256);expected.set_meta("source_origin",g.origin);expected.set_meta("source_inputs",inputs);expected.set_meta("prepared_arrays",arrays);expected.set_meta("source_axis",row.source_axis);expected.set_meta("master_fit",var_to_str(pose*yaw))
  var path=ROOT+str(serial)+".res"
  if not verifying:assert(ResourceSaver.save(expected,path,ResourceSaver.FLAG_COMPRESS)==OK,"Save complete reused board")
  var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
  assert(saved!=null and saved.get_aabb().is_equal_approx(expected.get_aabb())and saved.get_meta("source_inputs")==inputs,"Prepared whole board/source pins stay current")
  for slot in 2:assert(var_to_bytes(saved.surface_get_arrays(slot))==var_to_bytes(arrays[slot]),"Saved board preserves every fitted mesh array")
  rows.append({"serial":serial,"resource":path,"resource_sha256":FileAccess.get_sha256(path),"bounds":var_to_str(saved.get_aabb()),"structural_top_error_pixels":absf(top-target_top),"foot_error_pixels":foot_error,"source_feet_pixels":row.feet_pixels,"source_foot_center":var_to_str(center),"source_foot_axis_span":span,"master_fit":var_to_str(pose*ground*yaw),"wood_board_face_width_from_source":serial==10413,"source_axis":row.source_axis,"triangles":triangles,"surfaces":2,"source_rgba_sha256":g.rgba_sha256});checks+=9
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Noticeboards/preparation.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":0,"rows":rows,"source_hashes":inputs,"scope":"Complete existing Falan masters fitted offline to native visible bounds; no scene activation or gameplay/visual approval."},"  "));file.close();print("NATIVE_NOTICEBOARDS_PREPARED checks=",checks," failures=0 check_only=",verifying);quit()
