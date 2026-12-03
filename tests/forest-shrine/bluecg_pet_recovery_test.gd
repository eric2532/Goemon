extends "res://tests/forest-shrine/pet_loadout_test.gd"
## Real saved-key/native lifecycle coverage; source behavior and visual approval stay separate.
const RECOVERY_OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Gameplay/"
const LEDGER="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/verification.json"
const Gear=preload("res://scripts/forest/equipment.gd")
const Dimensions=preload("res://scripts/forest/crowd/pet_dimensions.gd")
const Tour=preload("res://scripts/forest/forest_falan_tour.gd")
const Pool=preload("res://scripts/character_projectile_pool.gd")
func representative_keys()->Array:return ["original:2896","ex:760","ex:800"]
const DT=1.0/60.0
var ledger={}
var mode_results={}
var projectiles=[]
var launched_pet_keys={}
var tested=0

func record(key_:String,field:String,passed:bool,evidence:String):
 if not ledger.has(key_):ledger[key_]={}
 ledger[key_][field]=passed
 if not ledger[key_].has("evidence"):ledger[key_].evidence={}
 ledger[key_].evidence[field]=evidence
 ledger[key_].original_behavior_verified=false
 ledger[key_].source_scale_verified=false
 ledger[key_].fixture="bluecg_pet_recovery_test.gd"

func save_ledger():
 var file=FileAccess.open(LEDGER,FileAccess.WRITE)
 check(file!=null,"Recovery verification ledger is writable")
 if file!=null:file.store_string(JSON.stringify(ledger,"  ")+"\n")

func mode_record(key_:String,field:String,mode:String,passed:bool,evidence:String):
 if not ledger.has(key_):ledger[key_]={}
 if not ledger[key_].has("mode_checks"):ledger[key_].mode_checks={}
 if not ledger[key_].mode_checks.has(field):ledger[key_].mode_checks[field]={}
 ledger[key_].mode_checks[field][mode]=passed
 var observations:Dictionary=ledger[key_].mode_checks[field]
 record(key_,field,observations.get("explore",false) and observations.get("survival",false),evidence)

func key(code:int):
 var event=InputEventKey.new();event.physical_keycode=code;event.pressed=true;game._input(event)
 event.pressed=false;game._input(event)

func right_click():
 var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_RIGHT
 event.position=game.crosshair_screen_position();event.pressed=true;root.push_input(event,true)
 event.pressed=false;root.push_input(event,true)

func ticks(count_:int):
 for i in count_:
  game.army_runtime.integration_tick(DT)
  for shot in projectiles:
   if is_instance_valid(shot) and shot.pool_live:shot._physics_process(DT)
  game.army_runtime.flush_presentation()

func handles_for(pack:Array)->Array:
 return pack.map(func(key_):return game.army_runtime.handles.get(game.army_runtime.HOUND_ID-Pets.skin(key_),0))

func stop_regular_ticks():
 for node in [game,game.player,game.army_runtime,game.camera_rig]:
  node.set_process(false);node.set_physics_process(false)
 if is_instance_valid(game.exploration_loot):game.exploration_loot.set_process(false)
 var army=game.army_runtime
 army.finish_integration();army.clear();game.model.enemies.clear()
 game.model.waves.patrol_posts.clear();game.model.waves.crossgate_pet_test=true
 game.model.waves.pending=999;game.model.waves.spawn_clock=100000
 game.model.update_vision(game.player.position);army.refresh_kits();army.record_events=true
 game.player.set_auto_attack(false)

func start_mode(mode:String):
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path=cfg
 root.add_child(game);current_scene=game;await frames(4)
 game.settings.forest_pet_loadout=[];game.settings.forest_pet_skills={}
 game.find_child("ForestEastGateSurvival" if mode=="survival" else "ForestFalan",true,false).pressed.emit()
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false
 game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 if mode=="explore":
  Tour.travel(game,Tour.outdoor_layout(get_meta("falan_venture"),"east_gate"),{"arrival":Vector2(3,242),"yaw":0.0})
  for i in 6:await physics_frame
 stop_regular_ticks()
 if mode=="explore":
  var army=game.army_runtime;army.refresh_navigation(0)
  var arrival:Vector3=game.player.position
  for offset in [Vector3(30,0,-20),Vector3(-30,0,20),Vector3(25,0,25),Vector3(-25,0,-25)]:
   var at=arrival+offset;at.y=game.world.height_at(at.x,at.z)
   if army.native.ally_ground_clear(at,6.0):game.player.position=at;break
  game.model.update_vision(game.player.position)
  game.explorer_npcs.update_left=0.0;game.explorer_npcs._process(0.0)
 game.camera_rig.reset_follow();game.camera_rig.update_camera(1.0)
 projectiles=[]
 launched_pet_keys={}
 Pool.service(game).launched.connect(func(shot):
  if is_instance_valid(shot.hero) and shot.hero.get("pet_key")!=null:
   launched_pet_keys[shot.hero.pet_key]=true
   if shot not in projectiles:projectiles.append(shot)
   shot.set_physics_process(false))
 check(game.east_gate_survival.enabled()==(mode=="survival"),"Actual mode owner: "+mode)

func close_mode():
 game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null;paused=false
 await frames(5)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))

