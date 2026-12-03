extends "res://tests/forest-shrine/east_landmark_review.gd"
## Source-entry-connected paired views, using the existing route ledger and source owner.
const Planters=preload("res://scripts/forest/forest_east_minokia_planters.gd")
const Region=preload("res://scripts/forest/forest_east_region.gd")
const Runtime=preload("res://scripts/forest/crowd/army_runtime.gd")
const BASE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/"
const OUTPUT=BASE+"Region/"
const CENSUS=BASE+"region-placement-census.json"
const SITES_PATH=BASE+"region-review-sites.json"
var current_component:Dictionary={}
var current_id=-1
var current_source=0
var first_eye=Vector3.ZERO
func after()->bool:return "--canonical"in OS.get_cmdline_user_args()
func family_root()->String:return OUTPUT
func census_file()->String:return CENSUS
func sites_file()->String:return SITES_PATH
func appearance_ids()->Array:return Planters.IDS
func prepared_mesh(serial:int,g:Dictionary)->Mesh:return Planters.mesh(serial,g)
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_east_minokia_planters.gd"]
 for serial in Planters.IDS:paths.append(Planters.ROOT+str(serial)+".res")
 return paths
func deterministic_review()->bool:return false
func review_path()->String:return family_root()+("Canonical/"if after()else"Before/")
func digest(bytes:PackedByteArray)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()
func protected_state()->Dictionary:
 var ids=[]
 for sprite:Sprite3D in game.world.find_children("*","Sprite3D",true,false):
  var record:Dictionary=sprite.get_meta("npc_record",{})
  if int(record.get("source",-1))==current_source:ids.append(str(record.id))
 ids.sort();var state=Maps.state(current_id,game.model.seed_value)
 var result={"raw":digest(state.raw),"walk":digest(state.bits),"native":digest(var_to_bytes(Runtime.navigation_data(game.model))),"obstacles":digest(var_to_bytes(game.model.scenery_obstacles)),"links":digest(var_to_bytes(Maps.links(current_id,game.model.seed_value))),"npc_ids":ids}
 if deterministic_review():result.run_seed=game.model.seed_value
 return result
func walk_cell(id:int,wanted:Vector2i)->Vector2i:
 var saved=camera_component;var saved_id=camera_component_map
 if id==current_id:camera_component=current_component;camera_component_map=id
 var found=super.walk_cell(id,wanted);camera_component=saved;camera_component_map=saved_id
 return found
func load_entry(source:int,entry:Vector2i)->bool:
 current_source=source;current_id=Maps.runtime_id(source);current_component.clear();camera_component.clear();camera_component_map=-1
 if not Region.travel_source(game,source,entry):return false
 for i in 600:
  await physics_frame
  if not game.transitioning and game.model.falan_floor==current_id:break
 if game.transitioning or game.model.falan_floor!=current_id:return false
 for i in 30:await process_frame
 game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting()
 var row=Maps.state(current_id);var arrived=Vector2i(((map_position()-row.origin)/3.).round())
 if not Maps.open(row.bits,row.size,arrived):return false
 use_camera_component(current_id,arrived);current_component=camera_component.duplicate()
 observations.append({"source_entry":source,"requested_original_cell":[entry.x,entry.y],"actual_cell":[arrived.x,arrived.y],"component_cells":current_component.size()})
 return true
func feature_sightline(camera:Camera3D,target:Vector3,bounds:AABB)->Dictionary:
 var query=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);query.exclude=game.camera_rig.water_camera.probe.exclude.duplicate();var invisible_edges=[]
 for i in 64:
  var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query)
  if hit.is_empty()or bounds.grow(.25).has_point(hit.position):return {"clear":true,"original_ray_clear":invisible_edges.is_empty(),"invisible_navigation_edges":invisible_edges,"hit":{}}
  var body=hit.collider as StaticBody3D
  # Solids.solid creates no visual. Record these8.5m walk barriers without mistaking them for visible scenery; normal camera probes still hit them.
  if body!=null and str(body.name).begins_with("RecoveredShalenaBoundary_")and body.get_parent()==game.world.map_features and body.get_child_count()==1 and body.get_child(0)is CollisionShape3D and body.get_child(0).shape is BoxShape3D and is_equal_approx(body.get_child(0).shape.size.y,8.5):
   invisible_edges.append({"collider":str(body.get_path()),"position":var_to_str(hit.position)});var exclusions=query.exclude;exclusions.append(body.get_rid());query.exclude=exclusions;continue
  return {"clear":false,"original_ray_clear":false,"invisible_navigation_edges":invisible_edges,"hit":{"position":var_to_str(hit.position),"collider":str(hit.collider.get_path())}}
 return {"clear":false,"original_ray_clear":false,"invisible_navigation_edges":invisible_edges,"hit":{"limit":"64invisible edges; do not accept an unbounded query"}}
