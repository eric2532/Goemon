extends RefCounted
## Original gateway posts/header; cached scenery only, no navigation or travel owner.
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const Profiles=preload("res://scripts/forest/forest_east_fallback_families.gd")
const Shapes=preload("res://scripts/forest/forest_falan_building_shapes.gd")
const ROOT="res://assets/maps/falan/east_region/native_gateways/"
const IDS=[10047,10048]
const SOURCES=[43000,43500,44000]
static var meshes:Dictionary={}
static func mesh(serial:int,g:Dictionary)->Mesh:
 if meshes.has(serial):return meshes[serial]
 assert(serial in IDS)
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"));var row:Dictionary=data.graphics[str(serial)]
 assert(g.rgba_sha256==row.source_rgba_sha256 and g.origin==row.origin,"Preserve native gateway paint and origin")
 var base=Source.new([],load(ROOT+"surfaces.png"),.045)
 base.tiles={"stone":Vector2.ZERO,"gold":Vector2.ZERO,"cap":Vector2(128,0)}
 base.pitches={"stone":1.4,"gold":1.4,"cap":1.4}
 var front=Source.new([Rect2(0,0,row.size[0],row.size[1]),-Vector2(row.origin[0],row.origin[1]),Vector2.ONE,0],load(ROOT+str(serial)+".png"),.045)
 # shortcut: section depths and rear mouldings are inferred from the single original view; refine against reachable review eyes.
 var rings=[]
 for p:Vector2 in [Vector2(2.,0),Vector2(2.,.25),Vector2(1.7,.5),Vector2(1.15,2.45),Vector2(1.25,2.65),Vector2(1.62,2.85),Vector2(1.62,3.18),Vector2(1.25,3.4),Vector2(1.4,3.65),Vector2(1.55,3.9),Vector2(1.55,4.25),Vector2(1.2,4.4),Vector2(1.,5.1),Vector2(.85,5.55),Vector2(.9,6.2),Vector2(1.25,6.8),Vector2(1.25,7.25),Vector2(.9,7.6),Vector2(.9,8.),Vector2(1.4,8.25),Vector2(1.4,8.5),Vector2(.6,8.65),Vector2(.6,9.15),Vector2(.3,9.35),Vector2(.35,9.65),Vector2(.12,10.1)]:rings.append(Vector3(p.x,p.y,p.x))
 Profiles.profile(base,front,rings,Vector3(-.375,0,0),.13)
 var result:Mesh=base.finish();var paint=front.finish()
 var back:ShaderMaterial=result.surface_get_material(0).duplicate();back.set_shader_parameter("original_palette",false);back.set_shader_parameter("alpha_cutout",false);result.surface_set_material(0,back)
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,paint.surface_get_arrays(0));result.surface_set_material(1,paint.surface_get_material(0))
 if serial in IDS:
  var contours:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/university_region/ice_walls.json"))[str(serial)]
  var skin=Source.new([Rect2(0,0,row.size[0],row.size[1]),-Vector2(row.origin[0],row.origin[1]),Vector2.ONE,0],load(ROOT+str(serial)+".png"),.045)
  var header_stone=Source.new([],load(ROOT+"surfaces.png"),.045);header_stone.tiles=base.tiles;header_stone.pitches=base.pitches;header_stone.part="stone"
  var cap=PackedVector2Array([Vector2(-20,7.7),Vector2(6,7.7),Vector2(6,20),Vector2(-20,20)])
  for outline in contours.outlines:
   var points=PackedVector2Array()
   for pixel in outline:
    # Recover the one-pixel end joint removed by the old dark-pixel contour mask.
    var px=0. if serial==10047 and float(pixel[0])<=1. else float(pixel[0])
    var z=(px+float(row.origin[0]))*3./32.
    points.append(Vector2(z,(z*8.-float(pixel[1])-float(row.origin[1]))*.045))
   for profile in Geometry2D.intersect_polygons(points,cap):
    var raw=Shapes.extrude(profile,1.2).surface_get_arrays(0)
    for t in range(0,raw[Mesh.ARRAY_VERTEX].size(),3):
     var triangle=[]
     for offset in [0,2,1]:
      var i=t+offset
      var v:Vector3=raw[Mesh.ARRAY_VERTEX][i];var n:Vector3=raw[Mesh.ARRAY_NORMAL][i]
      var point=Vector3(v.z,v.y,v.x);var normal=Vector3(n.z,n.y,n.x)
      triangle.append(point)
      if normal.x<-.9:skin.projected_vertex(point+normal*.003,normal,Vector3(0,point.y,point.z))
     header_stone.quad(triangle[0],triangle[1],triangle[2],triangle[2])
  var stone=header_stone.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,stone.surface_get_arrays(0));result.surface_set_material(2,back)
  var header=skin.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,header.surface_get_arrays(0));result.surface_set_material(3,header.surface_get_material(0))
 result.set_meta("native_gateway",serial);result.set_meta("native_gateway_axis","z");result.set_meta("source_rgba_sha256",row.source_rgba_sha256);result.set_meta("inferred_closed_post",true)
 meshes[serial]=result
 return result