func snapshot(stem:String,only_pet:String=""):
 if DisplayServer.get_name()=="headless":return
 var presented=game.army_runtime.render_snapshot()
 var hidden_shots=[]
 if not only_pet.is_empty():
  var source=game.army_runtime.HOUND_ID-Pets.skin(only_pet)
  var status:PackedInt32Array=presented.status.duplicate()
  for i in presented.handles.size():
   if presented.kinds[i]==game.army_runtime.Roles.GATEKEEPER_HOUND and presented.logical_ids[i]!=source:status[i]|=64
  presented.status=status
  for shot in projectiles:
   if is_instance_valid(shot) and shot.visible and is_instance_valid(shot.hero) and shot.hero.get("pet_key")!=only_pet:
    hidden_shots.append(shot);shot.visible=false
  for key_ in game.army_runtime.pet_skills.casters:
   if key_==only_pet:continue
   var caster=game.army_runtime.pet_skills.casters[key_]
   var visuals=[caster.charge]
   for controller in caster.controllers.values():visuals.append(controller.charge_fx)
   for visual in visuals:
    if is_instance_valid(visual) and visual.visible:hidden_shots.append(visual);visual.visible=false
 game.forest_ui.sync();game.crowd.present_army(presented,[])
 await frames(2);await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(RECOVERY_OUT+stem+".png")==OK,"Captured "+stem)
 for shot in hidden_shots:if is_instance_valid(shot):shot.visible=true

func combat_diagnostic(mode:String,phase:String,key_:String,victim,events:Array):
 var army=game.army_runtime;var source=army.HOUND_ID-Pets.skin(key_)
 var handle=army.handles.get(source,0)
 print("BLUECG_COMBAT_DIAGNOSTIC mode=",mode," phase=",phase," key=",key_," source=",source,
  " player=",game.player.position," pet=",army.unit_state(handle) if handle else {},
  " foe=",army.unit_state(victim.handle)," bounds=",victim.combat_bounds()," foe_id=",victim.forest_id,
  " source_events=",events.filter(func(event):return event.get("source_id",0)==source),
  " damage_events=",events.filter(func(event):return event.kind=="damage"))

func lifecycle(pack:Array,batch:int):
 var army=game.army_runtime
 army.event_log.clear()
 for key_ in pack:
  var listed=Pets.listed(Pets.skin(key_))
  if Pets.skin(key_)>=617:
   check(listed,"Confirmed recovered form is listed: "+key_)
   record(key_,"catalog_listed",listed,"PetCatalog.listed permits this recovered identity; source-motion reuse does not hide it as an archive alias.")
 var original_position:Vector3=game.player.position
 var gear_before=game.settings.gear_loadouts.duplicate(true)
 var saved=game.save_pet_loadout(pack,{})
 game.load_settings()
 var persisted=saved and game.settings.forest_pet_loadout==pack and game.settings.gear_loadouts==gear_before
 check(persisted,"Batch %d saves exact stable keys and preserves equipment"%batch)
 if not persisted:return
 press_p();arrive()
 var handles=handles_for(pack)
 var all_arrived=population()==pack.size() and handles.all(func(handle):return handle!=0 and army.valid(handle))
 check(all_arrived,"Batch %d summons every selected source form"%batch)
 if not all_arrived:
  print("BLUECG_ARRIVAL_DIAGNOSTIC batch=",batch," pack=",pack," pending=",army.pending_hounds," handles=",handles," player=",game.player.position)
  for key_ in pack:record(key_,"summon_recall",false,"Native arrival queue incomplete in Explore batch "+str(batch))
  army.recall_hounds();return
 var wounds=[];var positions=[]
 for i in pack.size():
  record(pack[i],"acquisition_equipment",persisted,"Available catalog form saved and reloaded through save_pet_loadout; original BlueCG acquisition is not asserted.")
  army.apply_hit(handles[i],{"amount":1.0,"accuracy":100.0})
  wounds.append(float(army.unit_state(handles[i]).hp));positions.append(army.unit_state(handles[i]).position)
 army.queue_hounds();arrive();game.save_pet_loadout(pack,{})
 for i in pack.size():
  check(army.valid(handles[i]) and is_equal_approx(float(army.unit_state(handles[i]).hp),wounds[i]),"Missing-only summon preserves handle/wound "+pack[i])
 key(KEY_F)
 check(army.hound_order==army.HoundOrder.HOLD,"Batch %d F holds pets"%batch)
 key(KEY_Z)
 check(army.hound_order==army.HoundOrder.RETURN,"Batch %d Z returns pets"%batch)
 game.player.position+=Vector3.RIGHT*12
 game.player.position.y=game.world.height_at(game.player.position.x,game.player.position.z)
 game.model.update_vision(game.player.position)
 ticks(100)
 for i in pack.size():
  var moved=army.unit_state(handles[i]).position.distance_to(positions[i])>.05
  check(moved,"Native following movement "+pack[i])
  record(pack[i],"movement",moved,"Actual native return/follow after player moved12m on Explore East Gate terrain.")
 game.player.position=original_position;game.model.update_vision(original_position)
 press_p();ticks(2)
 var recalled=population()==0 and handles.all(func(handle):return not army.valid(handle))
 check(recalled,"Batch %d P recalls every native handle"%batch)
 press_p();arrive()
 var reused=handles_for(pack)
 var returned=population()==pack.size() and reused.all(func(handle):return handle!=0 and army.valid(handle))
 for i in pack.size():
  var valid_reuse=returned and reused[i]!=handles[i] and not army.valid(handles[i])
  check(valid_reuse,"Fresh native handle on repeated summon "+pack[i])
  record(pack[i],"summon_recall",recalled and returned,"Two P summon cycles and one complete P recall in Explore batch "+str(batch))
  record(pack[i],"repeated_use",valid_reuse,"Old native handle invalid; second summon uses a valid fresh handle.")
  tested+=1
 if batch%20==0:await snapshot("batch-%03d"%batch)
 press_p();ticks(2)
 check(population()==0 and game.settings.forest_pet_loadout==pack,"Batch %d recall preserves saved selection"%batch)
 save_ledger();await frames(1)

