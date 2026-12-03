extends SceneTree
## Reuse the original round buttress fronts/caps with solid hidden backs.
const Parts=preload("res://scripts/forest/forest_falan_fort_parts.gd")
const ROOT="res://assets/maps/falan/east_region/round_buttress_depth/"
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Round Buttress Depth/"
const INPUTS=["res://tools/prepare_east_round_buttress_depth.gd","res://scripts/forest/forest_falan_fort_parts.gd","res://scripts/forest/forest_falan_proportions.gd","res://scripts/forest/forest_falan_building_shapes.gd","res://scripts/forest/forest_falan_courtyard.gd","res://scripts/forest/forest_static_boxes.gd","res://assets/maps/falan/city_fort_paint.gd","res://assets/models/environments/wind_meadow/buildings/round_gate_tower.tscn"]
func _initialize():run.call_deferred()
func volume(a:Array)->float:
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ids=a[Mesh.ARRAY_INDEX];var order=ids if ids is PackedInt32Array and not ids.is_empty() else range(v.size());var result=0.
 for i in range(0,order.size(),3):result+=v[order[i]].dot(v[order[i+1]].cross(v[order[i+2]]))/6.
 return absf(result)
func run():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
 var inputs={};var verifying="--check"in OS.get_cmdline_user_args()
 for path in INPUTS:assert(FileAccess.file_exists(path),path);inputs[path]=FileAccess.get_sha256(path)
 var checks=0;var failures=0;var records={}
 for serial in [10655,10656,10658,10659,10660]:
  var original:Mesh=Parts.prepare(serial);var pose:Transform3D=original.get_meta("falan_source_frame")
  var raw=Parts.raw(serial);var start:int=Parts.cpu_arrays(raw,0)[Mesh.ARRAY_VERTEX].size()
  if Parts.Data.HOODS.has(serial):start+=Parts.round_hood(serial).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
  var old=Parts.tower_braces(serial).surface_get_arrays(0);var changed=Parts.tower_braces(serial,true).surface_get_arrays(0)
  var old_points:PackedVector3Array=old[Mesh.ARRAY_VERTEX];var points:PackedVector3Array=changed[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=changed[Mesh.ARRAY_NORMAL]
  var error=0.;var moved=0;var max_travel=0.
  for i in points.size():
   error=maxf(error,Parts.Fit.project(points[i]).distance_to(Parts.Fit.project(old_points[i])))
   max_travel=maxf(max_travel,points[i].distance_to(old_points[i]))
   if points[i].distance_to(old_points[i])>.0001:moved+=1
  checks+=1
  if points.size()!=old_points.size() or error>.001 or moved==0:failures+=1;printerr("ROUND_BRACE_PROJECTION_FAIL ",serial," ",error)
  checks+=1
  if volume(changed)<=volume(old)*1.2:failures+=1;printerr("ROUND_BRACE_VOLUME_FAIL ",serial)
  var result=ArrayMesh.new();var outside=0
  for part in original.get_surface_count():
   var arrays=Parts.cpu_arrays(original,part).duplicate(true)
   if part==0:
    var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var ns:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
    for i in points.size():
     vertices[start+i]=points[i];ns[start+i]=normals[i]
     if not original.get_aabb().grow(.0001).has_point(points[i]):outside+=1
    for k in range(0,points.size(),3):
     var hidden=false
     for j in 3:hidden=hidden or points[k+j].distance_to(old_points[k+j])>.0001
     if hidden:
      for j in 3:var color=colors[start+k+j];color.a=1.;colors[start+k+j]=color
    arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=ns;arrays[Mesh.ARRAY_COLOR]=colors
   Parts.retained_surface(result,arrays)
   var paint=original.surface_get_material(part)
   result.surface_set_material(part,Parts.foundation_material() if paint.get_shader_parameter("base_texture")==Parts.BasePaint else paint)
  checks+=1
  if outside or result.get_aabb()!=original.get_aabb():failures+=1;printerr("ROUND_BRACE_BOUNDS_FAIL ",serial," ",outside)
  result.set_meta("round_buttress_solid_depth",true);result.set_meta("source_graphic",serial);result.set_meta("source_inputs",inputs);result.set_meta("brace_vertex_range",Vector2i(start,start+points.size()))
  var path=ROOT+str(serial)+".res"
  if not verifying:assert(ResourceSaver.save(result,path,ResourceSaver.FLAG_COMPRESS)==OK)
  var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);checks+=1
  var exact=saved.get_meta("source_inputs")==inputs and saved.get_aabb()==result.get_aabb() and saved.get_surface_count()==result.get_surface_count()
  for part in result.get_surface_count():exact=exact and var_to_bytes(Parts.cpu_arrays(saved,part))==var_to_bytes(Parts.cpu_arrays(result,part))
  if not exact:failures+=1;printerr("ROUND_BRACE_SAVED_ARRAY_FAIL ",serial)
  records[str(serial)]={"vertices":points.size(),"moved_hidden_vertices":moved,"max_displacement":max_travel,"source_projection_error_pixels":error,"old_volume":volume(old),"new_volume":volume(changed),"bounds":var_to_str(result.get_aabb()),"brace_range":var_to_str(Vector2i(start,start+points.size())),"resource_sha256":FileAccess.get_sha256(path)}
 var f=FileAccess.open(OUT+("preparation-check.json"if verifying else"preparation-active.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"records":records,"check_only":verifying,"source_inputs":inputs,"scope":"Source-projected fronts, original caps, larger closed hidden buttress depth inside the same full native bounds. Default East Gate foundation variant; original source mesh/collision and all other surfaces preserved. Canonical rendered review still required."},"  "));f.close()
 print("EAST_ROUND_BUTTRESS_DEPTH checks=",checks," failures=",failures," check_only=",verifying);quit(1 if failures else 0)
