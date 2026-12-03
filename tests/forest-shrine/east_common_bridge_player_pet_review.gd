extends "res://tests/forest-shrine/east_common_bridge_owner_support_review.gd"
## Bounded in-memory player/pet rehearsal; no Host readiness or process switch.
const PLAYER_OUT=BASE+"Whole Il Player Pet/"
var travel_rows=[]
var live_out=PLAYER_OUT
var live_phase="WholeIlPlayerPet"
var encounter_isolation=[]
func pet_diagnostic()->Dictionary:
 var army=game.army_runtime;var handle:int=army.handles.get(army.HOUND_ID,0)
 if handle==0 or not army.valid(handle):return {"present":false}
 var state=army.unit_state(handle);var enemies=[]
 for other:int in army.query_aabb(AABB(state.position-Vector3.ONE*12.,Vector3.ONE*24.),0):
  var enemy=army.unit_state(other);enemies.append({"logical_id":enemy.get("logical_id",0),"hp":enemy.get("hp",0),"target_id":enemy.get("target_id",0),"external_target":enemy.get("external_target",0),"external_kind":enemy.get("external_kind",0)})
 return {"present":true,"handle":str(handle),"hp":state.get("hp",0),"max_hp":state.get("max_hp",0),"action":state.get("action",0),"target_id":state.get("target_id",0),"external_target":state.get("external_target",0),"external_kind":state.get("external_kind",0),"nearby_enemies":enemies}
func source_position(area:String,position:Vector3)->Vector2:return Tour.Regions.frame(area)*(Vector2(position.x,position.z)/1.3)/3.
func pet_source(area:String)->Vector2:
 var army=game.army_runtime;var handle:int=army.handles.get(army.HOUND_ID,0)
 return source_position(area,army.unit_state(handle).position) if handle!=0 and army.valid(handle) else Vector2(INF,INF)
func return_key():
 var key=InputEventKey.new();key.keycode=KEY_Z;key.physical_keycode=KEY_Z;key.pressed=true;Input.parse_input_event(key);Input.flush_buffered_events()
 await physics_frame;key=key.duplicate();key.pressed=false;Input.parse_input_event(key);Input.flush_buffered_events()
func walk_bridge(area:String,from_x:float,to_x:float):
 var from=source_local(area,Vector2(from_x,233));var to=source_local(area,Vector2(to_x,233));var direction=(to-from).normalized()
 game.camera_rig.yaw=atan2(-direction.x,-direction.y)
 var trace=[];var reached=false;var frames=0
 Input.action_press("move_forward")
 for i in 1200:
  await physics_frame;frames=i+1
  var p=source_position(area,game.player.position);var pet=pet_source(area)
  if i%10==0:trace.append({"frame":i,"player":[p.x,p.y],"pet":[pet.x,pet.y] if pet.is_finite() else null,"pet_lifecycle":pet_diagnostic(),"player_height":game.player.position.y/1.3,"on_floor":game.player.is_on_floor()})
  if Tour.area(game.model)!=area:break
  if p.x>=to_x-.2 if to_x>from_x else p.x<=to_x+.2:reached=true;break
 Input.action_release("move_forward")
 for i in 300:
  await physics_frame
  var pet=pet_source(area)
  if i%10==0:
   var p=source_position(area,game.player.position);trace.append({"frame":frames+i,"phase":"companion_follow_wait","player":[p.x,p.y],"pet":[pet.x,pet.y] if pet.is_finite() else null,"pet_lifecycle":pet_diagnostic(),"player_height":game.player.position.y/1.3,"on_floor":game.player.is_on_floor()})
  if pet.is_finite() and (pet.x>559.5 if to_x>from_x else pet.x<553.5):break
 var end=source_position(area,game.player.position);var pet_end=pet_source(area);var pet_crossed=pet_end.is_finite() and (pet_end.x>559.5 if to_x>from_x else pet_end.x<553.5)
 check(reached and Tour.area(game.model)==area,"Actual player crosses existing Il bridge with movement input "+area+"/"+str(to_x))
 check(pet_crossed,"Actual native companion follows across existing Il bridge "+area+"/"+str(to_x))
 check(game.player.is_on_floor(),"Player remains grounded after bridge crossing "+area+"/"+str(to_x))
 travel_rows.append({"area":area,"source_from":[from_x,233],"source_to":[to_x,233],"player_reached":reached,"pet_crossed":pet_crossed,"physics_frames":frames,"player_end":[end.x,end.y],"pet_end":[pet_end.x,pet_end.y] if pet_end.is_finite() else null,"trace":trace})
