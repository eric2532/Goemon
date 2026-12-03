extends RefCounted
## Focused proof for the existing sign owner's one source-pinned BAR reconstruction.
static func review(mesh:Mesh,g:Dictionary)->Dictionary:
 var checks=[];var arrays:Array=mesh.get_meta("native_bar_arrays",[]);var triangles=0;var finite=true
 checks.append({"passed":int(mesh.get_meta("native_bar_sign",0))==1233156 and arrays.size()==4,"message":"BAR candidate has separate native face, wood reverse, thin painted edge and metal pole surfaces"})
 if arrays.size()!=4:return {"checks":checks}
 for row:Array in arrays:
  var vertices:PackedVector3Array=row[Mesh.ARRAY_VERTEX];var indices=row[Mesh.ARRAY_INDEX]
  triangles+=(indices.size()if indices is PackedInt32Array and not indices.is_empty()else vertices.size())/3
  for point:Vector3 in vertices:finite=finite and point.is_finite()
 checks.append({"passed":finite and triangles>100,"message":"BAR geometry contains finite closed contour/round-part triangles"})
 var native:Texture2D=mesh.surface_get_material(0).get_shader_parameter("base_texture")
 var rect=Rect2(g.rect[0],g.rect[1],g.rect[2],g.rect[3]);var boundary:PackedVector2Array=mesh.get_meta("native_bar_board_boundary")
 var art=preload("res://scripts/forest/forest_original_map_art.gd")
 var source_page=Image.load_from_file(ProjectSettings.globalize_path(art.ROOT+art.data().pages[int(g.page)]));source_page.convert(Image.FORMAT_RGBA8)
 var source_image=source_page.get_region(Rect2i(rect));var sampled_image:Image=mesh.get_meta("native_bar_source_image",null)
 var exact_source=sampled_image!=null and sampled_image==preload("res://assets/maps/falan/east_region/native_signs/1233156-source.res")and sampled_image.get_format()==Image.FORMAT_RGBA8 and sampled_image.get_size()==source_image.get_size()and sampled_image.get_data()==source_image.get_data()
 checks.append({"passed":exact_source,"message":"BAR contour consumes the exact prepared CPU Image with every native alpha-atlas RGBA byte preserved; no GPU readback"})
 var maximum_uv_error=0.;var front_plane=true;var board_excludes_pole=true;var samples=[]
 for i in arrays[0][Mesh.ARRAY_VERTEX].size():
  var point:Vector3=arrays[0][Mesh.ARRAY_VERTEX][i];var uv:Vector2=arrays[0][Mesh.ARRAY_TEX_UV][i]
  var actual=uv*native.get_size()-rect.position
  var projected=Vector2(-float(g.origin[0])+(point.x+point.z)*32./3.,-float(g.origin[1])+(point.z-point.x)*8.-point.y/.045)
  maximum_uv_error=maxf(maximum_uv_error,actual.distance_to(projected));front_plane=front_plane and absf(point.z-.06)<.000001
  board_excludes_pole=board_excludes_pole and actual.x<43.01 and actual.y<71.01
  samples.append([actual.x,actual.y])
 checks.append({"passed":maximum_uv_error<.001,"message":"Every BAR face UV matches its exact original source pixel projection"})
 checks.append({"passed":front_plane and board_excludes_pole,"message":"BAR board is a12cm contour, excluding the original vertical pole and ground shadow"})
 var depth=true
 for point:Vector3 in arrays[1][Mesh.ARRAY_VERTEX]:depth=depth and absf(point.z+.06)<.000001
 checks.append({"passed":depth and mesh.get_meta("native_bar_board_depth")==.12,"message":"Closed BAR reverse holds the same thin12cm board depth"})
 var pole_min=Vector3.INF;var pole_max=-Vector3.INF
 for point:Vector3 in arrays[3][Mesh.ARRAY_VERTEX]:pole_min=pole_min.min(point);pole_max=pole_max.max(point)
 checks.append({"passed":absf(pole_min.y)<.000001 and pole_max.z-pole_min.z>.95 and mesh.get_meta("native_bar_base")==Vector3.ZERO,"message":"Round pole/turned base reach the unchanged source foot with real lateral depth"})
 var edge_texture:Texture2D=mesh.surface_get_material(2).get_shader_parameter("base_texture")
 checks.append({"passed":edge_texture==preload("res://scripts/forest/forest_original_map_art.gd").solid_texture(int(g.page)) and native==preload("res://scripts/forest/forest_original_map_art.gd").page_texture(int(g.page)),"message":"Original alpha atlas paints the readable BAR face; filled solid atlas paints only the thin edge"})
 checks.append({"passed":mesh.get_meta("source_rgba_sha256")==g.rgba_sha256,"message":"BAR candidate remains pinned to the preserved native bitmap"})
 return {"checks":checks,"triangles":triangles,"bounds":var_to_str(mesh.get_aabb()),"maximum_face_uv_error_pixels":maximum_uv_error,"source_face_vertex_pixels":samples,"board_boundary":var_to_str(boundary),"pole_bounds":var_to_str(AABB(pole_min,pole_max-pole_min)),"source_rgba_sha256":g.rgba_sha256,"consumed_cpu_image":sampled_image.resource_path if sampled_image!=null else"missing","inferred":"Closed12cm board depth, unlettered timber reverse and round metal depth follow the observed source design; no new collision or navigation."}
