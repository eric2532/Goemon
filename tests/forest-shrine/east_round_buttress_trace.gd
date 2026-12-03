extends SceneTree
## Trace the actual reverse-view fin to the existing native fort part and triangle range.
const Parts=preload("res://scripts/forest/forest_falan_fort_parts.gd")
const Frontier=preload("res://scripts/forest/forest_falan_frontier.gd")
const DIR="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Round Buttress Depth/"
func _initialize():run.call_deferred()
func run():
 root.size=Vector2i(1440,900)
 var source=JSON.parse_string(FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Scenery Pass2026-12-03-Approach Finish/verification.json"))
 var view=source.captures.filter(func(c):return c.name=="east-gate-footing-reverse")[0]
 var camera=Camera3D.new();camera.fov=float(view.fov);root.add_child(camera);camera.global_transform=str_to_var(view.camera)
 await process_frame
 var models=[];var caps=[]
 for row in Frontier.Gates.EXTERIORS.east_gate.forts:
  var serial=int(row[1]);var mesh:Mesh=Parts.prepare(serial);var pose=Transform3D(Basis(Vector3.UP,PI),Vector3(row[0].x,6,row[0].y));pose=Transform3D(Basis.from_scale(Vector3.ONE*1.3),Vector3.ZERO)*pose
  var range_=Vector2i(-1,-1)
  if Parts.BRACE_SIDES.has(serial):
   var raw=Parts.raw(serial);var start:int=Parts.cpu_arrays(raw,0)[Mesh.ARRAY_VERTEX].size()
   if Parts.Data.WINDOWS.has(serial):start+=Parts.square_windows(serial,mesh.get_meta("falan_source_frame")).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
   elif Parts.Data.HOODS.has(serial):start+=Parts.round_hood(serial).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
   range_=Vector2i(start,start+Parts.tower_braces(serial).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size())
  models.append({"serial":serial,"mesh":mesh,"pose":pose,"brace_range":range_})
  if serial==10658:
   for p:Vector3 in mesh.get_meta("falan_brace_caps",[]):
    var pixel=camera.unproject_position(pose*p);caps.append({"source":serial,"local":var_to_str(p),"world":var_to_str(pose*p),"pixel":[pixel.x,pixel.y]})
 var targets=[Vector2(1070,235),Vector2(1110,230),Vector2(1150,245),Vector2(1080,255),Vector2(1085,180),Vector2(1110,180),Vector2(1135,195),Vector2(1150,180),Vector2(1090,155)]
 for row in caps:targets.append(Vector2(row.pixel[0],row.pixel[1])+Vector2(0,5))
 var rays=[]
 for pixel in targets:
  var origin=camera.project_ray_origin(pixel);var direction=camera.project_ray_normal(pixel);var hits=[]
  for model in models:
   var inverse:Transform3D=model.pose.affine_inverse();var from:Vector3=inverse*origin;var ray:Vector3=(inverse.basis*direction).normalized();var mesh:Mesh=model.mesh
   if mesh.get_aabb().intersects_ray(from,ray)==null:continue
   for part in mesh.get_surface_count():
    var arrays=Parts.cpu_arrays(mesh,part);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var ids=arrays[Mesh.ARRAY_INDEX];var order=ids if ids is PackedInt32Array and not ids.is_empty() else range(points.size())
    for i in range(0,order.size(),3):
     var hit=Geometry3D.ray_intersects_triangle(from,ray,points[order[i]],points[order[i+1]],points[order[i+2]])
     if hit==null:continue
     var brace=part==0 and order[i]>=model.brace_range.x and order[i]<model.brace_range.y
     hits.append({"serial":model.serial,"surface":part,"triangle":i/3,"vertex":order[i],"brace":brace,"brace_range":var_to_str(model.brace_range),"distance":origin.distance_to(model.pose*hit),"local_hit":var_to_str(hit),"world_hit":var_to_str(model.pose*hit)})
  hits.sort_custom(func(a,b):return a.distance<b.distance);rays.append({"pixel":[pixel.x,pixel.y],"hits":hits.slice(0,4)})
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR));var f=FileAccess.open(DIR+"trace.json",FileAccess.WRITE);f.store_string(JSON.stringify({"camera":view,"caps":caps,"rays":rays,"source":"Existing14exterior source transforms and retained prepared arrays; camera from actual default reverse capture. No geometry, source layout or game state changed."},"  "));f.close()
 print("EAST_ROUND_BUTTRESS_TRACE targets=",rays.size());quit()
