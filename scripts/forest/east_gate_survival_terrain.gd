extends "res://scripts/forest/forest_wind_meadow_terrain.gd"
## A forest patch from the East Gate, with wide cardinal approaches cleared for combat.
const ID="east_gate_survival"
const CENTER=Vector2(-90,300)
const BOUNDS=Rect2(-120,-120,240,240)
const Road=preload("res://scripts/forest/forest_east_road.gd")
static var survival_field:Resource
func uses_baked_geometry()->bool:return false
func uses_baked_apron()->bool:return false
func terrain_field()->Resource:
 if survival_field!=null:return survival_field
 var source=Road.field();var side:int=source.get_meta("width");var old:PackedFloat32Array=source.get_meta("heights")
 var values=PackedFloat32Array();values.resize(161*161)
 var covered=PackedByteArray();covered.resize(values.size())
 for z in 161:
  for x in 161:
   var point=Vector2(x*3-240,z*3-240)
   var pixel=Vector2i(((point+CENTER-Road.ORIGIN)/3.).round())
   var height=old[clampi(pixel.y,0,side-1)*side+clampi(pixel.x,0,side-1)]
   # Retain the forest's gentle hills; keep the combat center and all four lanes continuous.
   if point.length()<32 or absf(point.x)<18 or absf(point.y)<18:height=6.
   values[z*161+x]=maxf(5.,height)
   covered[z*161+x]=int(BOUNDS.grow(6).has_point(point))
 var bridges=PackedByteArray();bridges.resize(values.size())
 survival_field=Resource.new()
 for row in [["width",161],["spacing",3.],["heights",values],["covered",covered],["bridges",bridges]]:survival_field.set_meta(row[0],row[1])
 return survival_field
static func layout()->Dictionary:
 var props=[]
 var scenery=preload("res://scripts/forest/forest_scenery.gd")
 for row in preload("res://assets/maps/falan/gate_exterior_data.gd").EXTERIORS.east_gate.trees:
  var point:Vector2=row[1]-CENTER
  if not BOUNDS.grow(-9).has_point(point) or point.length()<39 or absf(point.x)<25 or absf(point.y)<25:continue
  if not scenery.is_tree(row[0]):continue
  props.append({"kind":row[0],"x":point.x/6.,"z":point.y/6.,"scale":row[2],"rotation":row[3]})
 return {"title":"East Gate Survival","terrain_source":"wind_meadow","terrain_detail":ID,"trees":[],"props":props,"buildings":[],"roads":[],"portals":[],"deposits":[],"ramparts":[]}
static func paint(ground:ShaderMaterial):
 var art=preload("res://scripts/forest/forest_freyja_art.gd")
 var frame=Road.Regions.frame("east_gate")*Transform2D(0.,CENTER)
 ground.set_shader_parameter("use_freyja_surface",true)
 ground.set_shader_parameter("freyja_frame",Vector4(frame.origin.x,frame.origin.y,frame.x.x,frame.x.y))
 ground.set_shader_parameter("freyja_grass_tile",Vector4(0,2./255.,0,1))
 ground.set_shader_parameter("freyja_ground_index",preload("res://assets/maps/falan/freyja_ground_index.png"))
 ground.set_shader_parameter("freyja_ground_atlas",art.ground_tiles(preload("res://assets/maps/falan/freyja_ground_atlas.png")))
