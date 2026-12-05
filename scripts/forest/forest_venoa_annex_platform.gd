extends RefCounted
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const IDS=[16582]
static var prepared:Mesh
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial==16582 and g.origin==[-65.,-80.] and g.footprint==[1.,2.] and g.rgba_sha256=="35873bed3f4ed40dfc1118c5a9b8df11d6f7d4646c7337d15bce499baa3f7563","Review changed original woven platform")
 if prepared!=null:return prepared
 var stage=Node3D.new();var boxes=Forms.Boxes.new();Forms.Inn.furnish(stage,boxes,Vector3.ZERO,2.,2.,false,serial,"inn_table")
 for node in stage.find_children("*","MeshInstance3D",true,false):
  if node.position.y>.8:node.material_override=Forms.Fort.material(Color("795748"),false)
 boxes.build(stage)
 var height=Forms.source_height(g);var result=Forms.append_fitted(null,stage,3.,6.,height,Vector3(0,0,-1.5))
 var native:Dictionary=Art.data().graphics[str(serial)];assert(native.origin==g.origin and native.footprint==g.footprint)
 var texture:Texture2D=load(Art.ROOT+Art.data().pages[int(native.page)]);var r:Array=native.rect
 var skin=Forms.Source.new([Rect2(r[0],r[1],r[2],r[3]),-Vector2(native.origin[0],native.origin[1]),Vector2.ONE,0],texture,.045)
 # Match the woven top plane; the source's checker shadow stays off the physical surface.
 skin.quad(Vector3(-1.5,height+.003,-4.5),Vector3(1.5,height+.003,-4.5),Vector3(1.5,height+.003,1.5),Vector3(-1.5,height+.003,1.5))
 var top:Mesh=skin.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,top.surface_get_arrays(0))
 result.surface_set_material(result.get_surface_count()-1,load("res://scripts/forest/forest_ruby_region_art.gd").annex_fence_surface(top.surface_get_material(0)))
 result.set_meta("height_frame","original-owner");result.set_meta("source_footprint",g.footprint);result.set_meta("woven_top_height",height)
 prepared=result;return prepared
