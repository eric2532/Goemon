extends SceneTree
const Owner=preload("res://scripts/forest/forest_ruby_region_art.gd")
const Finish=preload("res://scripts/forest/forest_venoa_cliff_material.gd")
const FIELDS=["base_color","surface_kind","use_base_texture","base_texture","original_palette","alpha_cutout","falan_source_projection","falan_source_restore_uv","falan_source_frame","falan_source_texture","falan_source_mask","falan_source_rect","falan_source_paint","falan_source_contour","falan_source_local","falan_source_fallback"]
func _initialize():
 create_timer(90).timeout.connect(func():printerr("VENOA_CLIFF_MATERIAL_TIMEOUT");quit(1))
 run.call_deferred()
func run():
 Owner.caves=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/black_prayer/region-cave-walls.json"))
 var changed=0
 for serial in [12537,13000,13001,13021]:
  var mesh:Mesh=Owner.cave_mesh(serial);var original:ShaderMaterial=mesh.surface_get_material(0);var original_code=original.shader.code;var geometry=var_to_bytes(mesh.surface_get_arrays(0))
  var finish:ShaderMaterial=Finish.material(original,serial>=13000,serial>=13000)
  assert(finish==Finish.material(original,serial>=13000,serial>=13000),"Prepared materials are shared by the existing setup owner")
  for field in FIELDS:
   if original.get_shader_parameter(field)!=finish.get_shader_parameter(field):
    print("VENOA_CLIFF_PARAM_CHANGED ",serial," ",field," before=",original.get_shader_parameter(field)," after=",finish.get_shader_parameter(field));changed+=1
  assert(mesh.surface_get_material(0)==original and original.shader.code==original_code,"The native mesh material and shared shader remain untouched")
  assert(var_to_bytes(mesh.surface_get_arrays(0))==geometry,"The finish preserves every native vertex, normal, UV and index")
  assert(finish.get_shader_parameter("inferred_cold")==bool(serial>=13000),"Undersea and outdoor finishes retain separate palettes")
 print("VENOA_CLIFF_MATERIAL_FIELDS changed=",changed)
 assert(changed==0,"All native source projection/paint parameters must survive the owned shader change")
 quit()
