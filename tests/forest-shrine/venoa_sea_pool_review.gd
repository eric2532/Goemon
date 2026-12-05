extends "res://tests/forest-shrine/venoa_sea_approach_scenery_review.gd"
const Room=preload("res://scripts/forest/forest_falan_room_art.gd")
const Finish=preload("res://scripts/forest/forest_sea_pool_material.gd")
func clear_view(point:Vector2)->bool:
 var world:Vector3=game.model.world_point(point,.15)
 for actor in game.enemies:
  if is_instance_valid(actor) and actor.global_position.distance_to(world)<6.:return false
 return true
func run():
 OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Pool Diagnostic/"
 var active=OS.get_cmdline_user_args().has("--require-active")
 if active:OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Active Pools/"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));root.size=Vector2i(1440,900)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/sea-pool-review-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var census=[]
 for row in [[15005,Vector2(-15,-60)],[15003,Vector2(57,48)],[15004,Vector2(27,-36)]]:
  var id:int=row[0];var info=Tour.Indoor.floor_info(id);var layout=Tour.Indoor.layout(id);layout.seed=90824
  Tour.travel(game,layout,{"arrival":row[1],"yaw":0.,"velocity":Vector3.ZERO})
  for i in 12:await physics_frame
  game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting()
  var connected=floor_component(id,row[1]);var pools=Room.pool_tiles(id,info[0]);var tiles=Room.floor_tiles(id,info[0]);var wet=0;var ids={}
  var points=[]
  for z in info[0].y:
   for x in info[0].x:
    var cell=Vector2i(x,z)
    if not Room.is_pool(pools,info[0],cell):continue
    wet+=1;var tile=tiles.decode_u16((z*info[0].x+x)*2);ids[tile]=ids.get(tile,0)+1
    check(tile>=1282 and tile<=1297,"Original pool mask uses a source water tile")
    var center:Vector2=info[1]+Vector2(cell)*3.
    for step:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
     var stand=center+Vector2(step)*3.
     if connected.has(stand):points.append([stand,center])
  points.sort_custom(func(a,b):return a[0].distance_squared_to(row[1])<b[0].distance_squared_to(row[1]))
  var clear_points=points.filter(func(point):return clear_view(point[0]))
  if clear_points.size()>=2:points=clear_points
  check(points.size()>=2,"Two source-connected pool shore views exist")
  var nodes=[];var old=[];var native=[];var surfaces=[]
  for name in ["ArchivedCavePools","CavePoolShore","CaveBankStones","ArchivedUnderseaShoreCliffs"]:
   var matches=game.world.map_features.find_children(name,"MeshInstance3D",true,false);check(matches.size()==1,"Original pool and bank owner exists")
   for node in matches:
    nodes.append(node);old.append([node.material_override,node.global_transform,var_to_bytes(node.mesh.surface_get_arrays(0))])
    surfaces.append({"name":str(node.name),"vertices":node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(),"placements":node.get_meta("archived_placements",0),"faces":node.get_meta("archived_faces",0)})
    var source:ShaderMaterial=node.get_active_material(0)
    if active:
     var expected=Finish.shader if name=="ArchivedCavePools" else Finish.Ground.FLOOR if name=="CavePoolShore" else Finish.bank_shader
     check(source.shader==expected,"Default playable map owns reviewed pool/bank shader")
     if name=="ArchivedCavePools":
      source=ShaderMaterial.new();source.shader=Finish.Pool;source.set_shader_parameter("floor_atlas",Room.UnderseaFloor);source.set_shader_parameter("original_palette",true)
     else:
      var atlas=source.get_shader_parameter("source_floor")
      check(atlas==Room.UnderseaFloor if name=="CavePoolShore" else atlas==preload("res://assets/maps/falan/undersea_props.png") if name=="CaveBankStones" else atlas==preload("res://assets/maps/falan/undersea_shore_faces.png"),"Source atlas remains scoped to original surface")
      source=Room.painted_atlas(atlas);source.set_shader_parameter("original_palette",true);source.set_shader_parameter("route_finish",0.)
      if name!="CavePoolShore":source.set_shader_parameter("alpha_cutout",true)
    native.append(source)
  var views=[points[0]]
  for point in points:
   if point[0].distance_to(views[0][0])>=3. and point[0].distance_to(views[0][0])<=9.:views.append(point);break
  check(views.size()==2,"Second pool view has a distinct reachable angle")
  var was_paused=paused;var game_was_paused=game.paused;paused=true;game.paused=true
  for i in views.size():
   var point:Vector2=views[i][0];var toward:Vector2=views[i][1]
   game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
   check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Pool-side viewpoint retains native clearance")
   var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="floor%d-pool-angle%d"%[id,i+1]
   for j in nodes.size():nodes[j].material_override=native[j]
   await normal_shot(label+"-before",yaw)
   for j in nodes.size():nodes[j].material_override=old[j][0] if active else Finish.water(native[j]) if nodes[j].name=="ArchivedCavePools" else Finish.shore(native[j]) if nodes[j].name=="CavePoolShore" else Finish.bank(native[j])
   await normal_shot(label+"-after",yaw)
   var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player pool pair")
   for j in nodes.size():check(nodes[j].global_transform==old[j][1] and var_to_bytes(nodes[j].mesh.surface_get_arrays(0))==old[j][2],"Every original pool/bank vertex, UV and transform remains exact")
  for j in nodes.size():nodes[j].material_override=old[j][0]
  game.paused=game_was_paused;paused=was_paused
  census.append({"floor":id,"source_water_cells":wet,"source_graphics":ids,"views":var_to_str(views),"surfaces":surfaces})
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"captures":frames,"census":census,"active":active,"scope":"Actual active pool/bank material comparison; exact current material renders after, original palette materials before. Source water masks, placements, mesh arrays/transforms and collision unchanged. Mixed shore overlays retain source alpha cutout; saturated original blue water/grey stone identify finish. Normal camera, connected source-open viewpoints; no walking or smoothness claim." if active else "Temporary pool/bank material comparison only; source masks, placements, all mesh arrays and collision unchanged. Normal camera, connected source-open viewpoints; no walking or smoothness claim."},"  "));f.close();print("SEA_POOL_REVIEW checks=",checks," failures=",failures);quit(1 if failures else 0)
