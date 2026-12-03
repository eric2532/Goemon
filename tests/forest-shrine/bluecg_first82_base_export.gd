extends SceneTree
const Dimensions=preload("res://scripts/forest/crowd/pet_dimensions.gd")
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/first82-base-profiles.json"
func _initialize():
 var previous=JSON.parse_string(FileAccess.get_file_as_string(OUT));var records={};var failures=0
 for skin in 82:
  var key=Pets.key(skin);var box=Dimensions.companion_body(skin);var factor=Dimensions.companion_scale(skin)
  var body=[box.position.x,box.position.y,box.position.z,box.end.x,box.end.y,box.end.z]
  if not is_equal_approx(float(previous[key].visual_scale),factor):failures+=1
  for axis in 6:
   if not is_equal_approx(float(previous[key].body[axis]),body[axis]):failures+=1
  var native=PackedFloat32Array([factor])
  records[key]={"skin":skin,"visual_scale":factor,"body":body,"native_factor":native[0],"basis":"Exact current Dimensions existing authored baseline; original BlueCG world size remains provisional."}
 FileAccess.open(OUT,FileAccess.WRITE).store_string(JSON.stringify(records,"  "))
 print("BLUECG_FIRST82_BASE_EXPORT checks=574 failures=",failures)
 quit(1 if failures else 0)