func spawn_target(point:Vector3,skin:int=5):
 point.y=game.world.height_at(point.x,point.z)
 # Falan5 is the grounded Earth mouse. Falan0 is the original hovering mini-bat,
 # whose valid source body is above these ground attacks in Survival.
 var row:Dictionary=game.model.waves.spawn_enemy(game.army_runtime.Roles.SLIME,point,-1,skin)
 # A durable stunned fixture target isolates actual pet damage without changing pet stats or reach.
 row.hp=1000000.0;row.max_hp=row.hp
 game.army_runtime.import_arrivals();game.army_runtime.sync_targets()
 var victim=game.army_runtime.enemy_target(row.id)
 game.army_runtime.apply_hit(victim.handle,{"element":"stun","status_seconds":30.0})
 return victim

func excluded_companion_case(mode:String):
 var army=game.army_runtime
 var excluded="joy:90" # Proven Stone Age Baralas; its enemy appearance is retained.
 var allowed=representative_keys()[0]
 var excluded_skin=Pets.skin(excluded)
 check(excluded_skin>=0 and not Pets.available(excluded_skin) and Pets.listed(Pets.skin(allowed)),mode+": mixed loadout uses a confirmed excluded origin and an allowed control")
 if excluded_skin<0 or Pets.available(excluded_skin) or not Pets.listed(Pets.skin(allowed)):return
 army.recall_hounds();ticks(2)
 var before_selection=game.settings.forest_pet_loadout.duplicate()
 var before_names=game.settings.forest_pet_names.duplicate(true)
 var before_skills=game.settings.forest_pet_skills.duplicate(true)
 # Reproduce an old in-memory save and a queued order without sanitizing it first.
 game.settings.forest_pet_loadout=[excluded,allowed]
 game.settings.forest_pet_names[excluded]="Retained Baralas name"
 game.settings.forest_pet_skills[excluded]=["kazi/ice","",""]
 army.pending_hounds.append(excluded_skin)
 var queued=army.queue_hounds()
 check(queued==1 and excluded_skin not in army.pending_hounds,mode+": reconcile removes the excluded pending order and queues the allowed companion")
 arrive()
 var allowed_handle:int=army.handles.get(army.HOUND_ID-Pets.skin(allowed),0)
 var absent=not army.handles.has(army.HOUND_ID-excluded_skin) and excluded_skin not in army.pending_hounds and not army.beast_pet_orders.has(excluded_skin)
 check(absent and population()==1 and allowed_handle!=0 and army.valid(allowed_handle),mode+": actual mixed loadout summons only the allowed native companion")
 var retained=game.settings.forest_pet_names.get(excluded)=="Retained Baralas name" and game.settings.forest_pet_skills.get(excluded)==["kazi/ice","",""]
 check(retained,mode+": companion exclusion preserves stored custom name and skill data")
 # Companion availability must not gate the archived source skin in the enemy owner.
 Pets.prepare([excluded])
 var enemy=army.spawn(899999,0,army.Roles.GATEKEEPER_HOUND,game.player.position+Vector3.RIGHT*10,100.0,.5)
 if enemy!=0:army.native.set_pet_skin(enemy,excluded_skin)
 var enemy_kept=enemy!=0 and army.valid(enemy) and int(army.unit_state(enemy).get("team",-1))==0 and Pets.is_prepared(excluded_skin)
 check(enemy_kept,mode+": excluded companion artwork remains preparable on an enemy native handle")
 if enemy!=0:army.despawn(enemy)
 press_p();ticks(2)
 check(population()==0,mode+": allowed control still recalls through P after mixed-loadout reconciliation")
 mode_record(excluded,"companion_exclusion",mode,absent and retained and enemy_kept,"Actual old mixed loadout and stale pending order are reconciled; only the allowed companion spawns. Names/skills and native enemy skin preparation remain available.")
 game.settings.forest_pet_loadout=before_selection
 game.settings.forest_pet_names=before_names
 game.settings.forest_pet_skills=before_skills
 army.reconcile_pet_loadout();save_ledger()

func review_hovering_target()->bool:return true

