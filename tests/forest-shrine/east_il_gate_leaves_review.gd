extends "res://tests/forest-shrine/il_chief_review.gd"
const GateModels=preload("res://scripts/forest/forest_east_regional_gate_leaves.gd")
const IlArt=preload("res://scripts/forest/forest_il_laruka_art.gd")
const GateSources=preload("res://tests/forest-shrine/east_review_sources.gd")
const Army=preload("res://scripts/forest/crowd/army_runtime.gd")
const GATE_OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Gate Leaves/Il Owner/"
var gate:Node3D
var views=[]
var crossings=[]
func after()->bool:return "--canonical"in OS.get_cmdline_user_args()
func output()->String:return GATE_OUT+("Canonical/"if after()else"Before/")
func hash_bytes(value:Variant)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(value if value is PackedByteArray else var_to_bytes(value));return h.finish().hex_encode()
func protected_gate_state()->Dictionary:
 var npc=[]
 for node:Sprite3D in game.world.find_children("*","Sprite3D",true,false):
  var record:Dictionary=node.get_meta("npc_record",{})
  if not record.is_empty():npc.append(var_to_str(record))
 npc.sort();var physics=[]
 for shape:CollisionShape3D in gate.find_children("*","CollisionShape3D",true,false):
  physics.append(var_to_str([shape.global_transform,shape.shape.get_class(),shape.shape.size if shape.shape is BoxShape3D else shape.shape.get_debug_mesh().get_aabb(),shape.get_parent().collision_layer,shape.get_parent().collision_mask]))
 physics.sort();var boxes=[];var old_leaves=[]
 for side in [-1,1]:
  old_leaves.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.82,3.3,.82)),Vector3(0,1.65,side*3.)))
  old_leaves.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.55,3.8,.24)),Vector3(-1.3,1.9,side*2.85)))
  for height in [1.2,2.7]:old_leaves.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.47,.14,.12)),Vector3(-1.3,height,side*2.71)))
 var removed=0
 for node:MultiMeshInstance3D in gate.find_children("*","MultiMeshInstance3D",true,false):
  for i in node.multimesh.instance_count:
   var pose=node.transform*node.multimesh.get_instance_transform(i);var old=false
   for known:Transform3D in old_leaves:old=old or pose.is_equal_approx(known)
   if old:removed+=1
   else:boxes.append(var_to_str(pose))
 boxes.sort();var tower=[]
 for node:MeshInstance3D in gate.find_children("*","MeshInstance3D",true,false):
  if node.name.begins_with("IlNativeGateLeaf_"):continue
  tower.append(var_to_str([node.transform,node.mesh.get_aabb()]))
 tower.sort();check(removed==(0 if after() else 8),"Only the eight old visual post/leaf/strap boxes are replaced")
 return {"native":hash_bytes(Army.navigation_data(game.model)),"obstacles":hash_bytes(game.model.scenery_obstacles),"links":hash_bytes(game.model.get_meta("falan_links")),"npc":npc,"gate_collision":physics,"retained_palisade_boxes":boxes,"lookout_meshes":tower,"gate_transform":var_to_str(gate.global_transform),"run_seed":game.model.seed_value,"il_source_data":FileAccess.get_sha256(IlArt.IlSource.ROOT+"data.json"),"il_source_map":FileAccess.get_sha256(IlArt.IlSource.ROOT+"hybrid-map.bin"),"il_source_mask":FileAccess.get_sha256(IlArt.IlSource.ROOT+"mask.png")}
func gate_bounds()->AABB:
 var bounds:AABB;var first=true
 for pair in [[11078,-3.],[11077,3.]]:
  var local=GateModels.mesh(pair[0],IlArt.graphic(pair[0])).get_aabb();local.position+=Vector3(0,0,pair[1]);bounds=local if first else bounds.merge(local);first=false
 # The original procedural leaves extend to the other side of the same passage.
 bounds=bounds.merge(AABB(Vector3(-2.575,0,-3.41),Vector3(5.15,3.8,6.82)))
 return gate.global_transform*bounds
