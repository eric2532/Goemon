extends "res://tests/forest-shrine/east_10074_region_review.gd"
## Full prepared TreeSea population and existing forest objects, using normal source travel.
const Metrics=preload("res://tests/forest-shrine/army_benchmark_metrics.gd")
const Nature=preload("res://scripts/forest/forest_east_nature.gd")
var forest_samples=[]
func candidate_swap()->bool:return false
func review_path()->String:return Rounded.ROOT+"TreeSea Foreground Recheck2026-12-03/"
func review_source_paths()->Array:
 return super.review_source_paths()+["tests/forest-shrine/east_10074_forest_runtime_review.gd","tests/forest-shrine/east_10074_region_review.gd","scripts/forest/forest_world.gd","scripts/forest/forest_game.gd","scripts/forest/forest_model.gd","scripts/forest/forest_original_water_camera.gd","scripts/forest/forest_east_nature.gd","assets/maps/falan/east_region/nature/data.json"]
func run():
 var frozen=Sources.snapshot(review_source_paths())
 root.size=Vector2i(1440,900);root.title="Cross Gate · TreeSea normal population"
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-treesea-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit()
 game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false)
 game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(review_path()))
 var id=Maps.runtime_id(11032);var entry=walk_cell(id,Vector2i(116,102))
 check(Region.travel_source(game,11032,entry),"Proper source owner accepts TreeSea")
 for i in 600:
  await physics_frame
  if not game.transitioning and game.model.falan_floor==id:break
 check(not game.transitioning and game.model.falan_floor==id,"Proper source owner loads TreeSea without replacement")
 if game.model.falan_floor==id:
  use_camera_component(id,entry)
  var density=tree_density(id);check(density.total==965 and density.peak_block==51,"TreeSea preserves965source tree objects and all51in its densest12tile block")
  # Normal source staging and native import finish on subsequent physics ticks.
  for i in 240:
   if game.model.enemies.size()==240 and game.army_runtime.handles.size()==240:break
   await physics_frame
  check(game.model.enemies.size()==240 and game.army_runtime.handles.size()==240,"TreeSea retains its normal240native enemies")
  for angle in 2:
   var wanted=Vector2i(116,102)if angle==0 else Vector2i(128,99);var stand=walk_cell(id,wanted);var at=Maps.point(id,stand)
   await position_at(at)
   check(game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Dense forest reachable stand "+str(angle))
   var toward=(Maps.point(id,Vector2i(124,101))-at).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);game.camera_rig.pitch=.32;game.camera_rig.reset_follow()
   for i in 30:await physics_frame;game.camera_rig.update_camera(1./60.)
   await capture("treesea-dense-"+str(angle),11032,stand,"unchanged dense source forest and normal240native enemies; reachable ordinary perspective")
   await measure_forest(angle,stand,density)
   if angle==0:
    await measure_old10074_reference(angle,stand,density)
    await walk_dense_path(id,at)
 var changed=Sources.changed(frozen);check(changed.is_empty(),"Forest runtime sources stayed frozen")
 var file=FileAccess.open(review_path()+"review.json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"checks":checks,"failures":errors,"captures":captures,"observations":observations,"samples":forest_samples,"source_hashes":frozen,"source_changed":changed,"scope":"Short rendered scenery sample and real input crossing with the normal source population. Diagnostic invincibility, cards disabled and autoattack off; no injected enemies, count/quality reductions, long-session or sustained-combat qualification."},"  "));file.close()
 print("EAST_TREESEA_RUNTIME_RESULT checks=",checks," failures=",errors," captures=",captures.size());await finish()
func tree_density(id:int)->Dictionary:
 var state:Dictionary=Maps.state(id);var cells=state.size.x*state.size.y;var total=0;var peak=0;var counts={}
 for index in cells:
  var serial=state.raw.decode_u16(20+(cells+index)*2)
  if serial<1000:continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)]
  var kind:String=Landmarks.data().graphics.get(str(serial),{}).get("kind","")
  var nature_kind:String=Nature.data().graphics.get(str(serial),{}).get("kind","")
  if not NativeTrees.owns(serial)and Maps.Forms.kind(serial,false,g)!="tree"and kind not in["tree","seasonal_tree","native_canopy_tree"]and nature_kind!="source_canopy_tree":continue
  total+=1;var cell=Vector2i(index%state.size.x,index/state.size.x);var block=Vector2i(cell.x/12,cell.y/12);counts[block]=int(counts.get(block,0))+1
  if block==Vector2i(10,8):peak+=1
 var volume=0
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",-1))==10074 and node.multimesh.mesh.get_meta("east_rounded_leaf_volume",false):volume+=node.multimesh.instance_count
 check(volume==10,"TreeSea keeps all10live10074volume trees")
 return{"total":total,"peak_block":peak,"peak_source_rect":[120,96,12,12],"live10074":volume,"raw_sha256":state.raw.hex_encode().sha256_text()}
