extends SceneTree
## Source-preservation proof for the private transparent-grid candidate; no active owner change.
const Candidate=preload("res://tests/forest-shrine/east_branch_transparent_grid_candidate.gd")
const Native=preload("res://scripts/forest/forest_east_native_trees.gd")
const Nature=preload("res://scripts/forest/forest_east_nature.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
var checks=0;var failures=[];var families=[]
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 checks+=1
 if not ok:failures.append(message);printerr("ALPHA_GRID_FAIL ",message)
func run():
 Art.load_east();var report:Dictionary=Candidate.data();var full=0;var retained=0
 for token:String in report.treesea_active_counts:
  var serial=int(token);var count_=int(report.treesea_active_counts[token]);var record:Dictionary=report.records[token];var g:Dictionary=Art.data().graphics[token]
  var original:Mesh=Native.mesh(serial,g)if Native.owns(serial)else Nature.mesh(serial,g)
  var prepared:Mesh=Candidate.mesh(serial,original);var a:Array=original.get_meta("east_cpu_arrays");var b:Array=prepared.get_meta("east_cpu_arrays")
  check(a.size()==b.size(),"Keep complete surface/material roles "+token)
  var materials=true;var other_surfaces=true
  for surface in a.size():
   materials=materials and original.surface_get_material(surface)==prepared.surface_get_material(surface)
   if surface!=2:other_surfaces=other_surfaces and var_to_bytes(a[surface])==var_to_bytes(b[surface])
  check(materials and other_surfaces,"Keep exact rods/projected paint/crown/support arrays and materials "+token)
  var physical=prepared.get_aabb();var render_bound=prepared.custom_aabb
  check(render_bound==original.get_aabb()and render_bound.grow(.00001).encloses(physical),"Original custom render bound encloses all retained physical geometry "+token)
  var probe=MultiMesh.new();probe.transform_format=MultiMesh.TRANSFORM_3D;probe.instance_count=1;probe.mesh=original;probe.set_instance_transform(0,Transform3D.IDENTITY)
  var original_batch_bound=probe.get_aabb();probe.mesh=prepared;var private_batch_bound=probe.get_aabb()
  check(private_batch_bound.grow(.00001).encloses(physical),"Effective MultiMesh bound encloses retained visible geometry "+token)
  var cells={}
  for cell:Array in record.candidate_cells[Candidate.RULE]:cells[Vector2i(cell[0],cell[1])]=true
  var image=Image.load_from_file("res://"+record.source);var covered=true;var opaque=0
  for y in image.get_height():
   for x in image.get_width():
    if image.get_pixel(x,y).a<=0.:continue
    opaque+=1;covered=covered and cells.has(Vector2i(x/8,y/8))
  check(covered and opaque==int(record.nonzero_alpha_pixels),"Retain every nonzero original alpha pixel including subthreshold source paint "+token)
  var exact=true;var columns=ceili(float(record.size[0])/8.);var offset=0
  for cell:Array in record.candidate_cells[Candidate.RULE]:
   var from=(int(cell[1])*columns+int(cell[0]))*12
   for channel in[Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:
    exact=exact and var_to_bytes(a[2][channel].slice(from,from+12))==var_to_bytes(b[2][channel].slice(offset,offset+12))
   offset+=12
  check(exact,"Surviving front/back vertices/normals/UVs are byte-identical "+token)
  full+=int(record.full_grid_triangles)*count_;retained+=b[2][Mesh.ARRAY_VERTEX].size()/3*count_
  families.append({"serial":serial,"original_instances":count_,"original_grid_triangles":record.full_grid_triangles,"candidate_grid_triangles":b[2][Mesh.ARRAY_VERTEX].size()/3,"nonzero_alpha_pixels_preserved":opaque,"original_physical_bound":var_to_str(original.get_aabb()),"candidate_physical_bound":var_to_str(physical),"candidate_custom_bound":var_to_str(render_bound),"original_multimesh_bound":var_to_str(original_batch_bound),"candidate_multimesh_bound":var_to_str(private_batch_bound),"multimesh_uses_original_custom_bound":private_batch_bound==original_batch_bound})
 check(full==int(report.treesea.full_grid_triangles)and retained==int(report.treesea.retained_triangles[Candidate.RULE]),"Actual prepared full/candidate grids match all965original TreeSea placements")
 var file=FileAccess.open(Candidate.ROOT+"contracts.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures,"families":families,"source_hashes":report.source_hashes,"original_grid_triangles":full,"candidate_grid_triangles":retained,"scope":"Private geometry/pixel/material/bounds preservation only. Actual imported alpha/filtering, source-facing and reachable reverse views, draw ownership, normal gameplay and foreground performance remain required; no runtime activation."},"  "));file.close()
 print("EAST_BRANCH_ALPHA_GRID_CONTRACTS checks=",checks," failures=",failures.size()," full_triangles=",full," candidate_triangles=",retained)
 quit(1 if not failures.is_empty()else 0)
