extends "res://tests/forest-shrine/east_scenery_pass_approach_finish.gd"
## Default source only: matched approach, normal exit/return and reachable reverse view.
const ROOT="res://assets/maps/falan/east_region/round_buttress_depth/"
func _initialize():
 super._initialize();phase="Scenery Pass2026-12-03-Round Buttress Canonical"
 for serial in [10655,10656,10658,10659,10660]:source_before.merge(Fresh.snapshot([ROOT+str(serial)+".res"]))
 source_before.merge(Fresh.snapshot(["res://tools/prepare_east_round_buttress_depth.gd"]))
func verify_finish():
 super.verify_finish()
 var count=0;var original_collision=true;var checked={}
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("falan_fort_graphic",0))
  if serial not in [10655,10656,10658,10659,10660]:continue
  var mesh:Mesh=node.multimesh.mesh;var original:Mesh=FortParts.prepare(serial)
  original_collision=original_collision and mesh.get_meta("falan_source_mesh")==original and not original.get_meta("round_buttress_solid_depth",false)
  check(mesh.get_meta("round_buttress_solid_depth",false) and mesh==FortParts.foundation_mesh(serial),"Default round tower uses the cached reviewed support depth")
  if not checked.has(serial):
   var span:Vector2i=mesh.get_meta("brace_vertex_range");var points:PackedVector3Array=FortParts.cpu_arrays(mesh,0)[Mesh.ARRAY_VERTEX];var old:PackedVector3Array=FortParts.cpu_arrays(original,0)[Mesh.ARRAY_VERTEX];var moved=0
   for i in range(span.x,span.y):
    if points[i].distance_to(old[i])>.0001:moved+=1
   check(moved>0,"Live CPU surface metadata retains the prepared support depth")
   checked[serial]=true
  count+=node.multimesh.instance_count
 check(count==32 and original_collision,"All32original round-tower placements retain original collision source and full bounds")
