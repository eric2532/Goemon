extends SceneTree
## Historical reverse-paint phase; current resources use east_minokia_vane_base_preflight.gd.
const ROOT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Reverse Metal/"
const Vanes=preload("res://scripts/forest/forest_east_minokia_weather_vanes.gd")
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1
 print("VANE_BACK_", "PASS "if ok else"FAIL ",label)
func geometry(arrays_list:Array)->Dictionary:
 var result={}
 for arrays:Array in arrays_list:
  var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  for first in range(0,points.size(),3):
   var key=var_to_str([points[first],points[first+1],points[first+2]])
   if not result.has(key):result[key]=[]
   result[key].append([arrays[Mesh.ARRAY_NORMAL][first],arrays[Mesh.ARRAY_NORMAL][first+1],arrays[Mesh.ARRAY_NORMAL][first+2]])
 return result
func run():
 var rows=[]
 for serial in Vanes.IDS:
  var before:Mesh=load(ROOT+"Baseline Resources/%d-post.res"%serial);var after:Mesh=load("res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Stepped Bases/Baseline Resources/%d-post.res"%serial)
  var a:Array=before.get_meta("prepared_arrays");var b:Array=after.get_meta("prepared_arrays");var ga=geometry(a);var gb=geometry(b)
  var same=ga.size()==gb.size();var error=0.
  for key in ga:
   if not gb.has(key)or ga[key].size()!=gb[key].size():same=false;continue
   for triangle in ga[key].size():
    for corner in 3:error=maxf(error,ga[key][triangle][corner].distance_to(gb[key][triangle][corner]))
  check(same,"Vane%d retains every original triangle/position/winding"%serial)
  check(error<.0002,"Vane%d retains normals within engine packing precision"%serial)
  check(before.get_aabb()==after.get_aabb(),"Vane%d retains exact whole-object bounds/depth"%serial)
  var prefix=true
  for attribute in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV]:prefix=prefix and var_to_bytes(a[1][attribute])==var_to_bytes(b[1][attribute].slice(0,a[1][attribute].size()))
  check(prefix,"Vane%d retains every original front-paint point/UV"%serial)
  check(after.get_surface_count()==2 and after.get_meta("minokia_vane_reverse_paint",false),"Vane%d uses existing two material surfaces with prepared reverse detail"%serial)
  check(after.get_meta("source_rgba_sha256")==before.get_meta("source_rgba_sha256"),"Vane%d retains original bitmap identity"%serial)
  var reverse=int(after.get_meta("reverse_metal_triangles",0));check(reverse>0 and b[1][Mesh.ARRAY_VERTEX].size()-a[1][Mesh.ARRAY_VERTEX].size()==reverse*3,"Vane%d only reassigns the recorded reverse triangles"%serial)
  rows.append({"serial":serial,"geometry_exact":same,"normal_max_vector_error":error,"bounds_exact":before.get_aabb()==after.get_aabb(),"front_points_uv_exact":prefix,"reverse_triangles":reverse,"surfaces":after.get_surface_count()})
 var output={"checks":checks,"failures":failures,"assets":rows,"scope":"Independent archived-resource comparison. Original triangle positions/winding/bounds/front UVs remain exact; normals allow only measured engine packing precision. Actual views/normal road still required."}
 var file=FileAccess.open(ROOT+"preflight.json",FileAccess.WRITE);file.store_string(JSON.stringify(output,"  "));file.close();print("VANE_BACK_PREFLIGHT checks=",checks," failures=",failures);quit(1 if failures else 0)
