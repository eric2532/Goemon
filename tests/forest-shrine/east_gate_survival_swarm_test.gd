extends "res://tests/forest-shrine/east_gate_survival_play_test.gd"
func review_speeds():
 var s=game.east_gate_survival
 s.pending=[];s.stage="speed_review"
 game.player.position=game.model.world_point(Vector2.ZERO,.15)
 game.player.set_auto_attack(false);game.player.active_ability.cancel(true)
 var ids=[]
 for entry in [[0,"迷你蝙蝠",3],[4,"樹精",4]]:
  var job={"side":0,"slot":entry[2],"profile":{"name":entry[1],"skin":entry[0],"role":game.EnemyRoles.SLIME,"field_stats":game.model.waves.Patrols.progression(entry[0],0),"boss":false}}
  s.spawn_member(job);ids.append(game.model.next_id-1)
 game.army_runtime.import_arrivals();game.set_physics_process(true)
 game.camera_rig.set_process(false);game.camera_rig.camera.projection=Camera3D.PROJECTION_ORTHOGONAL;game.camera_rig.camera.size=65.
 game.camera_rig.camera.global_position=Vector3(0,60,25);game.camera_rig.camera.look_at(Vector3(0,6,-10))
 var observations=[{"type":"迷你蝙蝠","far_speed":0.,"near_speed":0.,"min_distance":100.},{"type":"樹精","far_speed":0.,"near_speed":0.,"min_distance":100.}]
 var start=Time.get_ticks_usec();var pictures=0
 while Time.get_ticks_usec()-start<12000000 and game.player.hp>0:
  await physics_frame
  for i in 2:
   var state=game.army_runtime.unit_state(game.army_runtime.handles.get(ids[i],0))
   if state.is_empty():continue
   var distance=Vector2(state.position.x-game.player.position.x,state.position.z-game.player.position.z).length()
   observations[i].min_distance=minf(observations[i].min_distance,distance)
   if int(state.action)!=0:continue
   var speed=Vector2(state.velocity.x,state.velocity.z).length()
   if distance>=26:observations[i].far_speed=maxf(observations[i].far_speed,speed)
   elif distance>=7 and distance<=22:observations[i].near_speed=maxf(observations[i].near_speed,speed)
  var elapsed=(Time.get_ticks_usec()-start)/1000000.
  if pictures==0 and elapsed>=3 or pictures==1 and elapsed>=6:
   await capture("chase-speeds-%d"%pictures);pictures+=1
 check(observations[0].far_speed>observations[1].far_speed+2.,"Fast bats visibly pull ahead of heavy tree spirits")
 for row in observations:
  check(row.near_speed>row.far_speed*1.05,"Closing chase accelerates smoothly: "+row.type)
  check(row.near_speed<=10.1 and row.min_distance>0.5,"Chase stays capped and stops before sliding through the player: "+row.type)
 var output=FileAccess.open(OUT+"chase-speeds.json",FileAccess.WRITE);output.store_string(JSON.stringify(observations,"  "));output.close()
 print("SURVIVAL_SPEED_OBSERVATIONS ",JSON.stringify(observations))
 game.set_physics_process(false)
 for row in s.live():game.army_runtime.apply_hit(game.army_runtime.handles.get(row.id,0),{"amount":row.max_hp*2,"accuracy":100.,"magical":true})
