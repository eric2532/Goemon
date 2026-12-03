extends RefCounted
## Reuse the measured red cottage; original northern variants add two roof lobes and a green rear turret.
const Red=preload("res://scripts/forest/forest_east_red_stilt_compound.gd")
const East=Red.East
const Source=Red.Source
const ROOT="res://assets/maps/falan/east_region/green_tower_stilt/"
const FRONT=preload("res://assets/maps/falan/east_region/green_tower_stilt/1233287-front.png")
const SURFACES=preload("res://assets/maps/falan/east_region/green_tower_stilt/1233287-surfaces.png")
const RED_ROOF_PAINT=preload("res://assets/maps/falan/east_region/green_tower_stilt/red-roof-paint.png")
const GREEN_ROOF_PAINT=preload("res://assets/maps/falan/east_region/green_tower_stilt/green-roof-paint.png")
static var prepared:Mesh
static var catalog:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
static func mesh(_serial:int=1233287)->Mesh:
 if prepared!=null:return prepared
 var row=data();var original=Red.mesh();var result=ArrayMesh.new();var retained=[];var paints={}
 var delta=Vector2(row.main_red_native_pixel_offset[0],row.main_red_native_pixel_offset[1]);var shift=Vector3(delta.x*3./64.-delta.y/16.,0,delta.x*3./64.+delta.y/16.)
 var old_crop:Array=Red.data().graphics["1233283"].native_composite_crop;var uv_shift=Vector2(old_crop[0],old_crop[1])+delta-Vector2(row.crop[0],row.crop[1])
 var center=Vector3(Red.data().graphics["1233283"].fitted_foot_ring_center_xz[0],0,Red.data().graphics["1233283"].fitted_foot_ring_center_xz[1])+shift
 check_wing(original)
 # The source variant supplies its own two lobes; omit only the final two surfaces of the red wing.
 for slot in original.get_surface_count()-2:
  var arrays:Array=original.get_meta("east_cpu_arrays")[slot].duplicate(true);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  for i in vertices.size():vertices[i]+=shift
  arrays[Mesh.ARRAY_VERTEX]=vertices
  if slot==1:narrow_windows(arrays)
  var material:ShaderMaterial=original.surface_get_material(slot)
  if material.get_shader_parameter("base_texture")==Red.FRONT:
   var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
   for i in uv.size():uv[i]=(uv[i]*Vector2(Red.FRONT.get_size())+uv_shift)/Vector2(FRONT.get_size())
   arrays[Mesh.ARRAY_TEX_UV]=uv;material=Source.material(RED_ROOF_PAINT if slot==2 else FRONT)
   if slot in [0,2]:arrays=proper_paint_faces(arrays)
  elif material.get_shader_parameter("base_texture")==Red.SURFACES:material=back_paint(material,paints)
  if slot in [1,3]:retile_round(arrays,center,(224. if slot==1 else 260.)/(2.*East.Fit.HORIZONTAL*sqrt(2.)),Vector2.ONE*1.5 if slot==1 else Vector2(4.78,3.24))
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);result.surface_set_material(slot,material);retained.append(arrays)
 result.set_meta("east_cpu_arrays",retained)
 var g:Dictionary=Red.Art.data().graphics["1233262"].duplicate(true);g.rect=[0,0,row.size[0],row.size[1]];g.origin=row.origin
 var modules=[];var module_specs=[]
 for spec:Dictionary in row.modules:
  var paint:Texture2D=GREEN_ROOF_PAINT if spec.material=="leaf_roof_green"else RED_ROOF_PAINT if spec.material=="leaf_roof_red"else FRONT
  var part=Red.paint_mesh(East.round_body(g,spec),g,paint)
  for slot in part.get_surface_count():
   var material:ShaderMaterial=part.surface_get_material(slot)
   if material.get_shader_parameter("base_texture")==Red.SURFACES:part.surface_set_material(slot,back_paint(material,paints))
  modules.append(part)
  for slot in part.get_surface_count():module_specs.append(spec)
 var frame=East.structure();frame.part="bark";var red_row:Dictionary=Red.data().graphics["1233283"]
 for pixel:Array in red_row.pilings+red_row.hidden_pilings:
  var source=Vector2(pixel[0]+old_crop[0],pixel[1]+old_crop[1])+delta-Vector2(row.crop[0],row.crop[1]);var p=East.point(source,0.,g)
  East.rod(frame,p+Vector3.UP*(75./East.Fit.VERTICAL),p+Vector3.UP*(146./East.Fit.VERTICAL),.15,"bark")
 for spec:Dictionary in row.modules:
  if spec.role!="observed rear turret timber wall":continue
  var at=East.point(East.v(spec.base),float(spec.level_pixels)/East.Fit.VERTICAL,g);var radius=float(spec.diameter)/(2.*East.Fit.HORIZONTAL*sqrt(2.));var rise=float(spec.height_pixels)/East.Fit.VERTICAL
  for side in 8:
   var angle=TAU*side/8.;var p=at+Vector3(cos(angle),0,sin(angle))*radius
   East.rod(frame,p,p+Vector3.UP*rise,.10,"bark")
  for height in [0.,rise]:East.Parts.kili_round(frame,at,[Vector2(radius+.04,height),Vector2(radius+.04,height+.12/East.OWNER_Y_SCALE)])
 var landing=[]
 for pixel:Array in red_row.stairs.far:landing.append(East.point(Vector2(pixel[0]+old_crop[0],pixel[1]+old_crop[1])+delta-Vector2(row.crop[0],row.crop[1]),75./East.Fit.VERTICAL,g))
 var door:Vector3=(landing[0]+landing[1])*.5;var out=(Vector3(door.x,0,door.z)-center).normalized();var across=Vector3(out.z,0,-out.x);door+=out*.18
 var door_height=2.25/East.OWNER_Y_SCALE;var half_width=.8
 var corners=[door-across*half_width,door-across*half_width+Vector3.UP*door_height,door+across*half_width+Vector3.UP*door_height,door+across*half_width]
 frame.part="dark";frame.quad(corners[0],corners[1],corners[2],corners[3])
 for side in [-1,1]:East.rod(frame,door+across*half_width*side,door+across*half_width*side+Vector3.UP*door_height,.10,"bark")
 East.rod(frame,corners[1],corners[2],.11,"bark")
 var boards=[door-across*.69+out*.018+Vector3.UP*.08,door-across*.69+out*.018+Vector3.UP*(door_height-.15),door+across*.69+out*.018+Vector3.UP*(door_height-.15),door+across*.69+out*.018+Vector3.UP*.08]
 frame.part="timber";frame.quad(boards[0],boards[1],boards[2],boards[3])
 for fraction in [-.34,0.,.34]:East.rod(frame,door+across*fraction+out*.04,door+across*fraction+out*.04+Vector3.UP*(door_height-.12),.025,"dark")
 East.rod(frame,door+across*.42+out*.075+Vector3.UP*(1.1/East.OWNER_Y_SCALE),door+across*.42+out*.19+Vector3.UP*(1.1/East.OWNER_Y_SCALE),.055,"gold")
 modules.append(frame.finish())
 var accents=East.owner_frame(East.combine(modules));var adjusted=ArrayMesh.new();var adjusted_arrays=[]
 for slot in accents.get_surface_count():
  var arrays:Array=accents.get_meta("east_cpu_arrays")[slot].duplicate(true);var material:ShaderMaterial=accents.surface_get_material(slot)
  if slot<module_specs.size():
   var spec:Dictionary=module_specs[slot]
   if material.get_shader_parameter("atlas_tile_pixels")==128.:
    var at=East.point(East.v(spec.base),float(spec.get("level_pixels",0))/East.Fit.VERTICAL,g);var pitch=Vector2(4.78,3.24)if spec.material=="leaf_roof_red"else Vector2.ONE*2.6 if spec.material=="leaf_roof_green"else Vector2.ONE*1.5
    retile_round(arrays,at,float(spec.diameter)/(2.*East.Fit.HORIZONTAL*sqrt(2.)),pitch)
   else:arrays=proper_paint_faces(arrays)
  if material.get_shader_parameter("atlas_tile_pixels")==128.:material=back_paint(material,paints)
  adjusted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);adjusted.surface_set_material(slot,material);adjusted_arrays.append(arrays)
 adjusted.set_meta("east_cpu_arrays",adjusted_arrays)
 prepared=East.combine([result,adjusted])
 prepared.set_meta("source_graphic",1233287);prepared.set_meta("owner_y_conversions",1);prepared.set_meta("shared_main_surfaces",original.get_surface_count()-2);prepared.set_meta("source_projection_shift",shift);prepared.set_meta("closed_tower_modules",row.modules.size());prepared.set_meta("source_rgba_sha256",row.source_foreground_rgba_sha256)
 prepared.set_meta("original_stair_door_floor",3.375);prepared.set_meta("original_stair_door_width",1.6)
 return prepared
