extends "res://tests/forest-shrine/east_source100_rounded_leaf_actual.gd"
## All fixed maps containing10074; one title startup and the unchanged safe-grid guards.
const Sites=Rounded.ROOT+"map-review-sites-active.json"
const Region=preload("res://scripts/forest/forest_east_region.gd")
var checkpoint_sources:Dictionary={}
func candidate_swap()->bool:return "--canonical" not in OS.get_cmdline_user_args()
func review_path()->String:return Rounded.ROOT+("Proper Owner Paired/"if candidate_swap()else"Fixed Maps Canonical/")
func sites()->Array:
 var result=[];var record:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Sites))
 var selected=[]
 for argument:String in OS.get_cmdline_user_args():
  if argument.begins_with("--only="):
   for token in argument.trim_prefix("--only=").split(","):selected.append(int(token))
 for row:Dictionary in record.maps:
  # Il has a separate town owner; the generic fixed-map direct load is not its playable scene.
  if int(row.source)==2000:continue
  if not selected.is_empty()and int(row.source)not in selected:continue
  if "--remaining" in OS.get_cmdline_user_args()and int(row.source)in[31800,31801,31811,31913]:continue
  result.append([int(row.source),10074,Vector2i(row.tree_cell[0],row.tree_cell[1]),"native10074-map-"+str(int(row.source)),Vector2i(row.normal_seed[0],row.normal_seed[1]),Vector2i(row.second_seed[0],row.second_seed[1])])
 return result
func site_mesh(source:int,serial:int,g:Dictionary)->Mesh:return super.site_mesh(source,serial,g)if candidate_swap()else NativeTrees.mesh(serial,g)
func review_source_paths()->Array:
 var paths=super.review_source_paths()+[Sites,NativeTrees.ROOT+"10074-rounded-leaf.png",NativeTrees.ROOT+"10074-rounded-leaf.json","scripts/forest/forest_wind_meadow_art.gd","scripts/forest/forest_east_region.gd","scripts/forest/forest_freyja_regions.gd","scripts/forest/forest_south_kili_population.gd","scripts/forest/forest_explore_routes.gd","scripts/forest/forest_explore_access.gd","scripts/forest/forest_waves.gd","assets/maps/falan/east_region/routes.json","assets/maps/falan/east_region/population.json"]
 if checkpoint_sources.is_empty():checkpoint_sources=Sources.snapshot(paths)
 return paths
func collect_camera_canopies(_serial:int):
 # Recovered leaves use the real hero/camera cutaway. Coarse crownAABBs falsely
 # reject clear rendered views; retain the native walk, physics and distance guards.
 camera_canopies.clear()
func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,second:bool,target_bounds:AABB)->Dictionary:
 var seeds=[wanted]
 for direction in[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(1,1)]:seeds.append(wanted+direction*2)
 var tried={};var attempts=[]
 for seed:Vector2i in seeds:
  var stand=walk_cell(id,seed)
  if tried.has(stand):continue
  tried[stand]=true;var at=Maps.point(id,stand)
  if not camera_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at)
  if game.model.falan_floor!=id:
   check(false,"Bounded review camera changed original map "+str(Maps.source_id(id)));return{}
  var toward=(center-at).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);game.camera_rig.pitch=.65 if second else ordinary_pitch();game.camera_rig.reset_follow()
  for i in 18:await physics_frame;game.camera_rig.update_camera(1./60.)
  var camera:Camera3D=game.camera_rig.camera;var target=game.model.world_point(center,height)
  if second:camera.look_at(target);camera.reset_physics_interpolation()
  var ray=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);ray.exclude=game.camera_rig.water_camera.probe.exclude
  var hit=game.world.get_world_3d().direct_space_state.intersect_ray(ray);var clear=hit.is_empty()or target_bounds.grow(.25).has_point(hit.position)
  clear=clear and not target_bounds.grow(.35).has_point(camera.global_position)
  var framed=camera.is_position_in_frustum(target);var distance_ok=game.camera_rig.current_distance>game.camera_rig.unobstructed_distance*.8
  attempts.append({"cell":[stand.x,stand.y],"clear":clear,"framed":framed,"distance_ok":distance_ok})
  if not clear or not framed or not distance_ok:continue
  observations.append({"bounded_camera":Maps.source_id(id),"second":second,"attempts":attempts,"coarse_leaf_bounds_replaced_by_actual_cutaway_review":true})
  return{"cell":stand,"at":at,"pitch":game.camera_rig.pitch,"clear":clear,"framed":framed,"distance_ok":distance_ok,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{}if hit.is_empty()else{"position":var_to_str(hit.position),"collider":str(hit.collider.get_path())},"target_bounds":var_to_str(target_bounds)}
 observations.append({"bounded_camera":Maps.source_id(id),"second":second,"attempts":attempts,"needs_another_reachable_camera":true})
 check(false,"No clear review camera in9source-safe seeds "+str(Maps.source_id(id))+" second="+str(second));return{}
