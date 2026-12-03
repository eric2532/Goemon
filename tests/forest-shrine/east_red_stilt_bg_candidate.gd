extends RefCounted
## Private68,82 assembly: exact source BG triangles, one PG roof and its closed water pool.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Red=preload("res://scripts/forest/forest_east_red_stilt_compound.gd")
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const Exact=preload("res://tests/forest-shrine/east_stilt_bg_candidate.gd")
const ROOT="res://assets/maps/falan/east_region/red_stilt_study/"
const PILOT=Vector2i(68,82)
static func digest(bytes:PackedByteArray)->String:
 var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(bytes);return hash_.finish().hex_encode()
static func apply(root:Node3D,state:Dictionary)->Dictionary:
 var started=Time.get_ticks_usec();var record:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"backgrounds.json"));var water:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"pool-water.json"))
 if state.size!=Vector2i(200,200)or int(record.source)!=43500 or int(record.graphic)!=1233283 or digest(state.raw)!=record.source_raw_sha256 or digest(state.bits)!=record.source_walk_sha256 or water.source_raw_sha256!=record.source_raw_sha256 or water.source_walk_sha256!=record.source_walk_sha256:return {"error":"Prepared red pilot source/frame changed"}
 var raw:PackedByteArray=state.raw;var cells:int=state.size.x*state.size.y;var atlas:Texture2D=load(ROOT+"atlas-0.png");var water_atlas:Texture2D=load(ROOT+"water-atlas-0.png")
 var bg_targets={};var water_targets={};var bg_cells={};var pool_cells={};var replacements=SurfaceTool.new();var infill=SurfaceTool.new();replacements.begin(Mesh.PRIMITIVE_TRIANGLES);infill.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row:Dictionary in record.backgrounds:
  if Vector2i(row.house_cell[0],row.house_cell[1])!=PILOT:continue
  var cell=Vector2i(row.cell[0],row.cell[1]);var index=cell.y*state.size.x+cell.x;var serial=int(row.graphic);var g:Dictionary=Maps.Art.data().graphics[str(serial)]
  if raw.decode_u16(20+index*2)!=int(row.native_graphic)or Maps.open(state.bits,state.size,cell)!=bool(row.original_open)or int(row.layer)!=0 or int(row.removed_alpha_pixels)<=0:return {"error":"Exact red BG tuple/walk/alpha selection changed","cell":var_to_str(cell)}
  if g.rgba_sha256!=row.rgba_sha256 or g.has("cut")or Vector2(g.footprint[0],g.footprint[1])!=Vector2.ONE:return {"error":"Red BG original non-CUT floor contract changed","graphic":serial}
  if bg_cells.has(cell):return {"error":"Duplicate red BG cell"}
  bg_cells[cell]=true
  var texture:Texture2D=Maps.Art.page_texture(int(g.page));var mesh=Maps.Forms.mesh(serial,"floor",g,texture,false,false);var arrays:Array=mesh.get_meta("source_surface_arrays")
  var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var ids:Variant=arrays[Mesh.ARRAY_INDEX];var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size()
  var at=Maps.point(43500,cell);var offset=Vector3(at.x,0,at.y)
  for first in range(0,count_,3):
   var tri=[];var paint=[]
   for corner in 3:
    var id_:int=ids[first+corner]if ids is PackedInt32Array and not ids.is_empty()else first+corner
    tri.append(points[id_]+offset);paint.append(uvs[id_]);var pixel=uvs[id_]*Vector2(texture.get_size())-Vector2(g.rect[0],g.rect[1])
    replacements.set_normal(normals[id_]);replacements.set_uv((Vector2(row.rect[0],row.rect[1])+pixel)/Vector2(atlas.get_size()));replacements.add_vertex(points[id_]+offset)
    infill.set_normal(normals[id_]);infill.set_uv((Vector2(row.water_rect[0],row.water_rect[1])+pixel)/Vector2(water_atlas.get_size()));infill.add_vertex(points[id_]+offset-Vector3.UP*.006)
   var key=Exact.triangle_key(tri,paint)
   if bg_targets.has(key):return {"error":"Ambiguous exact red BG triangle"}
   bg_targets[key]=index
 if bg_cells.size()!=55 or bg_targets.size()!=110:return {"error":"Red pilot must change exactly55BGtuples/110triangles, including its six roof-wing headers","cells":bg_cells.size(),"triangles":bg_targets.size()}
 for row:Dictionary in water.tuples:
  var cell=Vector2i(row.cell[0],row.cell[1]);var index=cell.y*state.size.x+cell.x;var serial=int(row.graphic);var g:Dictionary=Maps.Art.data().graphics[str(serial)]
  if serial not in range(5000,5009)or Maps.open(state.bits,state.size,cell)or raw.decode_u16(20+index*2)!=int(row.native_graphic)or raw.decode_u16(20+(cells+index)*2)!=int(row.original_pg1)or g.rgba_sha256!=row.rgba_sha256:return {"error":"Exact closed red water tuple changed","cell":var_to_str(cell)}
  if pool_cells.has(cell)or bg_cells.has(cell):return {"error":"Duplicate/overlapping red water cell"}
  pool_cells[cell]=true
  var texture:Texture2D=Maps.Art.page_texture(int(g.page));var mesh=Maps.Forms.mesh(serial,"water",g,texture,false,false);var arrays:Array=mesh.get_meta("source_surface_arrays")
  var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var ids:Variant=arrays[Mesh.ARRAY_INDEX];var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size();var at=Maps.point(43500,cell)
  for first in range(0,count_,3):
   var tri=[];var paint=[]
   for corner in 3:
    var id_:int=ids[first+corner]if ids is PackedInt32Array and not ids.is_empty()else first+corner
    if not is_equal_approx(points[id_].y,float(water.original_y)):return {"error":"Original red pool datum changed"}
    tri.append(points[id_]+Vector3(at.x,0,at.y));paint.append(uvs[id_])
   var key=Exact.triangle_key(tri,paint)
   if water_targets.has(key)or bg_targets.has(key):return {"error":"Ambiguous original red water triangle"}
   water_targets[key]=index
 if pool_cells.size()!=96 or water_targets.size()!=192 or not is_equal_approx(float(water.original_y),-2.1)or not is_equal_approx(float(water.original_y)+float(water.translation),float(water.candidate_y))or not is_equal_approx(float(water.candidate_y),.012):return {"error":"Red pilot must retain exactly96closed water cells/192triangles at the prepared datum"}
 var found_bg={};var found_water={};var revised=[];var shifted_vertices=0
 for node:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
  if not node.get_meta("original_ground_batch",false):continue
  if node.mesh.get_surface_count()!=1 or not node.basis.is_equal_approx(Basis.IDENTITY):return {"error":"Original red ground batch frame changed"}
  var arrays:Array=node.mesh.surface_get_arrays(0);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var ids:Variant=arrays[Mesh.ARRAY_INDEX];var count_:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else points.size()
  var kept=PackedVector3Array();var kept_normals=PackedVector3Array();var kept_uv=PackedVector2Array();var kept_ids=PackedInt32Array();var removed=0;var shifted=0
  for first in range(0,count_,3):
   var tri=[];var paint=[];var indices=[]
   for corner in 3:
    var id_:int=ids[first+corner]if ids is PackedInt32Array and not ids.is_empty()else first+corner
    indices.append(id_);tri.append(points[id_]+node.position);paint.append(uvs[id_])
   var key=Exact.triangle_key(tri,paint)
   if bg_targets.has(key):found_bg[key]=int(found_bg.get(key,0))+1;removed+=1;continue
   var translate=water_targets.has(key)
   if translate:found_water[key]=int(found_water.get(key,0))+1
   for id_:int in indices:
    var p:Vector3=points[id_]
    if translate:
     if not is_equal_approx(p.y,float(water.original_y)):return {"error":"Matched red water datum is not original"}
     p+=Vector3.UP*float(water.translation);shifted+=1
     if not is_equal_approx(p.y,float(water.candidate_y))or p.x!=points[id_].x or p.z!=points[id_].z:return {"error":"Red water change must only translate height"}
    kept.append(p);kept_normals.append(normals[id_]);kept_uv.append(uvs[id_]);kept_ids.append(id_)
  if removed==0 and shifted==0:continue
  var copy=[];copy.resize(Mesh.ARRAY_MAX);copy[Mesh.ARRAY_VERTEX]=kept;copy[Mesh.ARRAY_NORMAL]=kept_normals;copy[Mesh.ARRAY_TEX_UV]=kept_uv
  for attribute in [Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
   var values:Variant=arrays[attribute]
   if values==null or values.is_empty():continue
   var stride=4 if attribute in [Mesh.ARRAY_TANGENT,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]else 1
   if values.size()!=points.size()*stride:return {"error":"Unexpected red ground vertex attribute stride; no scene mutation","attribute":attribute}
   var filtered:Variant=values.slice(0,0)
   for id_:int in kept_ids:filtered.append_array(values.slice(id_*stride,(id_+1)*stride))
   copy[attribute]=filtered
  for attribute in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3]:
   if arrays[attribute]!=null and not arrays[attribute].is_empty():return {"error":"Unexpected red ground custom vertex attribute; no scene mutation","attribute":attribute}
  var updated=ArrayMesh.new()
  if not kept.is_empty():updated.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,copy)
  revised.append([node,updated,kept.is_empty()]);shifted_vertices+=shifted
 if found_bg.size()!=110 or not found_bg.values().all(func(count_):return count_==1)or found_water.size()!=192 or not found_water.values().all(func(count_):return count_==1):return {"error":"Exact red BG/water triangle match incomplete/duplicated","bg_expected":110,"bg_matched":found_bg.size(),"water_expected":192,"water_matched":found_water.size()}
 var anchor=Maps.point(43500,PILOT);var roof_changes=[];var pilot_roofs=0;var other_roofs=0
 for batch:MultiMeshInstance3D in root.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",-1))!=1233283:continue
  var poses=[];var changed=false
  for index in batch.multimesh.instance_count:
   var pose=batch.multimesh.get_instance_transform(index)
   if (batch.transform*pose).origin.distance_squared_to(Vector3(anchor.x,0,anchor.y))<.000001:pilot_roofs+=1;changed=true;continue
   poses.append(pose);other_roofs+=1
  if not changed:continue
  if batch.multimesh.use_colors or batch.multimesh.use_custom_data or batch.multimesh.visible_instance_count not in[-1,batch.multimesh.instance_count]:return {"error":"Original red roof instance attributes changed"}
  var updated=MultiMesh.new();updated.transform_format=batch.multimesh.transform_format;updated.mesh=batch.multimesh.mesh;updated.instance_count=poses.size()
  for index in poses.size():updated.set_instance_transform(index,poses[index])
  roof_changes.append([batch,updated])
 if pilot_roofs!=1 or other_roofs!=1:return {"error":"Exact red pilot/southern roof census changed","pilot":pilot_roofs,"other":other_roofs}
 var cottage_mesh:Mesh=Red.mesh(1233283)
 if cottage_mesh==null or int(cottage_mesh.get_meta("owner_y_conversions",0))!=1:return {"error":"Red source mesh must exist with exactly one owner height conversion"}
 var wing:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"roof-wing.json"))
 if not cottage_mesh.get_meta("red_roof_wing",false)or cottage_mesh.get_meta("red_roof_wing_source_rgba_sha256","")!=wing.front_rgba_sha256:return {"error":"Six roof-wing BGheaders require their matching adjoining3Droof lobe before removal"}
 var floor_mesh=replacements.commit();var infill_mesh=infill.commit()
 if floor_mesh==null or infill_mesh==null:return {"error":"Prepared red floor/hidden-water meshes must exist before scene commit"}
 for row:Array in revised:
  if row[2]:row[0].visible=false
  else:row[0].mesh=row[1]
 for row:Array in roof_changes:row[0].multimesh=row[1]
 var floor_=MeshInstance3D.new();floor_.name="PrivateMinokiaRedExactBG55";floor_.mesh=floor_mesh;floor_.material_override=Source.material(atlas);root.add_child(floor_)
 var hidden=MeshInstance3D.new();hidden.name="PrivateMinokiaRedHiddenWater";hidden.mesh=infill_mesh;hidden.material_override=Source.material(water_atlas);hidden.set_meta("inferred_hidden_water",true);root.add_child(hidden)
 var cottage=MeshInstance3D.new();cottage.name="PrivateMinokiaRedCottage6882";cottage.mesh=cottage_mesh;cottage.position=Vector3(anchor.x,0,anchor.y);cottage.set_meta("source_graphic",1233283);cottage.set_meta("source_cell",PILOT);root.add_child(cottage)
 return {"private_red_compound_assembly":true,"source":43500,"pilot_cell":[68,82],"source_raw_sha256":record.source_raw_sha256,"source_walk_sha256":record.source_walk_sha256,"changed_bg_tuples":55,"exact_original_bg_triangles_replaced":110,"source_kind_context_tuples":64,"roof_wing_bg_headers":6,"matching_adjoining_roof_wing":true,"other_nine_context_tuples_unchanged":true,"pure_water_cells":96,"exact_water_triangles_translated":192,"water_vertices_translated":shifted_vertices,"water_original_y":water.original_y,"water_candidate_y":water.candidate_y,"water_vertical_translation":water.translation,"other_floor_vertices_uv_attributes_unchanged":true,"water_source_uv_rgba_xz_unchanged":true,"original_pilot_roof_replaced":1,"other_southern_roof_unchanged":1,"owner_y_conversions":1,"no_source_collision_native_npc_route_changes":true,"scope":"Private red68,82only.55exact structural BGtiles, including the six headers paired to their adjoining3Droof wing, use native alpha derivatives plus bounded hidden-water paint;96existing closed water tuples move to the matching mixed-BGdatum. No scene commit occurs until every target and the single roof match uniquely.50,176and its BG/water remain canonical; no route to it is added.","setup_ms":(Time.get_ticks_usec()-started)/1000.}