func camera_choice(seed:Vector2i,bounds:AABB,second:bool)->Dictionary:
 var center=Vector2(bounds.get_center().x,bounds.get_center().z)/game.model.falan_scale;var attempts=[];var visited={}
 for shift in [Vector2i.ZERO,Vector2i(-2,0),Vector2i(2,0),Vector2i(0,-2),Vector2i(0,2),Vector2i(-4,0),Vector2i(4,0),Vector2i(0,4)]:
  var stand=walk_cell(current_id,seed+shift)
  if visited.has(stand)or not current_component.has(stand):continue
  visited[stand]=true;var at=Maps.point(current_id,stand)
  if not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at);var toward=(center-at).normalized()
  for pitch in [.32,.65,1.1]:
   for orbit in [0.,.6,-.6,1.,-1.]:
    game.camera_rig.yaw=atan2(-toward.x,-toward.y)+orbit;game.camera_rig.pitch=pitch;game.camera_rig.reset_follow()
    for i in 12:await physics_frame;game.camera_rig.update_camera(1./60.)
    if game.model.falan_floor!=current_id:return {}
    var camera:Camera3D=game.camera_rig.camera;var target=bounds.get_center();camera.look_at(target);camera.reset_physics_interpolation();var framed=true
    for corner in 8:framed=framed and camera.is_position_in_frustum(bounds.get_endpoint(corner))
    var sight=feature_sightline(camera,target,bounds);var clear=bool(sight.clear)
    clear=clear and not bounds.grow(.25).has_point(camera.global_position)
    # Hero-to-camera clamping is normal on narrow decks/rooms; the complete feature frustum is the relevant guard.
    var feature_distance=camera.global_position.distance_to(target);var distant=feature_distance>camera.near+.25
    var angle=0.
    if second:angle=rad_to_deg(acos(clampf(Vector2(first_eye.x-target.x,first_eye.z-target.z).normalized().dot(Vector2(camera.global_position.x-target.x,camera.global_position.z-target.z).normalized()),-1.,1.)))
    attempts.append({"cell":[stand.x,stand.y],"pitch":pitch,"orbit":orbit,"framed":framed,"ray_clear":clear,"original_ray_clear":sight.original_ray_clear,"invisible_navigation_edges":sight.invisible_navigation_edges,"distance_ok":distant,"camera_distance":game.camera_rig.current_distance,"feature_eye_distance":feature_distance,"angle":angle,"ray_hit":sight.hit})
    if not framed or not clear or not distant or second and angle<15.:continue
    if not second:first_eye=camera.global_position
    return {"cell":[stand.x,stand.y],"camera":var_to_str(camera.global_transform),"angle":angle,"attempts":attempts,"outdoor":Maps.outdoor(current_id),"camera_distance":game.camera_rig.current_distance,"feature_eye_distance":feature_distance,"unobstructed_distance":game.camera_rig.unobstructed_distance,"original_camera_clamp_retained":true,"sightline":sight}
 return {"failed_attempts":attempts}
