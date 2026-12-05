extends SceneTree
const Room=preload("res://scripts/forest/forest_falan_room_art.gd")
const Interior=preload("res://scripts/forest/forest_falan_interior.gd")
const OUT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Stair Openings/"
var failures=0
func check(ok:bool,description:String):
 if not ok:failures+=1;printerr("SEA_STAIR_OPENING_FAIL ",description)
func _initialize():run.call_deferred()
func run():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 var baseline=OS.get_cmdline_user_args().has("--baseline");var findings=[]
 for id in [15005,15004]:
  var info=Interior.floor_info(id);var size:Vector2i=info[0];var origin:Vector2=info[1]
  var scene=Node3D.new();root.add_child(scene)
  Room.build_floor(scene,id,Room.floor_tiles(id,size),size,origin,info[2].hex_decode(),Room.pool_tiles(id,size),{})
  var floor_:MeshInstance3D=scene.get_node("ArchivedRoomFloor");var arrays=floor_.mesh.surface_get_arrays(0);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var cell:Vector2i
  for row in Room.Data.FREYJA_STAIRS[id]:
   if row[1]==13269:cell=row[0]
  var center=origin+Vector2(cell)*3.;var bounds=Rect2(center-Vector2.ONE*1.5,Vector2.ONE*3.)
  var covered=[]
  for i in range(0,vertices.size(),3):
   var at=(vertices[i]+vertices[i+1]+vertices[i+2])/3.
   if bounds.has_point(Vector2(at.x,at.z)):covered.append_array([i,i+1,i+2])
  print("SEA_STAIR_OPENING ",id," source_cell=",cell," floor_triangles=",covered.size()/3)
  check(covered.is_empty(),"Original13269descending flight needs an uncovered visual opening "+str(id))
  var pool:MeshInstance3D=scene.get_node("ArchivedCavePools");var water=var_to_bytes(pool.mesh.surface_get_arrays(0))
  if baseline:
   var file=FileAccess.open(OUT+str(id)+"-floor-before.bin",FileAccess.WRITE);file.store_buffer(var_to_bytes(arrays));file.close()
   file=FileAccess.open(OUT+str(id)+"-water-before.bin",FileAccess.WRITE);file.store_buffer(water);file.close()
  else:
   var before:Array=bytes_to_var(FileAccess.get_file_as_bytes(OUT+str(id)+"-floor-before.bin"));var old:PackedVector3Array=before[Mesh.ARRAY_VERTEX];var removed=[]
   for i in range(0,old.size(),3):
    var at=(old[i]+old[i+1]+old[i+2])/3.
    if bounds.has_point(Vector2(at.x,at.z)):removed.append_array([i,i+1,i+2])
   check(removed.size()==6,"Baseline contains exactly the two source-cell triangles "+str(id));removed.reverse()
   for slot in before.size():
    if before[slot]==null or before[slot].is_empty():continue
    check(slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV],"Review floor attribute slot="+str(slot)+" size="+str(before[slot].size()))
    if slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV]:
     var data=before[slot];var stride=4 if slot==Mesh.ARRAY_TANGENT else 1
     for index in removed:
      for offset in range(stride-1,-1,-1):data.remove_at(index*stride+offset)
     before[slot]=data
   check(var_to_bytes(before)==var_to_bytes(arrays),"Every other original floor vertex/normal/UV remains exact "+str(id))
   check(water==FileAccess.get_file_as_bytes(OUT+str(id)+"-water-before.bin"),"Every original pool vertex/UV remains exact "+str(id))
  findings.append({"floor":id,"cell":var_to_str(cell),"local":var_to_str(center),"covering_triangles":covered.size()/3,"floor_vertices":vertices.size()})
  scene.free()
 var report={"baseline":baseline,"failures":failures,"findings":findings};var file=FileAccess.open(OUT+("before" if baseline else "after")+".json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("SEA_STAIR_OPENING_TEST failures=",failures);quit(1 if failures else 0)
