extends SceneTree
const ROOT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Stepped Bases/"
const Vanes=preload("res://scripts/forest/forest_east_minokia_weather_vanes.gd")
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1
 print("VANE_BASE_", "PASS "if ok else"FAIL ",label)
func signature(arrays:Array,first:int)->String:
 var values=[]
 for i in range(first,first+3):values.append(arrays[Mesh.ARRAY_VERTEX][i]);values.append(arrays[Mesh.ARRAY_TEX_UV][i])
 return var_to_bytes(values).hex_encode()
func upper(arrays:Array,serial:int)->Dictionary:
 var result={}
 for first in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
  var keep=true
  for i in range(first,first+3):keep=keep and arrays[Mesh.ARRAY_VERTEX][i].y>1.3 and(serial!=10718 or arrays[Mesh.ARRAY_VERTEX][i].y<4.049)
  if keep:
   var key=signature(arrays,first);result[key]=int(result.get(key,0))+1
 return result
func ornaments(arrays:Array)->Dictionary:
 var result={}
 for first in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
  var keep=true
  for i in range(first,first+3):keep=keep and arrays[Mesh.ARRAY_VERTEX][i].y>1.3 and absf(arrays[Mesh.ARRAY_NORMAL][i].z)>.9999
  if keep:
   var key=signature(arrays,first);result[key]=int(result.get(key,0))+1
 return result
func contains(before:Dictionary,after:Dictionary)->bool:
 for key in before:
  if int(after.get(key,0))<int(before[key]):return false
 return not before.is_empty()
func run():
 var rows=[];var common=[]
 for serial in Vanes.IDS:
  var before:Mesh=load(ROOT+"Baseline Resources/%d-post.res"%serial);var after:Mesh=load(Vanes.ROOT+"%d-post.res"%serial)
  var a:Array=before.get_meta("prepared_arrays");var b:Array=after.get_meta("prepared_arrays")
  check(after.get_surface_count()==4 and after.get_meta("minokia_vane_square_base",false)and after.get_meta("minokia_vane_reverse_paint",false),"Vane%d activates the square base and retains reverse metal"%serial)
  check(after.get_meta("source_rgba_sha256")==before.get_meta("source_rgba_sha256"),"Vane%d keeps the original artwork identity"%serial)
  check(contains(upper(a[0],serial),upper(b[0],serial))and contains(upper(a[1],serial),upper(b[1],serial)),"Vane%d keeps original shaft/glyph points and UVs outside the explicitly corrected cap"%serial)
  check(contains(ornaments(a[1]),ornaments(b[1])),"Vane%d preserves every original front/reverse ornament face"%serial)
  var low_min=Vector3(INF,INF,INF);var low_max=-low_min
  for arrays:Array in b:
   for p:Vector3 in arrays[Mesh.ARRAY_VERTEX]:
    if p.y<1.3:low_min=low_min.min(p);low_max=low_max.max(p)
  check(low_min.y>=-.0001 and absf(low_min.y)<.0001 and maxf(absf(low_min.x),maxf(absf(low_min.z),maxf(absf(low_max.x),absf(low_max.z))))<.7,"Vane%d has a grounded base inside the original source cell"%serial)
  if common.is_empty():common=[b[2],b[3]]
  check(var_to_bytes(common)==var_to_bytes([b[2],b[3]]),"Vane%d reuses exactly the common stone/base-paint arrays"%serial)
  var edges={};var normals_ok=true;var solid:Array=b[2]
  for first in range(0,solid[Mesh.ARRAY_VERTEX].size(),3):
   var p:Vector3=solid[Mesh.ARRAY_VERTEX][first];var q:Vector3=solid[Mesh.ARRAY_VERTEX][first+1];var r:Vector3=solid[Mesh.ARRAY_VERTEX][first+2];var normal=(r-p).cross(q-p)
   if normal.length_squared()<.000000001:continue
   normals_ok=normals_ok and normal.normalized().dot(solid[Mesh.ARRAY_NORMAL][first])>.999
   for corner in 3:
    var ends=[var_to_str(solid[Mesh.ARRAY_VERTEX][first+corner].snapped(Vector3.ONE*.0001)),var_to_str(solid[Mesh.ARRAY_VERTEX][first+(corner+1)%3].snapped(Vector3.ONE*.0001))];ends.sort();var key=str(ends);edges[key]=int(edges.get(key,0))+1
  var open_edges=0
  for count_ in edges.values():open_edges+=int(count_%2!=0)
  check(open_edges==0 and normals_ok,"Vane%d stone parts are closed with coherent outward normals"%serial)
  rows.append({"serial":serial,"base_cut_y":after.get_meta("base_cut_y"),"lower_bounds":[var_to_str(low_min),var_to_str(low_max)],"stone_open_edges":open_edges,"stone_normals_coherent":normals_ok,"reverse_triangles":after.get_meta("reverse_metal_triangles")})
 var moon:Mesh=load(Vanes.ROOT+"10718-post.res");check(int(moon.get_meta("reverse_metal_triangles"))>300,"Crescent restores the missing source arrow rows as closed metal, retaining accepted reverse paint")
 var output={"checks":checks,"failures":failures,"assets":rows,"scope":"Source/body/retained-ornament contracts only; actual matching views and normal road input remain required."}
 var file=FileAccess.open(ROOT+"preflight.json",FileAccess.WRITE);file.store_string(JSON.stringify(output,"  "));file.close();print("VANE_BASE_PREFLIGHT checks=",checks," failures=",failures);quit(1 if failures else 0)
