extends SceneTree
const Parts=preload("res://scripts/forest/forest_east_ghana_stockade_parts.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const ROOT="res://assets/maps/falan/east_region/ghana_stockade/"
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/"
func _initialize():run.call_deferred()
func material_state(material:Material)->Dictionary:
 var d={"class":material.get_class()}
 if material is ShaderMaterial:
  d.shader=material.shader.resource_path
  for p in material.shader.get_shader_uniform_list():
   var value=material.get_shader_parameter(p.name);d[p.name]=value.resource_path if value is Texture2D else var_to_str(value)
 return d
func run():
 var accepted:Mesh=load(OUT+"Before Builder Extension/11145.res");var current:Mesh=load(ROOT+"11145.res");assert(accepted.get_aabb().is_equal_approx(current.get_aabb())and accepted.get_surface_count()==current.get_surface_count())
 for slot in accepted.get_surface_count():assert(var_to_bytes(accepted.surface_get_arrays(slot))==var_to_bytes(current.surface_get_arrays(slot))and material_state(accepted.surface_get_material(slot))==material_state(current.surface_get_material(slot)),"Accepted11145geometry/material values remain exact")
 var specs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"shapes.json"));var hashes={};var records=[]
 for path in [get_script().resource_path,"res://tools/prepare_east_stockade_shapes.py","res://scripts/forest/forest_east_ghana_stockade_parts.gd","res://scripts/forest/forest_east_village_props.gd","res://scripts/forest/forest_tina_street_details.gd","res://scripts/forest/forest_tina_building_details.gd","res://scripts/forest/forest_tina_harbor_details.gd","res://scripts/forest/forest_falan_proportions.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_falan_building_shapes.gd","res://assets/maps/falan/flora/bark.png","res://assets/maps/falan/tina/wall-outlines.json","res://assets/maps/original_crossgate/building-surfaces.gd","res://assets/maps/original_crossgate/building-surfaces.png",ROOT+"shapes.json"]:hashes[path]=FileAccess.get_sha256(path)
 for serial in [11140,11142,11143,11146]:
  var g:Dictionary=Art.data().graphics[str(serial)];var row:Dictionary=specs.graphics[str(serial)];assert(g.rgba_sha256==row.source_rgba_sha256 and g.origin==row.origin and g.footprint==row.footprint)
  var mesh:Mesh=Parts.build(g,row);var triangles=0;var edges={};assert(mesh.get_surface_count()==5 and mesh.get_meta("source_round_timber_count")==row.cut_centers.size())
  for slot in mesh.get_surface_count():
   var a=mesh.surface_get_arrays(slot);var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX];triangles+=points.size()/3
   for p:Vector3 in points:assert(p.is_finite())
   if slot==4:continue
   for i in range(0,points.size(),3):
    if(points[i+1]-points[i]).cross(points[i+2]-points[i]).length_squared()<.000000001:continue
    for j in 3:
     var a_=str(Vector3i((points[i+j]*10000.).round()));var b_=str(Vector3i((points[i+(j+1)%3]*10000.).round()));var key=a_+":"+b_ if a_<b_ else b_+":"+a_;edges[key]=edges.get(key,0)+1
  for count_ in edges.values():assert(count_%2==0,"Closed physical stone/log/lashing sections "+str(serial))
  var errors=[]
  for cut:Dictionary in mesh.get_meta("native_cut_centers"):
   var p:Vector3=cut.world_center;var pixel:Vector2=cut.native_pixel;var actual=Vector2(-float(g.origin[0])+(p.x+p.z)*32./3.,-float(g.origin[1])+(p.z-p.x)*8.-(p.y+float(mesh.get_meta("native_source_low_height")))/.045);var error=actual.distance_to(pixel);assert(error<.02,"Original stockade cut center on both source axes");errors.append(error)
  var inputs=hashes.duplicate();inputs[Art.ROOT+Art.data().pages[int(g.page)]]=FileAccess.get_sha256(Art.ROOT+Art.data().pages[int(g.page)])
  mesh.set_meta("source_inputs",inputs);mesh.set_meta("source_rgba_sha256",g.rgba_sha256);mesh.set_meta("native_ghana_stockade",serial)
  var path=ROOT+str(serial)+".res";assert(ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)==OK);var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
  for slot in mesh.get_surface_count():assert(var_to_bytes(saved.surface_get_arrays(slot))==var_to_bytes(mesh.surface_get_arrays(slot)),"Exact saved section arrays")
  records.append({"serial":serial,"triangles":triangles,"surfaces":5,"bounds":var_to_str(mesh.get_aabb()),"log_count":row.cut_centers.size(),"cut_xy_errors_pixels":errors,"closed_physical_slots":[0,1,2,3],"source_hashes":inputs,"resource_sha256":FileAccess.get_sha256(path)})
 var f=FileAccess.open(OUT+"preparation.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":30,"failures":0,"accepted11145arrays_and_material_values_exact":true,"assets":records,"source_hashes":hashes,"scope":"Four measured shapes: native identity, finite/closed physical geometry, cut-end projection, exact save/reload, and accepted11145preservation. Source11140back-depth inference is explicit; actual map review still required."},"  "));f.close();print("STOCKADE_SHAPES_PREPARED checks=30 failures=0");quit()
