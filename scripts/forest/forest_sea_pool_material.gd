extends RefCounted
const Ground=preload("res://scripts/forest/forest_sea_floor_material.gd")
const Pool=preload("res://scripts/forest/forest_cave_pool.gdshader")
static var shader:Shader
static var bank_shader:Shader
static func water(original:ShaderMaterial)->ShaderMaterial:
 assert(original.shader==Pool and original.get_shader_parameter("floor_atlas")==preload("res://assets/maps/falan/undersea_floor_atlas.png"))
 if shader==null:
  var needle="vec3 original=texture(floor_atlas,UV).rgb;"
  assert(Pool.code.count(needle)==1)
  shader=Shader.new();shader.code=Pool.code.replace(needle,"""vec3 source_water=texture(floor_atlas,UV).rgb;
 float source_wear=dot(sqrt(source_water),vec3(.2126,.7152,.0722));
 vec3 original=mix(vec3(.010,.035,.110),vec3(.035,.140,.230),clamp(source_wear*2.0,0.0,1.0));""").replace("ROUGHNESS=.31;","ROUGHNESS=.55;").replace("SPECULAR=original_palette ? 0.0 : .47;","SPECULAR=.18;")
 var paint=ShaderMaterial.new();paint.shader=shader
 paint.set_shader_parameter("floor_atlas",original.get_shader_parameter("floor_atlas"));paint.set_shader_parameter("original_palette",false)
 return paint
static func shore(original:ShaderMaterial)->ShaderMaterial:
 return Ground.material(original)
static func bank(original:ShaderMaterial)->ShaderMaterial:
 var atlas:Texture2D=original.get_shader_parameter("base_texture")
 assert(atlas in [preload("res://assets/maps/falan/undersea_props.png"),preload("res://assets/maps/falan/undersea_shore_faces.png")])
 if bank_shader==null:
  var code=Ground.FLOOR.code.replace("filter_linear_mipmap, repeat_disable","filter_linear_mipmap_anisotropic, repeat_enable")
  var needle=""" float source_wear=dot(textureLod(source_floor,UV,1.0).rgb,vec3(.2126,.7152,.0722));
 ALBEDO=stone_tint.rgb*(.78+wear*.72)*clamp(.78+source_wear*2.0,.78,1.12);"""
  assert(code.count(needle)==1)
  code=code.replace(needle,""" vec4 source=texture(source_floor,UV);
 if(source.a<.5)discard;
 // The original shore art has saturated blue water beside grey-blue stone.
 float wet=smoothstep(.70,.90,(source.b-max(source.r,source.g))/max(source.b,.001));
 float tone=dot(sqrt(source.rgb),vec3(.2126,.7152,.0722));
 vec3 water=mix(vec3(.010,.035,.110),vec3(.035,.140,.230),clamp(tone*2.0,0.0,1.0));
 float broad=sin(stone_point.x*1.7+stone_point.z*.67+TIME*.78);
 float fine=sin(stone_point.z*2.1-stone_point.x*.86-TIME*.97);
 float glint=smoothstep(.67,1.0,broad*.63+fine*.37);
 water=water*(.86+broad*.10+fine*.07)+vec3(.018,.051,.071)*glint;
 ALBEDO=mix(stone_tint.rgb*(.78+wear*.72),water,wet);
 EMISSION=water*.12*wet;""")
  code=code.replace("float relief=wear*.035;","float relief=wear*.035*(1.0-wet);").replace("ROUGHNESS=.94;SPECULAR=.16;","ROUGHNESS=mix(.94,.55,wet);SPECULAR=.16;")
  bank_shader=Shader.new();bank_shader.code=code
 var paint=ShaderMaterial.new();paint.shader=bank_shader
 paint.set_shader_parameter("source_floor",atlas);paint.set_shader_parameter("stone",Ground.STONE);paint.set_shader_parameter("stone_tint",Color("3e5f89"))
 return paint
static func apply(root:Node3D):
 for node in root.find_children("*","MeshInstance3D",true,false):
  if node.name=="ArchivedCavePools":node.material_override=water(node.get_active_material(0))
  elif node.name=="CavePoolShore":node.material_override=shore(node.get_active_material(0))
  elif node.name in ["CaveBankStones","ArchivedUnderseaShoreCliffs"]:node.material_override=bank(node.get_active_material(0))