func run():
 DirAccess.make_dir_recursive_absolute(OUT)
 root.size=Vector2i(1280,800)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/survival-swarm-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit()
 game.settings.gear_loadouts={};game.settings.skill_item_loadouts={};game.settings.spell_loadouts={};game.settings.cosmetic_loadouts={};game.settings.accessory_drops={};game.settings.sword_upgrades={};game.settings.forest_pet_loadout=game.model.waves.Pets.DEFAULT.duplicate()
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false
 game.equipment_hub.enter_map()
 for i in 4:await physics_frame
 game.set_physics_process(false);game.player.set_physics_process(false)
 var s=game.east_gate_survival
 game.army_runtime.import_arrivals()
 for row in s.live():game.army_runtime.apply_hit(game.army_runtime.handles.get(row.id,0),{"amount":row.max_hp*2,"accuracy":100.,"magical":true})
 await review_speeds()
 s.pending=[]
 # Pick a full-opening mega swarm with equal lane counts for a comparable stress load.
 for at in range(100,s.encounters.size()):
  var spec:Dictionary=s.encounters[at]
  var wave:Dictionary=s.wave_values({},spec,at)
  if spec.stock_slot%2 and s.swarm_batch(wave,wave.enemy_count,true)==[24,24,24,24]:
   s.index=at
   break
 s.start_wave()
 # Pre-fill the old stress workload; natural arrival timing has its own fixture.
 for i in 128:
  if s.pending.is_empty():break
  s.arrival_clock=0.;s.release_pending()
 var growth=game.model.team_progression
 growth.award_enemy(1000000)
 for i in 40:growth.spend_stat("vitality")
 for i in 50:growth.spend_stat("defense")
 for i in 8:growth.spend_stat("attack_speed")
 for pet in game.settings.forest_pet_loadout:growth.award_pet_enemy(pet,1000000)
 game.player.refresh_max_health();game.player.hp=game.player.max_hp
 game.player.position=game.model.world_point(Vector2.ZERO,.15)
 game.exploration_loot.clear()
 game.camera_rig.set_process(false);game.camera_rig.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 game.camera_rig.camera.size=150.;game.camera_rig.camera.global_position=Vector3(0,100,40);game.camera_rig.camera.look_at(Vector3(0,6,0))
 game.set_physics_process(true);game.player.set_physics_process(true)
 var summon=InputEventKey.new();summon.physical_keycode=KEY_P;summon.pressed=true;game._input(summon)
 check(s.live().size()==96 and s.live().size()<=s.ACTIVE_CAP,"Late wave starts 96 simultaneous enemies")
 for side in 4:
  check(s.live(side).size()==24,"Lane %d opens as a 24-enemy crowd"%side)
  var mixes={}
  for row in s.live(side):mixes[row.skin]=true
  check(mixes.size()>=4,"Lane %d retains a mixed Explore pack"%side)
 check(not game.tuning.invincible and game.player.run_upgrades.damage==0,"Swarm playtest has no invulnerability or damage override")
 var times=[];var cpu=[];var physics=[];var peak=0;var peak_visible=0;var peak_native=0;var peak_native_visible=0;var lanes=[0,0,0,0];var first_hp=game.player.hp
 var start=Time.get_ticks_usec();var last=start;var frames_=0;var pictures=0;var kills=game.kills
 while (Time.get_ticks_usec()-start)<35000000 and game.player.hp>0 and s.stage=="groups":
  if frames_%6==0:
   var targets=s.live();targets.sort_custom(func(a,b):return a.pos.distance_squared_to(game.player.position)<b.pos.distance_squared_to(game.player.position))
   if not targets.is_empty():
    var target=game.army_runtime.enemy_target(targets[0].id)
    if is_instance_valid(target):game.player.active_ability.primary_hold_target=weakref(target)
  await process_frame
  var now=Time.get_ticks_usec();var elapsed=(now-start)/1000000.
  if frames_>30:
   times.append((now-last)/1000.);cpu.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.);physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.)
  last=now;frames_+=1
  var live=s.live();peak=maxi(peak,live.size())
  peak_visible=maxi(peak_visible,live.filter(func(row):return game.camera_rig.camera.is_position_in_frustum(row.pos+Vector3.UP*2)).size())
  var snapshot:Dictionary=game.army_runtime.latest
  var teams:PackedByteArray=snapshot.get("teams",PackedByteArray())
  var positions:PackedVector3Array=snapshot.get("positions",PackedVector3Array())
  peak_native=maxi(peak_native,teams.count(0))
  var rendered_visible=0
  for i in teams.size():
   if teams[i]==0 and game.camera_rig.camera.is_position_in_frustum(positions[i]+Vector3.UP*2):rendered_visible+=1
  peak_native_visible=maxi(peak_native_visible,rendered_visible)
  for side in 4:lanes[side]=maxi(lanes[side],s.lane_arrivals[side])
  if pictures==0 and elapsed>=5 or pictures==1 and elapsed>=20:
   await capture("swarm-wave%d-%d"%[s.index+1,pictures]);pictures+=1;last=Time.get_ticks_usec()
 var duration=(Time.get_ticks_usec()-start)/1000000.
 times.sort();cpu.sort();physics.sort()
 var sum_=times.reduce(func(total,value):return total+value,0.)
 var result={"wave":s.index+1,"character":"Kaz","character_level":growth.level,"stats":{"vitality":40,"defense":50,"attack_speed":8},"selected_pets":5,"invincible":game.tuning.invincible,"damage_override":game.player.run_upgrades.damage,"duration_seconds":duration,"peak_simultaneous":peak_native,"peak_in_camera":peak_native_visible,"model_peak":peak,"survival_cap":s.ACTIVE_CAP,"lane_arrivals":lanes,"enemies_defeated":game.kills-kills,"hp_start":first_hp,"hp_end":game.player.hp,"stage":s.stage,"samples":times.size(),"fps_mean":1000./(sum_/maxi(1,times.size())),"frame_ms_p50":times[times.size()/2],"frame_ms_p95":times[int(times.size()*.95)],"frame_ms_p99":times[int(times.size()*.99)],"frame_ms_max":times.back(),"frames_over_33ms":times.filter(func(value):return value>33.34).size(),"frames_over_50ms":times.filter(func(value):return value>50.).size(),"process_ms_p95":cpu[int(cpu.size()*.95)],"physics_ms_p95":physics[int(physics.size()*.95)],"renderer":RenderingServer.get_current_rendering_method(),"window":"1280x800"}
 check(peak_native>=96 and peak_native_visible>=80,"Real combat keeps dozens of enemies alive and visible together")
 check(lanes.all(func(count_):return count_>24),"Fresh packs reinforce all four lanes")
 check(game.kills>kills,"Front ranks fall through ordinary combat")
 check(duration>=25 and game.player.hp>0,"Representative late-run loadout survives the sustained swarm test")
 result.erase("process_ms_p95")
 var output=FileAccess.open(OUT+"swarm-performance.json",FileAccess.WRITE);output.store_string(JSON.stringify(result,"  "));output.close()
 print("SURVIVAL_SWARM_METRICS ",JSON.stringify(result))
 print("SURVIVAL_SWARM_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
