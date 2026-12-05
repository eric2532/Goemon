extends "res://tests/forest-shrine/east_village_props_review.gd"
const Models=preload("res://scripts/forest/forest_east_minokia_arch_gates.gd")
const Pins=preload("res://tests/forest-shrine/east_review_sources.gd")
const Army=preload("res://scripts/forest/crowd/army_runtime.gd")
const OUT_GATE="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates/Legacy Owners/"
var records=[]
var gate_views=[]
func after()->bool:return "--canonical"in OS.get_cmdline_user_args()
func family_root()->String:return OUT_GATE
func output()->String:return family_root()+("Canonical/"if after()else"Before/")
func extra_gate_source_paths()->Array:return []
func gate_model(serial:int,g:Dictionary)->Mesh:return Models.mesh(serial,g)
func expected_gate_model(serial:int,g:Dictionary)->Mesh:return gate_model(serial,g)if after()else Props.mesh(serial)
func preferred_gate_views()->Array:return [Vector2i(63,73),Vector2i(63,67)]if review_area=="il_village"else[Vector2i(58,36),Vector2i(58,27)]
func road_clear_point(at:Vector2)->bool:
 var p=Vector3(at.x,game.model.surface_height(at.x,at.y)+.5,at.y)
 return game.model.terrain.disk_clear(p,.55)and not game.model.scenery_obstacles.values().any(func(box):return box.grow(.55).has_point(p))
func open_cell(cell:Vector2i)->bool:
 var size_=Vector2i(90,120)if review_area=="il_village"else Vector2i(100,100)
 if not Rect2i(Vector2i.ZERO,size_).has_point(cell):return false
 if not anchor_cells.has(cell):anchor_cells[cell]=road_clear_point(village_cell(cell))
 return anchor_cells[cell]
func digest_gate(value:Variant)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(value));return h.finish().hex_encode()
func pieces()->Array:return [[11075,Vector2i(60,71)]]if review_area=="il_village"else[[11075,Vector2i(57,33)],[11076,Vector2i(60,33)]]
func original_gate()->Node3D:return game.world.find_child("IlVillageTimberGate"if review_area=="il_village"else"AlyutNorthGate",true,false)
func old_leaf_root(node:Node)->bool:
 return node is Node3D and node.get_parent()==original_gate()and node.transform.is_equal_approx(Transform3D(Basis(Vector3.UP,PI*.5),Vector3(0,0,6)))
func duplicate_gate_box(node:MultiMeshInstance3D,_pose:Transform3D)->bool:return review_area=="alyut"and old_leaf_root(node.get_parent())
func expected_duplicate_gate_boxes()->int:return 0 if after()or review_area=="il_village"else 8
func protected_state()->Dictionary:
 var npcs=[];var physics=[];var props=[];var gate_parts=[];var old_leaves=0
 for node:Sprite3D in game.world.find_children("*","Sprite3D",true,false):
  var record:Dictionary=node.get_meta("npc_record",{})
  if not record.is_empty():npcs.append(var_to_str(record))
 for node:CollisionShape3D in game.world.map_features.find_children("*","CollisionShape3D",true,false):
  physics.append(var_to_str([node.global_transform,node.shape.get_class(),node.shape.size if node.shape is BoxShape3D else node.shape.get_debug_mesh().get_aabb(),node.get_parent().collision_layer,node.get_parent().collision_mask]))
 for node:MultiMeshInstance3D in game.world.map_features.find_children("NativeEastVillageProp_*","MultiMeshInstance3D",true,false):
  for i in node.multimesh.instance_count:props.append(var_to_str([node.get_meta("source_graphic"),node.global_transform*node.multimesh.get_instance_transform(i)]))
 var gate=original_gate();check(gate!=null,"Existing procedural village gate remains present")
 if gate!=null:
  for node:MultiMeshInstance3D in gate.find_children("*","MultiMeshInstance3D",true,false):
   for i in node.multimesh.instance_count:
    var pose=node.global_transform*node.multimesh.get_instance_transform(i)
    if duplicate_gate_box(node,gate.global_transform.affine_inverse()*pose):old_leaves+=1;continue
    gate_parts.append(var_to_str([pose,node.multimesh.mesh.get_aabb()]))
 npcs.sort();physics.sort();props.sort();gate_parts.sort()
 check(old_leaves==expected_duplicate_gate_boxes(),"Only the reviewed duplicate visual boxes differ between phases")
 return {"native":digest_gate(Army.navigation_data(game.model)),"obstacles":digest_gate(game.model.scenery_obstacles),"links":digest_gate(game.model.get_meta("falan_links")),"npcs":npcs,"physics":physics,"all_native_prop_poses":props,"retained_procedural_gate_parts":gate_parts,"seed":game.model.seed_value,"village_props_source":FileAccess.get_sha256(Props.ROOT+"data.json"),"il_hybrid":FileAccess.get_sha256("res://assets/maps/falan/east_region/il_source_completion/hybrid-map.bin"),"alyut_hybrid":FileAccess.get_sha256("res://assets/maps/falan/east_region/alyut_source_completion/hybrid-map.bin"),"alyut_source_data":FileAccess.get_sha256("res://assets/maps/falan/east_region/alyut_source_completion/map-data.json")}
