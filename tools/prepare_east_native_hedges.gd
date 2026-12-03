extends SceneTree
## Reuse actual shrub leaves and measured Falan masonry; prepare once, never during play.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Details=preload("res://scripts/forest/forest_falan_street_details.gd")
const Meadow=preload("res://scripts/forest/forest_wind_meadow_assets.gd")
const Fort=preload("res://scripts/forest/forest_stone_fort.gd")
const ROOT="res://assets/maps/falan/east_region/native_hedges/"
const REPORT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/preparation.json"
const INPUTS=["res://tools/prepare_east_native_hedges.gd","res://tools/prepare_east_native_hedges.py",ROOT+"data.json","res://scripts/forest/forest_falan_street_details.gd","res://scripts/forest/forest_falan_building_shapes.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_falan_lamps.gd","res://scripts/forest/forest_wind_meadow_assets.gd","res://scripts/forest/wind_meadow_foliage.gdshader","res://scripts/forest/forest_stone_fort.gd","res://assets/maps/falan/city_street_surfaces.gd","res://assets/maps/falan/city_planter_art.png","res://assets/models/environments/wind_meadow/leafy_shrub.glb"]
func _initialize():run.call_deferred()
func soft_box(value:float)->float:return signf(value)*pow(absf(value),.55)
func crown(spec:Dictionary)->Mesh:
 var part:Dictionary=Meadow.source("leafy_shrub")[0];var original:Array=part.mesh.surface_get_arrays(0);var arrays=original.duplicate(true);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX];var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
 assert(points.size()%4==0 and colors.size()==points.size(),"Retain existing complete individual leaf quads")
 for i in range(0,indices.size(),3):assert(indices[i]/4==indices[i+1]/4 and indices[i]/4==indices[i+2]/4,"Do not join different original leaves")
 var centers:PackedVector3Array=[];var bounds=AABB();var mean=Vector3.ZERO
 for i in range(0,points.size(),4):
  var center=(points[i]+points[i+1]+points[i+2]+points[i+3])*.25;centers.append(center)
  bounds=AABB(center,Vector3.ZERO)if i==0 else bounds.expand(center)
 for color:Color in colors:mean+=Vector3(color.r,color.g,color.b)
 mean/=colors.size();var midpoint=bounds.get_center();var half=bounds.size*.5
 for leaf in centers.size():
  var normalized=(centers[leaf]-midpoint)/half;var center=Vector3(soft_box(normalized.x),soft_box(normalized.y),soft_box(normalized.z))
  for corner in 4:
   var index=leaf*4+corner;points[index]=center+(points[index]-centers[leaf])*1.80
 var cloud=AABB(points[0],Vector3.ZERO)
 for p:Vector3 in points:cloud=cloud.expand(p)
 var target=AABB(Vector3(-1.03,.44,-1.515),Vector3(2.06,float(spec.inferred_crown_height)-.44,3.03));var scale_=target.size/cloud.size;var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 for i in points.size():points[i]=target.position+(points[i]-cloud.position)*scale_;normals[i]=(normals[i]/scale_).normalized()
 arrays[Mesh.ARRAY_VERTEX]=points;arrays[Mesh.ARRAY_NORMAL]=normals
 var result=ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var material=ShaderMaterial.new();material.shader=Meadow.WIND;material.set_shader_parameter("tree",true);material.set_shader_parameter("strength",0.)
 var native:Array=spec.native_leaf_mean_linear;material.set_shader_parameter("foliage_tint",Vector3(native[0],native[1],native[2])/mean)
 result.surface_set_material(0,material);result.set_meta("source_leaf_quads",centers.size());result.set_meta("native_leaf_mean_linear",native)
 return result
