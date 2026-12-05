extends "res://tests/forest-shrine/venoa_current_scenery_review.gd"
const Roads=preload("res://assets/maps/falan/undersea_entrances.gd")
var sites=[]
var restore_materials={}
var crossings=[]
var complete_rock_shaders={}
func complete_rock(original:ShaderMaterial)->ShaderMaterial:
 if not complete_rock_shaders.has(original.shader):
  var code=original.shader.code
  var needle="bool inferred_rock_face=falan_source_projection && (!source_front || !source_valid);"
  assert(code.count(needle)==1)
  var shader=Shader.new();shader.code=code.replace(needle,"bool inferred_rock_face=falan_source_projection;");complete_rock_shaders[original.shader]=shader
 var paint=ShaderMaterial.new();paint.shader=complete_rock_shaders[original.shader]
 for uniform in original.shader.get_shader_uniform_list():
  var value=original.get_shader_parameter(uniform.name)
  if value!=null:paint.set_shader_parameter(uniform.name,value)
 return paint
func floor_component(id:int,entry:Vector2)->Array:
 var info=Tour.Indoor.floor_info(id);var size:Vector2i=info[0];var origin:Vector2=info[1];var bits:PackedByteArray=info[2].hex_decode()
 var start=Vector2i(((entry-origin)/3.).round());var queue=[start];var seen={start:true};var head=0
 var valid=func(p:Vector2i)->bool:
  if p.x<0 or p.y<0 or p.x>=size.x or p.y>=size.y:return false
  var i=p.y*size.x+p.x
  return bool(bits[i>>3]&(1<<(i&7)))
 check(valid.call(start),"Original15005source arrival is open")
 if not valid.call(start):return []
 while head<queue.size():
  var cell:Vector2i=queue[head];head+=1
  for step:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var next=cell+step
   if not seen.has(next) and valid.call(next):seen[next]=true;queue.append(next)
 var result=[]
 for cell:Vector2i in queue:result.append(origin+Vector2(cell)*3.)
 return result
