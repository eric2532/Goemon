extends SceneTree
const Stable=preload("res://scripts/forest/forest_east_minokia_stable.gd")
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1
 print("STABLE_ROOF_", "PASS "if ok else"FAIL ",label)
func triangles(arrays_list:Array)->Array:
 var result=[]
 for arrays:Array in arrays_list:
  var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  for first in range(0,points.size(),3):
   var corners=[]
   for i in range(first,first+3):corners.append(var_to_str([points[i],arrays[Mesh.ARRAY_NORMAL][i]]))
   result.append(str(corners))
 result.sort();return result
func run():
 Maps.state(43500)
 var g:Dictionary=Maps.Art.data().graphics["11082"];var spec:Dictionary=Stable.East.data().graphics["11082"]
 var before=Stable.Stalls.refine(Stable.build(g,spec),g,spec);var after=Stable.finish_roof(before,spec);var active=Stable.mesh(g)
 var a:Array=before.get_meta("east_cpu_arrays");var b:Array=after.get_meta("east_cpu_arrays")
 check(after.get_meta("stable_reverse_roof_native",false),"Default cached stable activates the roof finish")
 check(triangles(a)==triangles(b),"Every original triangle, vertex, normal and winding remains exact across the material split")
 check(before.get_aabb()==after.get_aabb(),"Original roof/whole-building silhouette bounds stay exact")
 var other_same=true
 for slot in a.size():
  if slot==3:continue
  other_same=other_same and var_to_bytes(a[slot])==var_to_bytes(b[slot]) and before.surface_get_material(slot)==after.surface_get_material(slot)
 check(other_same,"Visible native roof, posts, paving, rails, buckets and horses retain every array/material")
 check(after.surface_get_material(b.size()-1)==before.surface_get_material(2),"Reverse slope reuses the original roof paint/material rather than another village tile")
 var native:PackedVector2Array=a[2][Mesh.ARRAY_TEX_UV];var mapped:PackedVector2Array=b[-1][Mesh.ARRAY_TEX_UV];var source_uv=true
 for uv:Vector2 in mapped:source_uv=source_uv and uv in native
 check(mapped.size()==30 and source_uv,"Ten reverse-slope triangles reference measured original roof pixels")
 check(var_to_bytes(active.get_meta("east_cpu_arrays"))==var_to_bytes(b),"Default stable publishes exactly the verified roof arrays")
 check(Stable.mesh(g)==active,"Roof is prepared once through the existing cached owner")
 var output={"checks":checks,"failures":failures,"triangles":triangles(b).size(),"surfaces_before":a.size(),"surfaces_after":b.size(),"geometry_exact":triangles(a)==triangles(b),"bounds_exact":before.get_aabb()==after.get_aabb(),"other_arrays_materials_exact":other_same,"scope":"CPU source/shape preservation only; actual matched views and normal road remain required."}
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Roof Finish/preflight.json",FileAccess.WRITE);file.store_string(JSON.stringify(output,"  "));file.close()
 print("STABLE_ROOF_PREFLIGHT checks=",checks," failures=",failures);quit(1 if failures else 0)