func landmark(row:Array):
 var first_check=checks;var first_error=errors;var first_observation=observations.size();var first_capture=captures.size()
 var source=int(row[0]);var id=Maps.runtime_id(source);camera_component_map=-1;camera_component.clear()
 var entry=walk_cell(id,row[4]);var accepted=Region.travel_source(game,source,entry);check(accepted,"Central EastRegion owner accepts direct source "+str(source))
 if not accepted:
  source_blocked_checkpoint(source,"Current source owner refused the original destination");return
 for i in 600:
  await physics_frame
  if not game.transitioning and game.model.falan_floor==id:break
 var loaded=not game.transitioning and game.model.falan_floor==id;check(loaded,"Central owner loads intended source map "+str(source))
 if not loaded:
  source_blocked_checkpoint(source,"Current source transition did not reach the intended map");return
 if source==32286:
  for i in 240:
   if not game.model.enemies.is_empty()and game.army_runtime.handles.size()==game.model.enemies.size():break
   await physics_frame
  verify_source_patrols()
 await super.landmark(row)
 var changed=Sources.changed(checkpoint_sources);check(changed.is_empty(),"Per-map loaded sources remain frozen "+str(row[0]))
 var tree_count=0;var transforms=[];var production_volume=true
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",-1))!=10074 or not node.multimesh.mesh.get_meta("east_native_tree_fit",false):continue
  tree_count+=node.multimesh.instance_count
  production_volume=production_volume and node.multimesh.mesh.get_meta("east_rounded_leaf_volume",false)
  for index in node.multimesh.instance_count:transforms.append(var_to_str(node.multimesh.get_instance_transform(index)))
 if not candidate_swap():check(tree_count>0 and production_volume,"Default production batches use10074volume without mesh replacement "+str(source))
 var file=FileAccess.open(review_path()+str(row[0])+"-checkpoint.json",FileAccess.WRITE)
 var state:Dictionary=Maps.state(id,game.model.seed_value)
 file.store_string(JSON.stringify({"source":source,"runtime_id":id,"runtime_path":Maps.path_for(id),"runtime_size":var_to_str(state.size),"runtime_raw_sha256":state.raw.hex_encode().sha256_text(),"native_enemies":game.model.enemies.size(),"native_handles":game.army_runtime.handles.size(),"outdoor":Maps.outdoor(id),"phase":game.model.phase,"checks":checks-first_check,"failures":errors-first_error,"source_hashes":checkpoint_sources,"source_changed":changed,"native_navigation_sha256":var_to_bytes(game.army_runtime.navigation_data(game.model,true)).hex_encode().sha256_text(),"obstacles_sha256":var_to_bytes(game.model.scenery_obstacles).hex_encode().sha256_text(),"original_native10074_instances":tree_count,"original_instance_transforms":transforms,"production_volume_without_replacement":not candidate_swap()and production_volume,"observations":observations.slice(first_observation),"captures":captures.slice(first_capture),"scope":"Per-map checkpoint via central source owner and original destination, actual cameras and preserved navigation/placements; visual acceptance is separate. Other map art may remain unfinished."},"  "));file.close()
 print("NATIVE10074_MAP_CHECKPOINT source=",row[0]," instances=",tree_count," failures=",errors-first_error)
