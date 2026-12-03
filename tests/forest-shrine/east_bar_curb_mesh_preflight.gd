extends SceneTree
## Setup-only gate: no title, world, camera, imported material queries or bounds assertions.
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const Details=preload("res://scripts/forest/forest_original_map_details.gd")
const Curbs=preload("res://scripts/forest/forest_east_native_curbs.gd")
const Sources=preload("res://tests/forest-shrine/east_review_sources.gd")
const OUTPUT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/mesh-preflight.json"
var checks=[]
var errors=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 checks.append({"passed":ok,"message":message})
 if not ok:errors+=1
 print("PREFLIGHT_", "PASS "if ok else"FAIL ",message)
func run():
 var paths=[get_script().resource_path,"scripts/forest/forest_original_map_art.gd","scripts/forest/forest_original_map_details.gd","scripts/forest/forest_original_map_solids.gd","scripts/forest/forest_east_native_curbs.gd","scripts/forest/forest_coastal_mesh.gd","scripts/forest/forest_falan_courtyard.gd","scripts/forest/forest_static_boxes.gd","scripts/forest/forest_tina_harbor_details.gd","assets/maps/original_crossgate/catalog.json","assets/maps/original_crossgate/east/catalog.json",Curbs.ROOT+"data.json",Curbs.ROOT+"surfaces.png"]
 paths.append_array(["tools/prepare_east_bar_cpu_image.gd","assets/maps/falan/east_region/native_signs/1233156-source.res","tests/forest-shrine/east_bar_sign_geometry.gd"])
 var before=Sources.snapshot(paths);Art.load_east();var graphic:Dictionary=Art.data().graphics["1233156"]
 var types={"origin":var_to_str(graphic.origin),"origin_element_types":[typeof(graphic.origin[0]),typeof(graphic.origin[1])],"footprint":var_to_str(graphic.footprint),"footprint_element_types":[typeof(graphic.footprint[0]),typeof(graphic.footprint[1])],"ground":graphic.ground,"ground_type":typeof(graphic.ground),"rgba_sha256":graphic.rgba_sha256}
 print("BAR_NATIVE_SOURCE_TYPES ",JSON.stringify(types))
 var bar=Details.sign_mesh(1233156,graphic);check(bar!=null,"BAR source guard and shape construction return a mesh")
 var bar_counts=[]
 if bar!=null:
  var rows:Array=bar.get_meta("native_bar_arrays",[]);check(rows.size()==4 and bar.get_surface_count()==4,"BAR retains four raw prepared surface arrays")
  var finite=true;var nonempty=true
  for row:Array in rows:
   var points:PackedVector3Array=row[Mesh.ARRAY_VERTEX];bar_counts.append(points.size());nonempty=nonempty and not points.is_empty()
   for point:Vector3 in points:finite=finite and point.is_finite()
  check(finite and nonempty,"BAR raw face/reverse/edge/pole vertices are finite and nonempty")
 var curb_counts={};var face_diagnostics={}
 for serial in [10627,10628]:
  var g:Dictionary=Art.data().graphics[str(serial)];var candidate=Curbs.mesh(serial,g);check(candidate!=null,"Curb"+str(serial)+" shape construction returns a mesh")
  if candidate==null:continue
  var original:Array=candidate.get_meta("native_curb_original_arrays",[]);var modified:Array=candidate.get_meta("native_curb_arrays",[])
  var same=original.size()==1 and modified.size()==1;var changed=false;var faces=false;var finite=true
  if same:
   for slot in original.size():
    for attribute in Mesh.ARRAY_MAX:
     if attribute==Mesh.ARRAY_TEX_UV:changed=changed or var_to_bytes(original[slot][attribute])!=var_to_bytes(modified[slot][attribute])
     else:same=same and var_to_bytes(original[slot][attribute])==var_to_bytes(modified[slot][attribute])
   var row:Array=original[0];var points:PackedVector3Array=row[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=row[Mesh.ARRAY_NORMAL];var indices=row[Mesh.ARRAY_INDEX]
   curb_counts[str(serial)]=points.size();faces=points.size()>0 and points.size()%6==0 and normals.size()==points.size()and(indices==null or indices is PackedInt32Array and indices.is_empty())
   for point:Vector3 in points:finite=finite and point.is_finite()
   var packed_plane_error=0.;var geometric_plane_error=0.;var normal_disagreement=0.
   if faces:
    for first in range(0,points.size(),6):
     var cross=(points[first+2]-points[first]).cross(points[first+1]-points[first]);faces=faces and cross.length_squared()>.00000001;var geometric_normal=cross.normalized()
     for index in range(first,first+6):
      var delta=points[index]-points[first];packed_plane_error=maxf(packed_plane_error,absf(normals[first].dot(delta)));geometric_plane_error=maxf(geometric_plane_error,absf(geometric_normal.dot(delta)));normal_disagreement=maxf(normal_disagreement,1.-absf(geometric_normal.dot(normals[index])))
      faces=faces and normals[index].is_equal_approx(normals[first])and absf(geometric_normal.dot(delta))<.00001 and absf(geometric_normal.dot(normals[index]))>.9999
   face_diagnostics[str(serial)]={"uv_changed":changed,"six_vertex_faces":faces,"maximum_old_packed_normal_plane_error":packed_plane_error,"maximum_geometric_plane_error":geometric_plane_error,"maximum_normal_disagreement":normal_disagreement}
  check(same and finite,"Curb"+str(serial)+" retains finite vertices and all non-UV prepared attributes exactly")
  check(changed,"Curb"+str(serial)+" changes UVs independently of the geometry contract")
  check(faces,"Curb"+str(serial)+" uses complete nonindexed six-vertex faces on their geometric planes")
 var changed=Sources.changed(before);check(changed.is_empty(),"Mesh-only loaded sources remain frozen")
 var file=FileAccess.open(OUTPUT,FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"bar_source_types":types,"bar_surface_vertex_counts":bar_counts,"curb_vertex_counts":curb_counts,"face_diagnostics":face_diagnostics,"source_hashes":before,"source_changed":changed,"scope":"Headless shape-construction and raw CPU-array gate only. No Game/title/transition/camera; no Dummy material-parameter/readback/bounds assertions. Actual imported materials, scene replacement, navigation/input and visual judgment remain pending."},"  "));file.close()
 print("EAST_BAR_CURB_MESH_PREFLIGHT checks=",checks.size()," failures=",errors);quit(1 if errors else 0)
