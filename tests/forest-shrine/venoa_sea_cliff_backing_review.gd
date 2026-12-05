extends "res://tests/forest-shrine/venoa_sea_inner_scenery_review.gd"
const Kit=preload("res://scripts/forest/forest_sea_cliff_backing.gd")
var holders={}
func physical_records()->Array:
 var result=[]
 for node in game.world.find_children("*","CollisionShape3D",true,false):
  if node.shape==null:continue
  var fields={}
  for p in node.shape.get_property_list():
   if p.usage&PROPERTY_USAGE_STORAGE and p.name not in ["resource_local_to_scene","resource_name","script"]:fields[p.name]=node.shape.get(p.name)
  result.append(var_to_str([node.global_transform,node.disabled,node.shape.get_class(),fields]))
 result.sort();return result
func inside_rock(p:Vector3,origin:Vector2,cells:Dictionary)->bool:
 for dx in [-.00005,.00005]:
  for dz in [-.00005,.00005]:
   if cells.has(Vector2i(floori((p.x-origin.x+1.5+dx)/3.),floori((p.z-origin.y+1.5+dz)/3.))):return true
 return false
func capture_site(name:String,point:Vector2,toward:Vector2,source:int,cell:Vector2=Vector2.INF):
 game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
 check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Source-connected camera point retains native clearance")
 var active=OS.get_cmdline_user_args().has("--require-active")
 if not holders.has(source):holders[source]=game.world.map_features.find_child("SourceSeaCliffBacking",true,false) if active else Kit.build(game.world.map_features,source)
 check(is_instance_valid(holders[source]),"Actual playable source owns the rock backing" if active else "Temporary source backing exists")
 if not is_instance_valid(holders[source]):quit(1);return
 var holder:Node3D=holders[source];var old_visible=holder.visible;var original=[];var sprites=[];var physical=var_to_bytes(physical_records());var info=Kit.Indoor.floor_info(source);var confirmed=Kit.cells(source);var pools=Kit.Indoor.RoomArt.pool_tiles(source,info[0]);var bits:PackedByteArray=info[2].hex_decode();var triangles=0;var valid_cells=true;var chunks=0
 for p:Vector2i in confirmed:valid_cells=valid_cells and not Kit.Indoor.open_cell(bits,info[0],p.x,p.y) and not Kit.Indoor.RoomArt.is_pool(pools,info[0],p)
 check(valid_cells,"Every backing cell is original rock and neither walkable nor water")
 for node in game.world.map_features.find_children("*","GeometryInstance3D",true,false):
  if holder.is_ancestor_of(node):
   chunks+=1;var arrays=node.mesh.surface_get_arrays(0);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];triangles+=vertices.size()/3;var allowed=true
   for i in range(0,vertices.size(),3):
    var a:Vector3=vertices[i]+node.position;var b:Vector3=vertices[i+1]+node.position;var c:Vector3=vertices[i+2]+node.position
    for sample:Vector3 in [a,b,c,(a+b)*.5,(a+c)*.5,(b+c)*.5,(a+b+c)/3.]:allowed=allowed and inside_rock(sample,info[1],confirmed)
   check(allowed,"Every added triangle stays within original rock footprints")
   continue
  if node is Sprite3D:
   sprites.append([node,node.global_transform,node.pixel_size,node.offset,node.material_override,node.visible]);continue
  if not node is MeshInstance3D and not node is MultiMeshInstance3D:continue
  var mesh:Mesh=node.mesh if node is MeshInstance3D else node.multimesh.mesh;var arrays=[];var materials=[]
  if mesh!=null:
   for slot in mesh.get_surface_count():arrays.append(var_to_bytes(mesh.surface_get_arrays(slot)));materials.append(mesh.surface_get_material(slot))
  original.append([node,mesh,node.global_transform,node.material_override,node.visible,arrays,materials,var_to_bytes(node.multimesh.buffer) if node is MultiMeshInstance3D else null])
 if source==15004:check(physical==FileAccess.get_file_as_bytes("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Floor/physical-before.bin"),"Frozen original guard-area static collision exact")
 var was=paused;var old_pause=game.paused;paused=true;game.paused=true;var yaw=atan2(-(toward-point).x,-(toward-point).y)
 holder.hide();await normal_shot(name+"-before",yaw);check(var_to_bytes(physical_records())==physical,"Actual before collision exact")
 holder.show();await normal_shot(name+"-after",yaw);check(var_to_bytes(physical_records())==physical,"Actual after collision exact")
 var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player backing pair")
 for row in original:
  var node=row[0];var mesh:Mesh=node.mesh if node is MeshInstance3D else node.multimesh.mesh
  check(mesh==row[1] and node.global_transform==row[2] and node.material_override==row[3] and node.visible==row[4],"All original geometry owners/roots/materials/visibility retained")
  if mesh!=null:
   for slot in row[5].size():check(var_to_bytes(mesh.surface_get_arrays(slot))==row[5][slot] and mesh.surface_get_material(slot)==row[6][slot],"Original mesh arrays/material references exact")
  if node is MultiMeshInstance3D:check(var_to_bytes(node.multimesh.buffer)==row[7],"Original source instance buffer exact")
 for row in sprites:check(row[0].global_transform==row[1] and row[0].pixel_size==row[2] and row[0].offset==row[3] and row[0].material_override==row[4] and row[0].visible==row[5],"Original sprite/NPC root, scale and presentation retained")
 sites.append({"name":name,"floor":source,"point":var_to_str(point),"active":active,"source_rock_cells":confirmed.size(),"chunks":chunks,"triangles":triangles})
 holder.visible=old_visible;paused=was;game.paused=old_pause
