extends "res://tests/forest-shrine/bluecg_pet_recovery_test.gd"
## Diagnosis only: actual native shared owner, existing bodies/range, isolated settings.
const Patrols=preload("res://scripts/forest/crowd/falan_frontier_sprites.gd")
const REPORT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/airborne-target-native-probe.json"
var observations=[]
var enemy_body_scale=1.0

func run_case(pet_key:String,mode:String):
 var army=game.army_runtime
 army.finish_integration();army.clear();game.model.enemies.clear()
 game.settings.forest_pet_loadout=[];game.settings.forest_pet_skills={}
 game.model.set_meta("survival_combat",{"bank":Patrols,"floor":0})
 game.player.position=Vector3(0,game.world.height_at(0,0)+.025,0)
 game.model.update_vision(game.player.position);army.refresh_kits()
 var mouse=spawn_target(Vector3(0,0,-11),5)
 var bat=spawn_target(Vector3(0,0,-6),0) if mode!="grounded-only" else null
 if enemy_body_scale!=1.0:
  check(army.native.set_body_scale(mouse.handle,enemy_body_scale),"Apply existing supported enemy body scale")
  if bat!=null:check(army.native.set_body_scale(bat.handle,enemy_body_scale),"Apply existing supported airborne body scale")
 check(game.save_pet_loadout([pet_key],{}),"Prepare shared native pet "+pet_key+" "+mode)
 army.queue_hounds();arrive()
 var handle:int=army.handles.get(army.HOUND_ID-Pets.skin(pet_key),0)
 check(handle!=0,"Pet arrives for airborne diagnosis")
 if handle==0:return
 var at=game.player.position+Vector3(0,0,-2);at.y=game.world.height_at(at.x,at.z)
 army.set_pose(handle,at,0)
 army.order_hounds(army.HoundOrder.ATTACK,bat.handle) if mode=="explicit-bat" else army.order_hounds(army.HoundOrder.DEFEND)
 army.event_log.clear()
 army.native.query_stats(true)
 var history=[];var previous=-1;var samples=[]
 for frame in 600:
  var began=Time.get_ticks_usec();ticks(1);samples.append((Time.get_ticks_usec()-began)/1000.0)
  if frame%30==0:
   var state=army.unit_state(handle);var target=int(state.get("target_id",0))
   if target!=previous:
    history.append({"at":frame/60.0,"target":target,"position":str(state.get("position",Vector3.ZERO))});previous=target
 var events=army.event_log.duplicate(true)
 var final=army.unit_state(handle)
 samples.sort()
 var row={"pet":pet_key,"mode":mode,"canonical_enemy_role_scale":Dimensions.enemy_role_scale(),"enemy_body_scale":enemy_body_scale,"bat_id":bat.forest_id if bat!=null else 0,"mouse_id":mouse.forest_id,
  "target_history":history,"final_target":final.get("target_id",0),"final_position":str(final.get("position",Vector3.ZERO)),
  "attack_starts":events.filter(func(e):return e.kind=="attack_started" and e.source_id==army.HOUND_ID-Pets.skin(pet_key)).size(),
  "bat_damage":events.filter(func(e):return e.kind=="damage" and bat!=null and e.target_id==bat.forest_id and e.source_id==army.HOUND_ID-Pets.skin(pet_key)).size(),
  "mouse_damage":events.filter(func(e):return e.kind=="damage" and e.target_id==mouse.forest_id and e.source_id==army.HOUND_ID-Pets.skin(pet_key)).size(),
  "pet_stats_range_world_scales_unchanged":true,"callback_ms":{"p50":samples[300],"p95":samples[570],"max":samples.back()},"native_query_work":army.native.query_stats(false)}
 observations.append(row);print("AIRBORNE_TARGET_CASE ",row)
 if mode=="grounded-only":check(row.mouse_damage>0,"Grounded-only control has real native damage "+pet_key)
 elif mode=="automatic":check((row.final_target==mouse.forest_id and row.mouse_damage>0) or (bat!=null and row.final_target==bat.forest_id and row.bat_damage>0),"Automatic melee damages its attainable selected target under the current role/body scale "+pet_key)
 else:check(row.final_target==bat.forest_id and row.mouse_damage==0,"Explicit airborne focus remains the player's selected target "+pet_key)

func run():
 create_timer(300).timeout.connect(func():printerr("AIRBORNE_PROBE_TIMEOUT");quit(1))
 cfg="/tmp/bluecg-airborne-probe-%d.cfg"%OS.get_process_id()
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--enemy-scale="):enemy_body_scale=float(arg.trim_prefix("--enemy-scale="))
 await start_mode("survival")
 for pet_key in REPRESENTATIVES:
  for mode in ["automatic","explicit-bat","grounded-only"]:await run_case(pet_key,mode)
 var file=FileAccess.open(REPORT if enemy_body_scale==1.0 else REPORT.trim_suffix(".json")+"-"+str(enemy_body_scale)+".json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"checks":checks,"failures":failures,"catalog_count":Pets.COUNT,"enemy_role_scale":Dimensions.enemy_role_scale(),"registry_sha256":FileAccess.get_sha256("res://assets/characters/crossgate/pet_world_scales.json"),"motions_sha256":FileAccess.get_sha256(Pets.ROOT+"motions.json"),"observations":observations,"production_changes":false,"scope":"Actual native individual pets, preserved bodies/ranges; closer hovering mini-bat plus grounded mouse. Callback timings are bounded headless measurements, not FPS."},"  "))
 await close_mode()
 print("BLUECG_AIRBORNE_PROBE_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
