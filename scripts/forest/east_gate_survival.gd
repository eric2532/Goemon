extends Node
const Terrain=preload("res://scripts/forest/east_gate_survival_terrain.gd")
const Catalog=preload("res://scripts/forest/east_gate_survival_catalog.gd")
const CustomWaves=preload("res://scripts/forest/survival_custom_waves.gd")
const MixedSprites=preload("res://scripts/forest/crowd/survival_wave_sprites.gd")
const Patrols=Catalog.Waves.Patrols
const Roles=preload("res://scripts/forest/forest_enemy_roles.gd")
const Dimensions=preload("res://scripts/forest/crowd/pet_dimensions.gd")
const DIRECTIONS=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const SPAWN_ANGLES=[0,4,2,6,1,5,3,7]
const ACTIVE_CAP=128
const PACK_SIZE=4
const REINFORCEMENT_INTERVAL=3.
const NORMAL_REINFORCEMENT_INTERVAL=12.
const INTERMISSION_SECONDS=30.
const ARRIVAL_GAPS=[.3,.45,.6,.75,.9]
# Opening weights in quarters of a lane, followed by the ordinary refill interval multiplier.
const SWARM_LAYOUTS=[
 [[4,4,4,4],1.0], [[7,5,3,1],1.0], [[6,2,6,2],.75], [[6,6,2,2],1.25], [[8,4,3,1],.85],
]
var game
var encounters:Array=[]
var stage="idle"
var index=0
var bank:Script
var sides:Array=[]
var pending:Array=[]
var reward_key=""
var intermission_left=0.
var group_budget=0
var groups_queued=0
var group_plan:Array=[]
var roster_edits:Dictionary={}
var custom_formation=false
var reinforcement_clock=0.
var peak_alive=0
var lane_arrivals=[0,0,0,0]
var boss_pack_clock=0.
var themed_arrivals=[0,0,0,0]
var arrival_clock=0.
var arrival_gap_override=-1.0
var arrival_gaps:Array=[]
var elite_bag:Array=[]
var arrival_rng=RandomNumberGenerator.new()
var wave_settings:Dictionary={}
var food_bags:Dictionary={}
var lane_clock=[0.,0.,0.,0.]
var split_pacing=false
var elite_rate=5
var display_level=1
const Lab=preload("res://scripts/forest/balance_lab_values.gd")
const SIDE_NAMES=["North","East","South","West"]
const ENEMY_DEFAULTS_GROUP="enemy/default"
const ENEMY_SPEED_FIELD="attack_speed_percent"
const ROSTER_PREFIX="wave_roster/"
const UNIT_FIELDS={
 "hp_scale":1.0,"damage_scale":1.0,"xp_scale":1.0,"defense":0.0,"move_scale":1.0,
 "chase_speed_delta":0.0,"acceleration_scale":1.0,"windup_scale":1.0,"recovery_scale":1.0,
 ENEMY_SPEED_FIELD:100.0
}
static func defaults(at:int,slot:int=-1)->Dictionary:
 if slot<0:slot=at
 var layout:Array=SWARM_LAYOUTS[at%SWARM_LAYOUTS.size()] if slot>=5 else SWARM_LAYOUTS[0]
 var rotation:int=at/SWARM_LAYOUTS.size()%4
 var mega=slot%2==1
 var initial=mini(24,16+slot/6) if mega else mini(4,2+slot/24)
 var total=initial*4+(mini(256,64+slot*8) if mega else 40+mini(40,slot/4*4))
 var pace=.12 if mega else 2.0 if slot==0 else 1.0
 var data={"enemy_count":total,"live_cap":ACTIVE_CAP if mega else 32,"level_offset":0,
  "hp_scale":1.0,"damage_scale":1.0,"xp_scale":1.0,"boss_copies":4,
  "pack":PACK_SIZE if mega else 2,"reinforcement_interval":(20. if slot==0 else REINFORCEMENT_INTERVAL if mega else NORMAL_REINFORCEMENT_INTERVAL)*float(layout[1]),
  "themed_count":16 if mega else 4,"themed_opening":4 if mega else 2,"themed_pack":4 if mega else 2,
  "themed_interval":REINFORCEMENT_INTERVAL if mega else NORMAL_REINFORCEMENT_INTERVAL,
  "elite_rate":5.0,"reward":"shuffle bag","intermission":INTERMISSION_SECONDS}
 var cumulative:=0
 for side in 4:
  var before:=cumulative
  cumulative+=int(layout[0][(side-rotation+4)%4])*initial
  data["open_%d"%side]=cumulative/4-before/4
  data["pace_%d"%side]=pace
 return data

static func wave_values(values:Dictionary,spec:Dictionary,at:int)->Dictionary:
 var result=defaults(at,int(spec.get("stock_slot",at)))
 if spec.get("custom",false):result.merge({"enemy_count":0,"themed_count":0,"boss_copies":1},true)
 result.merge(values.get("wave/default",{}),true)
 result.merge(values.get("wave/"+spec.key,{}),true)
 return result

