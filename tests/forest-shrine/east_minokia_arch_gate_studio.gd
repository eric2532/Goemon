extends "res://tests/forest-shrine/east_landmark_review.gd"
const Models=preload("res://scripts/forest/forest_east_minokia_arch_gates.gd")
const STUDIO="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Canal Props/Studio/"
func closed_edges(mesh:Mesh,slots:Array)->int:
 var edges={}
 for slot in slots:
  var arrays:Array=mesh.get_meta("east_cpu_arrays")[slot];var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  for i in range(0,p.size(),3):
   var ids=[]
   for j in 3:ids.append("%.4f,%.4f,%.4f"%[p[i+j].x,p[i+j].y,p[i+j].z])
   if ids[0]==ids[1]or ids[1]==ids[2]or ids[0]==ids[2]:continue
   for j in 3:
    var edge=[ids[j],ids[(j+1)%3]];edge.sort();var key="|".join(edge);edges[key]=int(edges.get(key,0))+1
 var open=0
 for value in edges.values():
  if value!=2:open+=1
 return open
func inside_front(mesh:Mesh,point:Vector2)->bool:
 var arrays:Array=mesh.get_meta("east_cpu_arrays")[0];var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 for first in range(0,p.size(),3):
  if arrays[Mesh.ARRAY_NORMAL][first].z<.9:continue
  if Geometry2D.is_point_in_polygon(point,PackedVector2Array([Vector2(p[first].x,p[first].y),Vector2(p[first+1].x,p[first+1].y),Vector2(p[first+2].x,p[first+2].y)])):return true
 return false
func run():
 create_timer(180).timeout.connect(func():push_error("Minokia arch/gate studio timed out");quit(2))
 root.size=Vector2i(1200,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STUDIO));Maps.state(43500)
 var meshes=[];var records=[];var parts=[]
 for serial in Models.IDS:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var mesh=Models.mesh(serial,g);check(mesh==Models.mesh(serial,g),"One immutable prepared resource "+str(serial))
  var open=closed_edges(mesh,[0,1]if serial in [11331,11332]else[0,2,3]);check(open==0,"Closed arch/leaf physical section "+str(serial));records.append({"serial":serial,"physical_open_edges":open,"bounds":str(mesh.get_aabb())})
  var cell=Vector2i(70,120)if serial==11331 else Vector2i(66,120)if serial==11332 else Vector2i(70,122)if serial==11075 else Vector2i(66,122)
  parts.append(Models.East.transformed_existing(mesh,Transform3D(Basis.IDENTITY,Vector3((cell.x-66)*3.,0,(cell.y-120)*3.))))
 var combined=Models.East.combine(parts);var viewport=SubViewport.new();viewport.size=Vector2i(1000,800);viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
 var left=Models.mesh(11332,Maps.Art.data().graphics["11332"]);var right=Models.mesh(11331,Maps.Art.data().graphics["11331"]);var joint=(left.get_aabb().end.x+right.get_aabb().position.x+12.)*.5;var joined=false
 var low=maxf(left.get_aabb().position.y,right.get_aabb().position.y);var high=minf(left.get_aabb().end.y,right.get_aabb().end.y);var joint_height=-INF
 for step in ceili((high-low)/.01)+1:
  var y=low+step*.01
  if inside_front(left,Vector2(joint,y))and inside_front(right,Vector2(joint-12.,y)):joined=true;joint_height=y
 check(joined,"Both closed arch halves physically overlap at the inferred crown joint")
 records.append({"crown_joint":{"x":joint,"shared_stone_height":joint_height,"overlap":joined}})
 var stage=Node3D.new();viewport.add_child(stage);var world=WorldEnvironment.new();var environment=Environment.new();environment.background_mode=Environment.BG_COLOR;environment.background_color=Color("27313a");environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_color=Color.WHITE;environment.ambient_light_energy=.85;world.environment=environment;stage.add_child(world)
 var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-50,-35,0);stage.add_child(light);var node=MeshInstance3D.new();node.mesh=combined;stage.add_child(node);var camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;stage.add_child(camera);var captures=[]
 for angle in 2:
  node.scale.y=1./Models.East.OWNER_Y_SCALE if angle==0 else 1.;var bounds=combined.get_aabb();bounds.position*=node.scale;bounds.size*=node.scale;var target=bounds.get_center();camera.size=maxf(bounds.size.y,maxf(bounds.size.x,bounds.size.z))*1.2
  camera.position=target+(Vector3(-1,1.603567,1)if angle==0 else Vector3(1,.9,-1)).normalized()*100.;camera.look_at(target);camera.current=true
  for frame in 8:await process_frame
  RenderingServer.force_draw(false)
  for frame in 4:await process_frame
  var path=STUDIO+("source-axis.png"if angle==0 else"reverse.png");check(viewport.get_texture().get_image().save_png(path)==OK,"Fresh source/reverse studio capture "+str(angle));captures.append(path)
 var f=FileAccess.open(STUDIO+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":errors,"assets":records,"captures":captures,"scope":"Private original four-part arch/gate composition, with original cell offsets. Resource cache/closed physical sections and two rendered angles; actual source map and crossings still required."},"  "));f.close();print("MINOKIA_ARCH_GATE_STUDIO checks=",checks," failures=",errors);quit(1 if errors else 0)