func rehearse(area:String):
 var reference=game.model.terrain;var state=candidate(area,live_out);var army=game.army_runtime
 state.body.collision_layer|=1
 army.finish_integration();game.model.terrain=state.field;game.model.navigation_revision+=1;army.navigation_revision=-1
 var collision=army.static_collision_data(game.world);state.nav.air_faces=collision.faces;state.nav.air_owner=collision.owners
 army.set_navigation(game.model.navigation_revision,state.nav)
 var start=source_local(area,Vector2(552,233));game.player.position=game.model.world_point(start,.15);game.player.velocity=Vector3.ZERO;game.falan_crossing_position=start
 army.recall_hounds();game.settings.forest_pet_loadout=[army.Pets.key(0)];army.queue_hounds()
 for i in 120:await physics_frame
 check(army.handles.has(army.HOUND_ID),"Normal companion summon reaches Native lifecycle "+area)
 await return_key();check(army.hound_order==army.HoundOrder.RETURN,"Actual Z input issues the normal companion return order "+area)
 await walk_bridge(area,552,561);await walk_bridge(area,561,552)
 var center=source_local(area,Vector2(556.5,233));await fixed_capture(area+"-actual-player-pet",game.model.world_point(center+Vector2(14,-10))+Vector3.UP*13.,game.model.world_point(center)+Vector3.UP*1.,"Actual movement input and native companion forward/return crossing; private in-memory owner support only")
 await fixed_capture(area+"-actual-player-pet-second",game.model.world_point(center+Vector2(-14,10))+Vector3.UP*9.,game.model.world_point(center)+Vector3.UP*1.,"Opposite bridge angle after actual player/companion crossing; same explicitly recorded encounter isolation")
 army.finish_integration();game.model.terrain=reference;game.model.navigation_revision+=1;state.body.queue_free();await physics_frame
 state.field.setup(state.field.proposal);check(not state.field.get_meta("east_source100_exact_il_owner",true),"Reusing a Field clears private owner suppression metadata "+area)
func run():
 phase=live_phase;root.size=Vector2i(1440,900);root.title="Cross Gate · Private Il crossing rehearsal"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(live_out));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVIEW+phase))
 var paths=[get_script().resource_path,"tests/forest-shrine/east_common_bridge_owner_support_review.gd","scripts/forest/forest_east_host_il_bridge_owner.gd","scripts/forest/forest_east_host_source_field.gd","scripts/forest/forest_east_host_source_context.gd","scripts/forest/forest_freyja_art.gd","scripts/forest/forest_freyja_destination_art.gd","scripts/forest/crowd/army_runtime.gd","scripts/forest/crowd/army_coordinator.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib",BASE+"Frames/east_gate-field.json",BASE+"Frames/north_coast-field.json"]
 var base_script:Script=get_script()
 while base_script!=null:paths.append(base_script.resource_path);base_script=base_script.get_base_script()
 var before=Fresh.snapshot(paths);check(Tour.Regions.private_source_context==null,"Live rehearsal starts with process context null")
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-il-live-rehearsal-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit()
 game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 await open_area("east_gate");Owner.prepare_canonical()
 var deck=game.world.find_child("IlRiverBridge",true,false).find_child("ArchivedGrassDeck",true,false)
 check(Owner.contract.deck_vertices_sha256==Owner.digest(deck.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].to_byte_array()),"Host canonical-reference constructor retains the actual existing East master")
 await rehearse("east_gate")
 await open_area("north_coast")
 var valley=game.world.find_child("WindMeadowValley",true,false);var ground:ShaderMaterial
 for child in valley.get_children():
  if child is MeshInstance3D and child.material_override is ShaderMaterial:ground=child.material_override;break
 var whole=Owner.build(valley,"north_coast",ground);await rehearse("north_coast");whole.queue_free();await physics_frame
 check(Tour.Regions.private_source_context==null,"Live rehearsal never assigns the global process context")
 check(not Host.ready(read("res://build/Other Files/Asset Toolkit/East Gate Region/Village Props/Cliff Audit/Source Context Audit/Prototype/field100-restore.json")),"Live rehearsal leaves the default Host unready")
 var changed=Fresh.changed(before);check(changed.is_empty(),"Live rehearsal source and product inputs stayed frozen")
 var report={"checks":checks,"failures":errors,"observations":observations,"master":Owner.contract,"support_projection":support_reviews,"crossings":travel_rows,"exports":support_exports,"captures":captures,"encounter_isolation":encounter_isolation,"source_hashes":before,"source_changed":changed,"scope":"Private in-memory model terrain/Native binding and isolated physical support. Actual player movement input and normal summon/Z companion owner across existing Il bridge in both directions and frames. Any explicitly recorded encounter isolation applies only to this temporary fixture, not normal gameplay acceptance. No process Host activation, installed Frames, normal source100 scene handoff,197 other-owner interfaces, visible water tier acceptance or app export."}
 var file=FileAccess.open(live_out+"player-pet-review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("WHOLE_IL_PLAYER_PET checks=",checks," failures=",errors," crossings=",travel_rows.size())
 Owner.reset();await finish()