static func swarm_batch(wave:Dictionary,remaining:int,opening:bool)->Array[int]:
 var counts:Array[int]=[]
 for side in 4:
  var count_=mini(int(wave["open_%d"%side]),remaining) if opening else mini(int(wave.pack),ceili(float(remaining)/(4-side)))
  counts.append(count_)
  remaining-=count_
 return counts

static func swarm_skins(spec:Dictionary,wave:Dictionary)->Array:
 return range(Patrols.NAMES.size()).filter(func(skin):return Patrols.LEVELS[skin]<=maxi(5,spec.level+int(wave.level_offset)))

static func swarm_skin(skins:Array,at:int,side:int,ordinal:int)->int:
 return skins[(side*2+at/2+ordinal)%skins.size()]

static func swarm_pattern(spec:Dictionary,wave:Dictionary,at:int)->Array:
 var pattern=[]
 var skins=swarm_skins(spec,wave)
 var slot:int=spec.get("stock_slot",at)
 var tickets=[]
 var bag=[]
 var rng:=RandomNumberGenerator.new()
 if slot>=5:
  # Key the bag by encounter so Stock, Draft and Retry use the same species schedule.
  rng.seed=String(spec.key).hash()
  shuffle(skins,rng)
  tickets=skins.slice(0,ceili(skins.size()*(.5+.125*(at%3))))
  tickets.append_array(tickets.slice(0,mini(3,tickets.size())))
 var ordinals=[0,0,0,0]
 var target:int=wave.enemy_count
 var batch=swarm_batch(wave,target,true)
 while pattern.size()<target:
  for side in 4:
   for n in batch[side]:
    if tickets.is_empty():
     pattern.append(swarm_skin(skins,slot,side,ordinals[side]))
    else:
     if bag.is_empty():
      bag.assign(tickets)
      shuffle(bag,rng)
     pattern.append(bag.pop_back())
    ordinals[side]+=1
  batch=swarm_batch(wave,target-pattern.size(),false)
 return pattern

static func phase_pattern(rows:Array)->Array:
 return rows.map(func(row):return rows.find(row))

static func edited_sequence(pattern:Array,edits:Dictionary,stage_key:String,copies:int=1,side:int=0)->Array:
 var quotas={}
 for key in edits:
  if not key.begins_with(stage_key+"/") or not edits[key].has("count"):continue
  var count_:int=edits[key].count
  quotas[int(key.get_slice("/",1))]=count_/copies+int(side<count_%copies)
 if quotas.is_empty():return pattern
 var result=[]
 for id in pattern:
  if not quotas.has(id):
   result.append(id)
  elif quotas[id]>0:
   result.append(id)
   quotas[id]-=1
 for id in quotas:
  for n in quotas[id]:result.append(id)
 return result

static func patrol_profile(skin:int,elite:bool=false)->Dictionary:
 return {"name":Patrols.NAMES[skin],"skin":skin,"role":Roles.SLIME,"field_stats":Patrols.progression(skin,0),"boss":false,"elite":elite}

static func themed_index(spec:Dictionary,wave:Dictionary,ordinal:int)->int:
 var selected:int=wave.get("themed_roster",-1)
 var size_:int=spec.reinforcements.size()
 return selected if selected>=0 and selected<size_ else ordinal%size_

static func themed_pattern(spec:Dictionary,wave:Dictionary)->Array:
 if spec.reinforcements.is_empty():return []
 return range(int(wave.themed_count)).map(func(ordinal):return themed_index(spec,wave,ordinal))

static func bank_speeds(source:Script,spec:Dictionary)->PackedFloat32Array:
 var speeds=PackedFloat32Array();speeds.resize(Dimensions.CAVE_SKINS)
 if source==Patrols:
  for skin in Patrols.NAMES.size():
   speeds[skin]=2.8 if Patrols.tree(skin) else 6.2 if skin in [0,3,8,11,12,27,28] else 3.3 if skin in [9,10,15,17,18,19,20,21,22,23] else 4.6
  return speeds
 var phases:Array=spec.phases
 var boss_skins={}
 for phase in phases:
  for row in phase:
   if (row.boss or row.get("stat_boss",false)) and row.role==Roles.SLIME:boss_skins[row.skin]=true
 for phase in phases+[spec.reinforcements]:
  for row in phase:
   if row.role!=Roles.SLIME or boss_skins.has(row.skin):continue
   var name_:String=row.name
   speeds[row.skin]=6.2 if ["蝠","蜂","鼠","鳥","鸟"].any(func(token):return token in name_) else 3.3 if ["熊","樹","树","蟹","蠍","蝎","蜥"].any(func(token):return token in name_) else 4.2
 return speeds

static func move_speed(source:Script,row:Dictionary,speeds:PackedFloat32Array,tune:Dictionary)->float:
 var chase:float=speeds[row.skin] if row.role==Roles.SLIME else 0.0
 var base:float=source.STATS.speed if row.role==Roles.SLIME else Roles.stats(row.role).speed
 var speed=maxf(.05,(chase if chase>0.0 else base)+float(tune.chase_speed_delta))
 return (minf(10.0,speed) if chase>0.0 else speed)*float(tune.move_scale)