func representatives(mode:String):
 var army=game.army_runtime
 var available=representative_keys().all(func(key_):return Pets.listed(Pets.skin(key_)))
 check(available,mode+": all representative controls are available companions")
 if not available:return
 var factors=Dimensions.scales(Pets.ROOT,Pets.motions());var values=[]
 for key_ in representative_keys():values.append(float(factors[Pets.skin(key_)]))
 mode_results[mode]=values
 check(game.save_pet_loadout(representative_keys(),{}),mode+": save representative small/medium/large forms")
 press_p();arrive()
 var handles=handles_for(representative_keys())
 check(handles.all(func(handle):return handle!=0 and army.valid(handle)),mode+": all representative forms arrive")
 if handles.any(func(handle):return handle==0 or not army.valid(handle)):return
 for key_ in representative_keys():await snapshot(mode+"-idle-"+key_.replace(":","-"),key_)
 if mode=="survival" and review_hovering_target():
  var airborne=spawn_target(game.player.position+Vector3.FORWARD*10,0)
  var airborne_first=army.event_log.size()
  army.order_hounds(army.HoundOrder.ATTACK,airborne.handle);ticks(600)
  var airborne_events=army.event_log.slice(airborne_first)
  var expected_hover=Dimensions.companion_body(Pets.skin("original:2849")).position.y*Dimensions.enemy_role_scale()
  check(absf(airborne.combat_bounds().position.y-airborne.position.y-expected_hover)<.001,"Preserved original hovering bat body uses the current shared enemy role scale")
  var bat_contacts=airborne_events.filter(func(event):return event.kind=="damage" and event.target_id==airborne.forest_id and event.amount>0)
  check(not bat_contacts.is_empty(),"Source bat at matched pet scale accepts real unchanged native melee contact")
  print("BLUECG_MATCHED_BAT_CONTACTS role_scale=",Dimensions.enemy_role_scale()," contacts=",bat_contacts)
  key(KEY_F);check(army.hound_focus_target==0,"F releases the focused hovering source bat")
  army.recall_hounds();ticks(5)
  check(army.native.set_body_scale(airborne.handle,2.0),"Fixture-only grown hovering target uses the existing native body-scale contract")
  airborne.sync(army.unit_state(airborne.handle));army.queue_hounds();arrive()
  var grown_first=army.event_log.size()
  army.order_hounds(army.HoundOrder.ATTACK,airborne.handle);ticks(600)
  check(not army.event_log.slice(grown_first).any(func(event):return event.kind=="damage" and event.target_id==airborne.forest_id),"Unchanged melee does not invent contact with the fixture-only grown out-of-height target")
  key(KEY_F);check(army.hound_focus_target==0,"F releases the unreachable grown target")
  check(army.native.set_body_scale(airborne.handle,1.0),"Fixture-only target growth is reset")
  army.despawn(airborne.handle)
 var victim=spawn_target(game.player.position+Vector3.FORWARD*10)
 var camera:Camera3D=game.camera_rig.camera
 camera.look_at(victim.combat_bounds().get_center());camera.reset_physics_interpolation()
 await physics_frame;await physics_frame
 right_click()
 check(army.hound_focus_target==victim.handle,mode+": actual right click focuses the fixture enemy")
 var first=army.event_log.size()
 var pictured=false
 for tick in 600:
  ticks(1)
  if not pictured and army.event_log.slice(first).any(func(event):return event.kind=="attack_started" and event.source_id<=army.HOUND_ID):
   pictured=true;await snapshot(mode+"-ordinary-windup")
 var events=army.event_log.slice(first)
 for key_ in representative_keys():
  var source=army.HOUND_ID-Pets.skin(key_)
  var hit=events.any(func(event):return event.kind=="damage" and event.source_id==source and event.target_id==victim.forest_id and event.amount>0)
  if not hit:combat_diagnostic(mode,"ordinary",key_,victim,events)
  check(hit,mode+": normal exact native attack "+key_)
  mode_record(key_,"attack_contacts",mode,hit,mode+": actual ordinary native damage against the focused enemy; all-eight-facing source timing has separate roster fixture.")
 key(KEY_F);check(army.hound_order==army.HoundOrder.HOLD and army.hound_focus_target==0,mode+": F clears focus")
 key(KEY_Z);check(army.hound_order==army.HoundOrder.RETURN,mode+": Z preserves normal return")
 await snapshot(mode+"-ordinary-attacks")
 army.recall_hounds();army.despawn(victim.handle)
 var loadouts={}
 for key_ in representative_keys():loadouts[key_]=["kazi/ice","",""]
 check(game.save_pet_loadout(representative_keys(),loadouts),mode+": prepare ordinary shared ice skill for three sizes")
 launched_pet_keys.clear()
 army.queue_hounds();arrive();handles=handles_for(representative_keys())
 for i in representative_keys().size():
  var caster=army.pet_skills.casters.get(representative_keys()[i])
  check(caster!=null and caster.native_handle==handles[i] and "kazi/ice" in caster.selected,mode+": native ice caster bound to "+representative_keys()[i])
  check(float(army.unit_state(handles[i]).mana)>=Pets.Spells.mana_cost("kazi/ice"),mode+": ordinary available mana funds ice for "+representative_keys()[i])
 victim=spawn_target(game.player.position+Vector3.FORWARD*12)
 army.order_hounds(army.HoundOrder.ATTACK,victim.handle)
 first=army.event_log.size();pictured=false
 var pictured_keys={}
 for tick in 600:
  ticks(1)
  for event in army.event_log.slice(first):
   if event.kind!="pet_skill_contact":continue
   var source_skin=army.HOUND_ID-int(event.source_id)
   if source_skin<0 or source_skin>=Pets.COUNT:continue
   var source_key=Pets.key(source_skin)
   if source_key in representative_keys() and not pictured_keys.has(source_key):
    pictured_keys[source_key]=true
    await snapshot(mode+"-cast-release-"+source_key.replace(":","-"),source_key)
  if not pictured and projectiles.any(func(shot):return is_instance_valid(shot) and shot.pool_live):
   pictured=true;await snapshot(mode+"-shared-ice-release")
   ticks(12);await snapshot(mode+"-shared-ice-flight")
 events=army.event_log.slice(first)
 for key_ in representative_keys():
  var source=army.HOUND_ID-Pets.skin(key_)
  var cast=events.any(func(event):return event.kind=="pet_skill_contact" and event.source_id==source)
  var shot=launched_pet_keys.has(key_)
  var state=army.unit_state(army.handles.get(source,0))
  print("BLUECG_ICE_DIAGNOSTIC mode=",mode," key=",key_," starts=",events.filter(func(event):return event.kind=="pet_skill_started" and event.source_id==source).size()," contacts=",events.filter(func(event):return event.kind=="pet_skill_contact" and event.source_id==source).size()," shots=",projectiles.size()," own_shot=",shot," hp=",victim.hp," mana=",state.get("mana",-1)," order=",army.hound_order," action=",state.get("action",-1)," target=",state.get("target_id",0)," distance=",state.get("position",Vector3.ZERO).distance_to(victim.global_position))
  check(cast and shot,mode+": source cast pose releases prepared shared ice projectile "+key_)
  mode_record(key_,"shared_skill_runtime",mode,cast and shot,mode+": actual equipped Goemon ice skill release/projectile; original innate skill equivalence is not asserted.")
 await snapshot(mode+"-shared-ice")
 army.recall_hounds();army.despawn(victim.handle)
 var owner=Gear.character_key(game.player.character_id)
 var draft=game.settings.gear_loadouts.duplicate(true)
 if not draft.has(owner):draft[owner]={}
 draft[owner]["1"]="weapon:beast-master"
 check(game.save_equipment_loadouts(draft,game.settings.skill_item_loadouts,game.settings.cosmetic_loadouts),mode+": equip Beast Master through saved equipment")
 victim=spawn_target(game.player.position+Vector3.FORWARD*20)
 var input=InputEventKey.new();input.physical_keycode=KEY_6;input.pressed=true;game.forest_ui._input(input)
 input.pressed=false;game.forest_ui._input(input)
 check(army.beast_pet_orders.size()==representative_keys().size(),mode+": actual number6 queues the three selected pets")
 first=army.event_log.size();ticks(600);events=army.event_log.slice(first)
 var finished=army.beast_pet_orders.is_empty() and population()==0
 for key_ in representative_keys():
  var source=army.HOUND_ID-Pets.skin(key_)
  var hit=events.any(func(event):return event.kind=="damage" and event.source_id==source and event.target_id==victim.forest_id and event.amount>0)
  if not hit:combat_diagnostic(mode,"beast-master",key_,victim,events)
  check(hit,mode+": Beast Master ordinary attack "+key_)
  mode_record(key_,"beast_master_commands",mode,hit and finished,mode+": real equipment and number6 attack order, native arrival/combat/automatic recall.")
 check(finished,mode+": Beast Master recalls the complete pack after attacks")
 await snapshot(mode+"-beast-master-finished")
 army.despawn(victim.handle);save_ledger()