static func narrow_windows(arrays:Array):
 var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var tiles:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
 for first in range(0,p.size(),6):
  if tiles[first]!=East.Surfaces.TILES.tree_window:continue
  var center=(p[first]+p[first+2])*.5;var tangent=normals[first].cross(Vector3.UP).normalized()
  for i in range(first,first+6):p[i]-=tangent*(p[i]-center).dot(tangent)*.64
 arrays[Mesh.ARRAY_VERTEX]=p
static func proper_paint_faces(arrays:Array)->Array:
 var result=[];result.resize(Mesh.ARRAY_MAX)
 for attribute in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:result[attribute]=arrays[attribute].slice(0,0)
 for attribute in Mesh.ARRAY_MAX:
  if attribute not in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:assert(arrays[attribute]==null or arrays[attribute].is_empty(),"Native paint is a complete unindexed triangle list with no attributes to drop")
 var eye=Vector3(-1.,.72,1.).normalized()
 for first in range(0,arrays[Mesh.ARRAY_VERTEX].size(),3):
  if arrays[Mesh.ARRAY_NORMAL][first].dot(eye)<.75:continue
  for attribute in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:result[attribute].append_array(arrays[attribute].slice(first,first+3))
 assert(not result[Mesh.ARRAY_VERTEX].is_empty(),"Keep source paint on its well-projected original faces")
 return result