func choose_view(preferred:Vector2i,second:bool)->Dictionary:
 var bounds=gate_bounds();var target=bounds.get_center();var first_eye:Vector3=str_to_var(views[0].camera).origin if second else Vector3.ZERO
 for offset in [Vector2i.ZERO,Vector2i(0,-3),Vector2i(0,3),Vector2i(-3,0),Vector2i(3,0)]:
  var cell=walkable_anchor(preferred+offset)
  if not connected_anchors(walkable_anchor(Vector2i(46,31)),cell):continue
  await position_at(village_cell(cell));var toward=(Vector2(target.x,target.z)/game.model.falan_scale-map_position()).normalized()
  for pitch in [.32,.65,1.1]:
   for orbit in [0.,.6,-.6,1.,-1.]:
    game.camera_rig.yaw=atan2(-toward.x,-toward.y)+orbit;game.camera_rig.pitch=pitch;game.camera_rig.reset_follow()
    for i in 12:await physics_frame;game.camera_rig.update_camera(1./60.)
    var camera:Camera3D=game.camera_rig.camera;camera.look_at(target);camera.reset_physics_interpolation();var framed=not bounds.grow(.25).has_point(camera.global_position)
    for i in 8:framed=framed and camera.is_position_in_frustum(bounds.get_endpoint(i))
    var angle=rad_to_deg(acos(clampf(Vector2(first_eye.x-target.x,first_eye.z-target.z).normalized().dot(Vector2(camera.global_position.x-target.x,camera.global_position.z-target.z).normalized()),-1.,1.)))if second else 0.
    if framed and(not second or angle>35.):return {"cell":[cell.x,cell.y],"camera":var_to_str(camera.global_transform),"angle":angle,"pitch":pitch,"ordinary_camera_distance":game.camera_rig.current_distance,"bounds":var_to_str(bounds)}
 return {}