func measure_forest(angle:int,stand:Vector2i,density:Dictionary,art_phase:String="canonical"):
 root.grab_focus();RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
 print("EAST_TREESEA_FOCUS_READY pid=",OS.get_process_id()," angle=",angle," phase=",art_phase)
 var focus_deadline=Time.get_ticks_msec()+90000
 while Time.get_ticks_msec()<focus_deadline:
  if DisplayServer.window_is_focused():break
  await process_frame
 check(DisplayServer.window_is_focused(),"Rendered forest receives foreground window focus "+str(angle))
 if not DisplayServer.window_is_focused():
  forest_samples.append({"angle":angle,"art_phase":art_phase,"measurement_skipped":"Window focus unavailable; no background timing substituted","density":density,"seed":game.model.seed_value,"native_enemies":game.model.enemies.size(),"native_handles":game.army_runtime.handles.size(),"geometry_ownership":geometry_ownership()});save_samples();return
 for i in 60:await process_frame
 var frames=[];var cpu=[];var render_cpu=[];var render_gpu=[];var draws=[];var primitives=[];var focused=0;var min_enemies=game.model.enemies.size();var min_handles=game.army_runtime.handles.size();var previous=Time.get_ticks_usec()
 for i in 600:
  await process_frame
  var now=Time.get_ticks_usec();frames.append((now-previous)*.001);previous=now
  cpu.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.);render_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()));render_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
  draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME));primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
  min_enemies=mini(min_enemies,game.model.enemies.size());min_handles=mini(min_handles,game.army_runtime.handles.size())
  if DisplayServer.window_is_focused():focused+=1
 check(min_enemies==240 and min_handles==240,"Full240native enemies persist through forest sample "+str(angle))
 check(focused==600,"Every measured forest frame retains foreground focus "+str(angle))
 var row={"angle":angle,"art_phase":art_phase,"stand":[stand.x,stand.y],"density":density,"seed":game.model.seed_value,"frame_ms":Metrics.summary(frames),"frames":frames,"engine_process_ms":Metrics.summary(cpu),"render_cpu_ms":Metrics.summary(render_cpu),"render_gpu_ms":Metrics.summary(render_gpu),"gpu_timing_available":render_gpu.any(func(value):return value>0.),"global_draw_calls":counter_summary(draws),"global_primitives":counter_summary(primitives),"minimum_enemies":min_enemies,"minimum_native_handles":min_handles,"foreground_fraction":float(focused)/600.,"device":RenderingServer.get_video_adapter_name(),"rendering_method":RenderingServer.get_current_rendering_method(),"resolution":var_to_str(root.size),"max_fps":Engine.max_fps,"vsync":DisplayServer.window_get_vsync_mode(),"camera":var_to_str(game.camera_rig.camera.global_transform)}
 row.geometry_ownership=geometry_ownership()
 forest_samples.append(row);var display=row.duplicate();display.erase("frames");print("EAST_TREESEA_FRAMES ",JSON.stringify(display));save_samples()
func counter_summary(values:Array)->Dictionary:
 var result=Metrics.summary(values);return{"mean":result.mean_ms,"p95":result.p95_ms,"p99":result.p99_ms,"maximum":result.max_ms}
func save_samples():
 var file=FileAccess.open(review_path()+"frame-checkpoint.json",FileAccess.WRITE);file.store_string(JSON.stringify(forest_samples,"  "));file.close()
func measure_old10074_reference(angle:int,stand:Vector2i,density:Dictionary):
 var g:Dictionary=Maps.Art.data().graphics["10074"];var spec:Dictionary=NativeTrees.data().graphics["10074"]
 var old_mesh:Mesh=NativeTrees.Base.owner_frame(NativeTrees.Traced.native_canopy(g,spec))
 var originals=[];var fog_before=game.world.fog_materials.duplicate();var owned_count=game.world.map_features.get_meta("recovered_canopy_owned_meshes",0)
 var nav=var_to_bytes(game.army_runtime.navigation_data(game.model,true));var count_=0
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",-1))!=10074:continue
  originals.append([node,node.multimesh]);count_+=node.multimesh.instance_count
  var private_multimesh:MultiMesh=node.multimesh.duplicate();private_multimesh.mesh=old_mesh;node.multimesh=private_multimesh
 check(count_==10,"Private prior-art reference keeps all10original10074placements")
 preload("res://scripts/forest/forest_wind_meadow_art.gd").register_recovered_canopies(game.world,game.world.map_features)
 await measure_forest(angle,stand,density,"prior-native-canopy-private-reference")
 for row in originals:row[0].multimesh=row[1]
 game.world.fog_materials=fog_before;game.world.map_features.set_meta("recovered_canopy_owned_meshes",owned_count)
 check(nav==var_to_bytes(game.army_runtime.navigation_data(game.model,true)),"Prior-art frame reference leaves exact Native navigation unchanged")
 check(originals.all(func(row):return row[0].multimesh.mesh.get_meta("east_rounded_leaf_volume",false)),"Frame reference restores accepted production volume")
