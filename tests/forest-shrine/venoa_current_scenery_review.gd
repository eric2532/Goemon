extends "res://tests/forest-shrine/original_maps_test.gd"
var OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Initial/"
var frames=[]
var road_crossing={}
func normal_shot(label:String,yaw:float):
 game.camera_rig.yaw=yaw;game.camera_rig.pitch=game.COMBAT_CAMERA_PITCH;game.camera_rig.distance=game.ViewPreferences.CAMERA_DEFAULT
 game.camera_rig.combat_camera_angle=0;game.camera_rig.character_screen_offset=0;game.camera_rig.reset_follow()
 game.camera_rig.current_distance=game.camera_rig.combat_distance();game.camera_rig.update_camera(0.,true);game.camera_rig.camera.reset_physics_interpolation();game.ui.hide();root.show();root.grab_focus()
 for i in 5:await process_frame
 var drawn=[false];var fresh=func():drawn[0]=true
 RenderingServer.frame_post_draw.connect(fresh,CONNECT_ONE_SHOT);RenderingServer.force_draw(false)
 for i in 30:
  if drawn[0]:break
  await process_frame
 if RenderingServer.frame_post_draw.is_connected(fresh):RenderingServer.frame_post_draw.disconnect(fresh)
 check(drawn[0],"Fresh normal Explore frame "+label)
 if drawn[0]:check(root.get_texture().get_image().save_png(OUT_CURRENT+label+".png")==OK,"Saved current village view")
 frames.append({"name":label,"camera":var_to_str(game.camera_rig.camera.global_transform),"player":var_to_str(game.player.global_position),"yaw":yaw,"pitch":game.camera_rig.pitch,"distance_setting":game.camera_rig.distance,"fov":game.camera_rig.camera.fov,"window_focused":DisplayServer.window_is_focused()})
 game.ui.show()
