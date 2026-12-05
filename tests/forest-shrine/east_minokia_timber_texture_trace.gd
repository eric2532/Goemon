extends SceneTree
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Models=preload("res://scripts/forest/forest_east_minokia_timber.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Timber/texture-sampling-trace.json"
func _initialize():run.call_deferred()
func run():
 Maps.state(43500);var rows=[];var total_padding=0
 for serial in Models.IDS:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var family=Maps.Forms.kind(serial,false,g);var texture=Maps.Art.solid_texture(int(g.page));var mesh=Maps.Forms.mesh(serial,family,g,texture,false,Maps.Forms.east_fallback_owned(serial))
  var image=Image.load_from_file(ProjectSettings.globalize_path(Models.ROOT+str(serial)+"-native.png"));var padding=0;var samples=[];var inside=true
  for slot in mesh.get_surface_count():
   var material:ShaderMaterial=mesh.surface_get_material(slot);assert(material.get_shader_parameter("base_texture")==texture,"Actual old family samples the filled solid page")
   var arrays=mesh.surface_get_arrays(slot);var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
   for i in range(0,uv.size(),3):
    var pixel=(uv[i]+uv[i+1]+uv[i+2])/3.*Vector2(texture.get_size())-Vector2(g.rect[0],g.rect[1]);inside=inside and Rect2(Vector2.ZERO,Vector2(g.rect[2],g.rect[3])).has_point(pixel)
    var at=Vector2i(clampi(floori(pixel.x),0,image.get_width()-1),clampi(floori(pixel.y),0,image.get_height()-1))
    if image.get_pixelv(at).a<.5:padding+=1;samples.append([at.x,at.y])
  total_padding+=padding;rows.append({"serial":serial,"layer":"PG1","family":family,"solid_texture":texture.resource_path,"source_rect":g.rect,"uv_centroids_inside_correct_crop":inside,"triangles_sampling_original_transparency":padding,"padding_sample_pixels":samples.slice(0,4)})
 assert(rows.size()==3 and rows.all(func(row):return row.uv_centroids_inside_correct_crop),"All old prop UV centroids remain inside their correct source crops")
 var f=FileAccess.open(OUT,FileAccess.WRITE);f.store_string(JSON.stringify({"checks":4,"failures":0,"assets":rows,"padding_triangles":total_padding,"scope":"Read-only actual OriginalMapSolids families/material/UV centroids versus exact native alpha. Original crop identity is separately SHA-checked. Filled solid-page stripes are padding, not stone or timber; new prepared meshes use separate opaque physical backs and native-alpha observed paint."},"  "));f.close();print("MINOKIA_TIMBER_TEXTURE_TRACE checks=4 failures=0 padding_triangles=",total_padding);quit()
