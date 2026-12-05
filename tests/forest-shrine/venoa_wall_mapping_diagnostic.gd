extends SceneTree
const W=preload("res://scripts/forest/forest_venoa_walls.gd")
func _initialize():
 run.call_deferred()
func run():
 var texture:Image=W.Data.ATLAS.get_image();texture.convert(Image.FORMAT_RGBA8)
 var file=Image.load_from_file("res://assets/maps/falan/venoa_walls.png");file.convert(Image.FORMAT_RGBA8)
 print("VENOA_TEXTURE_EQUAL ",texture.get_data()==file.get_data()," size=",texture.get_size())
 for serial in W.Data.FORMS:
  var m:Mesh=W.prepare(serial);var arrays=m.surface_get_arrays(0);var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var rect:Rect2=W.Data.FORMS[serial][0]
  print("VENOA_IMPORTED_CROP_EQUAL ",serial," ",texture.get_region(Rect2i(rect)).get_data()==file.get_region(Rect2i(rect)).get_data())
  var outside=0;var black=0;var alpha=0
  for p:Vector2 in uv:
   var pixel=p*Vector2(texture.get_size())
   if not rect.grow(.01).has_point(pixel):outside+=1
   var color=texture.get_pixelv(Vector2i(pixel))
   if color.r+color.g+color.b<.05:black+=1
   if color.a<.5:alpha+=1
  print("VENOA_UV ",serial," vertices=",uv.size()," outside_rect=",outside," black=",black," transparent=",alpha)
 quit()
