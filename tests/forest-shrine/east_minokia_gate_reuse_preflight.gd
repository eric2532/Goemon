extends SceneTree
const Gates=preload("res://scripts/forest/forest_east_il_gate_parts.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Canal Props/il-reuse-before.json"
func _initialize():run.call_deferred()
func run():
 var result={}
 for serial in [11077,11078]:
  var mesh=Gates.mesh(serial);var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256)
  for arrays:Array in mesh.get_meta("east_cpu_arrays"):hash_.update(var_to_bytes(arrays))
  result[str(serial)]={"geometry_sha256":hash_.finish().hex_encode(),"bounds":var_to_str(mesh.get_aabb()),"surfaces":mesh.get_surface_count()}
 if "--before"in OS.get_cmdline_user_args():
  var f=FileAccess.open(OUT,FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 else:
  var f=FileAccess.open(OUT.replace("before.json","after.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OUT))
  for key in result:
   if result[key].geometry_sha256!=prior[key].geometry_sha256 or result[key].bounds!=prior[key].bounds or int(result[key].surfaces)!=int(prior[key].surfaces):
    printerr("MINOKIA_GATE_REUSE_FAILED ",JSON.stringify(result));quit(1);return
 print("MINOKIA_GATE_REUSE_RESULT checks=2 failures=0 before=", "--before"in OS.get_cmdline_user_args());quit()
