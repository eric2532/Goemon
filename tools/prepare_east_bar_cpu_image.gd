extends SceneTree
## Offline exact BAR pixels; the runtime consumer can load Image without GPU readback.
const CATALOG="res://assets/maps/original_crossgate/east/catalog.json"
const SOURCE="res://assets/maps/original_crossgate/east/atlas-16.png"
const OUTPUT="res://assets/maps/falan/east_region/native_signs/1233156-source.res"
const GRAPHIC=1233156
const RECT=Rect2i(590,1604,64,145)
const RGBA="6b766b803bda44856e4f1b8226670edc0a2322f4d33df621335d642099ded1d2"
func _initialize():run.call_deferred()
func digest(bytes:PackedByteArray)->String:
 var context=HashingContext.new();context.start(HashingContext.HASH_SHA256);context.update(bytes);return context.finish().hex_encode()
func run():
 var shop="--shop"in OS.get_cmdline_user_args()
 var hospital="--hospital"in OS.get_cmdline_user_args()
 var graphic_id=1233168 if shop else 1233167 if hospital else GRAPHIC
 var source_rect=Rect2i(1046,1604,60,143)if shop else Rect2i(982,1604,60,144)if hospital else RECT
 var source_rgba="02b6b48e8a6f78852da3fc5fe2b2b8962078bc7fc9d7d1b2a34c7588112d06c4"if shop else"3e56e1355db8b14d2aab119b61945c998b5895bfafee0ea2d9dc9b6b059fcd90"if hospital else RGBA
 var source_origin=Vector2(-15,-128)if shop else Vector2(-44,-129)if hospital else Vector2(-46,-130)
 var output="res://assets/maps/falan/east_region/native_signs/%d-source.res"%graphic_id
 var catalog_sha=FileAccess.get_sha256(CATALOG);var source_sha=FileAccess.get_sha256(SOURCE)
 var catalog:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CATALOG));var graphic:Dictionary=catalog.graphics[str(graphic_id)]
 assert(graphic.rgba_sha256==source_rgba and Vector2(graphic.origin[0],graphic.origin[1])==source_origin and Vector2(graphic.footprint[0],graphic.footprint[1])==Vector2.ONE and int(graphic.ground)==0,"Retain the exact original BAR source drawing and foot")
 assert(Rect2i(graphic.rect[0],graphic.rect[1],graphic.rect[2],graphic.rect[3])==source_rect and catalog.pages[int(graphic.page)]=="east/atlas-16.png","Retain the exact original BAR source atlas and crop")
 var page=Image.load_from_file(ProjectSettings.globalize_path(SOURCE));assert(page!=null and not page.is_empty(),"Read original PNG directly on CPU")
 page.convert(Image.FORMAT_RGBA8);var image=page.get_region(source_rect)
 assert(image.get_size()==source_rect.size and digest(image.get_data())==source_rgba,"CPU crop must equal every original native RGBA byte")
 var metadata={"source_graphic":graphic_id,"source_page":SOURCE,"source_png_sha256":source_sha,"source_catalog_sha256":catalog_sha,"source_rect":source_rect,"source_origin":Vector2i(source_origin),"source_footprint":Vector2i.ONE,"rgba_sha256":source_rgba}
 for key in metadata:image.set_meta(key,metadata[key])
 var checking="--check"in OS.get_cmdline_user_args()
 if not checking:
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
  var previous:Image=ResourceLoader.load(output,"",ResourceLoader.CACHE_MODE_IGNORE)if FileAccess.file_exists(output)else null
  var current=previous!=null and previous.get_data()==image.get_data()
  if current:
   for key in metadata:current=current and previous.get_meta(key)==metadata[key]
  if not current:assert(ResourceSaver.save(image,output,ResourceSaver.FLAG_COMPRESS)==OK,"Save authoritative BAR CPU Image resource")
 var saved:Image=ResourceLoader.load(output,"",ResourceLoader.CACHE_MODE_IGNORE)
 assert(saved!=null and saved.get_size()==source_rect.size and saved.get_format()==Image.FORMAT_RGBA8 and not saved.has_mipmaps(),"Prepared BAR resource remains its native-sized RGBA Image")
 assert(saved.get_data()==image.get_data()and digest(saved.get_data())==source_rgba,"Readback CPU bytes must remain exactly equal to the native alpha-atlas crop")
 for key in metadata:assert(saved.get_meta(key)==metadata[key],"Preserve exact BAR Image provenance: "+key)
 assert(FileAccess.get_sha256(CATALOG)==catalog_sha and FileAccess.get_sha256(SOURCE)==source_sha,"Original catalog and atlas remain unchanged")
 print("EAST_BAR_CPU_IMAGE ","CHECK"if checking else"PREPARED"," ",JSON.stringify({"resource":output,"resource_sha256":FileAccess.get_sha256(output),"source_png_sha256":source_sha,"source_catalog_sha256":catalog_sha,"source_graphic":graphic_id,"source_rect":[source_rect.position.x,source_rect.position.y,source_rect.size.x,source_rect.size.y],"rgba_sha256":source_rgba,"cpu_rgba_bytes":saved.get_data().size(),"scope":"Standalone source Image preparation only; no Game, GPU texture load/readback, shared owner edit or runtime activation."}))
 quit()
