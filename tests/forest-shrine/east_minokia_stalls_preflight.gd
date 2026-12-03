extends SceneTree
const Stable=preload("res://scripts/forest/forest_east_minokia_stable.gd")
const Stalls=preload("res://scripts/forest/forest_east_minokia_stalls.gd")
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
var checks=0
var errors=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:errors+=1
 print("STABLE_STALL_", "PASS "if ok else"FAIL ",label)
func run():
 var state=Maps.state(43500)
 check(not state.raw.is_empty(),"Load the complete original Minokia source before querying its merged graphic catalog")
 var g:Dictionary=Maps.Art.data().graphics["11082"];var spec:Dictionary=Stable.East.data().graphics["11082"];var before=Stable.build(g,spec);var after=Stalls.refine(before,g,spec)
 check(after.get_meta("stable_stall_buckets",[]).size()==3 and after.get_meta("stable_horse_heads",0)==3,"Exactly the three observed buckets and horse heads")
 check(after.get_meta("stable_rectangular_detail_cards",-1)==0 and after.get_meta("stable_head_depth",0.)>=.8,"No old rectangular stall-picture surface; source head contours have closed depth")
 var a:Array=before.get_meta("east_cpu_arrays");var b:Array=after.get_meta("east_cpu_arrays");var same=true;var slot=0
 for i in a.size():
  if i==4:continue
  for attribute in Mesh.ARRAY_MAX:
   if i==5 and attribute==Mesh.ARRAY_TEX_UV or i==0 and attribute in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:continue
   same=same and var_to_bytes(a[i][attribute])==var_to_bytes(b[slot][attribute])
  slot+=1
 check(same,"Every original shell/roof/floor/support vertex and normal stays exact; only paving and unseen-end UVs change")
 var old_script=GDScript.new();old_script.source_code=FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/stable-before-stall-depth.gd")
 check(old_script.reload()==OK,"Archived original shell builder loads for shared shed comparison")
 var shed=preload("res://scripts/forest/forest_east_minokia_shed.gd");var sg:Dictionary=Maps.Art.data().graphics["11083"];var old_shed=old_script.build(sg,shed.SPEC);var new_shed=Stable.build(sg,shed.SPEC);var equal_=old_shed.get_surface_count()==new_shed.get_surface_count()
 for i in old_shed.get_surface_count():equal_=equal_ and var_to_bytes(old_shed.get_meta("east_cpu_arrays")[i])==var_to_bytes(new_shed.get_meta("east_cpu_arrays")[i])
 check(equal_,"Every shared shed shell array remains bit-identical")
 var texture=Image.load_from_file(ProjectSettings.globalize_path(Maps.Art.ROOT+Maps.Art.data().pages[int(g.page)]));texture.convert(Image.FORMAT_RGBA8);var crop=texture.get_region(Rect2i(g.rect[0],g.rect[1],g.rect[2],g.rect[3]));var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(crop.get_data())
 check(hash.finish().hex_encode()==g.rgba_sha256,"Original stable bitmap remains byte-identical")
 var paint:Array=b[-1];var error=0.
 for i in paint[Mesh.ARRAY_VERTEX].size():
  var p:Vector3=paint[Mesh.ARRAY_VERTEX][i];var expected=Vector2(-float(g.origin[0])+(p.x+p.z)*32./3.,-float(g.origin[1])+(p.z-p.x)*8.-p.y/.045)
  var actual:Vector2=paint[Mesh.ARRAY_TEX_UV][i]*Vector2(texture.get_size())-Vector2(g.rect[0],g.rect[1]);error=maxf(error,expected.distance_to(actual))
 check(error<.001,"Every source horse-face UV retains original pixel registration")
 var edges={}
 for arrays:Array in [b[-2],b[-1]]:
  var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  for first in range(0,vertices.size(),3):
   if(vertices[first+2]-vertices[first]).cross(vertices[first+1]-vertices[first]).length_squared()<.00000001:continue
   for edge in 3:
    var akey=var_to_str(vertices[first+edge].snapped(Vector3.ONE*.0001));var bkey=var_to_str(vertices[first+(edge+1)%3].snapped(Vector3.ONE*.0001));var key=[akey,bkey];key.sort();var label=str(key);edges[label]=int(edges.get(label,0))+1
 var open_edges=0
 for count_ in edges.values():open_edges+=int(count_%2!=0)
 check(open_edges==0,"Horse bodies, legs and original head contours have no open shell edges after welding at0.1mm")
 check(after.get_aabb().position.y>=before.get_aabb().position.y-.001 and after.get_aabb().end.y<=before.get_aabb().end.y+.001,"Scenery stays below the original roof and above original support bases")
 var triangles=0
 for arrays:Array in b:triangles+=arrays[Mesh.ARRAY_VERTEX].size()/3
 var output={"checks":checks,"failures":errors,"triangles":triangles,"surfaces":after.get_surface_count(),"before_bounds":var_to_str(before.get_aabb()),"after_bounds":var_to_str(after.get_aabb()),"horse_face_uv_error_pixels":error,"horse_shell_open_edges":open_edges,"shared_shed_arrays_bit_identical":equal_,"scope":"CPU geometry/source contracts only; actual images and original road remain required."}
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/preflight.json",FileAccess.WRITE);file.store_string(JSON.stringify(output,"  "));file.close();print("STABLE_STALL_PREFLIGHT checks=",checks," failures=",errors);quit(1 if errors else 0)