static func enemy_key(source:Script,row:Dictionary)->String:
 return "%s/%d/%d"%[source.resource_path.get_file().get_basename(),row.role,row.skin]

static func enemy_defaults(values:Dictionary,wave:Dictionary)->Dictionary:
 var shared=values.get(ENEMY_DEFAULTS_GROUP,{})
 var result={}
 for key in ["damage","xp",ENEMY_SPEED_FIELD]:
  var value=wave.get("enemy_"+key,shared.get(key))
  if value!=null:result[key]=value
 return result

static func resolve_member(values:Dictionary,spec:Dictionary,wave:Dictionary,source:Script,row:Dictionary,phase:int=-1,
  roster:Dictionary={},speeds:=PackedFloat32Array())->Dictionary:
 var boss:bool=row.boss
 var base:Dictionary=Roles.stats(row.role) if row.role!=Roles.SLIME else source.STATS
 var fields=enemy_defaults(values,wave)
 fields.merge(values.get("enemy/"+enemy_key(source,row),{}),true)
 if fields.has("level") and int(fields.level)==0:fields.erase("level")
 if boss:fields.merge(values.get("boss/"+spec.key,{}),true)
 if phase>=0:fields.merge(values.get("phase/%s/%d/%s"%[spec.key,phase,enemy_key(source,row)],{}),true)
 var level_=clampi(int(fields.get("level",row.get("level",row.get("field_stats",{}).get("level",1))))+int(wave.level_offset),1,999)
 var stats:Dictionary
 if row.get("native_stats",false):
  stats=row.field_stats.duplicate();stats.level=level_
 elif row.has("field_stats"):
  stats=source.progression(row.skin,level_-int(row.field_stats.level))
  # Negative level offsets may otherwise make the original linear field scale negative.
  stats.hp=maxf(1.0,stats.hp)
  stats.damage=maxf(1.0,stats.damage)
 else:
  var scaled={}
  var hp_per_level:float=fields.get("hp_per_level",row.hp_per_level)
  preload("res://scripts/forest/cave_progression.gd").apply(scaled,[row.name,row.level,hp_per_level,row.get("stat_boss",boss)],base,level_)
  stats={"level":level_,"hp":scaled.hp,"damage":scaled.damage_scale*base.damage,"xp_reward_tenths":scaled.xp_reward_tenths}
 var tune=UNIT_FIELDS.duplicate()
 tune.merge(fields,true)
 var elite=3.0 if row.get("elite",false) else 1.0
 stats.hp=maxf(1.0,float(roster.get("hp",float(fields.get("hp",stats.hp))*float(tune.hp_scale)*float(wave.hp_scale)))*elite)
 stats.damage=maxf(.01,float(roster.get("damage",float(fields.get("damage",stats.damage))*float(tune.damage_scale)*float(wave.damage_scale)))*elite)
 var xp_tenths:float=float(fields.get("xp",stats.xp_reward_tenths/10.0))*10.0*tune.xp_scale*float(wave.xp_scale)
 if roster.has("xp"):xp_tenths=float(roster.xp)*10.0
 stats.xp_reward_tenths=roundi(xp_tenths*elite)
 if roster.has("speed"):
  var base_speed=move_speed(source,row,speeds,UNIT_FIELDS)
  tune.chase_speed_delta=0.0
  tune.move_scale=clampf(float(roster.speed)/base_speed,.05,5.0)
 stats.tune=tune
 return stats

func mega_wave()->bool:return int(encounters[index].stock_slot)%2==1
func live_cap()->int:return int(wave_settings.live_cap) if not wave_settings.is_empty() else (ACTIVE_CAP if mega_wave() else 32)
func reinforcement_interval()->float:return float(wave_settings.reinforcement_interval)
func music_key()->String:
 if game.model.phase!="wave"or stage not in ["groups","bosses"]:return "f1"
 if stage=="bosses"and bosses_remaining()>0:return "b1"
 return "f1"if live().is_empty()else "b0"
func enabled()->bool:return game.model!=null and game.model.terrain_detail==Terrain.ID
func setup():
 encounters=CustomWaves.build(game.balance_lab_values)
 food_bags.clear();wave_settings={};elite_rate=5
 assert(not encounters.is_empty(),"Explore boss catalog must not be empty")
 stage="idle";index=0;sides=[];pending=[];reward_key=""
 arrival_clock=0.;arrival_gaps.clear();elite_bag.clear();arrival_rng.seed=game.model.seed_value+"survival-arrivals".hash()
 game.model.set_meta("east_gate_survival",weakref(self))
 game.model.waves.crossgate_pet_test=false
 game.model.waves.patrol_posts.clear()
 game.model.survival_run=true
 game.model.update_vision(game.player.position)
func begin()->bool:
 if game.model.phase!="preparing":return false
 index=first_wave_index()
 game.model.phase="wave";game.model.wave=index+1;game.model.wave_started.emit()
 start_wave()
 return true