func target_bounds()->AABB:
 var result:AABB;var first=true;var found=[];var expected={}
 for item in pieces():expected[int(item[0])]=item[1]
 for node:MultiMeshInstance3D in game.world.map_features.find_children("NativeEastVillageProp_*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if not expected.has(serial):continue
  var g:Dictionary=Props.data().graphics[str(serial)];var model=gate_model(serial,g)
  check(node.multimesh.mesh==expected_gate_model(serial,g),"Actual village batch uses expected old relief or saved native gate "+str(serial))
  for i in node.multimesh.instance_count:
   var pose=node.global_transform*node.multimesh.get_instance_transform(i);var bounds=pose*(Props.mesh(serial).get_aabb().merge(model.get_aabb()));result=bounds if first else result.merge(bounds);first=false
   var cell:Vector2i=expected[serial];var at=game.model.world_point(village_cell(cell))
   check(Vector2(pose.origin.x-at.x,pose.origin.z-at.z).length()<.002,"Original source cell and world anchor "+str(serial))
   found.append(serial)
 var wanted=expected.keys();wanted.sort();found.sort();check(found==wanted,"Every original gate piece occurs exactly once")
 return result
func choose_view(preferred:Vector2i,second:bool,bounds:AABB)->Dictionary:
 var target=bounds.get_center();var first_eye:Vector3=str_to_var(gate_views[0].camera).origin if second else Vector3.ZERO
 for offset in[Vector2i.ZERO,Vector2i(0,-3),Vector2i(0,3),Vector2i(-3,0),Vector2i(3,0)]:
  var cell=walkable_anchor(preferred+offset)
  if not connected_anchors(walkable_anchor(Vector2i(46,31)if review_area=="il_village"else Vector2i(67,65)),cell):continue
  await position_at(village_cell(cell));var toward=(Vector2(target.x,target.z)/game.model.falan_scale-map_position()).normalized()
  for pitch in[.32,.65,1.1]:
   for orbit in[0.,.6,-.6,1.,-1.]:
    game.camera_rig.yaw=atan2(-toward.x,-toward.y)+orbit;game.camera_rig.pitch=pitch;game.camera_rig.reset_follow()
    for i in 12:await physics_frame;game.camera_rig.update_camera(1./60.)
    var camera:Camera3D=game.camera_rig.camera;camera.look_at(target);camera.reset_physics_interpolation();var framed=not bounds.grow(.25).has_point(camera.global_position)
    for i in 8:framed=framed and camera.is_position_in_frustum(bounds.get_endpoint(i))
    var angle=rad_to_deg(acos(clampf(Vector2(first_eye.x-target.x,first_eye.z-target.z).normalized().dot(Vector2(camera.global_position.x-target.x,camera.global_position.z-target.z).normalized()),-1.,1.)))if second else 0.
    if framed and(not second or angle>35.)and map_position().distance_to(village_cell(cell))<.5:return {"cell":[cell.x,cell.y],"camera":var_to_str(camera.global_transform),"angle":angle,"ordinary_camera_distance":game.camera_rig.current_distance,"bounds":var_to_str(bounds),"actual_map_position":var_to_str(map_position())}
 return {}
func capture_gate(name_:String,view:Dictionary):
 var cell=Vector2i(view.cell[0],view.cell[1]);check(open_cell(cell),"Recorded gate stand remains on the original walk grid")
 await position_at(village_cell(cell));check(map_position().distance_to(village_cell(cell))<.5,"Normal player physics retains the recorded gate stand");game.camera_rig.camera.global_transform=str_to_var(view.camera);game.camera_rig.camera.reset_physics_interpolation();game.ui.hide();game.set_process(false);root.show();root.grab_focus()
 for i in 6:await process_frame
 var drawn=[false];var fresh=func():drawn[0]=true
 RenderingServer.frame_post_draw.connect(fresh,CONNECT_ONE_SHOT);RenderingServer.force_draw(false)
 for i in 30:
  if drawn[0]:break
  await process_frame
 if RenderingServer.frame_post_draw.is_connected(fresh):RenderingServer.frame_post_draw.disconnect(fresh)
 check(drawn[0],"Fresh actual village gate frame "+name_)
 if drawn[0]:
  check(root.get_texture().get_image().save_png(output()+name_+".png")==OK,"Saved actual village gate "+name_)
  captures.append({"name":name_,"area":review_area,"cell":view.cell,"camera":var_to_str(game.camera_rig.camera.global_transform),"window_focused":DisplayServer.window_is_focused()})
 game.set_process(true);game.ui.show()
func walk_road(start:Vector2i,end:Vector2i)->Dictionary:
 var at=village_cell(start);var goal=village_cell(end);var direction=(goal-at).normalized();var clear=true
 for i in 25:
  var p=at.lerp(goal,float(i)/24.);clear=clear and road_clear_point(p)
 check(clear,"Original gate road is clear for normal input")
 if not clear:return {"passed":false,"start":[start.x,start.y],"end":[end.x,end.y]}
 await position_at(at);var model=game.model;game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for i in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6 or game.model!=model:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 var passed=game.model==model and map_position().distance_to(goal)<.85;check(passed,"Normal input crosses the original village road")
 return {"start":[start.x,start.y],"end":[end.x,end.y],"passed":passed,"actual":var_to_str(map_position())}
func original_road_pair()->Array:
 if review_area=="alyut":return [Vector2i(58,35),Vector2i(58,31)]
 # Il's single leaf is beside a closed source footprint, not a new passage through it.
 for start:Vector2i in[Vector2i(61,73),Vector2i(gate_views[0].cell[0],gate_views[0].cell[1]),Vector2i(gate_views[1].cell[0],gate_views[1].cell[1])]:
  for delta:Vector2i in[Vector2i(0,-4),Vector2i(-2,0),Vector2i(0,-2),Vector2i(2,0),Vector2i(0,2)]:
   var end=start+delta;var a=village_cell(start);var b=village_cell(end);var clear=true
   for i in 25:
    var p=a.lerp(b,float(i)/24.);clear=clear and road_clear_point(p)
   if clear and connected_anchors(walkable_anchor(Vector2i(46,31)),start):return [start,end]
 return []
func review_village(area:String,source:int):
 review_area=area;anchor_cells.clear();gate_views.clear();await open_area("east_gate"if area=="il_village"else"north_coast");await site(source,area);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting()
 var first_capture=captures.size();var bounds=target_bounds();var protected=protected_state();var prior={}
 if after():
  prior=JSON.parse_string(FileAccess.get_file_as_string(family_root()+"Before/"+str(source)+".json"));prior.protected.seed=int(prior.protected.seed);check(prior.protected==protected,"Complete gameplay, source, palisade and all native prop anchors match before");gate_views=prior.views
 elif "--replay-before"in OS.get_cmdline_user_args():gate_views=JSON.parse_string(FileAccess.get_file_as_string(family_root()+"Historical Il road probe/Before/"+str(source)+".json")).views
 else:
  var preferred=preferred_gate_views()
  for i in 2:
   var view=await choose_view(preferred[i],i==1,bounds);check(not view.is_empty(),"Found original arrival-connected gate view "+str(i))
   if view.is_empty():break
   gate_views.append(view)
 for i in gate_views.size():await capture_gate(str(source)+("-normal"if i==0 else"-second"),gate_views[i])
 var crossings=[];var road=[Vector2i(prior.crossings[0].start[0],prior.crossings[0].start[1]),Vector2i(prior.crossings[0].end[0],prior.crossings[0].end[1])]if after()else original_road_pair()
 check(road.size()==2,"An existing nearby arrival-connected road is available")
 if road.size()==2:crossings.append(await walk_road(road[0],road[1]));crossings.append(await walk_road(road[1],road[0]))
 check(protected_state()==protected,"Review movement leaves all protected village ownership unchanged")
 var record={"source":source,"protected":protected,"views":gate_views.duplicate(true),"captures":captures.slice(first_capture),"crossings":crossings,"scope":"Actual current joined owner, no private map/model swap; literal before poses in canonical phase. Normal input and full gameplay/palisade/source preservation. Image inspection is separate."};records.append(record)
 var f=FileAccess.open(output()+str(source)+".json",FileAccess.WRITE);f.store_string(JSON.stringify(record,"  "));f.close();print("LEGACY_ARCH_GATE_MAP source=",source," views=",gate_views.size()," failures=",errors)
func run():
 var paths=[get_script().resource_path,"scripts/forest/forest_east_village_props.gd","scripts/forest/forest_freyja_destination_art.gd","scripts/forest/forest_il_laruka_art.gd","scripts/forest/forest_east_alyut_source_completion.gd","scripts/forest/forest_freyja_regions.gd","scripts/forest/forest_east_minokia_arch_gates.gd",Props.ROOT+"data.json",Models.ROOT+"data.json",Models.ROOT+"11075.res",Models.ROOT+"11076.res"]
 paths.append_array(extra_gate_source_paths())
 var hashes=Pins.snapshot(paths);root.size=Vector2i(1440,900);root.title="Cross Gate · Original Il and Alyut gate review";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output()))
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-legacy-arches-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var original_smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=original_smoke;game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 check(game.model.seed_value==90824,"Matched village review pins the existing deterministic seed")
 await review_village("il_village",2000);await review_village("alyut",2400)
 var changed=Pins.changed(hashes);check(changed.is_empty(),"Village gate source pins stay frozen through review")
 var f=FileAccess.open(output()+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":errors,"maps":records,"captures":captures,"source_hashes":hashes,"source_changed":changed},"  "));f.close();print("LEGACY_ARCH_GATES_REVIEW checks=",checks," failures=",errors," captures=",captures.size());await finish()
