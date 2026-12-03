extends RefCounted
## Source-painted blue variant of the measured gold mesh; immutable geometry is shared.
const Gold=preload("res://scripts/forest/forest_east_stilt_compounds.gd")
const East=Gold.East
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const ROOT="res://assets/maps/falan/east_region/blue_stilt_study/"
const FRONT=preload("res://assets/maps/falan/east_region/blue_stilt_study/1233286-front.png")
const SURFACES=preload("res://assets/maps/falan/east_region/blue_stilt_study/1233286-surfaces.png")
const GOLD_FRONT=preload("res://assets/maps/falan/east_region/stilt_compounds/1233284-front.png")
static var prepared:Mesh
static func data()->Dictionary:
 var row:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return {"graphics":{"1233286":row},"inferred":row.limits}
static func mesh(_serial:int=1233286)->Mesh:
 if prepared!=null:return prepared
 var original=Gold.mesh(1233284);var result=ArrayMesh.new();var retained=[];var paints={}
 for surface in original.get_surface_count():
  var arrays:Array=original.get_meta("east_cpu_arrays")[surface].duplicate(true);var source_paint:ShaderMaterial=original.surface_get_material(surface);var paint:ShaderMaterial=source_paint
  if source_paint.get_shader_parameter("base_texture")==GOLD_FRONT:
   var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
   for index in uvs.size():uvs[index]=(uvs[index]*Vector2(GOLD_FRONT.get_size())+Vector2(0,1))/Vector2(FRONT.get_size())
   arrays[Mesh.ARRAY_TEX_UV]=uvs;paint=Source.material(FRONT)
  elif source_paint.get_shader_parameter("base_texture")==Gold.COTTAGE_SURFACES:
   var key=source_paint.get_instance_id()
   if not paints.has(key):paints[key]=source_paint.duplicate();paints[key].set_shader_parameter("base_texture",SURFACES)
   paint=paints[key]
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);result.surface_set_material(surface,paint);retained.append(arrays)
 result.set_meta("east_cpu_arrays",retained);result.set_meta("source_graphic",1233286);result.set_meta("source_cell",Vector2i(125,101));result.set_meta("shared_gold_geometry",true);result.set_meta("owner_y_conversions",1);prepared=result
 return prepared