func first_wave_index()->int:
 var trial:Dictionary=game.balance_lab_trial
 return clampi(int(trial.get("wave_start",trial.get("wave",1)))-1,0,encounters.size()-1)

func last_wave_index()->int:
 return clampi(int(game.balance_lab_trial.get("wave_end",encounters.size()))-1,first_wave_index(),encounters.size()-1)

func configure_bank(source:Script,floor_:int):
 game.army_runtime.finish_integration()
 game.army_runtime.flush_presentation()
 bank=source
 game.model.set_meta("survival_combat",{"bank":source,"floor":floor_,"speeds":MixedSprites.chase if source==MixedSprites else bank_speeds(source,encounters[index])})
 game.model.waves.patrol_source=source
 # Prepare only the pages used in this encounter, before any arrivals enter native combat.
 var keys=[];var pages={}
 var prepared_phases=encounters[index].phases.duplicate();prepared_phases.append(encounters[index].reinforcements)
 if source==MixedSprites:prepared_phases=[MixedSprites.entries.map(func(entry):return entry.row)]
 if source==game.model.waves.Patrols:
  var rows=[]
  for skin in source.NAMES.size():rows.append({"name":source.NAMES[skin],"skin":skin,"role":Roles.SLIME,"boss":false})
  prepared_phases=[rows]
 if source.motions().has("skin_pages"):
  var motions:Dictionary=source.motions()
  for phase in prepared_phases:
   for row in phase:
    if row.role==Roles.GATEKEEPER_HOUND:
     if not row.get("pet_key","").is_empty():keys.append(row.pet_key)
    elif motions.has("skin_pages"):
     for page in motions.skin_pages[row.skin]:pages[int(page)]=true
  source.make_mesh()
  if not pages.is_empty():preload("res://scripts/forest/crowd/hound_sprites.gd").prepare_pages(source.ROOT,motions,pages.keys())
 for phase in prepared_phases:
  for row in phase:
   if row.role==Roles.GATEKEEPER_HOUND:
    var key=game.model.waves.Pets.key(row.skin)
    if not key.is_empty():keys.append(key)
 game.model.set_meta("east_enemy_pet_keys",keys)
 game.model.waves.Pets.prepare(game.model.waves.Pets.sanitized(game.settings.forest_pet_loadout)+keys)
 if is_instance_valid(game.crowd.army):
  game.crowd.army.presentation.clear()
  game.crowd.army.meshes[Roles.GATEKEEPER_HOUND]=game.model.waves.Pets.make_mesh(game.model.waves.Pets.sanitized(game.settings.forest_pet_loadout)+keys)
 game.army_runtime.refresh_kits()
func start_wave():
 stage="groups";pending=[];sides=[];intermission_left=0.;arrival_clock=0.;game.model.wave=index+1
 var encounter:Dictionary=encounters[index]
 wave_settings=wave_values(game.balance_lab_values,encounter,index)
 roster_edits=game.balance_lab_values.get(ROSTER_PREFIX+encounter.key,{})
 custom_formation=roster_edits.keys().any(func(key):return key.begins_with("phase_") and roster_edits[key].has("count"))
 var timing=Lab.wave_settings(game.balance_lab_values,encounters.size())
 if timing.has("wave_gap"):wave_settings.intermission=timing.wave_gap
 if game.balance_lab_trial.has("wave_gap"):wave_settings.intermission=game.balance_lab_trial.wave_gap
 arrival_gap_override=float(game.balance_lab_trial.get("spawn_gap",timing.get("spawn_gap",-1.0)))
 display_level=encounter.level if game.balance_lab_values.is_empty() else resolve_member(game.balance_lab_values,encounter,wave_settings,encounter.bank,encounter.phases[0][0],0).level
 if int(wave_settings.elite_rate)!=elite_rate:
  elite_bag.clear()
  elite_rate=int(wave_settings.elite_rate)
 lane_clock.fill(0.)
 split_pacing=arrival_gap_override<0.0 and range(1,4).any(func(side):return wave_settings["pace_%d"%side]!=wave_settings.pace_0)
 if encounter.get("custom",false):
  start_custom_wave()
  return
 configure_bank(game.model.waves.Patrols,0)
 groups_queued=0
 group_plan=edited_sequence(swarm_pattern(encounter,wave_settings,index),roster_edits,"swarm")
 group_budget=group_plan.size()
 game.army_runtime.refresh_navigation(0)
 var radii={}
 for skin in group_plan:
  var radius:float=.85*game.army_runtime.pet_geometry[Dimensions.offset(Roles.SLIME,skin)+6]
  radii[radius]=true;radii[radius*2.]=true
 var prepared:bool=game.army_runtime.native.prepare_routes(PackedFloat32Array(radii.keys()),0)
 assert(prepared,"Invalid Survival elite routing preparation")
 reinforcement_clock=reinforcement_interval();peak_alive=0;lane_arrivals.fill(0)
 var opening=swarm_batch(wave_settings,group_budget,true)
 for side in 4:queue_group(side,opening[side])
 shuffle_bag(pending)
 release_pending()
 game.toast("%s · Wave %d / %d · %s"%["MEGA SWARM"if mega_wave()else "East Gate Survival",index+1,last_wave_index()+1,encounters[index].name])

