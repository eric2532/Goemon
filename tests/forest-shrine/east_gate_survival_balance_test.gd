extends "res://tests/forest-shrine/east_gate_survival_progression_test.gd"
const BalanceCatalog=preload("res://scripts/forest/balance_lab_catalog.gd")

func count_swarm(s:Node,counts:Dictionary):
 for row in s.live():
  if row.survival_wave!=s.index or row.survival_primary or row.survival_themed:continue
  var key:String=s.enemy_key(s.Patrols,{"skin":row.skin,"role":s.Roles.SLIME})
  counts[key]=counts.get(key,0)+1

func _initialize():
 create_timer(240,true,false,true).timeout.connect(func():printerr("SURVIVAL_BALANCE_TIMEOUT");quit(1))
 run.call_deferred()
func run():
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/survival-balance-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false;game.equipment_hub.enter_map()
 for i in 4:await physics_frame
 game.set_physics_process(false);game.player.set_physics_process(false);game.set_process(false);game.exploration_loot.set_process(false);game.tuning.invincible=true
 var s=game.east_gate_survival;var patrols=game.model.waves.Patrols
 flush_arrivals()
 var expected={}
 for group in BalanceCatalog.new(game).wave_roster({},0):
  if group.label=="Swarm":
   for member in group.members:expected[member.type]=member.count
 var spawned={}
 count_swarm(s,spawned)
 check(s.live().size()==8 and s.live_cap()==32,"Normal opening uses eight enemies and a 32-enemy cap")
 var mixes=[]
 for side in 4:mixes.append(s.live(side)[0].skin)
 check(mixes.size()==4 and mixes[0]!=mixes[1]and mixes[1]!=mixes[2]and mixes[2]!=mixes[3],"All four opening lanes carry different Explore species")
 for row in s.live():
  var stats=patrols.progression(row.skin,0)
  var multiplier=3 if row.get("elite",false)else 1
  check(row.level==stats.level and row.max_hp==stats.hp*multiplier and is_equal_approx(row.damage_scale*patrols.STATS.damage,stats.damage*multiplier)and row.xp_reward_tenths==stats.xp_reward_tenths*multiplier,"Regular/elite enemy retains scaled Explore level, HP, damage and XP: "+row.enemy_name)
 check(s.wave_settings.pace_0==2.0 and s.reinforcement_interval()==20.,"Wave one doubles arrival spacing and waits twenty seconds between packs")
 eliminate(s.live());s.tick(19.9)
 check(s.groups_queued==8 and s.live().is_empty(),"First reinforcements wait twenty seconds")
 s.tick(.11);flush_arrivals()
 count_swarm(s,spawned)
 check(s.groups_queued==16 and s.live().size()==8,"A two-per-lane queue retains all eight arrivals")
 for i in 4:
  eliminate(s.live());s.tick(20.);flush_arrivals()
  count_swarm(s,spawned)
  check(s.stage=="groups"and s.live().size()==8,"The opening feeds small packs through minute one")
 check(s.groups_queued==48,"First wave spreads all 48 regulars across at least one hundred seconds")
 check(spawned==expected,"Wave roster shows the exact enemy-type counts in a full native swarm")
 eliminate(s.live());s.tick(.01);flush_arrivals();game.army_runtime.import_arrivals()
 var primaries=s.live().filter(func(row):return row.get("survival_primary",false))
 var source:Dictionary=s.encounters[0].phases[0][0]
 check(primaries.size()==4 and primaries.all(func(row):return row.level==source.level and row.max_hp==source.hp_per_level*source.level and is_equal_approx(row.damage_scale*s.bank.STATS.damage,8.*source.level)),"First boss wave keeps four full-strength source bosses")
 for i in 100:
  eliminate(s.live());s.tick(.8);flush_arrivals();game.army_runtime.integration_tick(.25)
  if s.stage=="reward":break
 check(s.stage=="reward"and s.themed_arrivals==[4,4,4,4],"Normal boss waves bring four extra regulars per lane and clear")
 var rewards=game.exploration_loot.slots.filter(func(row):return row.active and row.get("boss",false))
 check(rewards.size()==1 and s.intermission_left==30.,"Normal wave awards one weapon and keeps the thirty-second break")
 s.tick(30.01);flush_arrivals()
 check(s.index==1 and s.mega_wave()and s.live().size()==64 and s.live_cap()==128,"The second wave is a 64-enemy mega swarm")
 check(s.wave_settings.pace_0==.12 and s.reinforcement_interval()==3.,"Mega waves retain their original arrival and refill pace")
 check(s.countdown_text().begins_with("MEGA SWARM"),"The HUD identifies mega-swarm waves")
 var arrived=s.groups_queued;s.tick(2.9)
 check(s.groups_queued==arrived,"Mega reinforcements have a three-second gap")
 s.tick(.11);flush_arrivals()
 check(s.groups_queued==arrived+16,"Mega waves reinforce all four lanes in dense packs")
 eliminate(s.live());s.pending=[];s.index=2;s.start_wave();flush_arrivals()
 check(not s.mega_wave()and s.live().size()==8 and s.live_cap()==32,"Wave three returns to the slower normal pace")
 check(s.wave_settings.pace_0==1.0 and s.reinforcement_interval()==12.,"Later normal waves retain their original arrival and refill pace")
 eliminate(s.live());s.pending=[];s.index=s.encounters.find_custom(func(spec):return spec.key=="habaru");s.start_wave();drain_groups()
 primaries=s.live().filter(func(row):return row.get("survival_primary",false))
 check(primaries.size()==4 and primaries.all(func(row):return row.level==25 and row.max_hp==30000. and is_equal_approx(row.damage_scale*s.bank.STATS.damage,200.)),"Four 熊弟 retain original level 25, 30000 HP and 200 damage")
 for i in 4:s.tick(3.);flush_arrivals();game.army_runtime.integration_tick(1./60.)
 var bears=s.live().filter(func(row):return row.get("survival_themed",false))
 check(s.mega_wave()and bears.size()==64 and bears.all(func(row):return row.level==20 and row.max_hp==10000. and is_equal_approx(row.damage_scale*s.bank.STATS.damage,87.)),"熊弟 mega packs retain all 64 bears at original level 20, 10000 HP and 87 damage")
 game.army_runtime.import_arrivals()
 check(primaries.all(func(row):return game.army_runtime.unit_state(game.army_runtime.handles[row.id]).max_hp==30000.),"Native boss bodies receive the full source HP too")
 eliminate(s.live());s.pending=[];s.index=s.encounters.find_custom(func(spec):return spec.key=="decree:51030");s.start_wave()
 eliminate(s.live());s.start_bosses();flush_arrivals()
 var guardians=s.live().filter(func(row):return row.level==70)
 check(guardians.size()==8 and guardians.all(func(row):return row.max_hp==46200. and is_equal_approx(row.damage_scale*s.bank.STATS.damage,560.)),"Four paired-guardian encounters preserve both guardians' original boss stats")
 var speeds:PackedFloat32Array=game.model.get_meta("survival_combat").speeds
 check(guardians.filter(func(row):return row.variant==s.Roles.SLIME).all(func(row):return speeds[row.skin]==0.),"Required partner bosses keep their scripted movement without chase acceleration")
 game.restart_area()
 await scene_changed
 game=current_scene
 game.settings_path="/tmp/survival-roster-%d.cfg"%OS.get_process_id()
 for i in 6:await physics_frame
 game.set_physics_process(false);game.player.set_physics_process(false);game.set_process(false);game.tuning.invincible=true
 game.model.team_progression.cards_enabled=false
 s=game.east_gate_survival
 eliminate(s.live());game.army_runtime.flush_presentation();s.pending=[]
 var first:Dictionary=s.encounters[0]
 var wave_key="wave/"+first.key
 var roster_key:String=s.ROSTER_PREFIX+first.key
 var values={wave_key:{"enemy_count":4}}
 var pattern:Array=s.swarm_pattern(first,s.wave_values(values,first,0),0)
 var removed:int=pattern[0]
 var added:int=pattern[1]
 values[roster_key]={"swarm/%d"%removed:{"count":0},"swarm/%d"%added:{"count":5}}
 game.balance_lab_values=values
 s.start_wave()
 flush_arrivals()
 for i in 20:
  if s.groups_queued>=s.group_budget:break
  s.tick(s.reinforcement_interval()+.01)
  flush_arrivals()
 var edited_counts={}
 count_swarm(s,edited_counts)
 var removed_key:String=s.enemy_key(s.Patrols,{"skin":removed,"role":s.Roles.SLIME})
 var added_key:String=s.enemy_key(s.Patrols,{"skin":added,"role":s.Roles.SLIME})
 check(not edited_counts.has(removed_key) and edited_counts.get(added_key)==5,"Swarm count edits remove and add exact numbers by enemy type: "+str(edited_counts))
 eliminate(s.live());game.army_runtime.flush_presentation();s.pending=[];s.index=s.encounters.find_custom(func(spec):return spec.key=="habaru")
 game.balance_lab_values={"wave/habaru":{"enemy_count":0,"themed_count":0},"wave_roster/habaru":{"themed/0":{"count":5,"hp":777}}}
 s.start_wave();s.tick(.01);flush_arrivals()
 var edited_bears=s.live().filter(func(row):return row.survival_themed)
 check(edited_bears.size()==5 and edited_bears.all(func(row):return row.max_hp==777.0),"Themed count and HP edits reach the reinforcements across all sides: "+str(s.themed_arrivals))
 eliminate(s.live());game.army_runtime.flush_presentation()
 game.balance_lab_values={}
 s.index=81;s.start_wave();flush_arrivals()
 var opening=s.lane_arrivals.duplicate()
 check(opening.max()>opening.min(),"A late swarm puts different pressure on different sides")
 await capture("Wave Variety/late-swarm")
 expected.clear()
 for group in BalanceCatalog.new(game).wave_roster({},s.index):
  if group.label=="Swarm":
   for member in group.members:expected[member.type]=member.count
 spawned.clear()
 for i in 64:
  count_swarm(s,spawned)
  eliminate(s.live());s.tick(s.reinforcement_interval()+.01);flush_arrivals();game.army_runtime.integration_tick(1./60.)
  if s.stage!="groups":break
 check(s.stage=="bosses" and spawned==expected,"A varied late swarm spawns the exact Balance Lab roster")
 print("SURVIVAL_BALANCE_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
