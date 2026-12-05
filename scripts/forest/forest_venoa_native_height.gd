extends RefCounted
## Venoa-only derivatives: keep native .045m/pixel stations and shared city-frame masters intact.
const Fit=preload("res://scripts/forest/forest_falan_proportions.gd")
static var meshes={}
static func native_mesh(source:Mesh)->Mesh:
 if meshes.has(source):return meshes[source]
 var frame=Fit.native_coastal_frame().affine_inverse();var result=Fit.transformed(source,frame)
 for key in source.get_meta_list():
  if key!="source_surface_arrays":result.set_meta(key,source.get_meta(key))
 for key in ["native_roof_points","native_back_roof_points","native_body_tops","native_eave_surface"]:
  if not source.has_meta(key):continue
  var points=source.get_meta(key).duplicate()
  for i in points.size():points[i]=frame*points[i]
  result.set_meta(key,points)
 if source.has_meta("native_roof_rear"):result.set_meta("native_roof_rear",frame.basis*source.get_meta("native_roof_rear"))
 if source.has_meta("native_roof_quads"):
  var quads=source.get_meta("native_roof_quads").duplicate(true)
  for quad in quads:
   for i in quad.size():quad[i]=frame*quad[i]
  result.set_meta("native_roof_quads",quads)
 result.set_meta("venoa_native_height",true);meshes[source]=result;return result
static func apply(root:Node3D):
 if root.has_meta("venoa_native_height"):return
 var buildings=0;var walls=0
 for node in root.find_children("*","GeometryInstance3D",true,false):
  if node is MeshInstance3D and str(node.name).begins_with("BlueCGVillageBuilding_"):node.mesh=native_mesh(node.mesh);buildings+=1
  elif node is MultiMeshInstance3D and str(node.name).begins_with("NativeVenoaWall_"):node.multimesh.mesh=native_mesh(node.multimesh.mesh);walls+=node.multimesh.instance_count
 assert(buildings==7 and walls==164,"Review changed original Venoa source placement census")
 root.set_meta("venoa_native_height",{"buildings":buildings,"walls":walls})
 load("res://scripts/forest/forest_venoa_facade_details.gd").apply(root)
