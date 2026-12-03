extends RefCounted
## Private scene-only exact floor-triangle replacement, with original source data intact.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Cottages=preload("res://tests/forest-shrine/east_blue_stilt_candidate.gd")
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const ROOT="res://assets/maps/falan/east_region/blue_stilt_study/"
static func triangle_key(points:Array,uvs:Array)->String:
 var keys=[]
 for index in 3:
  var p:Vector3=points[index];var uv:Vector2=uvs[index]
  keys.append("%d,%d,%d,%d,%d"%[roundi(p.x*10000),roundi(p.y*10000),roundi(p.z*10000),roundi(uv.x*1000000),roundi(uv.y*1000000)])
 keys.sort();return "|".join(keys)
static func apply(root:Node3D,state:Dictionary)->Dictionary:
 var started=Time.get_ticks_usec();var record:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 var raw:PackedByteArray=state.raw;var cells:int=state.size.x*state.size.y
 var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(raw)
 if hash_.finish().hex_encode()!=record.source_raw_sha256:return {"error":"Prepared pilot source changed"}
 var atlas:Texture2D=load(ROOT+"atlas-0.png");var water_atlas:Texture2D=load(ROOT+"inferred-water-atlas-0.png")
 var targets={};var replacements=SurfaceTool.new();var infill=SurfaceTool.new();replacements.begin(Mesh.PRIMITIVE_TRIANGLES);infill.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row:Dictionary in record.tuples:
  var cell=Vector2i(row.cell[0],row.cell[1]);var index=cell.y*state.size.x+cell.x
  if raw.decode_u16(20+index*2)!=int(row.native_graphic):return {"error":"Exact BG tuple changed","cell":var_to_str(cell)}
  if int(row.removed_alpha_pixels)==0:continue
  var serial=int(row.graphic);var graphic:Dictionary=Maps.Art.data().graphics[str(serial)]
  if graphic.rgba_sha256!=row.rgba_sha256 or graphic.has("cut")or Vector2(graphic.footprint[0],graphic.footprint[1])!=Vector2.ONE:return {"error":"Original non-CUT floor contract changed","source_graphic":serial,"actual_rgba_sha256":graphic.rgba_sha256,"expected_rgba_sha256":row.rgba_sha256,"has_cut":graphic.has("cut"),"footprint":graphic.footprint}
  var texture:Texture2D=Maps.Art.page_texture(int(graphic.page));var mesh=Maps.Forms.mesh(serial,"floor",graphic,texture,false,false)
  var arrays:Array=mesh.get_meta("source_surface_arrays");var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
  var ids:Variant=arrays[Mesh.ARRAY_INDEX];var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size()
  var at=Maps.point(43500,cell);var offset=Vector3(at.x,0,at.y);var rect:Array=row.rect;var water_rect:Array=row.water_rect
  for first in range(0,count_,3):
   var tri=[];var paint=[]
   for corner in 3:
    var id_:int=ids[first+corner]if ids is PackedInt32Array and not ids.is_empty()else first+corner
    tri.append(points[id_]+offset);paint.append(uvs[id_])
    var pixel=uvs[id_]*Vector2(texture.get_size())-Vector2(graphic.rect[0],graphic.rect[1])
    var uv=(Vector2(rect[0],rect[1])+pixel)/Vector2(atlas.get_size())
    replacements.set_normal(Vector3.UP);replacements.set_uv(uv);replacements.add_vertex(points[id_]+offset)
    infill.set_normal(Vector3.UP);infill.set_uv((Vector2(water_rect[0],water_rect[1])+pixel)/Vector2(water_atlas.get_size()));infill.add_vertex(points[id_]+offset-Vector3.UP*.006)
   var key=triangle_key(tri,paint)
   if targets.has(key):return {"error":"Ambiguous exact source floor triangle"}
   targets[key]=index
 var expected=targets.size();var found={};var revised=[]
 for node:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
  if not node.get_meta("original_ground_batch",false):continue
  if node.mesh.get_surface_count()!=1 or not node.basis.is_equal_approx(Basis.IDENTITY):return {"error":"Original ground batch contract changed"}
  var arrays:Array=node.mesh.surface_get_arrays(0);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
  var ids:Variant=arrays[Mesh.ARRAY_INDEX];var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size()
  var kept=PackedVector3Array();var kept_normals=PackedVector3Array();var kept_uv=PackedVector2Array();var kept_indices=PackedInt32Array();var removed=0
  for first in range(0,count_,3):
   var tri=[];var paint=[];var indices=[]
   for corner in 3:
    var id_:int=ids[first+corner]if ids is PackedInt32Array and not ids.is_empty()else first+corner
    indices.append(id_);tri.append(points[id_]+node.position);paint.append(uvs[id_])
   var key=triangle_key(tri,paint)
   if targets.has(key):found[key]=int(found.get(key,0))+1;removed+=1;continue
   for id_:int in indices:kept.append(points[id_]);kept_normals.append(normals[id_]);kept_uv.append(uvs[id_]);kept_indices.append(id_)
  if removed==0:continue
  var copy=[];copy.resize(Mesh.ARRAY_MAX);copy[Mesh.ARRAY_VERTEX]=kept;copy[Mesh.ARRAY_NORMAL]=kept_normals;copy[Mesh.ARRAY_TEX_UV]=kept_uv
  # Godot can supply generated tangents even though the source floor builder only
  # writes positions, normals and UVs. Retain every original per-vertex value.
  for attribute in [Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
   var values:Variant=arrays[attribute]
   if values==null or values.is_empty():continue
   var stride=4 if attribute in [Mesh.ARRAY_TANGENT,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]else 1
   if values.size()!=points.size()*stride:return {"error":"Unexpected ground vertex attribute stride; no scene mutation","attribute":attribute,"length":values.size(),"vertices":points.size(),"expected_stride":stride}
   var filtered:Variant=values.slice(0,0)
   for id_:int in kept_indices:filtered.append_array(values.slice(id_*stride,(id_+1)*stride))
   copy[attribute]=filtered
  for attribute in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3]:
   if arrays[attribute]!=null and not arrays[attribute].is_empty():return {"error":"Unexpected custom ground vertex attribute; no scene mutation","attribute":attribute,"length":arrays[attribute].size(),"vertices":points.size()}
  var updated=ArrayMesh.new()
  if not kept.is_empty():updated.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,copy)
  revised.append([node,updated,kept.is_empty()])
 if found.size()!=expected or not found.values().all(func(count_):return count_==1):return {"error":"Exact pilot BG triangle match incomplete/duplicated","expected":expected,"matched":found.size()}
 var anchor=Maps.point(43500,Vector2i(125,101));var roof_changes=[];var pilot_roofs=0;var other_roofs=0
 for batch:MultiMeshInstance3D in root.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",-1))!=1233286:continue
  var poses=[];var changed=false
  for index in batch.multimesh.instance_count:
   var pose=batch.multimesh.get_instance_transform(index)
   if (pose.origin+batch.position-Vector3(anchor.x,0,anchor.y)).length_squared()<.000001:pilot_roofs+=1;changed=true;continue
   poses.append(pose);other_roofs+=1
  if not changed:continue
  if batch.multimesh.use_colors or batch.multimesh.use_custom_data:return {"error":"Original roof instance attributes changed"}
  var updated=MultiMesh.new();updated.transform_format=MultiMesh.TRANSFORM_3D;updated.mesh=batch.multimesh.mesh;updated.instance_count=poses.size()
  for index in poses.size():updated.set_instance_transform(index,poses[index])
  roof_changes.append([batch,updated])
 if pilot_roofs!=1 or other_roofs!=3:return {"error":"Exact pilot/other original gold roof census changed","pilot":pilot_roofs,"others":other_roofs}
 for row:Array in revised:
  if row[2]:row[0].visible=false
  else:row[0].mesh=row[1]
 for row:Array in roof_changes:row[0].multimesh=row[1]
 var floor_=MeshInstance3D.new();floor_.name="PrivateMinokiaBlueExactBG";floor_.mesh=replacements.commit();floor_.material_override=Source.material(atlas);root.add_child(floor_)
 var hidden=MeshInstance3D.new();hidden.name="PrivateMinokiaBlueInferredHiddenWater";hidden.mesh=infill.commit();hidden.material_override=Source.material(water_atlas);root.add_child(hidden);hidden.set_meta("inferred_hidden_water",true)
 var cottage=MeshInstance3D.new();cottage.name="PrivateMinokiaBlueCottage125101";cottage.mesh=Cottages.mesh(1233286);cottage.position=Vector3(anchor.x,0,anchor.y);cottage.set_meta("source_graphic",1233286);cottage.set_meta("source_cell",Vector2i(125,101));root.add_child(cottage)
 return {"private_blue_compound_assembly":true,"source":43500,"pilot_cell":[125,101],"bg_tuple_inventory":record.pilot_bg_context_tuples,"changed_bg_tuples":record.changed_tuple_count,"exact_original_floor_triangles_replaced":expected,"other_floor_vertices_uv_unchanged":true,"source_ground_geometry_contract":"Original non-CUT3m tiles; copied exact vertices and reprojected existing UVs into derivative rects.","original_pilot_roof_replaced":1,"other_gold_roofs_unchanged":3,"owner_y_conversions":1,"inferred_hidden_water_pixels":record.inferred_hidden_water_pixels,"inferred_water_scope":"Nearest original water5000..5008paint, only removed structural alpha within native water-cell alpha; no support/navigation added.","setup_ms":(Time.get_ticks_usec()-started)/1000.}