func start_custom_wave():
 var spec:Dictionary=encounters[index]
 var prepared=[]
 group_plan=edited_sequence(swarm_pattern(spec,wave_settings,index),roster_edits,"swarm")
 group_budget=group_plan.size();groups_queued=group_budget
 for ordinal in group_plan.size():
  if elite_bag.is_empty():
   elite_bag.resize(20 if elite_rate==5 else 100);elite_bag.fill(false)
   for ticket in (1 if elite_rate==5 else elite_rate):elite_bag[ticket]=true
   shuffle_bag(elite_bag)
  var row=patrol_profile(group_plan[ordinal],elite_bag.pop_back())
  pending.append({"side":ordinal%4,"slot":ordinal/4,"profile":row,"member":"swarm/%d"%row.skin,"bank":Patrols,"floor":0,"spec":spec})
  prepared.append({"row":row,"bank":Patrols,"floor":0})
 for key in spec.extra_enemies:
  var entry:Dictionary=CustomWaves.Enemies.build()[key]
  var member="extra/"+key
  var count_:int=roster_edits.get(member,{}).get("count",1)
  if count_<=0:continue
  prepared.append(entry)
  for ordinal in count_:
   pending.append({"side":ordinal%4,"slot":ordinal/4,"profile":entry.row,"member":member,"bank":entry.bank,"floor":entry.floor,"spec":spec})
 for fight in CustomWaves.fights(spec):
  var formation:Dictionary=fight.spec.duplicate();formation.key=spec.key
  var copies:int=wave_settings.boss_copies if fight.copies<0 else fight.copies
  for phase in formation.phases+[formation.reinforcements]:
   for row in phase:prepared.append({"bank":formation.bank,"floor":formation.floor,"row":row})
  for local_side in copies:
   var theme=edited_sequence(themed_pattern(formation,wave_settings),scoped_roster(fight.prefix),"themed",copies,local_side)
   sides.append({"phase":0,"complete":false,"extra_left":theme.size(),"theme":theme,"spec":formation,"prefix":fight.prefix,"copies":copies,"local_side":local_side})
 if not prepared.any(func(entry):return entry.row.role==Roles.SLIME):prepared.append({"bank":Patrols,"floor":0,"row":patrol_profile(0)})
 game.army_runtime.finish_integration();game.army_runtime.flush_presentation()
 game.crowd.army.presentation.clear()
 MixedSprites.configure(prepared,game.model,game)
 configure_bank(MixedSprites,0)
 for job in pending:job.side+=ceili(sides.size()/4.0)*4
 game.army_runtime.refresh_navigation(0)
 var radii={}
 for entry in prepared:
  var skin:int=MixedSprites.skin(entry.bank,entry.floor,entry.row.skin) if entry.row.role==Roles.SLIME else int(entry.row.skin)
  var radius:float=.85*game.army_runtime.pet_geometry[Dimensions.offset(entry.row.role,skin)+6] if entry.row.role in [Roles.SLIME,Roles.GATEKEEPER_HOUND,Roles.CAVE_BEAR] else Roles.footprint_radius(entry.row.role)
  radii[radius]=true;radii[radius*2]=true
 assert(game.army_runtime.native.prepare_routes(PackedFloat32Array(radii.keys()),0),"Invalid mixed-wave routing preparation")
 stage="bosses";custom_formation=true
 themed_arrivals.resize(sides.size());themed_arrivals.fill(0)
 for side in sides.size():
  queue_phase(side)
  queue_themed(side,mini(int(wave_settings.themed_opening),sides[side].extra_left))
 boss_pack_clock=float(wave_settings.themed_interval)
 shuffle_bag(pending)
 pending.sort_custom(func(a,b):return a.profile.boss and not b.profile.boss)
 release_pending()
 game.toast("%s · Wave %d / %d"%[spec.name,index+1,last_wave_index()+1])

func scoped_roster(prefix:String)->Dictionary:
 if prefix.is_empty():return roster_edits
 var result={}
 for key in roster_edits:
  if key.begins_with(prefix):result[key.trim_prefix(prefix)]=roster_edits[key]
 return result
func queue_group(side:int,count_:int):
 for n in count_:
  var ordinal=lane_arrivals[side]+n
  var skin:int=group_plan[groups_queued+n]
  if elite_bag.is_empty():
   elite_bag.resize(20 if elite_rate==5 else 100);elite_bag.fill(false)
   for i in (1 if elite_rate==5 else elite_rate):elite_bag[i]=true
   shuffle_bag(elite_bag)
  pending.append({"side":side,"slot":ordinal,"profile":patrol_profile(skin,elite_bag.pop_back()),"member":"swarm/%d"%skin})
 lane_arrivals[side]+=count_;groups_queued+=count_
func live(side:int=-1)->Array:
 return game.model.enemies.values().filter(func(e):return e.hp>0 and e.has("survival_side")and (side<0 or e.get("survival_copy", e.survival_side)==side))
