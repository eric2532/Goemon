extends "res://tests/forest-shrine/venoa_sea_inner_scenery_review.gd"
const Fit=preload("res://scripts/forest/forest_falan_proportions.gd")
var shapes:Dictionary={}
func physical_records()->Array:
 var result=[]
 for node in game.world.find_children("*","CollisionShape3D",true,false):
  if node.shape==null:continue
  var fields={}
  for p in node.shape.get_property_list():
   if p.usage&PROPERTY_USAGE_STORAGE and p.name not in ["resource_local_to_scene","resource_name","script"]:fields[p.name]=node.shape.get(p.name)
  result.append(var_to_str([node.global_transform,node.disabled,node.shape.get_class(),fields]))
 result.sort();return result
func capture_site(name:String,point:Vector2,toward:Vector2,source:int,cell:Vector2=Vector2.INF):
 game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
 check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Original source-connected viewpoint has native clearance")
 var nodes=[];var roofs=[];var others=[];var physical=var_to_bytes(physical_records());var active=OS.get_cmdline_user_args().has("--require-active");var Owner=load("res://scripts/forest/forest_ruby_region_art.gd")
 for node in game.world.map_features.find_children("*","GeometryInstance3D",true,false):
  if node is MultiMeshInstance3D and str(node.name).begins_with("RubyRegionNativeCaveWall_"):
   var serial=int(str(node.name).trim_prefix("RubyRegionNativeCaveWall_"));var raw:Mesh=Owner.cave_mesh(serial)
   if not shapes.has(raw):shapes[raw]=Owner.native_sea_cliff(serial)
   var after:Mesh=shapes[raw];check(node.multimesh.mesh==(after if active else raw),"Actual map owner uses reviewed cliff frame");nodes.append([node,raw,after,node.global_transform,var_to_bytes(node.multimesh.buffer),node.multimesh.mesh])
   for slot in raw.get_surface_count():
    var a=raw.surface_get_arrays(slot);var b=after.surface_get_arrays(slot);var exact=true
    for i in a[Mesh.ARRAY_VERTEX].size():
     var p:Vector3=a[Mesh.ARRAY_VERTEX][i];var q:Vector3=b[Mesh.ARRAY_VERTEX][i]
     exact=exact and p.x==q.x and p.z==q.z and absf(q.y-p.y*(Fit.VERTICAL*.045))<.00001
    check(exact,"Only native source height changes, original cliff XZ exact")
    for channel in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:check(var_to_bytes(a[channel])==var_to_bytes(b[channel]),"Original cliff topology/paint data exact")
  elif node is MeshInstance3D and "Ceiling" in str(node.name):
   var before_position=node.position+Vector3.UP*(138./Fit.VERTICAL-138.*.045) if active else node.position
   roofs.append([node,before_position,node.mesh,node.material_override,node.position])
  elif node is MeshInstance3D:
   var arrays=[]
   if node.mesh!=null:
    for slot in node.mesh.get_surface_count():arrays.append(var_to_bytes(node.mesh.surface_get_arrays(slot)))
   others.append([node,node.mesh,node.global_transform,node.material_override,arrays])
 check(not nodes.is_empty() and not roofs.is_empty(),"Actual native sea cliffs and ceiling found")
 if source==15004:check(physical==FileAccess.get_file_as_bytes("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Floor/physical-before.bin"),"Original frozen15004static collisions remain exact")
 var was=paused;var old_pause=game.paused;paused=true;game.paused=true
 var yaw=atan2(-(toward-point).x,-(toward-point).y)
 for row in nodes:row[0].multimesh.mesh=row[1]
 for row in roofs:row[0].position=row[1]
 await normal_shot(name+"-before",yaw)
 check(var_to_bytes(physical_records())==physical,"Before frame leaves actual static collisions unchanged")
 for row in nodes:row[0].multimesh.mesh=row[2]
 for row in roofs:row[0].position.y+=138.*.045-138./Fit.VERTICAL
 await normal_shot(name+"-after",yaw)
 check(var_to_bytes(physical_records())==physical,"Active native frame leaves actual static collisions unchanged")
 var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player cliff comparison")
 for row in nodes:
  check(row[0].global_transform==row[3] and var_to_bytes(row[0].multimesh.buffer)==row[4],"All original cliff instance roots retained")
  row[0].multimesh.mesh=row[5]
 for row in roofs:
  check(row[0].mesh==row[2] and row[0].material_override==row[3],"Original ceiling mesh/relief/material retained")
  row[0].position=row[4]
 for row in others:
  var node=row[0];check(node.mesh==row[1] and node.global_transform==row[2] and node.material_override==row[3],"Other floor/pool/stair/prop owner and transform unchanged")
  for slot in row[4].size():check(var_to_bytes(node.mesh.surface_get_arrays(slot))==row[4][slot],"Other geometry unchanged")
 check(var_to_bytes(physical_records())==physical,"All original static collision records unchanged")
 sites.append({"name":name,"floor":source,"point":var_to_str(point),"native_shapes":nodes.size(),"native_instances":nodes.reduce(func(total,row):return total+row[0].multimesh.instance_count,0),"active":active,"ceiling_drop":138.*.045-138./Fit.VERTICAL,"source_ceiling_height":138.*.045})
 paused=was;game.paused=old_pause
