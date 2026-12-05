extends RefCounted
const Ground=preload("res://scripts/forest/forest_sea_floor_material.gd")
const SOURCE={13268:preload("res://assets/maps/falan/undersea_stair_13268.png"),13269:preload("res://assets/maps/falan/undersea_stair_13269.png")}
static var shader:Shader
static var surfaces={}
static func surface(tread:bool)->ShaderMaterial:
 if surfaces.has(tread):return surfaces[tread]
 if shader==null:
  var code=Ground.FLOOR.code
  var source_wear=""" float source_wear=dot(textureLod(source_floor,UV,1.0).rgb,vec3(.2126,.7152,.0722));
 ALBEDO=stone_tint.rgb*(.78+wear*.72)*clamp(.78+source_wear*2.0,.78,1.12);"""
  assert(code.count(source_wear)==1,"Review floor shader changes before preparing source stair stone")
  shader=Shader.new();shader.code=code.replace(source_wear," ALBEDO=stone_tint.rgb*(.78+wear*.72);")
 var paint=ShaderMaterial.new();paint.shader=shader
 paint.set_shader_parameter("stone",Ground.STONE);paint.set_shader_parameter("source_floor",Ground.STONE)
 paint.set_shader_parameter("stone_tint",Color("557da5") if tread else Color("3b5b80"))
 surfaces[tread]=paint;return paint
static func parts(root:Node3D)->Array:
 var result=[]
 for stair in root.find_children("UnderseaStair_*","Node3D",true,false):
  var serial=int(stair.get_meta("blue_cg_serial"));assert(SOURCE.has(serial));var count=result.size()
  for node in stair.get_children():
   if not node is MeshInstance3D or not node.mesh is BoxMesh:continue
   var paint:Material=node.get_active_material(0)
   if not paint is ShaderMaterial:continue
   # The converted dark pit has no source texture and keeps its original material.
   if paint.shader==shader or paint.get_shader_parameter("base_texture")==SOURCE[serial]:result.append(node)
  assert(result.size()-count==(15 if serial==13269 else 10),"Review any new source stair surfaces before recoloring them")
 return result
static func apply(root:Node3D):
 for node in parts(root):
  # Existing stair-builder caps are .045–.12 high; side/riser boxes are .20+.
  node.material_override=surface(node.mesh.size.y<=.13)