func capture_view(name:String,view:Dictionary):
 var cell=Vector2i(view.cell[0],view.cell[1]);check(current_component.has(cell),"Captured planter eye belongs to the original entry component")
 await position_at(Maps.point(current_id,cell));var pose:Transform3D=str_to_var(view.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
 game.ui.hide();game.set_process(false);root.show();root.grab_focus()
 for i in 6:await process_frame
 var drawn=[false];var fresh=func():drawn[0]=true
 RenderingServer.frame_post_draw.connect(fresh,CONNECT_ONE_SHOT);RenderingServer.force_draw(false)
 for i in 30:
  if drawn[0]:break
  await process_frame
 if RenderingServer.frame_post_draw.is_connected(fresh):RenderingServer.frame_post_draw.disconnect(fresh)
 check(drawn[0],"Fresh actual planter frame "+name)
 if drawn[0]:
  var shot=root.get_texture().get_image();check(shot!=null and shot.save_png(review_path()+name+".png")==OK,"Captured original map planter "+name)
  captures.append({"name":name,"source":current_source,"cell":view.cell,"camera":var_to_str(game.camera_rig.camera.global_transform),"requested_camera":view.camera,"entry_component_cells":current_component.size(),"window_focused":DisplayServer.window_is_focused()})
 game.set_process(true);game.ui.show()
func counts_and_anchors(row:Dictionary):
 var expected={};var actual={};var kinds={};var shared=true;var bases=true
 for p:Dictionary in row.placements:expected["%d:%d,%d"%[int(p.serial),int(p.cell[0]),int(p.cell[1])]]=1
 var state=Maps.state(current_id)
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial not in appearance_ids():continue
  if after():shared=shared and node.multimesh.mesh==prepared_mesh(serial,Maps.Art.data().graphics[str(serial)])
  for i in node.multimesh.instance_count:
   var pose=node.transform*node.multimesh.get_instance_transform(i);var cell=Vector2i(((Vector2(pose.origin.x,pose.origin.z)-state.origin)/3.).round());var key="%d:%d,%d"%[serial,cell.x,cell.y]
   actual[key]=int(actual.get(key,0))+1;kinds[str(serial)]=int(kinds.get(str(serial),0))+1;bases=bases and pose.basis.is_equal_approx(Basis.IDENTITY)
 check(expected==actual and bases,"Every original planter ID/count/anchor/basis is exact "+str(current_source))
 if after():check(shared,"Every default planter batch shares its saved complete master "+str(current_source))
 return {"expected_count":expected.size(),"actual_count":actual.size(),"counts":kinds,"exact_anchors":expected==actual and bases,"saved_masters":after()and shared}
func normal_crossing():
 var start_cell=Vector2i(((map_position()-Maps.state(current_id).origin)/3.).round());var links=Maps.links(current_id,game.model.seed_value)
 for shift in [Vector2i.ZERO,Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1),Vector2i(-2,0),Vector2i(2,0)]:
  for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var start=start_cell+shift;var clear=true
   for i in 3:
    var cell=start+direction*i;var at=Maps.point(current_id,cell)
    clear=clear and current_component.has(cell)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55)and not links.any(func(link):return at.distance_squared_to(link.at)<20.25)
   if not clear:continue
   var at=Maps.point(current_id,start);var goal=Maps.point(current_id,start+direction*2);await position_at(at);var forward=(goal-at).normalized();game.camera_rig.yaw=atan2(-forward.x,-forward.y);Input.action_press("move_forward")
   for i in 240:
    await physics_frame
    if map_position().distance_to(goal)<.6 or game.model.falan_floor!=current_id:break
   Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
   var passed=game.model.falan_floor==current_id and(map_position()-at).dot(forward)>4.5;check(passed,"Normal original-road crossing beside source planters "+str(current_source))
   return {"attempted":true,"passed":passed,"start":[start.x,start.y],"end":[start.x+direction.x*2,start.y+direction.y*2]}
 return {"attempted":false,"reason":"No three-cell physics-clear original road away from connection triggers near this eye; no route invented."}