func spawn_point(side:int,slot:int,profile:Dictionary)->Vector3:
 var outward:Vector2=DIRECTIONS[side]
 var geometry:PackedFloat32Array=game.army_runtime.pet_geometry
 var radius:float=(.85*geometry[Dimensions.offset(profile.role,profile.skin)+6] if profile.role in [Roles.SLIME,Roles.GATEKEEPER_HOUND,Roles.CAVE_BEAR] else Roles.footprint_radius(profile.role)) if not geometry.is_empty() else 2.
 radius*=float(profile.get("body_scale",2.0 if profile.get("elite",false) else 1.0))
 var alive=live()
 for attempt in 80:
  var cursor=(slot+attempt)%64
  var point=outward.rotated(deg_to_rad((SPAWN_ANGLES[cursor%8]-3.5)*11.25))*(32.+(cursor/8)*5.)
  if not Terrain.BOUNDS.grow(-8).has_point(point):continue
  var world=game.model.world_point(point)
  if Vector2(world.x-game.player.position.x,world.z-game.player.position.z).length()<24:continue
  if alive.any(func(e):return e.pos.distance_squared_to(world)<pow(radius+1.3*float(e.get("body_scale",1.)),2)):continue
  if not game.model.waves.navigation.move_clear(world/game.model.falan_scale,radius):continue
  if not game.army_runtime.native.can_reach(world,game.model.world_point(Vector2.ZERO),radius):continue
  return world
 return Vector3.INF
func spawn_member(job:Dictionary)->bool:
 var row:Dictionary=job.profile
 var source:Script=job.get("bank",bank)
 var spec:Dictionary=job.get("spec",encounters[index])
 var mixed=bank==MixedSprites
 var skin:int=MixedSprites.skin(source,int(job.get("floor",0)),row.skin) if mixed and row.role==Roles.SLIME else int(row.skin)
 var lane:int=job.side%4
 var shape:Dictionary=row.duplicate();shape.skin=skin
 var member:Dictionary=roster_edits.get(job.get("member",""),{})
 if row.boss:shape.body_scale=float(member.get("size",100.0))/100.0
 var point=spawn_point(lane,job.slot,shape)
 if not point.is_finite():return false
 var enemy=game.model.waves.spawn_enemy(row.role,point,-1,skin);enemy.skin=skin
 var boss:bool=row.boss
 var base:Dictionary=Roles.stats(row.role) if row.role!=Roles.SLIME else source.STATS
 if row.has("field_stats"):
  var stats:Dictionary=row.field_stats
  enemy.enemy_name=row.name;enemy.level=stats.level;enemy.hp=stats.hp;enemy.max_hp=stats.hp
  enemy.health_scale=stats.hp/base.hp;enemy.damage_scale=stats.damage/base.damage;enemy.xp_reward_tenths=stats.xp_reward_tenths
 else:
  game.model.waves.CaveProgression.apply(enemy,[row.name,row.level,row.hp_per_level,row.get("stat_boss",boss)],base)
 if row.get("elite",false):
  enemy.elite=true;enemy.body_scale=2.;enemy.enemy_name="Elite · "+enemy.enemy_name
 if row.boss and member.has("size"):enemy.body_scale=shape.body_scale
 if not game.balance_lab_values.is_empty():
  var stats=resolve_member(game.balance_lab_values,spec,wave_settings,source,row,job.get("phase",-1),member,
   bank_speeds(source,spec) if mixed else game.model.get_meta("survival_combat").speeds)
  enemy.level=stats.level;enemy.hp=stats.hp;enemy.max_hp=stats.hp
  enemy.health_scale=stats.hp/base.hp;enemy.damage_scale=stats.damage/base.damage;enemy.xp_reward_tenths=stats.xp_reward_tenths
  var tune:Dictionary=stats.tune
  var speed:float=tune[ENEMY_SPEED_FIELD]/100.0
  if tune.defense!=0.0 or tune.move_scale!=1.0 or tune.chase_speed_delta!=0.0 or tune.acceleration_scale!=1.0 or tune.windup_scale!=1.0 or tune.recovery_scale!=1.0 or speed!=1.0:
   enemy.survival_tune=PackedFloat32Array([tune.defense,tune.move_scale,tune.chase_speed_delta,tune.acceleration_scale,tune.windup_scale,tune.recovery_scale,speed])
  var chest_rate:float=tune.get("elite_chest_rate",100.0)
  if row.get("elite",false) and chest_rate!=100.0:enemy.survival_elite_chest=draw_chance("elite:"+enemy_key(bank,row),roundi(chest_rate))
  var gear_rate:int=roundi(tune.get("gear_drop_rate",0.0))
  if gear_rate>0 or tune.has("gear_drop_rate"):enemy.survival_gear_chest=draw_chance("gear:"+enemy_key(bank,row),gear_rate)
 elif row.get("elite",false):
  enemy.hp*=3.;enemy.max_hp*=3.;enemy.health_scale*=3.;enemy.damage_scale*=3.;enemy.xp_reward_tenths*=3
 enemy.footprint=.85;enemy.survival_side=lane;enemy.survival_copy=job.side;enemy.survival_wave=index
 enemy.survival_themed=job.get("themed",false)
 if job.has("phase"):enemy.survival_phase=job.phase
 if job.get("summoned",false):enemy.survival_summoned=true
 enemy.survival_primary=boss
 if mixed:enemy.survival_source_skin=row.skin;enemy.survival_source_bank=source.resource_path
 enemy.facing=atan2(game.player.position.x-point.x,game.player.position.z-point.z)
 if boss:enemy.boss=true
 return true
