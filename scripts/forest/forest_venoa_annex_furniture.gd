extends RefCounted
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Inn=preload("res://scripts/forest/forest_falan_inn_art.gd")
const Coastal=preload("res://scripts/forest/forest_coastal_rooms.gd")
const Goods=preload("res://scripts/forest/forest_falan_market_goods.gd")
const Boxes=preload("res://scripts/forest/forest_static_boxes.gd")
const Fort=preload("res://scripts/forest/forest_stone_fort.gd")
const Fit=preload("res://scripts/forest/forest_falan_proportions.gd")
const IDS=[10432,16172,16520,16524,16574,16577,17195,17656]
static var meshes={}
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial in IDS)
 if meshes.has(serial):return meshes[serial]
 var stage=Node3D.new();var boxes=Boxes.new()
 var wood=Fort.material(Color("795748"),false);var edge=Fort.material(Color("9a7360"),false)
 match serial:
  16574,16577:
   Inn.furnish(stage,boxes,Vector3.ZERO,2.,2.,false,serial,"inn_table")
   for node in stage.find_children("*","MeshInstance3D",true,false):
    if node.position.y>.8:node.material_override=wood
  10432,16524:
   Goods.crate(stage,boxes,Vector3.ZERO,1.4,false,wood,edge)
   if serial==10432:Geo.beam(stage,Vector3(.15,.15,.15),Vector3(.15,1.65,.15),.055,wood)
  17656:Inn.stool(stage,Vector3.ZERO,wood,Fort.material(Color("45454b"),false))
  16172:
   Coastal.furnish(stage,boxes,Vector3.ZERO,Vector2.ONE,serial,"coast_cushion",{})
   for node in stage.find_children("*","MeshInstance3D",true,false):node.material_override=Fort.material(Color("65556f"),false)
  16520:
   Coastal.furnish(stage,boxes,Vector3.ZERO,Vector2.ONE,serial,"coast_pot",{})
   Geo.cylinder(stage,Vector3.UP*.83,.43,.07,wood)
   Geo.beam(stage,Vector3(-.15,.88,0),Vector3(.63,1.16,.2),.04,edge)
   Geo.sphere(stage,Vector3(-.15,.9,0),Vector3(.19,.04,.12),edge)
  17195:
   var iron=Fort.material(Color("45454b"),false)
   Geo.cylinder(stage,Vector3.UP*.4,.09,.8,iron)
   Geo.torus(stage,Vector3.UP*.045,.31,.37,iron)
   for i in 3:
    var end=Vector3((i-1)*.325,.82+(1-i)*.12,(i-1)*.325)
    Geo.beam(stage,Vector3.UP*.55,end,.035,iron)
    Geo.cylinder(stage,end+Vector3.UP*.23,.055,.46,Fort.material(Color("ddd6c1"),false))
    Geo.sphere(stage,end+Vector3.UP*.52,Vector3(.075,.16,.075),Fort.material(Color("ffc76a"),false))
 boxes.build(stage)
 var w=float(g.footprint[0])*3.;var d=float(g.footprint[1])*3.;var fit=minf(1.,float(g.rect[2])/((w+d)*32./3.))
 var center=Vector3((float(g.footprint[0])-1.)*1.5,0,(1.-float(g.footprint[1]))*1.5)
 var result=Forms.append_fitted(null,stage,w*fit*.84,d*fit*.84,1.42 if serial==17195 else Forms.source_height(g),center)
 if serial in [16574,16577]:
  var b:Array=g.bounds;var bounds=native_bounds(Fit.mesh_points(result));var horizontal=(float(b[2])-float(b[0]))/bounds.size.x
  var shift=(float(g.origin[0])+(float(b[0])+float(b[2]))*.5-bounds.get_center().x*horizontal)*3./64.
  result=Fit.transformed(result,Transform3D(Basis.IDENTITY.scaled(Vector3(horizontal,1,horizontal)),Vector3(shift,0,shift)))
 if serial==17195:result=raised_fixture(result,g)
 result.set_meta("venoa_native_furniture",serial);result.set_meta("height_frame","original-owner");result.set_meta("source_footprint",g.footprint)
 meshes[serial]=result;return result

static func native_bounds(points:Array[Vector3],scale_:Vector3=Vector3.ONE)->Rect2:
 var bounds=Rect2();var first=true
 for point in points:
  var p=point*scale_;var pixel=Vector2((p.x+p.z)*32./3.,(p.z-p.x)*8.-p.y/.045)
  if first:bounds=Rect2(pixel,Vector2.ZERO);first=false
  else:bounds=bounds.expand(pixel)
 return bounds
static func raised_fixture(raw:Mesh,g:Dictionary)->Mesh:
 # This source's positive X / high Y origin describes a raised fixture, not a floor prop.
 var b:Array=g.bounds;var target=Rect2(g.origin[0]+b[0],g.origin[1]+b[1],b[2]-b[0],b[3]-b[1])
 var points=Fit.mesh_points(raw);var horizontal=target.size.x/native_bounds(points).size.x;var low=0.;var high=1.
 while native_bounds(points,Vector3(horizontal,high,horizontal)).size.y<target.size.y:high*=2.
 for i in 48:
  var middle=(low+high)*.5
  if native_bounds(points,Vector3(horizontal,middle,horizontal)).size.y<target.size.y:low=middle
  else:high=middle
 var scale_=Vector3(horizontal,(low+high)*.5,horizontal);var before=native_bounds(points,scale_)
 var shift_x=(target.get_center().x-before.get_center().x)*3./64.;var shift_y=(before.position.y-target.position.y)*.045
 var result=Fit.transformed(raw,Transform3D(Basis.IDENTITY.scaled(scale_),Vector3(shift_x,shift_y,shift_x)))
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/black_prayer/undersea-annex.json"))
 var table=mesh(16574,data.graphics["16574"])
 var rise=table.get_aabb().end.y-result.get_aabb().position.y
 # Coupled depth/height shift keeps the native picture fixed while meeting its original table.
 var depth=-rise/(16.*.045)
 return Fit.transformed(result,Transform3D(Basis.IDENTITY,Vector3(depth,rise,-depth)))
