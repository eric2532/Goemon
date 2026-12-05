extends SceneTree
const Current=preload("res://scripts/forest/forest_venoa_buildings.gd")
class Recorder extends "res://scripts/forest/forest_coastal_mesh.gd":
 var walls=[]
 func _init():super([Rect2(0,0,2048,2048),Vector2.ZERO,Vector2.ONE,0],preload("res://assets/maps/falan/venoa_buildings.gd").ATLAS,.045)
 func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3):walls.append([a,b,c,d])
func _initialize():
 create_timer(60).timeout.connect(func():printerr("VENOA_WINDING_TIMEOUT");quit(1))
 run.call_deferred()
func inward(owner,mesh:Mesh)->int:
 var profile:Array=mesh.get_meta("native_roof_points");var rear:Vector3=mesh.get_meta("native_roof_rear");var quads:Array=mesh.get_meta("native_roof_quads")
 var back=[quads[0][1]]
 for quad in quads:back.append(quad[2])
 var center=Vector3.ZERO
 for p:Vector3 in profile:center+=p
 for p:Vector3 in back:center+=p
 center/=profile.size()+back.size()
 var recorder=Recorder.new();owner.loft(recorder,profile,rear,0.,Vector2.ZERO,[],back)
 var count=0
 for quad in recorder.walls:
  var normal:Vector3=(quad[2]-quad[0]).cross(quad[1]-quad[0]).normalized();var midpoint:Vector3=(quad[0]+quad[1]+quad[2]+quad[3])*.25
  if Vector2(normal.x,normal.z).dot(Vector2(midpoint.x-center.x,midpoint.z-center.z))<-.001:count+=1
 return count
func risers(mesh:Mesh)->Array:
 var row:Dictionary=Current.Data.FORMS[11284];var origin=Current.v(row.origin);var frame=Current.Proportions.native_coastal_frame();var faces=mesh.get_faces()
 var positive=0;var negative=0
 for stair in row.stairs:
  var ua=Current.at_height(Current.v(stair[0]),row.bottom,origin);var ub=Current.at_height(Current.v(stair[1]),row.bottom,origin)
  var la=Current.at_height(Current.v(stair[3]),0.,origin);var lb=Current.at_height(Current.v(stair[2]),0.,origin)
  var downhill=frame.basis*((la+lb-ua-ub)*.5);downhill.y=0;downhill=downhill.normalized()
  for step in 8:
   var height=float(row.bottom)*(1.-step/8.);var next=(step+1)/8.
   var c=ub.lerp(lb,next);var d=ua.lerp(la,next);c.y=height;d.y=height
   var points=[frame*c,frame*d,frame*(c-Vector3.UP*float(row.bottom)/8.),frame*(d-Vector3.UP*float(row.bottom)/8.)]
   for i in range(0,faces.size(),3):
    var matched=true
    for j in 3:
     var found=false
     for point:Vector3 in points:
      if point.distance_to(faces[i+j])<.0001:found=true;break
     if not found:matched=false;break
    if not matched:continue
    var normal:Vector3=(faces[i+2]-faces[i]).cross(faces[i+1]-faces[i]).normalized()
    if normal.dot(downhill)>.5:positive+=1
    elif normal.dot(downhill)<-.5:negative+=1
 return [positive,negative]
func run():
 var old=GDScript.new();old.source_code=FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/forest_venoa_buildings-before.gd.txt");assert(old.reload()==OK)
 var winding=GDScript.new();winding.source_code=FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/forest_venoa_buildings-winding.gd.txt");assert(winding.reload()==OK)
 var old_count=0;var new_count=0;var added_triangles=0;var shared_material:Material=null
 for serial in Current.Data.FORMS:
  var before:Mesh=old.prepare(serial);var after:Mesh=Current.prepare(serial)
  if serial==11284:
   var a_risers=risers(before);var b_risers=risers(after)
   print("VENOA_STAIR_RISERS before=",a_risers," after=",b_risers)
   if not OS.get_cmdline_user_args().has("--diagnostic"):assert(a_risers==[0,32] and b_risers==[32,0],"All original stair risers face downhill, with no added geometry")
  if not OS.get_cmdline_user_args().has("--diagnostic"):
   assert(after.get_surface_count()==2,"Native paint and inferred timber lining remain distinct shared surfaces")
   if shared_material==null:shared_material=after.surface_get_material(1)
   else:assert(after.surface_get_material(1)==shared_material,"All houses reuse one owned timber material")
   var row:Dictionary=Current.Data.FORMS[serial]
   var lofts=1+row.get("dormers",[]).size()+row.get("porches",[]).size()+(1 if row.has("bell") else 0)
   var middle:Mesh=winding.prepare(serial)
   var delta=(after.get_faces().size()-middle.get_faces().size())/3
   print("VENOA_CAP_WINDING_DELTA ",serial," ",(middle.get_faces().size()-before.get_faces().size())/3)
   assert(delta==lofts*2-(2 if not after.get_meta("native_eave_surface",[]).is_empty() else 0),"Only undersides are added; the reviewed junction removes its old vertical cover band")
   added_triangles+=int(delta)
   for normal:Vector3 in after.surface_get_arrays(1)[Mesh.ARRAY_NORMAL]:assert(normal.y<=.01,"Lining faces point sideways or underneath the roof")
   print("VENOA_ROOF_METRIC ",serial," added_triangles=",delta," surfaces=",after.get_surface_count())
  var a=inward(old,before);var b=inward(Current,after);old_count+=a;new_count+=b
  print("VENOA_ROOF_WINDING ",serial," before_inward=",a," after_inward=",b)
  assert(before.get_aabb()==after.get_aabb(),"Native building footprints/eaves bounds remain exact")
  for key in ["native_foundation","native_roof_profile","native_roof_points","native_roof_rear","native_roof_quads","native_origin"]:assert(var_to_bytes(before.get_meta(key))==var_to_bytes(after.get_meta(key)),"Original roof and foundation stations remain exact")
  var pa=Current.Proportions.mesh_points(before);var pb=Current.Proportions.mesh_points(after);var sa={};var sb={}
  for p:Vector3 in pa:sa[var_to_str(p)]=true
  for p:Vector3 in pb:sb[var_to_str(p)]=true
  if after.get_meta("native_eave_surface",[]).is_empty():assert(sa==sb,"Other building forms retain their original vertex stations")
  else:
   var eaves:Array=after.get_meta("native_eave_surface");var plane_normal:Vector3=(eaves[1]-eaves[0]).cross(eaves[2]-eaves[0]).normalized()
   var profile:Array=before.get_meta("native_roof_points");var rear:Vector3=before.get_meta("native_roof_rear")
   assert(eaves==[profile[0],profile[-1],profile[0]+rear,profile[-1]+rear],"The reviewed underside derives from the unchanged source eaves")
   for top:Vector3 in after.get_meta("native_body_tops"):assert(absf((top-eaves[0]).dot(plane_normal))<.00001,"New wall tops meet those original eaves")
 if not OS.get_cmdline_user_args().has("--diagnostic"):
  assert(old_count>0 and new_count==0,"All roof enclosure faces point out of their original volume")
 print("VENOA_ROOF_WINDING_TOTAL before=",old_count," after=",new_count," added_triangles=",added_triangles)
 quit()
