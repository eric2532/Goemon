extends "res://scripts/forest/forest_wind_meadow_terrain.gd"
## Original East Gate hills with shared Cross Gate trees and open routes through the forest.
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
 var rng=RandomNumberGenerator.new();rng.seed=1005810088
 var occupied={};var families=["woodland","evergreen","silverleaf"]
 for z in range(-18,19,2):
  for x in range(-18,19,2):
   var cell=Vector2i(x+rng.randi_range(-1,1),z+rng.randi_range(-1,1));var point=Vector2(cell)*6.
   if not BOUNDS.grow(-9).has_point(point) or point.length()<18 or absf(point.x)<9 or absf(point.y)<9:continue
   var crowded=false
   for dz in range(-1,2):
    for dx in range(-1,2):
     if dx*dx+dz*dz<=1 and occupied.has(cell+Vector2i(dx,dz)):crowded=true
   if crowded:continue
   occupied[cell]=true
   props.append({"kind":families[props.size()%3],"x":cell.x,"z":cell.y,"scale":rng.randf_range(.85,1.2),"rotation":rng.randi_range(0,23)*15})
 return {"title":"East Gate Survival","terrain_source":"wind_meadow","terrain_detail":ID,"trees":[],"props":props,"buildings":[],"roads":[],"portals":[],"deposits":[],"ramparts":[]}
static func paint(ground:ShaderMaterial):
 var art=preload("res://scripts/forest/forest_freyja_art.gd")
 var frame=Road.Regions.frame("east_gate")*Transform2D(0.,CENTER)
 ground.set_shader_parameter("use_freyja_surface",true)
 ground.set_shader_parameter("freyja_frame",Vector4(frame.origin.x,frame.origin.y,frame.x.x,frame.x.y))
 ground.set_shader_parameter("freyja_grass_tile",Vector4(0,2./255.,0,1))
 ground.set_shader_parameter("freyja_ground_index",preload("res://assets/maps/falan/freyja_ground_index.png"))
 ground.set_shader_parameter("freyja_ground_atlas",art.ground_tiles(preload("res://assets/maps/falan/freyja_ground_atlas.png")))
