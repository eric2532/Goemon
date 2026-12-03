extends SceneTree
## Compare the existing bridge collision with CPU-owned faces in both current owners.
const Art=preload("res://scripts/forest/forest_freyja_art.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Il Bridge CPU Collision/"
var checks=0
var failures=0
var rows={}
func _initialize():run.call_deferred()
func digest(value)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(value));return h.finish().hex_encode()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1;printerr("IL_BRIDGE_CPU_FAIL ",label)
func triangles(faces:PackedVector3Array)->Array:
 var result=[]
 for i in range(0,faces.size(),3):
  var p=[var_to_str(faces[i]),var_to_str(faces[i+1]),var_to_str(faces[i+2])]
  var cyclic=["|".join(p),"|".join([p[1],p[2],p[0]]),"|".join([p[2],p[0],p[1]])];cyclic.sort();result.append(cyclic[0])
 result.sort();return result
func run():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 var before="--before" in OS.get_cmdline_user_args()
 var baseline={} if before else JSON.parse_string(FileAccess.get_file_as_string(OUT+"before.json")).rows
 for area in ["east_gate","east_coast"]:
  var terrain=Art.Terrain.new();terrain.variant=area;terrain.horizontal_scale=2.;terrain.configure([])
  var node=Node3D.new();node.scale=Vector3.ONE*1.3;root.add_child(node)
  var start=Time.get_ticks_usec();Art.il_bridge(node,null,terrain);var setup_us=Time.get_ticks_usec()-start
  var deck:MeshInstance3D=node.find_child("ArchivedGrassDeck",true,false);var arch:MeshInstance3D=node.find_child("OriginalSingleArch",true,false)
  var shapes=deck.find_children("*","CollisionShape3D",true,false)
  check(shapes.size()==1,"One original deck shape in "+area)
  var shape:ConcavePolygonShape3D=shapes[0].shape;var body:StaticBody3D=shapes[0].get_parent();var arrays=deck.mesh.surface_get_arrays(0)
  var signatures={}
  for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX]:signatures[str(slot)]=digest(arrays[slot])
  for i in 3:await physics_frame
  var samples=[];var frame=Art.Terrain.Regions.frame(area).inverse()
  for x in 7:
   for z in 3:
    var source=Art.Terrain.IL_BRIDGE_SOURCE.position+Vector2(x*3,z*3)+Vector2(0,1.5)
    var at:Vector2=frame*source
    var top=PhysicsRayQueryParameters3D.create(Vector3(at.x,15,at.y)*1.3,Vector3(at.x,-1,at.y)*1.3,1)
    var bottom=PhysicsRayQueryParameters3D.create(top.to,top.from,1)
    var hit=node.get_world_3d().direct_space_state.intersect_ray(top);var rear=node.get_world_3d().direct_space_state.intersect_ray(bottom)
    samples.append({"source":var_to_str(source/3.),"top":var_to_str(hit.get("position",Vector3.INF)),"bottom":var_to_str(rear.get("position",Vector3.INF)),"normal":var_to_str(hit.get("normal",Vector3.ZERO))})
  var stable={"visual_arrays":signatures,"deck_bounds":var_to_str(deck.mesh.get_aabb()),"collision_faces":triangles(shape.get_faces()),"collision_backface":shape.backface_collision,"body_layer":body.collision_layer,"body_mask":body.collision_mask,"body_transform":var_to_str(body.transform),"shape_transform":var_to_str(shapes[0].transform),"arch_transform":var_to_str(arch.transform),"arch_bounds":var_to_str(arch.mesh.get_aabb()),"heights":digest(terrain.heights),"bed":digest(terrain.mesh_heights()),"coverage":digest(terrain.covered),"bridges":digest(terrain.bridges),"ray_samples":samples}
  check(shape.get_faces().size()==126 and shape.backface_collision,"All42triangles/backface retained in "+area)
  check(samples.all(func(row):return row.top!="Vector3(inf, inf, inf)" and row.bottom!="Vector3(inf, inf, inf)"),"Top and underside rays hit all21deck cells in "+area)
  if not before:
   for key in stable:check(stable[key]==baseline[area].stable[key],area+" preserves "+key)
  rows[area]={"stable":stable,"setup_us":setup_us,"source_resource_sha256":FileAccess.get_sha256("res://scripts/forest/forest_freyja_art.gd")}
  node.free();await physics_frame
 var f=FileAccess.open(OUT+("before.json" if before else "after.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"rows":rows,"scope":"Current East Gate/East Coast bridge geometry, oriented collision triangles, backface/layers/transforms,42top/underside samples and terrain arrays. Headless setup timing is not foreground FPS."},"  "));f.close()
 print("EAST_IL_BRIDGE_CPU checks=",checks," failures=",failures," before=",before)
 quit(1 if failures else 0)