func final_form_examples(mode:String):
 var army=game.army_runtime
 var available=["puk3:618","ex:971","original:3177","original:3177#pet-11029"].all(func(key_):return Pets.listed(Pets.skin(key_)))
 check(available,mode+": fallback and shared-art review uses available companions")
 if not available:return
 army.recall_hounds();ticks(240)
 var water="puk3:618"
 check(game.save_pet_loadout([water],{}),mode+": select source-gap water spirit")
 press_p();arrive()
 var water_handle:int=army.handles.get(army.HOUND_ID-Pets.skin(water),0)
 check(water_handle!=0 and army.valid(water_handle),mode+": source-gap water spirit arrives")
 var victim=spawn_target(game.player.position+Vector3.FORWARD*10)
 var first=army.event_log.size();army.order_hounds(army.HoundOrder.ATTACK,victim.handle)
 var pictured=false
 for tick in 900:
  ticks(1)
  var state=army.unit_state(water_handle)
  if not pictured and int(state.get("action",0))==1 and float(state.get("action_time",0))>=.6:
   pictured=true;await snapshot(mode+"-labeled-attack-picture-fallback-puk3-618",water)
 var source=army.HOUND_ID-Pets.skin(water)
 check(pictured and army.event_log.slice(first).any(func(event):return event.kind=="damage" and event.source_id==source and event.target_id==victim.forest_id and event.amount>0),mode+": water spirit keeps original attack clock/contact despite labeled picture fallback")
 army.recall_hounds();army.despawn(victim.handle);ticks(240)
 var bruiser="ex:971"
 check(game.save_pet_loadout([bruiser],{}),mode+": select source-gap Bruya")
 press_p();arrive()
 var handle:int=army.handles.get(army.HOUND_ID-Pets.skin(bruiser),0)
 check(handle!=0 and army.valid(handle),mode+": source-gap Bruya arrives")
 if handle!=0:
  var camera:Camera3D=game.camera_rig.camera
  var camera_yaw=atan2(camera.global_basis.z.x,camera.global_basis.z.z)
  var at=game.player.position+Vector3.RIGHT*6;at.y=game.world.height_at(at.x,at.z)
  army.set_pose(handle,at,camera_yaw)
  army.apply_hit(handle,{"amount":1000000.0});army.flush_presentation()
  # flush queues a new corpse after the presentation tick. The next actual tick
  # uploads its first16ms source pose before any retirement/final cleanup.
  ticks(1)
  var fx=game.crowd.army.presentation
  var corpse=fx.corpses.filter(func(record):return int(record.get("skin",-1))==Pets.skin(bruiser))
  var batch=fx.corpse_batches.get(army.Roles.GATEKEEPER_HOUND)
  check(corpse.size()==1 and float(corpse[0].age)>0 and float(corpse[0].age)<.0889,mode+": Bruya death is drawn during its first original source slot")
  check(batch!=null and batch.multimesh.visible_instance_count>0,mode+": actual native death submits a visible original pet corpse")
  print("BLUECG_DEFEAT_CAPTURE mode=",mode," source=",bruiser," corpses=",corpse," visible_instances=",batch.multimesh.visible_instance_count if batch!=null else 0)
  await snapshot(mode+"-labeled-defeat-picture-fallback-ex-971-dir1",bruiser)
  check(not army.valid(handle) or float(army.unit_state(handle).get("hp",0))<=0,mode+": Bruya original defeat lifecycle completes with labeled first-picture fallback")
 army.recall_hounds();ticks(240)
 var pair=["original:3177","original:3177#pet-11029"]
 check(game.save_pet_loadout(pair,{}),mode+": distinct Death/Reverse Death pet numbers save independently")
 press_p();arrive()
 var handles=handles_for(pair);var data=Pets.motions()
 var a=Pets.skin(pair[0]);var b=Pets.skin(pair[1])
 check(a!=b and str(data.variants[a].pet_number)!=str(data.variants[b].pet_number),mode+": shared artwork retains two pet-number identities")
 check(Dimensions.companion_body(a)==Dimensions.companion_body(b) and Dimensions.scales(Pets.ROOT,data)[a]==Dimensions.scales(Pets.ROOT,data)[b],mode+": shared-art variants inherit identical body/world scale")
 check(handles.all(func(h):return h!=0 and army.valid(h)) and handles[0]!=handles[1],mode+": shared-art identities summon as independent native companions")
 for i in handles.size():
  var at=game.player.position+Vector3.RIGHT*(-4 if i==0 else 4);at.y=game.world.height_at(at.x,at.z)
  army.set_pose(handles[i],at,0)
 game.camera_rig.reset_follow();game.camera_rig.update_camera(1.0)
 await snapshot(mode+"-distinct-pet-numbers-shared-original-art")
 press_p();check(population()==0,mode+": shared-art identities recall independently of their shared source frames")
 await mail_adaptation_example(mode)
 save_ledger()