func release_pending():
 if arrival_clock>0.:return
 var attempts=pending.size()
 while not pending.is_empty()and live().size()<live_cap()and attempts>0:
  var job:Dictionary=pending.pop_front();attempts-=1
  var lane:int=job.side%4
  if split_pacing and lane_clock[lane]>0. or not spawn_member(job):pending.append(job);continue
  if arrival_gaps.is_empty():arrival_gaps.assign(ARRIVAL_GAPS);shuffle_bag(arrival_gaps)
  var gap:float=arrival_gaps.pop_back()
  var pace:float=wave_settings["pace_%d"%lane]
  if split_pacing:
   lane_clock[lane]=gap*pace
   arrival_clock=gap*(.12 if mega_wave() else 1.0)*.25
  else:arrival_clock=arrival_gap_override if arrival_gap_override>=0.0 else gap*pace
  return
func shuffle_bag(bag:Array):
 shuffle(bag,arrival_rng)
static func shuffle(bag:Array,rng:RandomNumberGenerator):
 for i in range(bag.size()-1,0,-1):
  var j=rng.randi_range(0,i)
  var ticket=bag[i];bag[i]=bag[j];bag[j]=ticket
func start_bosses():
 if encounters[index].get("no_boss",false):
  award_weapon()
  return
 stage="bosses";lane_clock.fill(0.)
 if arrival_gap_override<0.0:arrival_clock=0.
 var spec:Dictionary=encounters[index]
 configure_bank(spec.bank,spec.floor)
 var theme=themed_pattern(spec,wave_settings)
 var copies:int=wave_settings.boss_copies
 for side in copies:
  var schedule=edited_sequence(theme,roster_edits,"themed",copies,side)
  sides.append({"phase":0,"complete":false,"extra_left":schedule.size(),"theme":schedule})
  queue_phase(side)
 themed_arrivals.resize(sides.size());themed_arrivals.fill(0);boss_pack_clock=float(wave_settings.themed_interval)
 for side in sides.size():queue_themed(side,mini(int(wave_settings.themed_opening),sides[side].extra_left))
 shuffle_bag(pending)
 pending.sort_custom(func(a,b):return a.profile.boss and not b.profile.boss or not a.profile.boss and not b.profile.boss and a.get("themed",false)and not b.get("themed",false))
 release_pending()
 game.toast(spec.name if custom_formation else "%s × %d"%[spec.name,sides.size()])
func queue_phase(side:int):
 var phase:int=sides[side].phase
 var spec:Dictionary=sides[side].get("spec",encounters[index])
 var rows:Array=spec.phases[phase]
 var stage_key="phase_%d"%phase
 var prefix:String=sides[side].get("prefix","")
 var schedule=edited_sequence(phase_pattern(rows),scoped_roster(prefix),stage_key,int(sides[side].get("copies",wave_settings.boss_copies)),int(sides[side].get("local_side",side)))
 for n in schedule.size():
  var profile:int=schedule[n]
  pending.append({"side":side,"slot":n+32*(side/4),"profile":rows[profile],"phase":phase,"member":"%s%s/%d"%[prefix,stage_key,profile],"bank":spec.bank,"floor":spec.floor,"spec":spec})
func queue_themed(side:int,count_:int):
 var spec:Dictionary=sides[side].get("spec",encounters[index])
 for n in count_:
  var profile:int=sides[side].theme[themed_arrivals[side]+n]
  var row:Dictionary=spec.reinforcements[profile].duplicate()
  row.boss=false
  pending.append({"side":side,"slot":16+32*(side/4)+themed_arrivals[side]+n,"profile":row,"themed":true,"member":sides[side].get("prefix","")+"themed/%d"%profile,"bank":spec.bank,"floor":spec.floor,"spec":spec})
 themed_arrivals[side]+=count_;sides[side].extra_left-=count_
func encounters_remaining()->int:return sides.filter(func(side):return not side.complete).size()
func bosses_remaining()->int:
 if stage=="groups":return int(wave_settings.get("boss_copies",4))
 var count_=0
 for side in sides.size():
  if sides[side].complete:continue
  if sides[side].phase<sides[side].get("spec",encounters[index]).phases.size()-1 or live(side).any(func(e):return e.get("survival_primary",false)) or pending.any(func(job):return job.side==side and job.profile.boss):count_+=1
 return count_