func review_map(row:Dictionary,sites:Dictionary,hashes:Dictionary):
 var first_check=checks;var first_error=errors;var first_capture=captures.size();var start_observation=observations.size();var source=int(row.source);var chosen={};var views=[];var trials=[];var protected={};var loaded_context=false
 var before_path=family_root()+"Before/"+str(source)+"-checkpoint.json"
 if after():
  if not FileAccess.file_exists(before_path):check(false,"Missing original planter-map before views "+str(source));return
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(before_path));chosen=prior.chosen
  if prior.protected.has("run_seed"):prior.protected.run_seed=int(prior.protected.run_seed)
  if chosen.is_empty():
   check(false,"Original entry-connected views still need review "+str(source))
   var recorded_entries={33298:Vector2i(314,346),45014:Vector2i(20,7)}
   if recorded_entries.has(source):
    loaded_context=await load_entry(source,recorded_entries[source]);check(loaded_context,"Recorded unresolved entry loads for ownership-only check "+str(source))
    if loaded_context:
     protected=protected_state();check(protected.raw==sites.source_raw_sha256 and protected.walk==sites.source_walk_sha256,"Ownership-only context preserves original raw/walk source "+str(source))
  else:
   loaded_context=await load_entry(source,Vector2i(chosen.entry_safe_cell[0],chosen.entry_safe_cell[1]));check(loaded_context,"Current source owner loads original planter destination "+str(source));views=prior.views;protected=protected_state()
   check(protected==prior.protected,"Original raw/walk/Native/collision/links/NPCs match the before map "+str(source))
 else:
  for candidate:Dictionary in sites.candidates:
   loaded_context=await load_entry(source,Vector2i(candidate.entry_safe_cell[0],candidate.entry_safe_cell[1]))
   if not loaded_context:trials.append({"candidate":candidate,"source_load_failed":true});continue
   protected=protected_state();var g:Dictionary=Maps.Art.data().graphics[str(int(candidate.serial))];var mesh=prepared_mesh(int(candidate.serial),g);var at=Maps.point(current_id,Vector2i(candidate.cell[0],candidate.cell[1]));var bounds=AABB(game.model.world_point(at)+mesh.get_aabb().position*game.model.falan_scale,mesh.get_aabb().size*game.model.falan_scale)
   var a=await camera_choice(Vector2i(candidate.normal_seed[0],candidate.normal_seed[1]),bounds,false)
   if not a.has("camera"):trials.append({"candidate":candidate,"normal":a});continue
   var b=await camera_choice(Vector2i(candidate.second_seed[0],candidate.second_seed[1]),bounds,true)
   if not b.has("camera"):trials.append({"candidate":candidate,"normal":a,"second":b});continue
   chosen=candidate;views=[a,b];break
  check(not chosen.is_empty(),"Found two original-entry-connected planter views "+str(source))
 var crossing={}
 if not chosen.is_empty():
  for i in views.size():await capture_view(str(source)+("-normal"if i==0 else"-second"),views[i])
  crossing=await normal_crossing();check(protected_state()==protected,"Review leaves complete source gameplay ownership unchanged "+str(source))
 var instances=counts_and_anchors(row)if loaded_context else{}
 var changed=Sources.changed(hashes);check(changed.is_empty(),"Per-map scenery sources stay frozen "+str(source))
 var record={"source":source,"checks":checks-first_check,"failures":errors-first_error,"chosen":chosen,"views":views,"trials":trials,"protected":protected,"instances":instances,"normal_crossing":crossing,"captures":captures.slice(first_capture),"observations":observations.slice(start_observation),"source_hashes":hashes,"source_changed":changed,"phase":"canonical"if after()else"before","scope":"Direct current source owner, original-entry walk component and unmodified normal camera/physics/clamping. Full8-corner bounds, eye outside feature, second angle15degrees. Sightline records original8.5m invisible navigation-edge hits separately; those edges remain active in every normal camera probe/player collision. Actual visual occlusion and quality require image review."}
 var file=FileAccess.open(review_path()+str(source)+"-checkpoint.json",FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close();print("REUSED_PLANTER_MAP source=",source," checks=",record.checks," failures=",record.failures," captures=",record.captures.size())
func run():
 var paths=review_source_paths()+[census_file(),sites_file(),"tests/forest-shrine/east_reused_planters_region_review.gd","scripts/forest/forest_east_region.gd","scripts/forest/forest_explore_routes.gd","scripts/forest/crowd/army_runtime.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib","assets/maps/falan/east_region/routes.json","assets/maps/falan/east_region/population.json"]+family_source_paths()
 var hashes=Sources.snapshot(paths);var census:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(census_file()));var plans:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(sites_file()));var selected=[]
 for argument:String in OS.get_cmdline_user_args():
  if argument.begins_with("--only="):
   for token in argument.trim_prefix("--only=").split(","):selected.append(int(token))
 root.size=Vector2i(1440,900);root.title="Cross Gate · Regional original planter review"
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-reused-planters-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var original_smoke=game.smoke_test
 if deterministic_review():game.smoke_test=true
 game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=original_smoke;game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 if deterministic_review():check(game.model.seed_value==90824,"Matched source review pins and records the existing deterministic run seed")
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(review_path()))
 for row:Dictionary in census.maps:
  if not selected.is_empty()and int(row.source)not in selected:continue
  var site:Dictionary=plans.maps.filter(func(plan):return int(plan.source)==int(row.source))[0]
  await review_map(row,site,hashes)
 var file=FileAccess.open(review_path()+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"captures":captures,"observations":observations,"source_hashes":hashes,"source_changed":Sources.changed(hashes)},"  "));file.close();print("REUSED_PLANTER_REVIEW checks=",checks," failures=",errors," captures=",captures.size());await finish()
