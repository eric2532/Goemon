extends RefCounted
## The red drawing has its own support ring and right-facing stair; only primitives are shared.
const Gold=preload("res://scripts/forest/forest_east_stilt_compounds.gd")
const East=Gold.East
const Art=Gold.Art
const Source=Gold.Source
const ROOT="res://assets/maps/falan/east_region/red_stilt_study/"
const FRONT=preload("res://assets/maps/falan/east_region/red_stilt_study/1233283-front.png")
const SURFACES=preload("res://assets/maps/falan/east_region/red_stilt_study/1233283-surfaces.png")
const HELMET_BACK=preload("res://assets/maps/falan/east_region/red_stilt_study/1233283-helmet-back.png")
const WING=preload("res://assets/maps/falan/east_region/red_stilt_study/1233283-wing-front.png")
static var prepared:Mesh
static func data()->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))

static func paint_mesh(reference:Mesh,g:Dictionary,front:Texture2D=FRONT)->Mesh:
 var result=ArrayMesh.new();var retained=[];var native_texture=East.texture(g)
 for slot in reference.get_surface_count():
  var arrays:Array=reference.get_meta("east_cpu_arrays")[slot].duplicate(true)
  var material:ShaderMaterial=reference.surface_get_material(slot)
  if material.get_shader_parameter("base_texture")==native_texture:
   var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
   for index in uv.size():uv[index]=uv[index]*native_texture.get_size()/front.get_size()
   arrays[Mesh.ARRAY_TEX_UV]=uv;material=Source.material(front)
  elif material.get_shader_parameter("base_texture")==East.Atlas:
   material=material.duplicate();material.set_shader_parameter("base_texture",SURFACES)
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);result.surface_set_material(slot,material);retained.append(arrays)
 result.set_meta("east_cpu_arrays",retained);return result

static func finial(g:Dictionary,spec:Dictionary)->Mesh:
 var across=Vector3(1,0,1).normalized();var normal=Vector3(-1,0,1).normalized()
 var center=East.point(East.v(spec.floor_center_pixel),0,g);var ground=(center.z-center.x)*8.
 var outline=PackedVector2Array();var low=Vector2.INF;var high=-Vector2.INF
 for row:Array in spec.finial_outline:
  var point=East.projected(East.v(row),g,0.,ground);var flat=Vector2(point.dot(across),point.y)
  outline.append(flat);low=low.min(flat);high=high.max(flat)
 var shape=Gold.Shapes.extrude(outline,.22);var arrays=shape.surface_get_arrays(0)
 var front=East.native_skin(g,FRONT);var back=East.native_skin(g,HELMET_BACK);var depth_at=center.dot(normal)
 for index in arrays[Mesh.ARRAY_VERTEX].size():
  var old:Vector3=arrays[Mesh.ARRAY_VERTEX][index];var old_normal:Vector3=arrays[Mesh.ARRAY_NORMAL][index]
  var point=across*old.x+Vector3.UP*old.y+normal*(old.z+depth_at)
  var n=(across*old_normal.x+Vector3.UP*old_normal.y+normal*old_normal.z).normalized()
  back.surface.set_normal(n);back.surface.set_uv((Vector2(old.x,-old.y)-Vector2(low.x,-high.y))/(high-low));back.surface.add_vertex(point)
  if n.dot(normal)>.9:front.projected_vertex(point+normal*.008,n,point)
 var backing=back.finish();var paint:ShaderMaterial=backing.surface_get_material(0).duplicate()
 paint.set_shader_parameter("original_palette",false);paint.set_shader_parameter("use_brush_finish",false);paint.set_shader_parameter("alpha_cutout",false)
 backing.surface_set_material(0,paint)
 return East.combine([backing,front.finish()])

static func mesh(_serial:int=1233283)->Mesh:
 if prepared!=null:return prepared
 Art.load_east();var row:Dictionary=data().graphics["1233283"]
 var g:Dictionary=Art.data().graphics["1233262"].duplicate(true)
 g.rect=[0,0,row.size[0],row.size[1]];g.origin=row.origin
 var parts=[]
 for spec:Dictionary in [row.body,row.roof]:parts.append(paint_mesh(East.round_body(g,spec),g))
 for pixel:Array in row.pilings+row.hidden_pilings:
  var spec={"base":pixel,"height_pixels":row.floor_level_pixels,"diameter":19,"material":"timber","sides":16,"profile":[[0,.75],[.08,1],[.18,1],[.25,.64],[.8,.52],[.88,.8],[1,.8]],"tiled_front":pixel in row.hidden_pilings}
  parts.append(paint_mesh(East.round_body(g,spec),g))
 parts.append(paint_mesh(East.stairs(g,row.stairs),g));parts.append(finial(g,row))
 var wing:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"roof-wing.json"));var wing_g:Dictionary=g.duplicate(true)
 wing_g.rect=[0,0,wing.size[0],wing.size[1]];wing_g.origin=wing.origin
 parts.append(paint_mesh(East.round_body(wing_g,row.roof_wing),wing_g,WING))
 var result=East.owner_frame(East.combine(parts));var rebuilt=ArrayMesh.new();var retained=[]
 for slot in result.get_surface_count():
  var arrays:Array=result.get_meta("east_cpu_arrays")[slot].duplicate(true);var material:ShaderMaterial=result.surface_get_material(slot)
  if material.get_shader_parameter("atlas_tile_pixels")==128.:
   var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var tiles:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
   for index in uv.size():
    if tiles[index] not in [East.Surfaces.TILES.timber,East.Surfaces.TILES.leaf_roof_red,East.Surfaces.TILES.leaf_roof_green,Gold.Tiles.TILES.tina_fence_wood]:continue
    var p:Vector3=arrays[Mesh.ARRAY_VERTEX][index];var n:Vector3=arrays[Mesh.ARRAY_NORMAL][index];var tangent=n.cross(Vector3.UP).normalized()
    var pitch=Vector2(row.roof_surface_pitch[0],row.roof_surface_pitch[1])if tiles[index]==East.Surfaces.TILES.leaf_roof_red else Vector2.ONE*1.5
    uv[index]=Vector2(p.x,p.z)/pitch if absf(n.y)>.8 else Vector2(p.dot(tangent),-p.y)/pitch
   arrays[Mesh.ARRAY_TEX_UV]=uv
  rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);rebuilt.surface_set_material(slot,material);retained.append(arrays)
 rebuilt.set_meta("east_cpu_arrays",retained);rebuilt.set_meta("source_graphic",1233283);rebuilt.set_meta("source_cell",Vector2i(68,82));rebuilt.set_meta("owner_y_conversions",1)
 rebuilt.set_meta("red_roof_wing",true);rebuilt.set_meta("red_roof_wing_source_rgba_sha256",wing.front_rgba_sha256)
 prepared=rebuilt;return prepared