func tick(delta:float):
 if not enabled()or game.model.phase!="wave"or game.player.hp<=0:return
 arrival_clock=maxf(0.,arrival_clock-delta)
 if split_pacing:
  for side in 4:lane_clock[side]=maxf(0.0,lane_clock[side]-delta)
 if stage=="groups":
  reinforcement_clock-=delta
  var pack=int(wave_settings.pack)
  if reinforcement_clock<=0 and pending.is_empty()and groups_queued<group_budget and live().size()+mini(pack*4,live_cap())<=live_cap():
   var batch=swarm_batch(wave_settings,group_budget-groups_queued,false)
   for side in 4:queue_group(side,batch[side])
   shuffle_bag(pending)
   reinforcement_clock=reinforcement_interval()
 if stage in ["groups","bosses"]:release_pending()
 peak_alive=maxi(peak_alive,live().size())
 if stage=="groups"and groups_queued>=group_budget and pending.is_empty()and live().is_empty():start_bosses()
 elif stage=="bosses":
  boss_pack_clock-=delta
  var pack=int(wave_settings.themed_pack)
  if boss_pack_clock<=0 and live().size()+pending.size()+mini(pack*sides.size(),live_cap())<=live_cap():
   for side in sides.size():
    if sides[side].extra_left>0:queue_themed(side,mini(pack,sides[side].extra_left))
   boss_pack_clock=float(wave_settings.themed_interval)
  for side in sides.size():
   if sides[side].complete or sides[side].extra_left>0 or not live(side).is_empty()or pending.any(func(job):return job.side==side):continue
   sides[side].phase+=1
   if sides[side].phase<sides[side].get("spec",encounters[index]).phases.size():queue_phase(side)
   else:sides[side].complete=true
  if encounters_remaining()==0 and pending.is_empty()and live().is_empty():award_weapon()
 elif stage=="reward":
  game.player.invuln=maxf(game.player.invuln,.5)
  if index==last_wave_index():
   if game.exploration_loot.opened_chests.has(reward_key):
    stage="victory";game.model.phase="victory";game.set_phase_view()
  else:
   intermission_left=maxf(0.,intermission_left-delta)
   if intermission_left<=0.:next_wave()
func award_weapon():
 stage="reward";intermission_left=float(wave_settings.intermission);game.player.invuln=maxf(game.player.invuln,1.);reward_key="east-gate:%d"%(index+1)
 var point=game.model.world_point(Vector2.ZERO,.05)
 assert(game.exploration_loot.spawn_boss_chest(point,reward_key,wave_settings.reward if wave_settings.reward!="shuffle bag" else ""),"Survival's wave weapon must spawn")
 for slot in game.exploration_loot.slots:
  if slot.get("key","")==reward_key:slot.bonus=""
 game.toast("Wave cleared · F at the center weapon chest · "+("Claim the final weapon to finish"if index==last_wave_index() else "Next wave in %s seconds"%String.num(intermission_left,1)))
func next_wave():
 if stage!="reward"or index>=last_wave_index():return
 index+=1;start_wave()
func countdown_text()->String:
 var status="%d FOES · %d INCOMING"%[live().size(),group_budget-groups_queued+pending.size()]if stage=="groups"else "BOSSES LEFT %d/%d · %d FOES"%[bosses_remaining(),int(wave_settings.get("boss_copies",4)),live().size()+pending.size()]
 if stage=="bosses" and custom_formation:status="%d BOSS FIGHTS LEFT · %d FOES"%[encounters_remaining(),live().size()+pending.size()] if not sides.is_empty() else "%d FOES"%(live().size()+pending.size())
 if stage=="reward":
  var seconds=ceili(intermission_left)
  status="F · FINAL WEAPON AT CENTER"if index==last_wave_index() else "NEXT WAVE · %02d:%02d"%[seconds/60,seconds%60]
 return "%s · %d / %d\n%s · Lv%d\n%s"%["MEGA SWARM"if mega_wave()else "EAST GATE",index+1,last_wave_index()+1,encounters[index].name,display_level,status]
func reinforce(source_id:int,skin:int=-1):
 if stage!="bosses"or live().size()+pending.size()>=live_cap():return
 var source:Dictionary=game.model.enemies.get(source_id,{})
 if source.is_empty()or source.hp<=0:return
 var side:int=source.get("survival_copy",source.survival_side)
 var spec:Dictionary=sides[side].get("spec",encounters[index])
 var rows:Array=spec.phases[sides[side].phase]
 if live(side).any(func(e):return not e.get("survival_primary",false)):return
 for row in rows:
  if row.boss or skin>=0 and row.skin!=skin:continue
  pending.append({"side":side,"slot":pending.size()+1,"profile":row,"phase":sides[side].phase,
   "member":sides[side].get("prefix","")+"phase_%d/%d"%[sides[side].phase,rows.find(row)],"summoned":true,"bank":spec.bank,"floor":spec.floor,"spec":spec})
  if pending.size()>=2:break


func draw_chance(channel:String,percent:int)->bool:
 var key="%s/%d"%[channel,percent]
 var bag:Array=food_bags.get_or_add(key,[])
 if bag.is_empty():
  bag.resize(100);bag.fill(false)
  for i in percent:bag[i]=true
  shuffle_bag(bag)
 return bool(bag.pop_back())
