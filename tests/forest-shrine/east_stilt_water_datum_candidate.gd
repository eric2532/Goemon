extends RefCounted
## Private exact pilot-water diagnostic: vertical translation only, all paint/attributes intact.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Exact=preload("res://tests/forest-shrine/east_stilt_bg_candidate.gd")
const PILOT=Rect2i(96,90,24,25)
const DELTA=2.112
static func apply(root:Node3D,row:Dictionary)->Dictionary:
 if row.size!=Vector2i(200,200):return {"error":"Unexpected water source frame"}
 var targets={};var water_cells=0
 for z in range(PILOT.position.y,PILOT.end.y):
  for x in range(PILOT.position.x,PILOT.end.x):
   var cell=Vector2i(x,z);var index=z*row.size.x+x;var serial=row.raw.decode_u16(20+index*2)
   if serial not in range(5000,5009):continue
   if Maps.open(row.bits,row.size,cell):return {"error":"Pilot water source walk flag changed","cell":var_to_str(cell)}
   water_cells+=1
   var graphic:Dictionary=Maps.Art.data().graphics[str(serial)];var texture=Maps.Art.page_texture(int(graphic.page));var mesh=Maps.Forms.mesh(serial,"water",graphic,texture,false,false)
   var arrays:Array=mesh.get_meta("source_surface_arrays");var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var ids:Variant=arrays[Mesh.ARRAY_INDEX];var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size();var at=Maps.point(43500,cell)
   for first in range(0,count_,3):
    var tri=[];var paint=[]
    for corner in 3:
     var id_:int=ids[first+corner]if ids is PackedInt32Array and not ids.is_empty()else first+corner
     if not is_equal_approx(points[id_].y,-2.1):return {"error":"Original pure-water datum changed"}
     tri.append(points[id_]+Vector3(at.x,0,at.y));paint.append(uvs[id_])
    var key=Exact.triangle_key(tri,paint)
    if targets.has(key):return {"error":"Ambiguous original water triangle"}
    targets[key]=index
 if water_cells!=161 or targets.size()!=322:return {"error":"Pilot exact water inventory changed","water_cells":water_cells,"triangles":targets.size()}
 var found={};var revised=[];var changed_vertices=0
 for node:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
  if not node.get_meta("original_ground_batch",false):continue
  if node.mesh.get_surface_count()!=1 or not node.basis.is_equal_approx(Basis.IDENTITY):return {"error":"Original ground owner frame changed"}
  var arrays:Array=node.mesh.surface_get_arrays(0);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var ids:Variant=arrays[Mesh.ARRAY_INDEX];var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size();var chosen={}
  for first in range(0,count_,3):
   var tri=[];var paint=[];var indices=[]
   for corner in 3:
    var id_:int=ids[first+corner]if ids is PackedInt32Array and not ids.is_empty()else first+corner
    indices.append(id_);tri.append(points[id_]+node.position);paint.append(uvs[id_])
   var key=Exact.triangle_key(tri,paint)
   if targets.has(key):
    found[key]=int(found.get(key,0))+1
    for id_:int in indices:chosen[id_]=true
  if chosen.is_empty():continue
  var copy=arrays.duplicate(true);var shifted:PackedVector3Array=points.duplicate()
  for id_:int in chosen:
   if not is_equal_approx(points[id_].y,-2.1):return {"error":"Matched water datum was not original -2.10"}
   shifted[id_]=points[id_]+Vector3.UP*DELTA
   if not is_equal_approx(shifted[id_].y,.012)or shifted[id_].x!=points[id_].x or shifted[id_].z!=points[id_].z:return {"error":"Water diagnostic must only translate height"}
  copy[Mesh.ARRAY_VERTEX]=shifted
  for attribute in range(1,Mesh.ARRAY_MAX):
   if var_to_bytes(copy[attribute])!=var_to_bytes(arrays[attribute]):return {"error":"Water diagnostic changed a UV/normal/index/vertex attribute"}
  var updated=ArrayMesh.new();updated.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,copy);revised.append([node,updated]);changed_vertices+=chosen.size()
 if found.size()!=targets.size()or not found.values().all(func(count_):return count_==1):return {"error":"Exact water triangles did not match uniquely","expected":targets.size(),"found":found.size()}
 for item:Array in revised:item[0].mesh=item[1]
 return {"private_water_datum":true,"source":43500,"source_bounds":[96,90,24,25],"pure_water_cells":water_cells,"exact_triangles":targets.size(),"changed_vertices":changed_vertices,"vertical_translation":DELTA,"original_y":-2.1,"candidate_y":.012,"same_original_uv_alpha_textures_normals_indices":true,"same_original_horizontal_footprints":true,"movement_or_native_changes":false,"scope":"Only the161verified closed native5000..5008water tuples in the pilot pool; no other pool/Map/Main source is changed. Private uploaded-array diagnostic, not the production implementation."}
