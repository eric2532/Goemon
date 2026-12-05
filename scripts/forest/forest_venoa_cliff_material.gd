extends RefCounted
## Owned stone finishes retain native meshes and source files; caves replace stretched paint.
const STONE=preload("res://assets/maps/falan/venoa_scenery/cliff_stone.png")
const MOSS=preload("res://assets/maps/falan/venoa_scenery/cliff_moss.png")
static var shaders={}
static var materials={}
static func ceiling(original:ShaderMaterial)->ShaderMaterial:
 assert(original.get_shader_parameter("is_roof")==true)
 var paint:ShaderMaterial=original.duplicate()
 paint.set_shader_parameter("rock_family",-1)
 paint.set_shader_parameter("rock",STONE)
 paint.set_shader_parameter("original_palette",false)
 paint.set_shader_parameter("route_tint",Vector3(.28,.38,.42))
 paint.set_shader_parameter("route_finish",.48)
 return paint
const ROCK_CODE="""
uniform sampler2D inferred_stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D inferred_moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 inferred_tint : source_color = vec4(.55,.50,.40,1.0);
uniform bool inferred_cold = false;
vec4 inferred_rock_paint(vec3 p,vec3 normal){
 vec3 n=normalize(normal);vec3 weights=pow(abs(n),vec3(4.0));weights/=max(dot(weights,vec3(1.0)),.0001);
 vec3 grain=texture(inferred_stone,p.zy*.45).rgb*weights.x+texture(inferred_stone,p.xz*.45).rgb*weights.y+texture(inferred_stone,p.xy*.45).rgb*weights.z;
 float wear=dot(grain,vec3(.2126,.7152,.0722));
 vec3 rock=inferred_tint.rgb*(.60+.90*pow(max(wear,0.0),.60));
 if(!inferred_cold){
  vec3 moss=texture(inferred_moss,p.xz*.45).rgb;
  rock=mix(rock,moss,pow(max(n.y,0.0),2.0)*.7);
 }
 return vec4(rock,1.0);
}
"""
static func material(original:ShaderMaterial,cold:bool,whole_stone:bool=false)->ShaderMaterial:
 var key=[original,cold,whole_stone]
 if materials.has(key):return materials[key]
 assert(original.get_shader_parameter("falan_source_projection")==true and original.get_shader_parameter("falan_source_restore_uv")==false,"Only reviewed native cliff materials use this finish")
 var shader_key=[original.shader,whole_stone]
 if not shaders.has(shader_key):
  var code:String=original.shader.code
  var fallback=""" if(falan_source_projection){
  if(source_front)tex=source_valid ? texture(falan_source_texture,source_uv) : (falan_source_visibility && falan_source_restore_uv ? tex : falan_source_fallback);
  else if(!falan_source_restore_uv)tex=falan_source_fallback;
 }"""
  assert(code.count(fallback)==1,"Review native projection changes before rebuilding the owned rock shader")
  code=code.replace("void vertex(){",ROCK_CODE+"\nvoid vertex(){")
  code=code.replace(fallback,""" bool inferred_rock_face=falan_source_projection && (!source_front || !source_valid);
 if(falan_source_projection){
  tex=inferred_rock_face ? inferred_rock_paint(world_point,world_normal) : texture(falan_source_texture,source_uv);
 }""")
  if whole_stone:code=code.replace("bool inferred_rock_face=falan_source_projection && (!source_front || !source_valid);","bool inferred_rock_face=falan_source_projection;")
  for needle in ["ALBEDO=original_palette ?","EMISSION=original_palette ?","if(original_palette)EMISSION="]:
   assert(code.count(needle)==1)
   code=code.replace(needle,needle.replace("original_palette","(original_palette && !inferred_rock_face)"))
  var shader=Shader.new();shader.code=code;shaders[shader_key]=shader
 # Rebinding a duplicate lost rendered source paint despite equal CPU parameters.
 var paint=ShaderMaterial.new();paint.shader=shaders[shader_key]
 for uniform in original.shader.get_shader_uniform_list():
  var value=original.get_shader_parameter(uniform.name)
  if value!=null:paint.set_shader_parameter(uniform.name,value)
 paint.set_shader_parameter("inferred_stone",STONE);paint.set_shader_parameter("inferred_moss",MOSS);paint.set_shader_parameter("inferred_cold",cold)
 var tint=Color("8c8067")
 if cold:
  tint=original.get_shader_parameter("falan_source_fallback");tint=tint.lightened(.18)
 paint.set_shader_parameter("inferred_tint",tint)
 materials[key]=paint
 return paint
