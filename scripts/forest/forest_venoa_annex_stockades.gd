extends RefCounted
## Reuse the matching prepared native wall sections only in the original sea guard annex.
const Models=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const Paint=preload("res://scripts/forest/forest_coastal_mesh.gd")
const IDS=[11143,11146]
const SOURCE={11143:"6da3acaa42205bb3e519b088cdba56ba8a1920ae1e70e27b1c77cb5525709007",11146:"7f706f50bf985f2a9303f2fa94cc91b5e0ddee22de6e2d4586173d96f73cd398"}
static var meshes={}
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial in IDS and g.rgba_sha256==SOURCE[serial],"Review changed original annex artwork before reusing its wall")
 var native:Dictionary=Art.data().graphics[str(serial)]
 assert(g.origin==native.origin and g.footprint==native.footprint and g.rect.slice(2)==native.rect.slice(2),"Matching native wall frame")
 if meshes.has(serial):return meshes[serial]
 var raw:Mesh=Models.mesh(native,serial)
 var atlas:Texture2D=load("res://assets/maps/falan/black_prayer/undersea-annex.png")
 var mask:Texture2D=load("res://assets/maps/falan/black_prayer/undersea-annex-mask.png")
 var rect=Rect2i(g.rect[0],g.rect[1],g.rect[2],g.rect[3]);var image=atlas.get_image().get_region(rect);var alpha=mask.get_image().get_region(rect)
 for y in rect.size.y:
  for x in rect.size.x:
   var color=image.get_pixel(x,y);color.a=alpha.get_pixel(x,y).r;image.set_pixel(x,y,color)
 image.generate_mipmaps()
 var palette=Paint.material(ImageTexture.create_from_image(image));var result=ArrayMesh.new()
 var original:Texture2D=load(Art.ROOT+Art.data().pages[int(native.page)])
 for slot in raw.get_surface_count():
  var arrays=raw.surface_get_arrays(slot)
  if slot in [0,4]:
   var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
   for i in uv.size():uv[i]=(uv[i]*original.get_size()-Vector2(native.rect[0],native.rect[1]))/Vector2(rect.size)
   arrays[Mesh.ARRAY_TEX_UV]=uv
  result.add_surface_from_arrays(raw.surface_get_primitive_type(slot),arrays)
  result.surface_set_material(slot,palette if slot in [0,4] else raw.surface_get_material(slot))
 for key in raw.get_meta_list():result.set_meta(key,raw.get_meta(key))
 result.set_meta("annex_stockade_palette",serial);meshes[serial]=result
 # Only source-facing UVs change to the identical silhouette's cave palette.
 # Rounded bark, endgrain, ropes and unseen masonry retain existing part materials.
 # No second fit: this master already uses the original-owner .045m/pixel frame.
 return result