func run():
 if OS.get_cmdline_user_args().has("--roof-cull-diagnostic"):OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Cull Diagnostic/"
 if OS.get_cmdline_user_args().has("--eave-junction"):OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Eave Junction/Matched/"
 if OS.get_cmdline_user_args().has("--matched-roof"):OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Matched Roof Finish/"
 if OS.get_cmdline_user_args().has("--matched-walls"):OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Matched Walls/"
 if OS.get_cmdline_user_args().has("--isolate-walls"):OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Isolation/"
 root.size=Vector2i(1440,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-current-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 Tour.travel(game,Tour.Regions.layout("venoa"),{"arrival":Tour.Regions.entry_point("venoa"),"yaw":PI*.5,"velocity":Vector3.ZERO})
 for i in 30:await physics_frame
 game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 check(game.model.falan_area=="venoa","Current source loads the original Venoa village owner")
 var buildings=[]
 for node:MeshInstance3D in game.world.map_features.find_children("BlueCGVillageBuilding_*","MeshInstance3D",true,false):buildings.append({"name":str(node.name),"pose":var_to_str(node.global_transform),"bounds":var_to_str(node.mesh.get_aabb())})
 print("VENOA_CURRENT_BUILDINGS ",JSON.stringify(buildings))
 if OS.get_cmdline_user_args().has("--matched-walls") or OS.get_cmdline_user_args().has("--matched-roof") or OS.get_cmdline_user_args().has("--roof-cull-diagnostic") or OS.get_cmdline_user_args().has("--eave-junction"):
  await matched_walls()
 elif OS.get_cmdline_user_args().has("--isolate-walls"):
  var native=game.world.map_features.find_children("NativeVenoaWall_*","MultiMeshInstance3D",true,false)
  for node in native:node.hide()
  await normal_shot("without-native-walls",PI*.5)
  for node in native:node.show()
  var cliffs=game.world.map_features.find_children("RubyRegionNativeCaveWall_*","MultiMeshInstance3D",true,false)
  for node in cliffs:node.hide()
  await normal_shot("without-cliffs",PI*.5)
 else:
  for i in 4:await normal_shot("gate-"+str(i),PI*.5+float(i)*PI*.5)
 var report={"road_crossing":road_crossing,"checks":checks,"failures":failures,"area":game.model.falan_area,"seed":game.model.seed_value,"entry":var_to_str(Tour.Regions.entry_point("venoa")),"buildings":buildings,"captures":frames,"scope":"Current original-entry normal Explore camera survey only. No geometry, map, collision, encounter or route edits; additional reachable matched sites still required before a scenery repair."}
 if OS.get_cmdline_user_args().has("--matched-walls"):report.scope="Two matched normal Explore views comparing archived original wall UVs and the active correction at all164 source placements; normal input crosses the original entry path. Geometry/collision/source art unchanged. Village shapes, posts and vegetation remain unfinished."
 if OS.get_cmdline_user_args().has("--matched-roof"):report.scope="Six source building forms at all seven original placements: outward roof end caps and stair risers, two matched normal Explore views reached by normal entry movement. Original vertex stations/bounds/source art/collision preserved; inferred eave lining and underside use the existing village timber material. Whole village remains unfinished."
 if OS.get_cmdline_user_args().has("--roof-cull-diagnostic"):report.scope="Temporary cull-disabled11284 material diagnostic; production building material unchanged. Second longer straight walk failed and is not accepted as a crossing."
 if OS.get_cmdline_user_args().has("--eave-junction"):report.scope="Focused11284 wall-top junction meets the four existing eave stations. Source roof/floor bounds and all five other house meshes preserved. Before is the accepted prior winding/eave-lining source. Two reachable normal camera pairs and normal entry/return movement; whole village remains unfinished."
 var file=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("VENOA_CURRENT_REVIEW checks=",checks," failures=",failures);quit(1 if failures else 0)

func matched_walls():
 var roof=OS.get_cmdline_user_args().has("--matched-roof") or OS.get_cmdline_user_args().has("--roof-cull-diagnostic") or OS.get_cmdline_user_args().has("--eave-junction")
 var owner="forest_venoa_buildings" if roof else "forest_venoa_walls"
 var current=load("res://scripts/forest/"+owner+".gd")
 var original=GDScript.new();original.source_code=FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/"+owner+"-before.gd.txt")
 if OS.get_cmdline_user_args().has("--eave-junction"):original.source_code=FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Eave Junction/forest_venoa_buildings-before.gd.txt")
 check(original.reload()==OK,"Original wall source loads for matched before views")
 var walls=game.world.map_features.find_children("BlueCGVillageBuilding_*" if roof else "NativeVenoaWall_*","MeshInstance3D" if roof else "MultiMeshInstance3D",true,false)
 if OS.get_cmdline_user_args().has("--roof-cull-diagnostic"):walls=walls.filter(func(node):return int(node.get_meta("source_graphic"))==11284)
 var count=0
 for node in walls:
  if roof:count+=1;node.mesh=original.prepare(int(node.get_meta("source_graphic")))
  else:count+=node.multimesh.instance_count;node.multimesh.mesh=original.prepare(int(node.get_meta("source_graphic")))
 check(count==(1 if OS.get_cmdline_user_args().has("--roof-cull-diagnostic") else 7 if roof else 164),"Original source placements use the same before/after owner")
 var entry=game.player.global_transform
 game.player.set_physics_process(false)
 if not roof:await normal_shot("before-entry",PI*.5)
 var start=Vector2(game.player.position.x,game.player.position.z)/game.model.falan_scale
 road_crossing=await walk_to_local(start+Vector2(-9,0))
 var inside=game.player.global_transform
 game.player.set_physics_process(false)
 await normal_shot("before-inside",PI*.4)
 var yard=inside
 if roof:
  var at=Vector2(game.player.position.x,game.player.position.z)/game.model.falan_scale
  road_crossing.second=await walk_to_local(at+Vector2(-9,0))
  yard=game.player.global_transform;game.player.set_physics_process(false)
  await normal_shot("before-yard",PI*.4)
 for node in walls:
  if roof:
   node.mesh=current.prepare(int(node.get_meta("source_graphic")))
   if OS.get_cmdline_user_args().has("--roof-cull-diagnostic"):node.mesh=two_sided_diagnostic(node.mesh)
  else:node.multimesh.mesh=current.prepare(int(node.get_meta("source_graphic")))
 game.player.global_transform=entry;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
 if not roof:await normal_shot("after-entry",PI*.5)
 game.player.global_transform=inside;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
 await normal_shot("after-inside",PI*.4)
 if roof:
  game.player.global_transform=yard;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  await normal_shot("after-yard",PI*.4)
 for i in 2:
  check(frames[i].camera==frames[i+2].camera and frames[i].player==frames[i+2].player,"Matched before/after player and normal camera for view "+str(i))
 if roof and not OS.get_cmdline_user_args().has("--roof-cull-diagnostic"):
  road_crossing.reverse=await walk_to_local(start)
 game.player.set_physics_process(true)

func walk_to_local(target:Vector2,expected_area:String="",expected_floor:int=-1)->Dictionary:
 game.player.set_physics_process(true)
 var start=Vector2(game.player.position.x,game.player.position.z)/game.model.falan_scale
 var direction=(target-start).normalized();var model=game.model
 var trace=[];var focus_recoveries=0
 root.show();root.grab_focus()
 for i in 3:await process_frame
 game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for i in 360:
  if DisplayServer.get_name()!="headless" and not DisplayServer.window_is_focused():
   Input.action_release("move_forward");root.grab_focus();focus_recoveries+=1
   await process_frame
   if not DisplayServer.window_is_focused():continue
  if not Input.is_action_pressed("move_forward"):Input.action_press("move_forward")
  await physics_frame
  var at=Vector2(game.player.position.x,game.player.position.z)/game.model.falan_scale
  if i%30==0:
   var collisions=[]
   for j in game.player.get_slide_collision_count():
    var hit=game.player.get_slide_collision(j);var body=hit.get_collider()
    collisions.append({"body":str(body.get_path()) if body is Node else str(body),"normal":var_to_str(hit.get_normal())})
   trace.append({"tick":i,"at":var_to_str(at),"input":var_to_str(Input.get_vector("move_left","move_right","move_forward","move_back")),"yaw":game.camera_rig.yaw,"focused":DisplayServer.window_is_focused(),"velocity":var_to_str(game.player.velocity),"collisions":collisions})
  if at.distance_to(target)<.5 or game.model!=model:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 var at=Vector2(game.player.position.x,game.player.position.z)/game.model.falan_scale
 var passed=game.model!=model and game.model.falan_area==expected_area and (expected_floor<0 or game.model.falan_floor==expected_floor) if not expected_area.is_empty() else game.model==model and at.distance_to(target)<.85
 var result={"start":var_to_str(start),"target":var_to_str(target),"actual":var_to_str(at),"same_map":game.model==model,"passed":passed,"trace":trace,"focus_recoveries":focus_recoveries,"expected_area":expected_area,"actual_area":game.model.falan_area,"expected_floor":expected_floor,"actual_floor":game.model.falan_floor}
 check(result.passed,"Normal movement reaches the original path or expected exit")
 for i in 10:await physics_frame
 return result

func two_sided_diagnostic(source:Mesh)->Mesh:
 var mesh=ArrayMesh.new()
 for slot in source.get_surface_count():
  mesh.add_surface_from_arrays(source.surface_get_primitive_type(slot),source.surface_get_arrays(slot))
  var material:ShaderMaterial=source.surface_get_material(slot).duplicate();var shader=Shader.new()
  shader.code=material.shader.code.replace("render_mode cull_back;","render_mode cull_disabled;")
  material.shader=shader;mesh.surface_set_material(slot,material)
 return mesh
