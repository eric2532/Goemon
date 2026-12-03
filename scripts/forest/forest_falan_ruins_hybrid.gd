extends RefCounted
##59510 setup-only source paint and inferred masonry. Explore keeps collision/actors.
const ROOT="res://assets/maps/falan/elsa/ruins_hybrid/"
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const Fit=preload("res://scripts/forest/forest_falan_proportions.gd")
static var catalog:Dictionary={}
static var meshes:Dictionary={}

static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog

static func build(root:Node3D,id:int,origin:Vector2):
 if id!=59510:return
 for row in data().meshes:
  if not meshes.has(row.name):
   var values=Marshalls.base64_to_raw(row.vertices).to_float32_array();var coords=Marshalls.base64_to_raw(row.uv).to_float32_array()
   var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
   for i in range(0,values.size(),9):
    var points=[Vector3(values[i],values[i+1],values[i+2]),Vector3(values[i+3],values[i+4],values[i+5]),Vector3(values[i+6],values[i+7],values[i+8])]
    var normal:Vector3=(points[2]-points[0]).cross(points[1]-points[0]).normalized()
    for k in 3:
     var index=i/3+k;tool.set_normal(normal);tool.set_uv(Vector2(coords[index*2],coords[index*2+1]));tool.add_vertex(points[k])
   meshes[row.name]=tool.commit();meshes[row.name].surface_set_material(0,Source.material(load(ROOT+row.paint)))
  var node=MeshInstance3D.new();node.name=row.name;node.mesh=meshes[row.name];node.position=Vector3(origin.x,0,origin.y);node.set_meta("source_graphic",int(row.get("source_graphic",300972)));root.add_child(node)

static func fragment(g:Dictionary)->Mesh:
 var texture:Texture2D=load(ROOT+"entrance-wall-fragment.png")
 var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var pixels=[Vector2.ZERO,Vector2(256,0),Vector2(256,384),Vector2(0,384)]
 for i in [0,1,2,0,2,3]:
  var p:Vector2=pixels[i]+Vector2(g.origin[0],g.origin[1])
  tool.set_normal(Vector3(-1,0,1).normalized());tool.set_uv(pixels[i]/Vector2(256,384));tool.add_vertex(Vector3(p.x*3./64.,-p.y/Fit.VERTICAL,p.x*3./64.))
 var mesh=tool.commit();mesh.surface_set_material(0,Source.material(texture));return mesh

static func has_fit(id:int,token:String)->bool:
 return id==59510 and (token=="175" or data().fits.has(token))

static func fitted_fragment(token:String,g:Dictionary,textures:Array)->Mesh:
 var row:Dictionary=data().fits[token];var shape=g.duplicate();shape.depth=row.depth
 return Fit.transformed(load("res://scripts/forest/forest_elsa_scenery.gd").relief_shape(shape,textures[0],textures[1],g.edges,Vector2.ZERO,1. if row.ground else 0.),Fit.native_coastal_frame())
