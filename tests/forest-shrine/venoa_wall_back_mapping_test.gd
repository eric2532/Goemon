extends SceneTree
const Current=preload("res://scripts/forest/forest_venoa_walls.gd")
const BASELINE="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/forest_venoa_walls-before.gd.txt"
func _initialize():
 create_timer(30).timeout.connect(func():printerr("VENOA_WALL_MAPPING_TIMEOUT");quit(1))
 run.call_deferred()
func run():
 var old=GDScript.new();old.source_code=FileAccess.get_file_as_string(BASELINE);assert(old.reload()==OK)
 var imported:Image=Current.Data.ATLAS.get_image();imported.convert(Image.FORMAT_RGBA8)
 var disk=Image.load_from_file("res://assets/maps/falan/venoa_walls.png");disk.convert(Image.FORMAT_RGBA8)
 var before_bad=0;var after_bad=0;var changed=0
 for serial in Current.Data.FORMS:
  var rect=Rect2i(Current.Data.FORMS[serial][0])
  assert(imported.get_region(rect).get_data()==disk.get_region(rect).get_data(),"Imported wall pixels match their generated source crop")
  var original:Mesh=old.prepare(serial);var fixed:Mesh=Current.prepare(serial)
  assert(original.get_aabb()==fixed.get_aabb(),"Wall footprint/height remain exact")
  var a:Array=original.surface_get_arrays(0);var b:Array=fixed.surface_get_arrays(0)
  for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_INDEX]:assert(var_to_bytes(a[slot])==var_to_bytes(b[slot]),"Wall geometry and normals remain exact")
  var old_uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var uv:PackedVector2Array=b[Mesh.ARRAY_TEX_UV]
  for face in Current.Data.FORMS[serial][2].size():
   for span in 16:
    var start=face*396+span*24
    for pair in [[5,6],[2,7],[1,8],[0,11]]:
     if old_uv[start+pair[0]].distance_to(old_uv[start+pair[1]])>.00001:before_bad+=1
     if uv[start+pair[0]].distance_to(uv[start+pair[1]])>.00001:after_bad+=1
    for j in 6:assert(old_uv[start+j]==uv[start+j],"The recorded front paint stays exact")
  for i in uv.size():
   if not old_uv[i].is_equal_approx(uv[i]):changed+=1
 print("VENOA_WALL_BACK_MAPPING before_mismatches=",before_bad," after_mismatches=",after_bad," changed_uv_vertices=",changed)
 assert(before_bad>0,"The test reproduces the original back-face projection error")
 assert(after_bad==0,"Rear wall paint must map to the same front-plane station")
 quit()