func mail_adaptation_example(mode:String):
 var army=game.army_runtime;var mail="puk2:68";var skin=Pets.skin(mail)
 check(skin>=0 and Pets.listed(skin),mode+": original mail-pet adaptation is available")
 if skin<0 or not Pets.listed(skin):return
 army.recall_hounds();ticks(240)
 check(game.save_pet_loadout([mail],{}),mode+": select original noncombat mail pet with no equipped skill")
 press_p();arrive()
 var handle:int=army.handles.get(army.HOUND_ID-skin,0)
 check(handle!=0 and army.valid(handle),mode+": adapted mail companion actually summons")
 if handle==0 or not army.valid(handle):return
 var victim=spawn_target(game.player.position+Vector3.FORWARD*10)
 var source_id=army.HOUND_ID-skin;var first=army.event_log.size();var pictured=false
 army.order_hounds(army.HoundOrder.ATTACK,victim.handle)
 for tick in 900:
  ticks(1)
  var state=army.unit_state(handle)
  if not pictured and int(state.get("action",0))==1 and float(state.get("action_time",0))>=.6:
   pictured=true;await snapshot(mode+"-labeled-mail-goemon-attack-puk2-68",mail)
 var normal=army.event_log.slice(first).any(func(event):return event.kind=="damage" and event.source_id==source_id and event.target_id==victim.forest_id and event.amount>0)
 check(pictured and normal,mode+": source idle art with labeled Goemon attack clock delivers actual native damage")
 army.recall_hounds();army.despawn(victim.handle);ticks(240)
 check(game.save_pet_loadout([mail],{mail:["kazi/ice","",""]}),mode+": save an adapted equipped ice skill for original mail pet")
 press_p();arrive();handle=army.handles.get(source_id,0)
 check(handle!=0 and army.valid(handle),mode+": adapted mail pet returns with its equipped skill")
 if handle==0 or not army.valid(handle):return
 check(float(army.unit_state(handle).mana)>=Pets.Spells.mana_cost("kazi/ice"),mode+": ordinary Goemon mail-companion mana funds its equipped ice adaptation")
 victim=spawn_target(game.player.position+Vector3.FORWARD*10)
 first=army.event_log.size();var released=false
 army.order_hounds(army.HoundOrder.ATTACK,victim.handle)
 for tick in 600:
  ticks(1)
  if not released and army.event_log.slice(first).any(func(event):return event.kind=="pet_skill_contact" and event.source_id==source_id):
   released=true;await snapshot(mode+"-labeled-mail-goemon-cast-puk2-68",mail)
 var effect=launched_pet_keys.has(mail)
 check(released and effect,mode+": equipped ice uses its labeled adapted native cast release and real pooled projectile")
 key(KEY_F)
 var hp=float(army.unit_state(handle).hp)
 army.apply_hit(handle,{"amount":1.0,"accuracy":100.0});army.flush_presentation();ticks(1)
 var hurt=army.valid(handle) and float(army.unit_state(handle).hp)<hp
 check(hurt,mode+": mail companion receives actual native wounds with labeled idle/flash hit reaction")
 await snapshot(mode+"-labeled-mail-goemon-hurt-puk2-68",mail)
 # A successful allied wound grants the normal350ms invulnerability window.
 # Let that existing reaction finish before testing a separate lethal hit.
 ticks(30)
 army.apply_hit(handle,{"amount":1000000.0,"accuracy":100.0});army.flush_presentation();ticks(1)
 var fx=game.crowd.army.presentation
 var corpse=fx.corpses.filter(func(row):return int(row.get("skin",-1))==skin)
 var batch=fx.corpse_batches.get(army.Roles.GATEKEEPER_HOUND)
 var defeated=corpse.size()==1 and float(corpse[0].age)>0 and batch!=null and batch.multimesh.visible_instance_count>0
 check(not army.valid(handle)or float(army.unit_state(handle).get("hp",0))<=0,mode+": mail lethal hit is accepted after ordinary wound invulnerability")
 print("BLUECG_MAIL_DEFEAT_CAPTURE mode=",mode," native=",army.unit_state(handle)," corpses=",corpse," visible_instances=",batch.multimesh.visible_instance_count if batch!=null else 0)
 check(defeated,mode+": mail companion submits a visible native corpse using labeled idle artwork/Goemon cleanup")
 await snapshot(mode+"-labeled-mail-goemon-defeat-puk2-68",mail)
 mode_record(mail,"noncombat_goemon_adaptation",mode,normal and released and effect and hurt and defeated,
  "Original source supports mail/walk/emotes, not combat. Actual normal damage, equipped ice release/projectile, wound reaction and visible native corpse are Goemon adaptations using preserved original art; original attack/cast/hurt/defeat are not claimed.")
 army.recall_hounds();army.despawn(victim.handle);ticks(240)