static func retile_round(arrays:Array,center:Vector3,radius:float,pitch:Vector2):
 var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var tiles:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2];var repeats=maxi(1,roundi(TAU*radius/pitch.x))
 for first in range(0,p.size(),3):
  if tiles[first]==East.Surfaces.TILES.tree_window:continue
  var flat=absf(p[first].y-p[first+1].y)<.00001 and absf(p[first].y-p[first+2].y)<.00001;var angles=[]
  for i in range(first,first+3):angles.append(atan2(p[i].z-center.z,p[i].x-center.x))
  if angles.max()-angles.min()>PI:
   for i in 3:
    if angles[i]<0.:angles[i]+=TAU
  for i in 3:
   var at:Vector3=p[first+i]-center;uv[first+i]=Vector2(at.x,at.z)/pitch if flat else Vector2(angles[i]/TAU*repeats,-p[first+i].y/pitch.y)
 arrays[Mesh.ARRAY_TEX_UV]=uv
static func back_paint(material:ShaderMaterial,paints:Dictionary)->ShaderMaterial:
 var key=material.get_instance_id()
 if not paints.has(key):paints[key]=material.duplicate();paints[key].set_shader_parameter("base_texture",SURFACES)
 return paints[key]
static func check_wing(original:Mesh):
 assert(original.get_surface_count()>2 and original.surface_get_material(original.get_surface_count()-2).get_shader_parameter("base_texture")==Red.WING,"Only the existing red source wing surfaces may be replaced")