func masonry()->Mesh:
 var source:Mesh=Details.prepare(10453);var bounds=source.get_aabb();var scale_=Vector3(2.2,.48,3.01)/bounds.size;var shift=Vector3(-1.1,0.,-1.505)-bounds.position*scale_;var result=ArrayMesh.new()
 for slot in source.get_surface_count():
  var a:Array=source.surface_get_arrays(slot);var indices:Variant=a[Mesh.ARRAY_INDEX];var indexed=indices is PackedInt32Array and not indices.is_empty();var groups=[SurfaceTool.new(),SurfaceTool.new()]
  for group:SurfaceTool in groups:group.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in range(0,indices.size()if indexed else a[Mesh.ARRAY_VERTEX].size(),3):
   var ids=[indices[i],indices[i+1],indices[i+2]]if indexed else[i,i+1,i+2];var cap=slot==1 and ids.all(func(j):return a[Mesh.ARRAY_VERTEX][j].y>=.42)
   for j:int in ids:
    groups[int(cap)].set_normal((a[Mesh.ARRAY_NORMAL][j]/scale_).normalized());groups[int(cap)].add_vertex(a[Mesh.ARRAY_VERTEX][j]*scale_+shift)
  for which in 2:
   var mesh=groups[which].commit()
   if mesh==null or mesh.get_surface_count()==0:continue
   result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.surface_get_arrays(0));result.surface_set_material(result.get_surface_count()-1,source.surface_get_material(0)if slot==0 else Fort.material(Color("e0d7b3"if which==1 else"a4a184"),false))
 return result
func run():
 Maps.state(43500);var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"));var inputs={};var rows=[];var checks=0;var verifying="--check"in OS.get_cmdline_user_args()
 for path in INPUTS:inputs[path]=FileAccess.get_sha256(path)
 var body=masonry()
 for serial:int in data.appearances:
  var spec:Dictionary=data.graphics[str(serial)];var leaves=crown(spec);var expected=ArrayMesh.new();var arrays=[]
  for part:Mesh in [body,leaves]:
   for slot in part.get_surface_count():expected.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part.surface_get_arrays(slot));expected.surface_set_material(expected.get_surface_count()-1,part.surface_get_material(slot))
  for slot in expected.get_surface_count():arrays.append(expected.surface_get_arrays(slot))
  assert(expected.get_surface_count()==4 and int(leaves.get_meta("source_leaf_quads"))>=900,"Separate soil, masonry courses, pale coping and complete3Dleaf crown")
  expected.set_meta("native_hedge",serial);expected.set_meta("source_origin",spec.origin);expected.set_meta("source_rgba_sha256",spec.rgba_sha256);expected.set_meta("source_inputs",inputs);expected.set_meta("source_leaf_quads",leaves.get_meta("source_leaf_quads"));expected.set_meta("prepared_arrays",arrays)
  var path=ROOT+str(serial)+".res"
  if not verifying:assert(ResourceSaver.save(expected,path,ResourceSaver.FLAG_COMPRESS)==OK)
  var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);assert(saved.get_aabb().is_equal_approx(expected.get_aabb())and saved.get_surface_count()==4)
  assert(saved.get_meta("source_inputs")==inputs and saved.get_meta("source_rgba_sha256")==Maps.Art.data().graphics[str(serial)].rgba_sha256)
  var triangles=0
  for slot in 4:
   assert(var_to_bytes(saved.surface_get_arrays(slot))==var_to_bytes(arrays[slot]),"Saved geometry reproduces original leaf/masonry preparation exactly")
   var a:Array=arrays[slot];triangles+=(a[Mesh.ARRAY_INDEX].size()if a[Mesh.ARRAY_INDEX]is PackedInt32Array and not a[Mesh.ARRAY_INDEX].is_empty()else a[Mesh.ARRAY_VERTEX].size())/3
  rows.append({"serial":serial,"surfaces":4,"triangles":triangles,"leaf_quads":leaves.get_meta("source_leaf_quads"),"bounds":var_to_str(saved.get_aabb()),"resource":path,"sha256":FileAccess.get_sha256(path)});checks+=7
 var file=FileAccess.open(REPORT,FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":0,"assets":rows,"source_hashes":inputs,"scope":"Prepared inferred3Dhedge volume, reusing existing individual shrub leaves and Falan masonry. Source bitmaps/anchors unchanged. No gameplay enrollment or rendered quality claim."},"  "));file.close();print("NATIVE_HEDGES_PREPARED checks=",checks," failures=0 check_only=",verifying);quit()
