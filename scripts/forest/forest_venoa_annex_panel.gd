extends RefCounted
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Harbor=preload("res://scripts/forest/forest_tina_harbor_details.gd")
const IDS=[10455]
const FEET=[Vector2(3,43),Vector2(14,52),Vector2(25,61)]
const TIPS=[Vector2(3,0),Vector2(14,9),Vector2(25,18)]
static var prepared:Mesh
static func point(pixel:Vector2,g:Dictionary)->Vector3:
 var sum_=(pixel.x+g.origin[0])*3./32.;var difference=(pixel.y+g.origin[1])/8.
 return Vector3((sum_-difference)*.5,0,(sum_+difference)*.5)
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial==10455 and g.origin==[-11.,-50.] and g.footprint==[1.,1.] and g.rgba_sha256=="c876f79cc4c62ee7d82a525e533dc04b9488350ad91176c7a5d8db2739a3ec0a","Review changed original three-post panel")
 if prepared!=null:return prepared
 var body=Harbor.structure();var caps=Harbor.structure();body.part="tina_fence_wood";caps.part="tina_barrel_hoop";var feet:Array[Vector3]=[];var tops:Array[Vector3]=[]
 for i in FEET.size():
  var foot=point(FEET[i],g);var height=(FEET[i].y-TIPS[i].y)*.045;feet.append(foot);tops.append(foot+Vector3.UP*height)
  Forms.Tina.Parts.kili_round(body,foot,[Vector2(0,0),Vector2(.20,0),Vector2(.20,height-.27),Vector2(.12,height-.12),Vector2(0,height-.12)])
  Forms.Tina.Parts.kili_round(caps,foot+Vector3.UP*(height-.27),[Vector2(0,0),Vector2(.12,0),Vector2(.10,.13),Vector2(0,.27)])
 for i in 2:
  var a:Vector3=feet[i];var b:Vector3=feet[i+1];var axis=(b-a).normalized()
  for y in [.19,1.18]:
   var box=BoxMesh.new();box.size=Vector3(.17,.20,a.distance_to(b))
   Forms.append(body,box,Transform3D(Basis(Quaternion(Vector3.BACK,axis)),(a+b)*.5+Vector3.UP*y))
 var result=ArrayMesh.new()
 for part in [body,caps]:
  var raw:Mesh=part.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,raw.surface_get_arrays(0))
 result.surface_set_material(0,Forms.Fort.material(Color("74667e"),false));result.surface_set_material(1,Forms.Fort.material(Color("bdae7c"),false))
 result.set_meta("height_frame","original-owner");result.set_meta("source_footprint",g.footprint);result.set_meta("source_feet",feet);result.set_meta("source_tips",tops)
 prepared=result;return prepared
