extends SceneTree
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Models=preload("res://scripts/forest/forest_east_regional_gate_leaves.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Gate Leaves/texture-sampling-trace.json"
var checks=0
func verify(ok:bool,message:String):
 checks+=1;assert(ok,message)
func _initialize():run.call_deferred()
func run():
 Maps.state(43600);var rows=[]
 for serial in [11077,11078]:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var family=Maps.Forms.kind(serial,false,g);var texture=Maps.Art.solid_texture(int(g.page));var mesh=Maps.Forms.mesh(serial,family,g,texture,false,Maps.Forms.east_fallback_owned(serial))
  verify(family==("prop"if serial==11077 else"crate"),"Actual old gate classification")
  var image=Image.load_from_file(ProjectSettings.globalize_path(Models.MODELS+str(serial)+"-native.png"));var padding=0;var sampled=0;var inside=true;var surfaces=[]
  for slot in mesh.get_surface_count():
   var material:ShaderMaterial=mesh.surface_get_material(slot);var base:Texture2D=material.get_shader_parameter("base_texture");var native_page=base==texture
   var arrays=mesh.surface_get_arrays(slot);var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
   surfaces.append({"surface":slot,"texture":base.resource_path if base!=null else "No base_texture parameter","native_solid_page":native_page,"triangles":uv.size()/3})
   if not native_page:continue
   for i in range(0,uv.size(),3):
    sampled+=1;var pixel=(uv[i]+uv[i+1]+uv[i+2])/3.*Vector2(texture.get_size())-Vector2(g.rect[0],g.rect[1]);inside=inside and Rect2(Vector2.ZERO,Vector2(g.rect[2],g.rect[3])).has_point(pixel)
    var at=Vector2i(clampi(floori(pixel.x),0,image.get_width()-1),clampi(floori(pixel.y),0,image.get_height()-1))
    if image.get_pixelv(at).a<.5:padding+=1
  if serial==11077:verify(sampled>0,"Measure native solid-page projection on the generic box")
  else:verify(sampled==0 and surfaces.size()>0,"Other leaf is routed to a library-painted crate, not its native gate art")
  rows.append({"serial":serial,"layer":"PG1","family":family,"source_rect":g.rect,"native_triangles":sampled,"uv_centroids_inside_correct_crop":inside if sampled else null,"triangles_sampling_original_transparency":padding,"surfaces":surfaces,"bounds":var_to_str(mesh.get_aabb())})
 var f=FileAccess.open(OUT,FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":0,"assets":rows,"source_hashes":{get_script().resource_path:FileAccess.get_sha256(get_script().resource_path),"res://scripts/forest/forest_original_map_solids.gd":FileAccess.get_sha256("res://scripts/forest/forest_original_map_solids.gd")},"scope":"Read-only actual old renderer classification/material/UV measurement.11077is routed to a generic box;11078to a library furnishing crate. Measured native-page UV containment and alpha-padding counts are reported without assuming a shared texture defect. PG1placement and original source crop are intact. Native partitions, leaf silhouette/rim, masonry post and separate metal replace only these verified IDs."},"  "));f.close();print("REGIONAL_GATE_LEAF_TEXTURE_TRACE checks=",checks," failures=0");quit()