func multi_release_example(mode:String):
 var army=game.army_runtime;var key_="puk2:738";var skin=Pets.skin(key_)
 check(skin>=0 and Pets.listed(skin),mode+": source two-release companion is available")
 if skin<0 or not Pets.listed(skin):return
 var outcomes=[]
 for cycle in 2:
  army.recall_hounds();ticks(240)
  check(game.save_pet_loadout([key_],{key_:["kazi/ice","",""]}),mode+": save source two-release ice loadout")
  press_p();arrive()
  var handle:int=army.handles.get(army.HOUND_ID-skin,0)
  check(handle!=0 and army.valid(handle),mode+": two-release companion summons for cycle "+str(cycle))
  if handle==0 or not army.valid(handle):continue
  var victim=spawn_target(game.player.position+Vector3.FORWARD*10)
  var hp_before=float(army.unit_state(victim.handle).hp)
  var launches=[]
  var listener=func(shot):
   if not is_instance_valid(shot.hero) or shot.hero.get("pet_key")!=key_:return
   var ticket:Dictionary=shot.attack_ticket
   launches.append({"serial":shot.hero.cast_serial,"fraction":float(ticket.get("native_strike_fraction",0)),
    "damage":float(shot.damage),"full_pulse":shot.hero.magic_spell_damage(float(ticket.skill_rules.base_damage))/3.0,
    "gates":shot.cast_hits,"node":shot.get_instance_id()})
  Pool.service(game).launched.connect(listener)
  var first=army.event_log.size();var started=false;var finished=false
  army.order_hounds(army.HoundOrder.ATTACK,victim.handle)
  for tick in 900:
   ticks(1)
   var recent=army.event_log.slice(first)
   started=started or recent.any(func(event):return event.kind=="pet_skill_started" and event.source_id==army.HOUND_ID-skin)
   if started and recent.any(func(event):return event.kind=="done" and event.source_id==army.HOUND_ID-skin):
    finished=true;key(KEY_F);break
  ticks(120)
  Pool.service(game).launched.disconnect(listener)
  var events=army.event_log.slice(first)
  var contacts=events.filter(func(event):return event.kind=="pet_skill_contact" and event.source_id==army.HOUND_ID-skin)
  var damage=events.filter(func(event):return event.kind=="damage" and event.source_id==army.HOUND_ID-skin and event.target_id==victim.forest_id)
  var hp_loss=hp_before-float(army.unit_state(victim.handle).hp)
  var fractions=contacts.size()==2 and contacts.all(func(event):return absf(float(event.amount)-.5)<.000001)
  var payloads=launches.size()==2 and launches.all(func(row):return absf(row.fraction-.5)<.000001 and absf(row.damage/row.full_pulse-.5)<.000001)
  var separate=launches.size()==2 and not is_same(launches[0].gates,launches[1].gates)
  var retained=launches.size()==2 and launches.all(func(row):return row.gates.slice(0,3).all(func(gate):return gate.has(victim.get_instance_id())))
  var expected_loss=0.0
  if not damage.is_empty() and not launches.is_empty():expected_loss=launches[0].full_pulse*3.0*float(damage[0].amount)/launches[0].damage
  var complete=damage.size()==6 and expected_loss>0 and absf(hp_loss-expected_loss)<maxf(.2,expected_loss*.00001)
  print("BLUECG_TWO_RELEASE mode=",mode," cycle=",cycle," started=",started," finished=",finished," contacts=",contacts,
   " launches=",launches," damage=",damage," hp_loss=",hp_loss," expected_full_cast_loss=",expected_loss," separate_gates=",separate," retained_hits=",retained)
  check(started and finished and fractions,mode+": source 10304 plus silent10000 releases two half contacts")
  check(payloads,mode+": two actual ice volleys each snapshot half the full per-pulse damage")
  check(separate and retained,mode+": each volley owns fresh hit gates and preserves prior projectile hit records")
  check(complete,mode+": two three-pulse half volleys deliver exactly one full ice cast")
  outcomes.append(started and finished and fractions and payloads and separate and retained and complete)
  army.recall_hounds();army.despawn(victim.handle);ticks(240)
 mode_record(key_,"two_release_shared_skill",mode,outcomes.size()==2 and outcomes.all(func(ok):return ok),
  "Two repeated actual equipped ice casts preserve original 10304 and silent10000 release events, two half-damage payloads, separate retained hit gates and six real damage pulses totaling one full cast. Original server innate behavior is not asserted.")

