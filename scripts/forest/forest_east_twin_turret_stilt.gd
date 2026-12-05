extends RefCounted
## One complete native compound: reused main house and source-specific stacked flower turrets.
const Red=preload("res://scripts/forest/forest_east_red_stilt_compound.gd")
const Green=preload("res://scripts/forest/forest_east_green_tower_stilt.gd")
const East=Red.East
const Source=Red.Source
const ROOT="res://assets/maps/falan/east_region/twin_turret_stilt/"
const FRONT=preload("res://assets/maps/falan/east_region/twin_turret_stilt/1233285-front.png")
const SIDES=preload("res://assets/maps/falan/east_region/twin_turret_stilt/side-surfaces.png")
static var prepared:Mesh
static var catalog:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
static func mesh(_serial:int=1233285)->Mesh:
 if prepared!=null:return prepared
 var row=data();var original=Red.mesh();Green.check_wing(original)
 var delta=Vector2(row.main_red_native_pixel_offset[0],row.main_red_native_pixel_offset[1]);var shift=Vector3(delta.x*3./64.-delta.y/16.,0,delta.x*3./64.+delta.y/16.)
 var old_crop:Array=Red.data().graphics["1233283"].native_composite_crop;var uv_shift=Vector2(old_crop[0],old_crop[1])+delta-Vector2(row.crop[0],row.crop[1])
 var center=Vector3(Red.data().graphics["1233283"].fitted_foot_ring_center_xz[0],0,Red.data().graphics["1233283"].fitted_foot_ring_center_xz[1])+shift
 var main=ArrayMesh.new();var retained=[]
 for slot in original.get_surface_count()-2:
  var arrays:Array=original.get_meta("east_cpu_arrays")[slot].duplicate(true);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  for i in points.size():points[i]+=shift
  arrays[Mesh.ARRAY_VERTEX]=points
  var material:ShaderMaterial=original.surface_get_material(slot)
  if material.get_shader_parameter("base_texture")==Red.FRONT:
   var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
   for i in uv.size():uv[i]=(uv[i]*Vector2(Red.FRONT.get_size())+uv_shift)/Vector2(FRONT.get_size())
   arrays[Mesh.ARRAY_TEX_UV]=uv;material=Source.material(FRONT)
   if slot in [0,2]:arrays=roof_paint_faces(arrays)if slot==2 else Green.proper_paint_faces(arrays)
  if slot in [1,3]:
   Green.retile_round(arrays,center,(224. if slot==1 else 260.)/(2.*East.Fit.HORIZONTAL*sqrt(2.)),Vector2.ONE*1.5 if slot==1 else Vector2(4.78,3.24))
   if slot==3:roof_uv(arrays,Vector2(4.78,3.24))
  main.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);main.surface_set_material(slot,material);retained.append(arrays)
 main.set_meta("east_cpu_arrays",retained)
 var g:Dictionary=Red.Art.data().graphics["1233262"].duplicate(true);g.rect=[0,0,row.size[0],row.size[1]];g.origin=row.origin
 var modules=[];var paints={};var frame=East.structure();frame.texture=SIDES
 for spec:Dictionary in row.modules:
  var part=Red.paint_mesh(East.round_body(g,spec),g,FRONT)
  var finished=East.owner_frame(part);var adjusted=ArrayMesh.new();var cpu=[]
  var at=East.point(East.v(spec.base),float(spec.level_pixels)/East.Fit.VERTICAL,g);var radius=float(spec.diameter)/(2.*East.Fit.HORIZONTAL*sqrt(2.))
  for slot in finished.get_surface_count():
   var arrays:Array=finished.get_meta("east_cpu_arrays")[slot].duplicate(true);var material:ShaderMaterial=finished.surface_get_material(slot)
   if material.get_shader_parameter("atlas_tile_pixels")==128.:
    var key=material.get_instance_id()
    if not paints.has(key):paints[key]=material.duplicate();paints[key].set_shader_parameter("base_texture",SIDES)
    material=paints[key]
    var pitch=Vector2(row.side_roof_pitch[0],row.side_roof_pitch[1])if spec.material=="leaf_roof_red"else Vector2.ONE*1.5
    Green.retile_round(arrays,at,radius,pitch)
    if spec.material=="leaf_roof_red":roof_uv(arrays,pitch)
   else:arrays=roof_paint_faces(arrays)if spec.material=="leaf_roof_red"else Green.proper_paint_faces(arrays)
   adjusted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);adjusted.surface_set_material(slot,material);cpu.append(arrays)
  adjusted.set_meta("east_cpu_arrays",cpu);modules.append(adjusted)
  if spec.material=="timber":
   var rise=float(spec.height_pixels)/East.Fit.VERTICAL
   for side in 8:
    var angle=TAU*side/8.;var p=at+Vector3(cos(angle),0,sin(angle))*radius
    East.rod(frame,p,p+Vector3.UP*rise,.10,"timber")
   frame.part="timber"
   for y in [0.,rise]:East.Parts.kili_round(frame,at,[Vector2(radius+.04,y),Vector2(radius+.04,y+.12/East.OWNER_Y_SCALE)])
 # Both native turret floors adjoin the raised house; their unseen supports continue below the loft.
 for index in [0,4]:
  var foot:Dictionary=row.modules[index];var ground=East.point(East.v(foot.base),float(foot.level_pixels)/East.Fit.VERTICAL,g)
  East.rod(frame,Vector3(ground.x,0,ground.z),ground,.45,"timber")
 modules.append(East.owner_frame(frame.finish()))
 prepared=East.combine([main,East.combine(modules)])
 prepared.set_meta("source_graphic",1233285);prepared.set_meta("source_cell",Vector2i(67,115));prepared.set_meta("source_rgba_sha256",row.source_foreground_rgba_sha256);prepared.set_meta("owner_y_conversions",1);prepared.set_meta("shared_main_surfaces",original.get_surface_count()-2);prepared.set_meta("source_projection_shift",shift);prepared.set_meta("closed_tower_modules",row.modules.size());prepared.set_meta("original_stair_door_floor",3.375)
 return prepared
static func roof_uv(arrays:Array,pitch:Vector2):
 # Planar roof coordinates stay continuous at the crown, where angular coordinates pinch into fans.
 var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 for i in p.size():uv[i]=Vector2(p[i].x,p[i].z)/pitch
 arrays[Mesh.ARRAY_TEX_UV]=uv
static func roof_paint_faces(arrays:Array)->Array:
 # Judge roof projection in the native camera frame, before the map owner's height conversion.
 var result=arrays.duplicate(true)
 for attribute in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:result[attribute]=arrays[attribute].slice(0,0)
 var eye=Vector3(-1,1.603567,1).normalized()
 for first in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
  var normal:Vector3=arrays[Mesh.ARRAY_NORMAL][first];normal.y*=East.OWNER_Y_SCALE
  if normal.normalized().dot(eye)<.48:continue
  for attribute in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:result[attribute].append_array(arrays[attribute].slice(first,first+3))
 assert(not result[Mesh.ARRAY_VERTEX].is_empty(),"Native roof paint retains source-facing slopes")
 return result
