extends SceneTree
const DIR="res://assets/maps/falan/east_region/native_signs/"
func _initialize():run.call_deferred()
func vertices(arrays:Array)->Array:
 var result=[];var indices=arrays[Mesh.ARRAY_INDEX];var indexed=indices is PackedInt32Array and not indices.is_empty()
 for j in(indices.size()if indexed else arrays[Mesh.ARRAY_VERTEX].size()):
  var i=indices[j]if indexed else j;result.append([arrays[Mesh.ARRAY_VERTEX][i],arrays[Mesh.ARRAY_NORMAL][i]])
 return result
func key(points:Array,step:float)->String:
 var names=[]
 for p:Vector3 in points:names.append(str(Vector3i(roundi(p.x/step),roundi(p.y/step),roundi(p.z/step))))
 names.sort();return str(names)
func run():
 var rows=[];var after="--after"in OS.get_cmdline_user_args();var checks=0;var failures=0
 # The lamp-only topology regression keeps its original immutable solids; current vanes have a separate square-base/ornament contract.
 for serial in [10424]:
  var mesh:Mesh=load(DIR+str(serial)+("-lamp.res"if serial==10424 else"-post.res"));var arrays:Array=mesh.get_meta("prepared_arrays");var paint=vertices(arrays[-1]);var resolutions=[]
  for step in [.001,.01]:
   var faces={}
   for slot in arrays.size()-1:
    var points=vertices(arrays[slot])
    for i in range(0,points.size(),3):faces[key([points[i][0],points[i+1][0],points[i+2][0]],step)]=true
   var missing=0
   for i in range(0,paint.size()-2,3):
    var points=[]
    for j in 3:points.append(paint[i+j][0]-paint[i+j][1]*.005)
    if not faces.has(key(points,step)):missing+=1
   resolutions.append({"coordinate_tolerance":step,"paint_triangles_without_matching_solid_triangle":missing})
  var solid=[]
  for slot in arrays.size()-1:solid.append_array(vertices(arrays[slot]))
  var examples=[]
  for i in mini(3,paint.size()):
   var p:Vector3=paint[i][0]-paint[i][1]*.005;var distance_=INF;var nearest=Vector3.ZERO
   for item in solid:
    if p.distance_squared_to(item[0])<distance_:distance_=p.distance_squared_to(item[0]);nearest=item[0]
   examples.append({"paint":var_to_str(p),"closest_solid":var_to_str(nearest),"squared_error":distance_})
  var proof={"serial":serial,"paint_vertices":paint.size(),"incomplete_vertex_remainder":paint.size()%3,"resolutions":resolutions,"first_triangle_vertices":examples}
  if after:
   var old:Mesh=load("res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Lamp Paint Triangles Original/"+str(serial)+("-lamp.res"if serial==10424 else"-post.res"));var original:Array=old.get_meta("prepared_arrays");var same=arrays.size()==original.size()
   for slot in(arrays.size()-1 if serial==10424 else arrays.size()):same=same and var_to_bytes(arrays[slot])==var_to_bytes(original[slot])
   var inputs_current=true
   for path in mesh.get_meta("source_inputs"):inputs_current=inputs_current and FileAccess.get_sha256(path)==mesh.get_meta("source_inputs")[path]
   var valid=paint.size()%3==0 and resolutions[0].paint_triangles_without_matching_solid_triangle==0
   for passed in [same,valid,inputs_current]:checks+=1;failures+=int(not passed)
   proof["original_solids_unchanged"]=same;proof["paint_is_complete_source_triangles"]=valid;proof["source_inputs_current"]=inputs_current
  rows.append(proof)
 var output="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Lamp Paint Triangles Current/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
 var path=output+"post-paint-topology-"+("after"if after else"before")+".json";var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"scope":"Current10424lamp-only topology diagnostic; undo5mm paint offset and match original solid triangles at1mm coordinate quantization. Coarser10mm bins are diagnostic only. After mode verifies original lamp solids/source hashes; current vane shape preservation has its separate base/ornament contract. Historical five-prop reports remain untouched. No scene or gameplay mutation.","assets":rows},"  "));print(JSON.stringify(rows));print("POST_PAINT_TOPOLOGY checks=",checks," failures=",failures);quit(1 if failures else 0)