func run():
 create_timer(1800).timeout.connect(func():printerr("BLUECG_PET_RECOVERY_TIMEOUT");save_ledger();quit(1))
 cfg="/tmp/bluecg-pet-recovery-%d.cfg"%OS.get_process_id()
 DirAccess.make_dir_recursive_absolute(RECOVERY_OUT);root.size=Vector2i(1280,800)
 if FileAccess.file_exists(LEDGER):ledger=JSON.parse_string(FileAccess.get_file_as_string(LEDGER))
 var only_modes="--modes-only" in OS.get_cmdline_user_args()
 var first=617;var last=Pets.COUNT
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--first="):first=int(argument.trim_prefix("--first="))
  if argument.begins_with("--last="):last=mini(Pets.COUNT,int(argument.trim_prefix("--last=")))
 await start_mode("explore")
 if "--multi-release-only" in OS.get_cmdline_user_args():
  await multi_release_example("explore");save_ledger();await close_mode()
  print("BLUECG_PET_RECOVERY_RESULT checks=",checks," failures=",failures," lifecycle_forms=",tested," source_behavior_verified=false")
  quit(1 if failures else 0);return
 if not only_modes:
  var selected=[]
  for skin in range(maxi(0,first),last):
   if Pets.available(skin) and Pets.listed(skin):selected.append(skin)
   elif bool(Pets.motions().variants[skin].get("user_excluded",false)):
    record(Pets.key(skin),"user_excluded",true,"User excluded verified Stone Age content; stable source data and prior verification are preserved, while acquisition tests omit this form.")
  if "--failed-packs" in OS.get_cmdline_user_args():
   selected=[]
   var failed=JSON.parse_string(FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/failing-packs.json"))
   for pack in failed.packs:
    for form in pack.forms:
     var skin=Pets.skin(form.key)
     check(skin>=0,"Failed-pack stable key remains available: "+form.key)
     if skin>=0:selected.append(skin)
   selected=selected.filter(func(skin):return Pets.available(skin) and Pets.listed(skin))
  for preserved in [0,21,41,61,82,398,563,616]:
   if preserved<Pets.COUNT and Pets.available(preserved) and Pets.listed(preserved) and preserved not in selected:selected.append(preserved)
  var batch=0
  for start in range(0,selected.size(),5):
   var pack:Array=selected.slice(start,mini(start+5,selected.size())).map(func(skin):return Pets.key(skin))
   await lifecycle(pack,batch);batch+=1
 if "--lifecycle-only" in OS.get_cmdline_user_args():
  save_ledger();await close_mode()
  print("BLUECG_PET_RECOVERY_RESULT checks=",checks," failures=",failures," lifecycle_forms=",tested," source_behavior_verified=false")
  quit(1 if failures else 0);return
 excluded_companion_case("explore")
 await representatives("explore")
 await multi_release_example("explore")
 if "--review-final-forms"in OS.get_cmdline_user_args():await final_form_examples("explore")
 await close_mode()
 await start_mode("survival");excluded_companion_case("survival");await representatives("survival")
 await multi_release_example("survival")
 if "--review-final-forms"in OS.get_cmdline_user_args():await final_form_examples("survival")
 var consistent=mode_results.get("explore")==mode_results.get("survival")
 check(consistent,"Identical adjustable world scales across actual Explore and Survival owners")
 for key_ in representative_keys():record(key_,"explore_survival_scale",consistent,"Matching world-scale factors in both actual modes; source-size accuracy remains provisional.")
 save_ledger();await close_mode()
 print("BLUECG_PET_RECOVERY_RESULT checks=",checks," failures=",failures," lifecycle_forms=",tested," source_behavior_verified=false")
 quit(1 if failures else 0)