func capture_gate(name_:String,view:Dictionary):
 var cell=Vector2i(view.cell[0],view.cell[1]);check(open_cell(cell)and connected_anchors(walkable_anchor(Vector2i(46,31)),cell),"Gate view uses the existing entrance-connected walk grid")
 await position_at(village_cell(cell));var pose:Transform3D=str_to_var(view.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation();game.ui.hide();game.set_process(false);root.show();root.grab_focus()
 for i in 6:await process_frame
 var drawn=[false];var fresh=func():drawn[0]=true
 RenderingServer.frame_post_draw.connect(fresh,CONNECT_ONE_SHOT);RenderingServer.force_draw(false)
 for i in 30:
  if drawn[0]:break
  await process_frame
 if RenderingServer.frame_post_draw.is_connected(fresh):RenderingServer.frame_post_draw.disconnect(fresh)
 check(drawn[0],"Fresh actual Il gate frame "+name_)
 if drawn[0]:
  check(root.get_texture().get_image().save_png(output()+name_+".png")==OK,"Saved actual Il gate "+name_)
  captures.append({"name":name_,"cell":view.cell,"camera":var_to_str(game.camera_rig.camera.global_transform),"requested_camera":view.camera})
 game.set_process(true);game.ui.show()
func walk_gate(start:Vector2i,end:Vector2i):
 var at=village_cell(start);var goal=village_cell(end);var direction=(goal-at).normalized();var clear=true
 for i in 25:
  var p=at.lerp(goal,float(i)/24.);clear=clear and game.model.terrain.disk_clear(Vector3(p.x,0,p.y),.55)
 check(clear,"Existing gate passage is physics-clear before normal input")
 if not clear:return
 await position_at(at);var model=game.model;var owner=gate.get_instance_id();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for i in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6 or game.model!=model:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 var passed=game.model==model and gate.get_instance_id()==owner and map_position().distance_to(goal)<.85
 check(passed,"Normal input crosses Il's gate in the same connected landscape")
 crossings.append({"start":[start.x,start.y],"end":[end.x,end.y],"passed":passed,"actual":var_to_str(map_position()),"same_gate_owner":gate.get_instance_id()==owner})
func run():
 var paths=[get_script().resource_path,"scripts/forest/forest_freyja_destination_art.gd","scripts/forest/forest_il_laruka_art.gd","scripts/forest/forest_east_il_source_completion.gd","scripts/forest/forest_freyja_regions.gd","scripts/forest/forest_east_regional_gate_leaves.gd",GateModels.ROOT+"data.json",GateModels.MODELS+"11077.res",GateModels.MODELS+"11078.res"]
 var hashes=GateSources.snapshot(paths);root.size=Vector2i(1440,900);root.title="Cross Gate · Il original gate review";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output()))
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-il-gates-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var original_smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=original_smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 await open_area("east_gate");await site(2000,"il_village");game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting()
 var owners=game.world.find_children("IlVillageTimberGate","Node3D",true,false);check(owners.size()==1,"Existing connected Il village has one gate owner")
 if owners.is_empty():await finish();return
 gate=owners[0];var expected=game.model.world_point(village_cell(Vector2i(45,31)));check(Vector2(gate.global_position.x,gate.global_position.z).distance_to(Vector2(expected.x,expected.z))<.001,"Gate remains at the original45,31warp center")
 for pair in [[11078,30],[11077,32]]:
  var serial=int(pair[0]);var rows=IlArt.Data.MAPS[2000].filter(func(row):return int(row[0])==45 and int(row[1])==int(pair[1])and int(row[2])==serial);check(rows.size()==1,"Exact original Il gate PG1tuple "+str(serial));var g=IlArt.graphic(serial);var spec:Dictionary=GateModels.data().graphics[str(serial)]
  check(g.rgba_sha256==spec.native_rgba_sha256 and Vector2(g.origin[0],g.origin[1])==Vector2(spec.origin[0],spec.origin[1])and Vector2(g.footprint[0],g.footprint[1])==Vector2(spec.footprint[0],spec.footprint[1]),"Original Il gate native RGBA/origin/footprint")
  observations.append({"serial":serial,"legacy_origin_numeric_type":typeof(g.origin[0]),"json_origin_numeric_type":typeof(spec.origin[0]),"legacy_array_equal":g.origin==spec.origin,"same_numeric_frame":Vector2(g.origin[0],g.origin[1])==Vector2(spec.origin[0],spec.origin[1])})
  var mesh=GateModels.mesh(serial,g)
  if after():
   var node=gate.get_node_or_null("IlNativeGateLeaf_"+str(serial))as MeshInstance3D;check(node!=null and node.mesh==mesh,"Default Il gate uses the shared saved native master "+str(serial))
   if node!=null:check(node.transform.is_equal_approx(Transform3D(Basis.IDENTITY,Vector3(0,0,(pair[1]-31)*3.))),"Source gate anchor/identity basis, with no second height fit")
 var protected=protected_gate_state()
 if after():
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(GATE_OUT+"Before/review.json"));prior.protected.run_seed=int(prior.protected.run_seed);check(protected==prior.protected,"Original Il source/Native/collision/NPC/links/palisade/lookout equal the before scene");views=prior.views
 else:
  var first=await choose_view(Vector2i(41,31),false);check(not first.is_empty(),"Reachable normal gate view")
  if not first.is_empty():views.append(first)
  var second=await choose_view(Vector2i(49,31),true)if not views.is_empty()else{};check(not second.is_empty(),"Reachable gate reverse angle over35degrees")
  if not second.is_empty():views.append(second)
 for i in views.size():await capture_gate("il-gate-"+("normal"if i==0 else"second"),views[i])
 await walk_gate(Vector2i(43,31),Vector2i(47,31));await walk_gate(Vector2i(47,31),Vector2i(43,31))
 check(protected_gate_state()==protected,"Gate review leaves complete scenery/gameplay ownership unchanged")
 var changed=GateSources.changed(hashes);check(changed.is_empty(),"Il gate review source pins stay current")
 var file=FileAccess.open(output()+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"protected":protected,"views":views,"captures":captures,"crossings":crossings,"source_hashes":hashes,"source_changed":changed,"observations":observations,"scope":"Actual existing joined Il owner; two matched reachable ordinary-distance cameras and normal gate passage input both directions. Shared palisade box poses, lookout mesh bounds/poses, gate physics and complete Native/obstacles/NPC/links/source hashes retained. Visual occlusion/quality require image inspection; other village/field scenery remains unfinished."},"  "));file.close();print("IL_GATE_LEAVES_REVIEW checks=",checks," failures=",errors," captures=",captures.size());await finish()