func capture_site(name:String,point:Vector2,toward:Vector2,source:int,cell:Vector2=Vector2.INF):
 game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
 check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Source-connected viewpoint retains native clearance "+name)
 var yaw=atan2(-(toward-point).x,-(toward-point).y)
 if OS.get_cmdline_user_args().has("--stair-finish"):
  var finish=load("res://scripts/forest/forest_sea_stair_material.gd");var nodes=finish.parts(game.world.map_features);var old=[]
  var preserved=[];var physical=[]
  for stair in game.world.map_features.find_children("UnderseaStair_*","Node3D",true,false):
   for node in stair.get_children():
    if node is MeshInstance3D and node not in nodes:preserved.append([node,node.get_active_material(0),node.global_transform,var_to_bytes(node.mesh.surface_get_arrays(0))])
   for node in stair.find_children("*","CollisionShape3D",true,false):physical.append([node,node.shape,node.global_transform])
  var was_paused=paused;var game_was_paused=game.paused;paused=true;game.paused=true
  check(nodes.size()==(20 if source==15003 else 25),"Every original up/down stair surface is included "+name)
  for node in nodes:
   old.append([node.material_override,node.global_transform,var_to_bytes(node.mesh.surface_get_arrays(0))])
   if OS.get_cmdline_user_args().has("--require-active"):
    check(node.get_active_material(0)==finish.surface(node.mesh.size.y<=.13),"Current source owns the prepared stair surface "+name)
    var serial=int(node.get_parent().get_meta("blue_cg_serial"));var room=load("res://scripts/forest/forest_falan_room_art.gd");var native=room.painted_atlas(finish.SOURCE[serial]);native.set_shader_parameter("original_palette",true);native.set_shader_parameter("archive_triplanar",true);native.set_shader_parameter("uv_scale",Vector2(.67,.95));node.material_override=native
  await normal_shot(name+"-before",yaw)
  if OS.get_cmdline_user_args().has("--require-active"):
   for i in nodes.size():nodes[i].material_override=old[i][0]
  else:finish.apply(game.world.map_features)
  for tick in 8:await process_frame
  await normal_shot(name+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Matched normal stair-material view "+name)
  for i in nodes.size():
   check(nodes[i].global_transform==old[i][1] and var_to_bytes(nodes[i].mesh.surface_get_arrays(0))==old[i][2],"Original tread/riser geometry, normals and UVs remain exact "+name)
   nodes[i].material_override=old[i][0]
  for row in preserved:check(row[0].get_active_material(0)==row[1] and row[0].global_transform==row[2] and var_to_bytes(row[0].mesh.surface_get_arrays(0))==row[3],"Original dark pit remains exact "+name)
  for row in physical:check(row[0].shape==row[1] and row[0].global_transform==row[2],"Original stair ramp/physical shape remains exact "+name)
  game.paused=game_was_paused;paused=was_paused
 elif OS.get_cmdline_user_args().has("--floor-finish"):
  var was_paused=paused;var game_was_paused=game.paused;paused=true;game.paused=true
  var nodes=game.world.map_features.find_children("ArchivedRoomFloor","MeshInstance3D",true,false);var old=[];var pools=[]
  check(nodes.size()==1,"One original source floor owns the sea-cave ground "+name)
  for node in nodes:
   old.append([node.material_override,node.global_transform,var_to_bytes(node.mesh.surface_get_arrays(0))])
   if OS.get_cmdline_user_args().has("--require-active"):
    check(node.get_active_material(0).shader==load("res://scripts/forest/forest_sea_floor_material.gd").FLOOR,"Current playable map owns matte source-floor finish "+name)
    var room=load("res://scripts/forest/forest_falan_room_art.gd");var before=room.painted_atlas(room.UnderseaFloor);before.set_shader_parameter("original_palette",true);before.set_shader_parameter("cave_floor",true);node.material_override=before
  for node in game.world.map_features.find_children("ArchivedCavePools","MeshInstance3D",true,false):pools.append([node,node.get_active_material(0),node.global_transform,var_to_bytes(node.mesh.surface_get_arrays(0))])
  await normal_shot(name+"-before",yaw)
  for i in nodes.size():nodes[i].material_override=old[i][0] if OS.get_cmdline_user_args().has("--require-active") else load("res://scripts/forest/forest_sea_floor_material.gd").material(nodes[i].get_active_material(0))
  for tick in 8:await process_frame
  await normal_shot(name+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Matched normal floor camera/player "+name)
  for i in nodes.size():
   check(nodes[i].global_transform==old[i][1] and var_to_bytes(nodes[i].mesh.surface_get_arrays(0))==old[i][2],"Original floor geometry, height and tile UVs stay exact "+name)
   nodes[i].material_override=old[i][0]
  for row in pools:check(row[0].get_active_material(0)==row[1] and row[0].global_transform==row[2] and var_to_bytes(row[0].mesh.surface_get_arrays(0))==row[3],"Original pool coverage, geometry and water material stay exact "+name)
  game.paused=game_was_paused;paused=was_paused
 elif OS.get_cmdline_user_args().has("--ceiling-finish"):
  var was_paused=paused;var game_was_paused=game.paused;paused=true;game.paused=true
  var nodes=game.world.map_features.find_children("*Ceiling","MeshInstance3D",true,false);var old=[]
  check(not nodes.is_empty(),"Original sea-cave ceiling exists "+name)
  for node in nodes:
   old.append(node.material_override)
   if OS.get_cmdline_user_args().has("--require-active"):
    var active:ShaderMaterial=node.get_active_material(0)
    check(active.get_shader_parameter("rock_family")==-1 and active.get_shader_parameter("original_palette")==false,"Current playable ceiling owns the reviewed stone finish "+name)
   var original:ShaderMaterial=Tour.Indoor.cave_material(source,true);original.set_shader_parameter("route_finish",0.);node.material_override=original
  await normal_shot(name+"-before",yaw)
  for i in nodes.size():
   nodes[i].material_override=old[i] if OS.get_cmdline_user_args().has("--require-active") else load("res://scripts/forest/forest_venoa_cliff_material.gd").ceiling(nodes[i].material_override)
  for tick in 8:await process_frame
  await normal_shot(name+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Matched normal ceiling camera/player "+name)
  for i in nodes.size():nodes[i].material_override=old[i]
  game.paused=game_was_paused;paused=was_paused
 elif OS.get_cmdline_user_args().has("--restore-uv") or OS.get_cmdline_user_args().has("--inferred-rock"):
  var was_paused=paused;var game_was_paused=game.paused
  paused=true;game.paused=true
  var nodes=game.world.map_features.find_children("RubyRegionNativeCaveWall_*","MultiMeshInstance3D",true,false);var old=[]
  for node in nodes:
   old.append(node.material_override)
   if not OS.get_cmdline_user_args().has("--full-rock"):node.material_override=node.multimesh.mesh.surface_get_material(0)
  await normal_shot(name+"-before",yaw)
  for i in nodes.size():
   var node=nodes[i]
   var original:ShaderMaterial=node.multimesh.mesh.surface_get_material(0)
   if not restore_materials.has(original):
    var material:ShaderMaterial
    if OS.get_cmdline_user_args().has("--inferred-rock") and node.multimesh.mesh.get_aabb().size.y>.05:
     var cold=game.model.falan_area=="interior"
     material=load("res://scripts/forest/forest_venoa_cliff_material.gd").material(original,cold,cold and OS.get_cmdline_user_args().has("--require-active"))
     if OS.get_cmdline_user_args().has("--full-rock"):material=complete_rock(material)
    else:
     material=original.duplicate()
     if not OS.get_cmdline_user_args().has("--inferred-rock"):material.set_shader_parameter("falan_source_restore_uv",true)
    restore_materials[original]=material
   if OS.get_cmdline_user_args().has("--require-active") and node.multimesh.mesh.get_aabb().size.y>.05:
    check(old[i]==restore_materials[original],"Current playable map owns the reviewed cliff material "+str(node.name))
   node.material_override=restore_materials[original]
  for tick in 15:await process_frame
  await normal_shot(name+"-restored",yaw)
  var a=frames[frames.size()-2];var b=frames.back()
  check(a.camera==b.camera and a.player==b.player and a.yaw==b.yaw and a.pitch==b.pitch and a.fov==b.fov,"Literal matched normal-camera pair "+name)
  for i in nodes.size():nodes[i].material_override=old[i]
  game.paused=game_was_paused;paused=was_paused
 else:await normal_shot(name,yaw)
 sites.append({"name":name,"source":source,"local":var_to_str(point),"source_cell":var_to_str(cell) if cell.is_finite() else "floor local above","area":game.model.falan_area,"floor":game.model.falan_floor})
func run():
 OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/UV Diagnostic/" if OS.get_cmdline_user_args().has("--restore-uv") else "res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Before/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));root.size=Vector2i(1440,900)
 if OS.get_cmdline_user_args().has("--inferred-rock"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Rock Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--require-active"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Active Matched/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--full-rock"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Complete Rock Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-sea-scenery-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var road:Array=Roads.VENOA_ROADS.bear_to_sea;var frame:Transform2D=Tour.Regions.frame("south_lakes").affine_inverse()
 var entry:Vector2=frame*(Vector2(road[road.size()-19])*3.)
 var layout=Tour.Regions.layout("south_lakes");layout.seed=90824;Tour.travel(game,layout,{"arrival":entry,"yaw":0.,"velocity":Vector3.ZERO})
 for i in 20:await physics_frame
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting()
 check(game.model.falan_area=="south_lakes","Original Southern Lakes legacy owner remains active")
 for offset in [18,6]:
  var index=road.size()-1-offset;var cell=Vector2(road[index]);var point=frame*(cell*3.);var next=frame*(Vector2(road[mini(index+2,road.size()-1)])*3.)
  await capture_site("mouth-road-%d"%offset,point,next,100,cell)
  if OS.get_cmdline_user_args().has("--walk") and offset==18:
   crossings.append({"site":"mouth-road-18","forward":await walk_to_local(next),"return":await walk_to_local(point)})
   game.player.set_physics_process(false)
 var before:Array=[]
 for node:Node3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if str(node.name).begins_with("RubyRegionNativeCaveWall_"):before.append({"name":str(node.name),"instances":node.multimesh.instance_count,"bounds":var_to_str(node.multimesh.mesh.get_aabb())})
 var arrival=Vector2(-15,-60);layout=Tour.Indoor.layout(15005);layout.seed=90824;Tour.travel(game,layout,{"arrival":arrival,"yaw":0.,"velocity":Vector3.ZERO})
 game.player.set_physics_process(true)
 for i in 12:await physics_frame
 game.player.set_physics_process(false)
 check(game.model.falan_floor==15005,"Direct source floor15005loads with its original owner")
 var connected=floor_component(15005,arrival);check(not connected.is_empty(),"The floor has its original entry-connected component")
 if not connected.is_empty():
  var target=Vector2(-3,-15);var sample:Vector2=connected[0]
  for p:Vector2 in connected:
   if p.distance_squared_to(target)<sample.distance_squared_to(target):sample=p
  await capture_site("floor15005-entry",arrival,sample,15005)
  await capture_site("floor15005-corridor",sample,Vector2(9,27),15005)
  if OS.get_cmdline_user_args().has("--walk"):
   var steps=[Vector2(0,3),Vector2(3,0),Vector2(-3,0),Vector2(0,-3)];var walk_target=arrival
   for step:Vector2 in steps:
    if connected.has(arrival+step) and connected.has(arrival+step*2):walk_target=arrival+step*2;break
   check(walk_target!=arrival,"Original sea-floor arrival has a two-cell walking segment")
   if walk_target!=arrival:
    game.player.position=game.model.world_point(arrival,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
    crossings.append({"site":"floor15005-entry","forward":await walk_to_local(walk_target),"normal_exit":await walk_to_local(arrival,"south_lakes")})
   game.player.set_physics_process(false)
 var report={"checks":checks,"failures":failures,"sites":sites,"captures":frames,"crossings":crossings,"approach_cliffs":before,"floor15005_entry_component_cells":connected.size(),"scope":"Before-only inspection of two original road points and two source-entry-connected floor15005points. No scenery, encounter, collision or transition edits. Normal walking and matched after views still required for any later repair."}
 if OS.get_cmdline_user_args().has("--restore-uv") or OS.get_cmdline_user_args().has("--inferred-rock"):report.scope="Temporary material-only diagnostic: preserve existing raw UVs on unrecorded cliff/sea-wall faces. Production materials unchanged. Native geometry, source cells, actors, collision and navigation untouched."
 if OS.get_cmdline_user_args().has("--inferred-rock"):report.scope="Temporary owned rock-material diagnostic only. Native front art unchanged; inferred faces reuse native stone/moss with a cold undersea tint. Original meshes, source placement, actors and navigation unchanged; simulation paused for each matched pair."
 if OS.get_cmdline_user_args().has("--require-active"):report.scope="Active Southern Lakes fallback-face finish and whole-stone15005walls, compared to the original mesh material at identical normal-camera/player transforms. Outdoor native paint interior remains; whole-stone sea walls intentionally replace stretched projection. Original meshes, silhouettes, source atlas files, source cells, actors, collision and navigation remain unchanged."
 if OS.get_cmdline_user_args().has("--full-rock"):report.scope="Temporary complete-volume stone finish against the accepted fallback-only material. Uses the same original cliff meshes, source silhouettes, placements, original art files and palette tint; replaces stretched front projection with native stone grain as well as inferred faces. No production full-stone activation."
 var file=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("VENOA_SEA_SCENERY_SURVEY checks=",checks," failures=",failures);quit(1 if failures else 0)
