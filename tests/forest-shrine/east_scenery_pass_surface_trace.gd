extends "res://tests/forest-shrine/east_scenery_pass_current_approach.gd"
## Read-only mesh/material trace through the current normal Explore views.
var traced_arrays:Dictionary={}
func _initialize():
 super._initialize();phase="Scenery Pass2026-12-03-Surface Trace"
 source_before.merge(Fresh.snapshot(["res://scripts/forest/forest_falan_fort_parts.gd","res://scripts/forest/forest_east_road.gd","res://scripts/forest/forest_freyja_art.gd","res://scripts/forest/freyja_surface.gdshaderinc","res://scripts/forest/wind_meadow_ground.gdshader","res://scripts/forest/forest_painterly_surface.gdshader"]))
func fixed_capture(label:String,eye:Vector3,target:Vector3,method:String):
 await super.fixed_capture(label,eye,target,method)
 if label not in ["east-gate-second-angle","direct-east-gate-side"]:return
 var pixels=[Vector2(610,452),Vector2(1190,540)] if label=="east-gate-second-angle" else [Vector2(965,802),Vector2(1110,748)]
 for pixel in pixels:
  var camera:Camera3D=game.camera_rig.camera;var origin=camera.project_ray_origin(pixel);var direction=camera.project_ray_normal(pixel);var hits=[]
  for node in game.world.map_features.find_children("*","GeometryInstance3D",true,false):
   if not node.is_visible_in_tree():continue
   if node is MeshInstance3D:
    trace_mesh(node,node.mesh,node.global_transform,origin,direction,hits,-1)
   elif node is MultiMeshInstance3D and node.multimesh!=null:
    var mm:MultiMesh=node.multimesh
    for i in mm.instance_count:
     trace_mesh(node,mm.mesh,node.global_transform*mm.get_instance_transform(i),origin,direction,hits,i)
  hits.sort_custom(func(a,b):return a.distance<b.distance)
  observations.append({"surface_trace":{"capture":label,"pixel":var_to_str(pixel),"origin":var_to_str(origin),"direction":var_to_str(direction),"hits":hits.slice(0,12)}})
func trace_mesh(node,mesh:Mesh,pose:Transform3D,origin:Vector3,direction:Vector3,hits:Array,instance:int):
 if mesh==null:return
 var inverse=pose.affine_inverse();var from=inverse*origin;var ray=(inverse.basis*direction).normalized()
 if mesh.get_aabb().intersects_ray(from,ray)==null:return
 for part in mesh.get_surface_count():
  var key=[mesh,part]
  if not traced_arrays.has(key):traced_arrays[key]=mesh.surface_get_arrays(part)
  var arrays:Array=traced_arrays[key];var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var indices=arrays[Mesh.ARRAY_INDEX]
  var order=indices if indices is PackedInt32Array and not indices.is_empty() else range(points.size())
  for i in range(0,order.size(),3):
   var a:Vector3=points[order[i]];var b:Vector3=points[order[i+1]];var c:Vector3=points[order[i+2]]
   var hit=Geometry3D.ray_intersects_triangle(from,ray,a,b,c)
   if hit==null:continue
   var material:Material=node.material_override if node.material_override!=null else mesh.surface_get_material(part)
   if node is MeshInstance3D and node.get_surface_override_material(part)!=null:material=node.get_surface_override_material(part)
   var paint={"resource":material.resource_path if material!=null else ""}
   if material is ShaderMaterial:
    paint.shader=material.shader.resource_path
    for name in ["base_texture","uv_scale","archive_triplanar","original_palette","use_freyja_surface","freyja_ground_index","freyja_frame","archive_floor_weight","map_frame","adjoining_city_bounds","adjoining_city_end","adjoining_city_layer","detail_bounds"]:
     var value=material.get_shader_parameter(name)
     if value!=null:paint[name]=value.resource_path if value is Resource else var_to_str(value)
   var uvs=[];var normals=[]
   for index in [order[i],order[i+1],order[i+2]]:
    if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array and not arrays[Mesh.ARRAY_TEX_UV].is_empty():uvs.append(var_to_str(arrays[Mesh.ARRAY_TEX_UV][index]))
    normals.append(var_to_str(arrays[Mesh.ARRAY_NORMAL][index]))
   hits.append({"node":str(node.get_path()),"instance":instance,"surface":part,"triangle":i/3,"distance":origin.distance_to(pose*hit),"world_hit":var_to_str(pose*hit),"map_hit":var_to_str(pose*hit/game.model.falan_scale),"points":[var_to_str(a),var_to_str(b),var_to_str(c)],"normals":normals,"uvs":uvs,"material":paint})
