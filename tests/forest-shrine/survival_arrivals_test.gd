extends "res://tests/forest-shrine/east_gate_survival_progression_test.gd"
const EVIDENCE="res://build/Other Files/Asset Toolkit/East Gate Survival/Arrivals/"
var arrival_times=[]
var seen={}
var elite_count=0
func _initialize():
 create_timer(300,true,false,true).timeout.connect(func():printerr("SURVIVAL_ARRIVALS_TIMEOUT");quit(1))
 run.call_deferred()
func picture(name_:String,at:Vector3):
 if DisplayServer.get_name()=="headless":return
 game.camera_rig.set_process(false);game.camera_rig.set_physics_process(false)
 var camera=game.camera_rig.camera
 camera.global_position=at+Vector3(18,24,28);camera.look_at(at+Vector3.UP*2);camera.reset_physics_interpolation()
 game.world.sync(0);game.crowd.present_army(game.army_runtime.render_snapshot(),[]);game.forest_ui.sync()
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(EVIDENCE+name_+".png")==OK,"Captured "+name_)
func run():
 DirAccess.make_dir_recursive_absolute(EVIDENCE);root.size=Vector2i(1280,800)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/survival-arrivals-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit()
 game.settings.forest_pet_loadout=[];game.settings.forest_level_up_cards=false
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.model.team_progression.cards_enabled=false;game.equipment_hub.enter_map()
 for i in 4:await physics_frame
 for node in [game,game.player,game.army_runtime]:node.set_process(false);node.set_physics_process(false)
 game.player.set_auto_attack(false);game.exploration_loot.set_process(false);game.tuning.invincible=true
 var s=game.east_gate_survival;var army=game.army_runtime;var patrols=game.model.waves.Patrols
 check(s.live().size()==1 and s.pending.size()==7,"Opening arrivals begin with a single enemy")
 var probe=s.get_script().new();probe.game=game;probe.group_plan=s.group_plan;probe.arrival_rng.seed=90824
 probe.queue_group(0,40)
 for start in [0,20]:check(probe.pending.slice(start,start+20).filter(func(job):return job.profile.elite).size()==1,"Each complete twenty-outcome shuffle bag contains one elite")
 check(probe.pending[0].profile.skin!=probe.pending[1].profile.skin,"Adjacent lane members are no longer authored as matching pairs")
 probe.free()
 var clock=0.;var captured=false;var hitched=false
 for tick in 3200:
  if s.stage!="groups":break
  var delta=1.2 if not hitched and clock>6. else .05
  if delta>1.:hitched=true
  var before=game.model.next_id
  s.tick(delta);clock+=delta;army.import_arrivals();army.integration_tick(.05)
  check(game.model.next_id-before<=1,"A tick, including a hitch, releases at most one enemy")
  for row in s.live():
   if seen.has(row.id)or s.stage!="groups":continue
   seen[row.id]=true;arrival_times.append(clock)
   var elite:bool=row.get("elite",false);var multiplier=3 if elite else 1
   var stats=patrols.progression(row.skin,0);var handle:int=army.handles[row.id];var native=army.unit_state(handle)
   check(row.max_hp==stats.hp*multiplier and row.xp_reward_tenths==stats.xp_reward_tenths*multiplier and is_equal_approx(row.damage_scale*patrols.STATS.damage,stats.damage*multiplier),"Ordinary/elite arrivals retain the exact source stat multipliers")
   check(native.body_scale==(2. if elite else 1.)and native.max_hp==row.max_hp,"Native arrival uses the correct scaled body and health")
   if elite:
    elite_count+=1
    var box=s.Dimensions.bounds(army.pet_geometry,s.Roles.SLIME,row.skin)
    check(army.enemy_target(row.id).local_combat_box().size.is_equal_approx(box.size*2.),"Elite contact bounds match its larger native drawing")
    if not captured:await picture("elite-arrival",native.position);captured=true
  if tick%10==0:
   var elites=s.live().filter(func(row):return row.get("elite",false))
   var chests=game.exploration_loot.slots.filter(func(slot):return slot.active and slot.get("elite",false)).size()
   eliminate(s.live())
   check(game.exploration_loot.slots.filter(func(slot):return slot.active and slot.get("elite",false)).size()==chests+elites.size(),"Native elite deaths deliver their existing chest once")
 check(seen.size()==48 and s.groups_queued==48 and s.stage=="bosses","All 48 first-wave regulars arrive before the original boss phase")
 check(clock>=100. and elite_count>=2 and elite_count<=3,"First wave spreads its complete roster across at least one hundred seconds and retains the five-percent elite distribution")
 var gaps=[]
 for i in range(1,arrival_times.size()):gaps.append(snappedf(arrival_times[i]-arrival_times[i-1],.01))
 check(gaps.all(func(gap):return gap>=.6)and gaps.any(func(gap):return gap>1.7)and gaps.any(func(gap):return gap<1.),"Opening-wave arrivals use the slower 0.6–1.8-second shuffle-bag gaps")
 eliminate(s.live());s.pending=[];s.index=1;s.start_wave()
 var mega_seen={};var max_batch=0
 for tick in 500:
  var before=game.model.next_id;s.tick(.05);army.integration_tick(.05)
  max_batch=maxi(max_batch,game.model.next_id-before)
  for row in s.live():mega_seen[row.id]=true
  check(s.live().size()<=128,"Mega-wave arrivals retain the full 128-enemy population cap")
 check(s.live().size()==128 and mega_seen.size()==128 and max_batch==1,"Mega waves still build a full crowd through individual arrivals")
 await picture("staggered-mega-wave",game.player.position)
 eliminate(s.live());s.pending=[];s.start_wave()
 check(s.live().size()==1 and s.pending.size()==63,"Restarting a wave resets its arrival timer without releasing a batch")
 game.set_physics_process(true);game.show_equipment_hub(true)
 var paused_clock:float=s.arrival_clock
 for i in 20:await process_frame
 check(paused_clock>0. and is_equal_approx(s.arrival_clock,paused_clock)and s.live().size()==1,"Equipment pauses an active arrival timer with enemies queued")
 game.enter_equipped_map();game.set_physics_process(false)
 var file=FileAccess.open(EVIDENCE+"timings.json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"regular_arrivals":arrival_times,"elite_count":elite_count,"mega_peak":mega_seen.size(),"max_arrivals_per_tick":max_batch},"  "));file.close()
 var path=game.settings_path;game.queue_free();current_scene=null;paused=false
 for i in 4:await process_frame
 DirAccess.remove_absolute(path)
 print("SURVIVAL_ARRIVALS_RESULT checks=",checks," failures=",failures);quit(1 if failures else 0)