func geometry_ownership()->Dictionary:
 var camera:Camera3D=game.camera_rig.camera;var subtrees={};var families={}
 for node:GeometryInstance3D in game.find_children("*","GeometryInstance3D",true,false):
  var path=String(game.get_path_to(node));var subtree="map_features"if game.world.map_features.is_ancestor_of(node)else path.get_slice("/",0)
  var mesh:Mesh=null;var count_=1;var box:AABB
  if node is MultiMeshInstance3D:
   if node.multimesh==null:continue
   mesh=node.multimesh.mesh;count_=node.multimesh.instance_count if node.multimesh.visible_instance_count<0 else node.multimesh.visible_instance_count;box=node.global_transform*node.multimesh.get_aabb()
  elif node is MeshInstance3D:mesh=node.mesh;box=node.global_transform*node.get_aabb()
  else:box=node.global_transform*node.get_aabb()
  var surfaces=mesh.get_surface_count()if mesh!=null else 1
  var visible=node.is_visible_in_tree()and(node.layers&camera.cull_mask)!=0
  var in_frustum=visible and box_in_frustum(camera,box)
  var serial=int(node.get_meta("source_graphic",mesh.get_meta("east_source_graphic",-1)if mesh!=null else -1))
  var family=str(serial)if serial>=0 else node.get_class()
  for grouping in[[subtrees,subtree],[families,family]]:
   var table:Dictionary=grouping[0];var key:String=grouping[1]
   if not table.has(key):table[key]={"geometry_nodes":0,"visible_nodes":0,"frustum_nodes":0,"visible_surfaces":0,"frustum_surfaces":0,"mounted_instances":0,"chunk_submitted_instances":0}
   var row:Dictionary=table[key];row.geometry_nodes+=1;row.mounted_instances+=count_
   if visible:row.visible_nodes+=1;row.visible_surfaces+=surfaces
   if in_frustum:row.frustum_nodes+=1;row.frustum_surfaces+=surfaces;row.chunk_submitted_instances+=count_
  if node is MultiMeshInstance3D and in_frustum and serial>=0:
   var row:Dictionary=families[family]
   if not row.has("individual_frustum_instances"):row.individual_frustum_instances=0
   for i in count_:
    if box_in_frustum(camera,node.global_transform*node.multimesh.get_instance_transform(i)*mesh.get_aabb()):row.individual_frustum_instances+=1
 return{"subtrees":subtrees,"source_families":families,"scope":"Visible GeometryInstances and surface estimates, separated from actual global draw counters. Frustum bounds do not measure occlusion; shadows/depth/multiple light passes can submit additional draws. HUD CanvasItems are outside GeometryInstance census."}
func box_in_frustum(camera:Camera3D,box:AABB)->bool:
 var inside=camera.global_position-camera.global_basis.z*10.
 for plane:Plane in camera.get_frustum():
  var sign_=1. if plane.distance_to(inside)>=0. else -1.;var all_outside=true
  for corner in 8:
   if plane.distance_to(box.get_endpoint(corner))*sign_>=0.:all_outside=false;break
  if all_outside:return false
 return true
func walk_dense_path(id:int,start:Vector2):
 var selected=Vector2.ZERO;var found=false
 for direction in[Vector2.DOWN,Vector2.UP,Vector2.LEFT,Vector2.RIGHT]:
  var finish_=start+direction*6.;var clear=true
  for sample in 13:
   var at=start.lerp(finish_,sample/12.);var point=Vector3(at.x,0,at.y)
   if not game.model.terrain.disk_clear(point,.55)or game.model.scenery_obstacles.values().any(func(box):return box.grow(.55).has_point(point)):clear=false
  if clear and game.army_runtime.native.can_reach_ally(game.model.world_point(start),game.model.world_point(finish_),.55*game.model.falan_scale):selected=finish_;found=true;break
 check(found,"Dense forest has an unchanged6mNative-clear normal movement leg")
 if not found:return
 var model_before=game.model;var reached=[]
 for target in[selected,start]:
  var toward=(target-map_position()).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);Input.action_press("move_forward")
  for i in 240:
   await physics_frame;game.camera_rig.update_camera(1./60.)
   if game.model!=model_before or map_position().distance_to(target)<.3:break
  Input.action_release("move_forward")
  for i in 4:await physics_frame
  reached.append(game.model==model_before and map_position().distance_to(target)<.65)
 check(reached.all(func(value):return value)and game.model.falan_floor==id,"Normal input crosses the dense forest path and returns without map/collision changes")
 observations.append({"normal_input_crossing":{"start":var_to_str(start),"end":var_to_str(selected),"both_legs_reached":reached,"final":var_to_str(map_position()),"native_enemies":game.model.enemies.size(),"native_handles":game.army_runtime.handles.size()}})
