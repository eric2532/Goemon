extends RefCounted
const STONE=preload("res://assets/maps/falan/venoa_scenery/cliff_stone.png")
const FLOOR=preload("res://scripts/forest/forest_sea_floor.gdshader")
static func material(original:ShaderMaterial)->ShaderMaterial:
 var atlas:Texture2D=original.get_shader_parameter("base_texture")
 assert(atlas==preload("res://assets/maps/falan/undersea_floor_atlas.png"))
 var paint=ShaderMaterial.new();paint.shader=FLOOR
 paint.set_shader_parameter("source_floor",atlas);paint.set_shader_parameter("stone",STONE)
 paint.set_shader_parameter("stone_tint",Color("3e5f89"))
 return paint