func source_blocked_checkpoint(source:int,reason:String):
 var file=FileAccess.open(review_path()+str(source)+"-checkpoint.json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"source":source,"blocked":reason,"source_hashes":checkpoint_sources,"source_changed":Sources.changed(checkpoint_sources),"scope":"Source-owner load failure; no generic map fallback or visual acceptance."},"  "));file.close()
func verify_source_patrols():
 var stations=game.model.waves.patrol_stations;var owned={};var metadata_members=0;var matched=true;var groups={};var source_names=[]
 for station:Dictionary in stations:
  var owner=int(station.owner)
  if owner==0:continue
  matched=matched and not owned.has(owner)and game.model.enemies.has(owner);owned[owner]=true
  if not game.model.enemies.has(owner):continue
  var enemy:Dictionary=game.model.enemies[owner];var member:Array=station.member
  if member.size()>3:
   metadata_members+=1;matched=matched and str(enemy.get("source_enemy",""))==str(member[2])and str(enemy.get("source_group",""))==str(member[3])and int(enemy.level)==int(member[1])
   groups[str(member[3])]=int(groups.get(str(member[3]),0))+1
   var source_group:Dictionary=game.model.waves.East.data().groups[str(member[3])]
   var originals:Array=source_group.source_members if source_group.has("source_members")else source_group.details
   var original=originals.filter(func(detail):return str(detail.enemy_id if detail.has("enemy_id")else detail.enemy)==str(member[2]))
   matched=matched and original.size()==1 and enemy.enemy_name==original[0].name
   source_names.append({"original_enemy_id":member[2],"source_group":member[3],"level":member[1],"actual_name":enemy.enemy_name,"prepared_original_name":original[0].name if original.size()==1 else "missing"})
 var patrols=game.model.enemies.values().filter(func(enemy):return enemy.get("explore_patrol",false))
 check(matched and owned.size()==patrols.size()and metadata_members>0,"Real32286patrols retain one station owner per original source member/group/level")
 check(game.army_runtime.handles.size()==game.model.enemies.size(),"Real32286population is fully imported into the native owner")
 observations.append({"source32286_initial_population":game.model.enemies.size(),"native_handles":game.army_runtime.handles.size(),"owned_patrol_stations":owned.size(),"source_metadata_members":metadata_members,"source_groups":groups,"source_names":source_names,"unchanged_patrol_cap":game.model.waves.patrol_cap,"scope":"Normal prepared population after native import readiness; no count/quality reduction, injected spawn or forced kill."})
func sample_frames(label:String,source:int,phase:String):
 if source!=43900 or not label.ends_with("-normal"):return
 var tree_count=0
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",-1))==10074:tree_count+=node.multimesh.instance_count
 check(tree_count==52,"Maini keeps all52active original10074trees during "+phase)
 for i in 30:await process_frame
 var frames=[]
 for i in 120:
  var before=Time.get_ticks_usec();await process_frame;frames.append(float(Time.get_ticks_usec()-before)/1000.)
 frames.sort();var row={"source":source,"phase":phase,"tree_count":tree_count,"frames":frames.size(),"median_ms":frames[60],"p95_ms":frames[114],"max_ms":frames[-1],"native_enemies":game.model.enemies.size(),"native_handles":game.army_runtime.handles.size(),"scope":"120warm actual-camera frames, unchanged whole-map placements and current population. Family foliage check only, not a whole-region or long-session claim."}
 observations.append({"native10074_maini_frames":row});print("NATIVE10074_MAINI_FRAMES ",JSON.stringify(row))
