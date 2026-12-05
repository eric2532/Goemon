extends SceneTree
const Current=preload("res://scripts/forest/forest_venoa_buildings.gd")
func _initialize():
 create_timer(90).timeout.connect(func():printerr("VENOA_EAVE_JUNCTION_TIMEOUT");quit(1))
 run.call_deferred()
func run():
 var before=GDScript.new();before.source_code=FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Eave Junction/forest_venoa_buildings-before.gd.txt");assert(before.reload()==OK)
 var unchanged=0
 for serial in Current.Data.FORMS:
  var a:Mesh=before.prepare(serial);var b:Mesh=Current.prepare(serial)
  assert(a.get_aabb()==b.get_aabb(),"All six original building bounds stay exact")
  for key in ["native_foundation","native_roof_profile","native_roof_points","native_roof_rear","native_roof_quads","native_origin"]:assert(var_to_bytes(a.get_meta(key))==var_to_bytes(b.get_meta(key)),"Source floor and roof stations stay exact")
  if serial!=11284:
   assert(a.get_surface_count()==b.get_surface_count())
   for part in a.get_surface_count():assert(var_to_bytes(a.surface_get_arrays(part))==var_to_bytes(b.surface_get_arrays(part)),"Unreviewed village forms remain byte-identical")
   unchanged+=1;continue
  var eaves:Array=b.get_meta("native_eave_surface");var tops:Array=b.get_meta("native_body_tops");var row:Dictionary=Current.Data.FORMS[serial]
  assert(eaves.size()==4 and tops.size()==4)
  var plane_normal:Vector3=(eaves[1]-eaves[0]).cross(eaves[2]-eaves[0]).normalized()
  for p:Vector3 in eaves:assert(absf((p-eaves[0]).dot(plane_normal))<.00001,"All four measured eaves share the source-derived underside plane")
  var heights=[];var origin=Current.v(row.origin);var floor=[]
  for pixel in row.floor:floor.append(Current.Proportions.native_coastal_frame()*Current.at_height(Current.v(pixel),0,origin))
  floor.append(floor[0]+floor[2]-floor[1])
  for i in 4:
   assert(absf((tops[i]-eaves[0]).dot(plane_normal))<.00001,"Wall tops meet the roof underside without a cover band")
   assert(Vector2(tops[i].x,tops[i].z).distance_to(Vector2(floor[i].x,floor[i].z))<.00001,"Original wall footprints stay exact")
   heights.append(tops[i].y)
  assert(heights.max()-heights.min()>1.,"The source's unequal eaves are retained")
  print("VENOA_EAVE_JUNCTION tops=",tops," eaves=",eaves)
 print("VENOA_EAVE_JUNCTION_PASS variants=6 bounds_exact=6 roof_stations_exact=6 untouched_meshes=",unchanged)
 quit()
