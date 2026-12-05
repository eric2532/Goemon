extends "res://scripts/forest/experience_progression.gd"
## Main-character XP and upgrade choices for the current run.
const Experience=preload("res://scripts/forest/experience_progression.gd")
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Lab=preload("res://scripts/forest/balance_lab_values.gd")
const SkillLevels=preload("res://scripts/spells/skill_levels.gd")
const QI_SKILLS=["kazi/qigong","maze/qigong"]
const CARDS={
	"pet_damage":{"category":"Pet","title":"Stronger strikes","description":"All your hounds and mantises gain %d%% of base damage.","step":.30},
	"pet_speed":{"category":"Pet","title":"Fleet paws","description":"All your hounds and mantises move %d%% faster.","step":.20},
	"pet_health":{"category":"Pet","title":"Stalwart companions","description":"All your hounds and mantises gain %d%% of base maximum health.","step":.30},
	"character_damage":{"category":"Character","title":"United strength","description":"You and all friendly fighters deal %d%% more attack and spell damage.","step":.30},
	"character_speed":{"category":"Character","title":"Battle rhythm","description":"You and all friendly fighters attack %d%% faster.","step":.20},
	"player_range":{"category":"Character","title":"Far-reaching strikes","description":"Your controlled character gains %d%% more melee attack reach.","step":.25},
	"qi_orbs":{"category":"Character","title":"氣功蛋 · More orbs","description":"Your Qi Orbs fire %d extra orbs per cast. Damage per orb stays the same.","step":2.0,"skills":QI_SKILLS,"stat":"count","max_rank":8},
	"qi_area":{"category":"Character","title":"氣功蛋 · Wider hits","description":"Your Qi Orbs gain %d%% hit radius. Visual size and damage stay the same.","step":.20,"skills":QI_SKILLS,"stat":"hit_area","max_rank":8},
	"legendary_goemon":{"category":"Character","title":"Goemon joins","description":"Summon Goemon to fight for you until defeated or this run ends.","step":0.0,"hero":1},
	"legendary_musashi":{"category":"Character","title":"Musashi joins","description":"Summon Musashi to fight for you until defeated or this run ends.","step":0.0,"hero":13},
	"legendary_kojiro":{"category":"Character","title":"Kojiro joins","description":"Summon Kojiro to fight for you until defeated or this run ends.","step":0.0,"hero":28},
	"legendary_blademaster":{"category":"Character","title":"Blademaster joins","description":"Summon Blademaster to fight for you until defeated or this run ends.","step":0.0,"hero":31},
	"legendary_illidan":{"category":"Character","title":"Illidan joins","description":"Summon Illidan to fight for you until defeated or this run ends.","step":0.0,"hero":32},
	"legendary_mountain_king":{"category":"Character","title":"Mountain King joins","description":"Summon Mountain King to fight for you until defeated or this run ends.","step":0.0,"hero":33},
}
const RARITIES=["Silver","Gold","Diamond"]
const CARD_LEVELS=[1,3,5]
const RARITY_MARBLES=[7,9,4]
const RARITY_KEYS=["silver","gold","diamond"]
const CARD_BAG_GROUP="card/bag"
const STAT_CARD_PREFIX="card/stat/"
const SKILL_CARD_PREFIX="card/skill/"
const STAT_CARDS={
	"attack_speed":{"title":"Attack Speed","gain":30.0,"unit":"%"},
	"attack":{"title":"Attack Damage","gain":30.0},
	"critical_chance":{"title":"Critical Chance","gain":30.0,"unit":" percentage points"},
	"dodge_chance":{"title":"Dodge Chance","gain":30.0,"unit":" percentage points"},
	"vitality":{"title":"Max HP","gain":100.0},
	"defense":{"title":"Defense","gain":30.0},
	"magic_defense":{"title":"Magic Defense","gain":30.0},
	"counter_chance":{"title":"Counter Chance","gain":30.0,"unit":" percentage points"},
	"accuracy":{"title":"Accuracy","gain":30.0},
}
const RESOURCE_STAT_CARDS={
	"max_mana":{"title":"Max Mana","gain":10.0,"unit":" MP","icon":"mana"},
	"mana_regen":{"title":"Mana Regeneration","gain":1.0,"unit":" MP/s","icon":"regeneration"},
	"health_regen":{"title":"Health Regeneration","gain":1.0,"unit":" HP/s","icon":"regeneration"},
}
const SKILL_UPGRADE_TYPES={"level":2,"mana":1,"cooldown":1,"explosion":1,"count":1}
const SKILL_UPGRADE_DEFAULTS={"mana":1.0,"cooldown":.25,"explosion":1.0,"count":1.0}
const SKILL_UPGRADE_RANK_CAP=3
var ranks:Dictionary={}
var skills:Array[String]=[]
var offer:Array[String]=[]
var offer_rarities:Array[int]=[]
var choices=0
const STAT_NAMES={"vitality":"Vitality","attack":"Attack","magic_power":"Magic power","attack_speed":"Attack Speed","defense":"Defense","magic_defense":"Magic defense","critical_chance":"Critical Chance","dodge_chance":"Dodge","counter_chance":"Counter attack","accuracy":"Accuracy"}
const XP_BALANCE_GROUP="progression/xp"
const XP_BALANCE_FLAT_FIELD="default_threshold"
const XP_BALANCE_DEFAULTS={"xp_per_level":Experience.XP_PER_LEVEL,"xp_flat":0}
const SHARED_LEVEL_KEYS=["health_per_level","attack_per_level","magic_per_level","defense_per_level","magic_defense_per_level","points_per_level"]
const PERCENT_LEVEL_KEYS=["attack_per_level","magic_per_level"]
const BALANCE_DEFAULTS={
	"starting_level":1,"starting_hp_fraction":1.0,"starting_mana_fraction":1.0,"starting_points":0,
	"points_per_level":1,
	"health_per_level":20.0,"vitality_health":100.0,"vitality_regen":1.0,
	"attack_per_level":.03,"attack_per_rank":.15,"magic_per_level":.03,"magic_per_rank":.15,
	"speed_per_rank":.10,"defense_per_level":2.0,"defense_per_rank":10.0,
	"magic_defense_per_level":2.0,"magic_defense_per_rank":10.0,
	"chance_per_rank":1.0
}
var balance_overrides:Dictionary={}
var balance_xp:Dictionary={}
var level_gain_hint:=make_level_gain_hint()

func set_survival_balance(values:Dictionary,character:int):
	balance_overrides=values.get("character/%d"%character,{}).duplicate()
	var shared:Dictionary=values.get(Lab.ATTACK_SPEED_GROUP,{})
	for key in SHARED_LEVEL_KEYS:
		balance_overrides.erase(key)
		if shared.has(key):balance_overrides[key]=shared[key]
	balance_xp=values.get(XP_BALANCE_GROUP,{})
	balance_cards=values
	survival_card_upgrades=true
	level_gain_hint=make_level_gain_hint()

func balance(key:String)->float:
	return float(balance_overrides.get(key,BALANCE_DEFAULTS[key]))

func level_gain_text(key:String)->String:
	var amount:=balance(key)
	if key in PERCENT_LEVEL_KEYS:return "+%s%%"%String.num(amount*100.0,4).trim_suffix(".0")
	return "+%s"%String.num(amount,4).trim_suffix(".0")

func make_level_gain_hint()->String:
	return "Each level grants %s max HP, %s attack damage, %s magic damage, %s physical defense, %s magic defense and %s stat points."%[
		level_gain_text("health_per_level"),level_gain_text("attack_per_level"),level_gain_text("magic_per_level"),
		level_gain_text("defense_per_level"),level_gain_text("magic_defense_per_level"),level_gain_text("points_per_level")]

func prepare_balance_start(start_level:int):
	level=clampi(start_level,1,MAX_LEVEL)
	stat_points=int(balance("starting_points"))+(level-1)*int(balance("points_per_level"))
	skip_offers()
	for stat in STAT_NAMES:stat_ranks[stat]=int(balance_overrides.get("starting_"+stat,0))
static func xp_threshold(level_:int,values:Dictionary)->int:
	if values.is_empty() or level_>=MAX_LEVEL:return Experience.xp_required(level_)
	if values.has(str(level_)):return int(values[str(level_)])
	if values.has(XP_BALANCE_FLAT_FIELD):return int(values[XP_BALANCE_FLAT_FIELD])
	var per_level:int=values.get("xp_per_level",XP_BALANCE_DEFAULTS.xp_per_level)
	var flat:int=values.get("xp_flat",XP_BALANCE_DEFAULTS.xp_flat)
	return maxi(1,per_level*level_+flat)

func kills_required()->int:return xp_threshold(level,balance_xp)

var food_ranks:Dictionary={}
var pet_food_ranks:Dictionary={}
var food_effects:Dictionary={}
var expired_food_effects:Array[String]=[]
var food_values:Dictionary={}
var food_levels=0
var pet_food_levels:Dictionary={}
var stat_points=0
const SKILL_FOOD_STEP=.05
var skill_food_stacks=0
var skill_food_step=SKILL_FOOD_STEP
var skill_levels:Dictionary={}
var pet_skill_levels:Dictionary={}
var pet_experience:Dictionary={}
# Retain existing run bonuses; new pet growth needs no allocated points.
var pet_stat_ranks:Dictionary={}
var pet_defaults:Dictionary={}
var skill_modifiers:Dictionary={}
var stat_ranks={"vitality":0,"attack":0,"magic_power":0,"attack_speed":0,"defense":0,"magic_defense":0,"critical_chance":0,"dodge_chance":0,"counter_chance":0,"accuracy":0}
var cards_enabled=true:
	set(enabled):
		cards_enabled=enabled
		if not enabled:skip_offers()
var rng=RandomNumberGenerator.new()
var rarity_bag:Array[int]=[]
var stat_card_bag:Array[String]=[]
var stat_card_bonuses:Dictionary={}
var stat_card_ranks:Dictionary={}
var balance_cards:Dictionary={}
var survival_card_upgrades=false
var skill_upgrade_bag:Array[String]=[]
var skill_upgrade_ranks:Dictionary={}
var skill_upgrade_bonuses:Dictionary={}
var explosion_target_bag:Array[WeakRef]=[]

func reset(_direct_levels:bool=false):
	super.reset(false)
	balance_overrides={}
	level_gain_hint=make_level_gain_hint()
	balance_xp={}
	ranks.clear();skills.clear();offer.clear();offer_rarities.clear();rarity_bag.clear();choices=0
	stat_card_bag.clear();stat_card_bonuses.clear();stat_card_ranks.clear()
	balance_cards={}
	survival_card_upgrades=false
	skill_upgrade_bag.clear();skill_upgrade_ranks.clear();skill_upgrade_bonuses.clear()
	explosion_target_bag.clear()
	stat_points=0
	food_ranks.clear();pet_food_ranks.clear();food_effects.clear();food_levels=0;pet_food_levels.clear()
	skill_food_stacks=0;skill_food_step=SKILL_FOOD_STEP;food_values.clear();expired_food_effects.clear()
	skill_levels.clear();pet_skill_levels.clear();pet_experience.clear();pet_stat_ranks.clear();skill_modifiers.clear()
	for id in stat_ranks:stat_ranks[id]=0

func apply_food_progress(saved:Dictionary):
	food_ranks=saved.get("stats",{}).duplicate()
	pet_food_ranks=saved.get("pets",{}).duplicate(true)
	var next_levels:int=saved.get("levels",0)
	grant_food_levels(self,maxi(0,next_levels-food_levels));food_levels=next_levels
	for key in pet_food_ranks:
		var next_pet_levels:int=pet_food_ranks[key].get("levels",0)
		if next_pet_levels>pet_food_levels.get(key,0):
			if not pet_experience.has(key):pet_experience[key]=Experience.new()
			grant_food_levels(pet_experience[key],next_pet_levels-pet_food_levels.get(key,0))
		pet_food_levels[key]=next_pet_levels

static func grant_food_levels(xp,amount:int):
	# Award a whole level's XP, retaining progress and the normal level-up rewards.
	for i in mini(amount,Experience.MAX_LEVEL-xp.level):xp.award_kills(xp.kills_required())

func start_food_effect(id:String,seconds:float,stat:String="",pet:String="",refresh:bool=true,label:String=""):
	if refresh or not food_effects.has(id):
		food_effects[id]={"left":seconds,"stat":stat,"pet":pet,"label":label}

func tick_food_effects(delta:float)->bool:
	if food_effects.is_empty():return false
	expired_food_effects.clear()
	var expired=false
	for id in food_effects.keys():
		var effect:Dictionary=food_effects[id]
		effect.left=maxf(0.,effect.left-maxf(0.,delta))
		if effect.left>0:continue
		if id=="skill-size":skill_food_stacks=0
		elif not effect.pet.is_empty():pet_food_ranks.get(effect.pet,{}).erase(effect.stat)
		elif id!="map-swarm":food_ranks.erase(effect.stat)
		if not effect.get("label","").is_empty():expired_food_effects.append(effect.label)
		elif id=="skill-size":expired_food_effects.append("親子丼")
		elif id=="map-swarm":expired_food_effects.append("哈密瓜麵包")
		food_effects.erase(id);food_values.erase(id);expired=true
	return expired

func spend_stat(id:String)->bool:
	if stat_points<=0 or not stat_ranks.has(id):return false
	if id in ["critical_chance","dodge_chance","counter_chance"] and stat_chance_bonus(id)>=100:return false
	stat_points-=1;stat_ranks[id]+=1
	return true
func stat_card_bonus(id:String)->float:return stat_card_bonuses.get(id,0.0)
func food_stat_step(id:String,stock:float,unit:float=1.0,field:String="amount")->float:
	var tune:Dictionary=food_values.get("stat:"+id,{})
	return float(tune[field])*unit if tune.has(field) else stock

func combined_stat_gain(id:String,step:float,unit:float=1.0,field:String="amount")->float:
	return step*stat_ranks.get(id,0)+food_stat_step(id,step,unit,field)*food_ranks.get(id,0)

func stat_health_bonus()->float:return balance("health_per_level")*(level-1)+combined_stat_gain("vitality",balance("vitality_health"))+stat_card_bonus("vitality")
func stat_max_mana_bonus()->float:return stat_card_bonus("max_mana")
func stat_mana_regeneration()->float:return stat_card_bonus("mana_regen")
func stat_regeneration()->float:
	return combined_stat_gain("vitality",balance("vitality_regen"),1.0,"regen")+stat_card_bonus("health_regen")
func stat_damage_multiplier()->float:return 1.0+balance("attack_per_level")*(level-1)+combined_stat_gain("attack",balance("attack_per_rank"),.01)
func stat_magic_multiplier()->float:return 1.0+balance("magic_per_level")*(level-1)+combined_stat_gain("magic_power",balance("magic_per_rank"),.01)
func stat_attack_multiplier()->float:return 1.0+combined_stat_gain("attack_speed",balance("speed_per_rank"),.01)+.01*stat_card_bonus("attack_speed")
func stat_defense()->float:return balance("defense_per_level")*(level-1)+combined_stat_gain("defense",balance("defense_per_rank"))+stat_card_bonus("defense")
func stat_magic_defense()->float:return balance("magic_defense_per_level")*(level-1)+combined_stat_gain("magic_defense",balance("magic_defense_per_rank"))+stat_card_bonus("magic_defense")
func stat_critical_chance_bonus()->float:return stat_chance_bonus("critical_chance")
func stat_rank(id:String)->int:return stat_ranks.get(id,0)+food_ranks.get(id,0)
func stat_chance_bonus(id:String)->float:return combined_stat_gain(id,balance("chance_per_rank"))+stat_card_bonus(id)
func skill_food_multiplier()->float:return 1.0+skill_food_step*skill_food_stacks
func stat_incoming_multiplier(extra_defense:float=0.0,defense_factor:float=1.0,magical:bool=false)->float:
	var defense=stat_magic_defense() if magical else stat_defense()
	return 100.0/(100.0+(defense+extra_defense)*defense_factor)

func pending()->int:return level-1-choices
func choice_level()->int:return choices+2
func multiplier(id:String,extra_ranks:int=0)->float:
	return 1.0+float(CARDS[id].step)*(int(ranks.get(id,0))+extra_ranks)
func pet_growth(key:String,per_level:float)->float:
	var xp=pet_experience.get(key)
	if xp==null:return 0.0
	var levels:float=xp.level-1
	return per_level*levels/(1.0+levels/20.0)
func pet_rank(key:String,id:String)->int:return pet_stat_ranks.get(key,{}).get(id,0)+pet_food_ranks.get(key,{}).get(id,0)
func pet_points(_key:String)->int:return 0
func can_spend_pet_stat(_key:String,_id:String)->bool:return false
func spend_pet_stat(_key:String,_id:String)->bool:return false
func pet_food_gain(key:String,id:String,stock:float)->float:
	var tuned:float=food_values.get("pet:"+key+":"+id,{}).get("amount",stock)
	return stock*pet_stat_ranks.get(key,{}).get(id,0)+tuned*pet_food_ranks.get(key,{}).get(id,0)
func pet_value(key:String,stat:String)->float:
	var stock=preload("res://scripts/forest/pet_balance.gd").defaults(key)
	var profile:Dictionary=pet_defaults.get(key,{})
	var growth:float=pet_growth(key,stock[stat+"_per_level"])
	if profile.has(stat+"_per_level"):
		var xp=pet_experience.get(key)
		growth=float(profile[stat+"_per_level"])*(xp.level-1 if xp!=null else 0)
	return float(profile.get(stat,stock[stat]))+growth
func pet_mana_bonus(key:String)->float:return clampf(pet_value(key,"mana")+pet_food_gain(key,"mana",10.0),0,1030)-Pets.BASE_MANA
func pet_health_bonus(key:String)->float:return pet_value(key,"hp")-Pets.BASE_HEALTH+pet_food_gain(key,"vitality",30.0)
func pet_damage_bonus(key:String)->float:return pet_value(key,"damage")-Pets.BASE_DAMAGE+pet_food_gain(key,"damage",Pets.BASE_DAMAGE*.10)
func pet_attack_speed(key:String)->float:return clampf(pet_value(key,"attack_speed")/100.0+.10*pet_rank(key,"attack_speed"),.1,11)
func pet_defense(key:String)->float:return pet_value(key,"defense")
func pet_size(key:String)->float:return float(pet_defaults.get(key,{}).get("size",100.0))/100.0
func pet_passive_level(key:String)->int:return 1+pet_rank(key,"passive")
func party_passive_bonus(selected:Array,stat:String)->float:
	var bonus=0.0
	for key in selected:
		var skin=Pets.skin(key)
		if not Pets.available(skin):continue
		var passive=Pets.passive(skin)
		if passive.get("stat","")==stat:bonus+=Pets.passive_value(skin,pet_passive_level(key))
	return bonus
func pet_damage_multiplier(key:String)->float:return multiplier("pet_damage")+pet_damage_bonus(key)/Pets.BASE_DAMAGE
func award_pet_enemy(key:String,reward_tenths:int)->int:
	if reward_tenths<=0:return 0
	if not pet_experience.has(key):pet_experience[key]=Experience.new()
	return pet_experience[key].award_enemy(reward_tenths)
func skill_bonus(skill:String,stat:String,extra_card:String="",extra_ranks:int=0)->float:
	var bonus=0.0
	for id in CARDS:
		var card:Dictionary=CARDS[id]
		if card.get("stat","")==stat and card.get("skills",[]).has(skill):
			bonus+=float(card.step)*(int(ranks.get(id,0))+(extra_ranks if id==extra_card else 0))
	return bonus
func award_kills(amount:int=1)->int:
	var gained=super.award_kills(amount)
	stat_points+=gained*int(balance("points_per_level"))
	if not cards_enabled:skip_offers()
	return gained

func skip_offers():
	choices=level-1
	offer.clear();offer_rarities.clear()

static func rarity_counts(values:Dictionary)->Array[int]:
	var group:Dictionary=values.get(CARD_BAG_GROUP,{})
	var counts:Array[int]=[]
	for i in RARITY_KEYS.size():counts.append(int(group.get(RARITY_KEYS[i]+"_copies",RARITY_MARBLES[i])))
	return counts

static func stat_card_profile(values:Dictionary,stat:String)->Dictionary:
	return values.get(STAT_CARD_PREFIX+stat,{})

static func stat_card(stat:String)->Dictionary:
	return STAT_CARDS.get(stat,RESOURCE_STAT_CARDS.get(stat,{}))

static func stat_card_ids(survival:bool)->Array:
	return STAT_CARDS.keys()+RESOURCE_STAT_CARDS.keys() if survival else STAT_CARDS.keys()

static func stat_card_rank_gain(values:Dictionary,stat:String,rank_:int)->float:
	var profile=stat_card_profile(values,stat)
	return float(profile.get("gain",stat_card(stat).gain))+float(profile.get("gain_per_rank",0.0))*(rank_-1)

static func stat_card_total(values:Dictionary,stat:String,rank_:int)->float:
	var first=stat_card_rank_gain(values,stat,1)
	var last=stat_card_rank_gain(values,stat,maxi(1,rank_))
	return float(rank_)*(first+last)*0.5

func stat_card_available(stat:String)->bool:
	if not STAT_CARDS.has(stat) and not (survival_card_upgrades and RESOURCE_STAT_CARDS.has(stat)):return false
	var profile=stat_card_profile(balance_cards,stat)
	return bool(profile.get("enabled",1)) and int(profile.get("copies",1))>0 and int(stat_card_ranks.get(stat,0))<int(profile.get("max_rank",MAX_LEVEL-1))

static func skill_card_profile(values:Dictionary,target:String)->Dictionary:
	return values.get(SKILL_CARD_PREFIX+Lab.canonical_skill(target.get_slice("|",0)),{})

static func skill_card_gain(values:Dictionary,target:String,rarity:int)->int:
	var field:String=RARITY_KEYS[rarity]+"_gain"
	var group:Dictionary=values.get(CARD_BAG_GROUP,{})
	var profile=skill_card_profile(values,target)
	return maxi(1,roundi(float(profile.get(field,group.get(field,CARD_LEVELS[rarity])))*float(profile.get("gain_scale",1.0))))

func skill_card_max(target:String,stock_max:int)->int:
	return mini(stock_max,int(skill_card_profile(balance_cards,target).get("max_rank",stock_max)))

func skill_card_available(target:String,level_:int,stock_max:int)->bool:
	return bool(skill_card_profile(balance_cards,target).get("enabled",1)) and level_<skill_card_max(target,stock_max) and rarity_counts(balance_cards).max()>0 and (not survival_card_upgrades or skill_upgrade_copies(balance_cards,"level")>0)

func prepare_card_trial(starting_ranks:Dictionary):
	stat_card_ranks.clear();stat_card_bonuses.clear()
	for stat in starting_ranks:
		if not STAT_CARDS.has(stat) and not (survival_card_upgrades and RESOURCE_STAT_CARDS.has(stat)):continue
		var raw:Variant=starting_ranks[stat]
		if not (raw is int or raw is float) or not is_finite(float(raw)):continue
		var rank_=int(clampf(float(raw),0,MAX_LEVEL-1))
		if rank_==0:continue
		stat_card_ranks[stat]=rank_
		stat_card_bonuses[stat]=stat_card_total(balance_cards,stat,rank_)

func draw_rarity()->int:
	if rarity_bag.is_empty():
		var counts=rarity_counts(balance_cards)
		for rarity in counts.size():
			for marble in counts[rarity]:rarity_bag.append(rarity)
		if rarity_bag.is_empty():return -1
		shuffle_bag(rarity_bag)
	return rarity_bag.pop_back()

func shuffle_bag(bag:Array):
	for i in range(bag.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var marble=bag[i];bag[i]=bag[j];bag[j]=marble

func draw_stat_card(eligible:Array[String])->String:
	var available=stat_card_bag.filter(func(id):return eligible.has(id))
	if available.is_empty():
		stat_card_bag.clear()
		for stat in stat_card_ids(survival_card_upgrades):
			var profile=stat_card_profile(balance_cards,stat)
			if bool(profile.get("enabled",1)):
				for marble in int(profile.get("copies",1)):stat_card_bag.append(stat)
		shuffle_bag(stat_card_bag)
		available=stat_card_bag.filter(func(id):return eligible.has(id))
	if available.is_empty():return ""
	var id:String=available.back()
	stat_card_bag.remove_at(stat_card_bag.rfind(id))
	return id

static func skill_upgrade_type(target:String)->String:
	if target.begins_with("count:"):return "count"
	if target.begins_with("mana:"):return "mana"
	if target.begins_with("cooldown:"):return "cooldown"
	if target.begins_with("explosion:"):return "explosion"
	return "level"

static func skill_upgrade_id(target:String)->String:
	return target.get_slice("|",0) if skill_upgrade_type(target)=="level" else target.get_slice(":",1)

static func skill_upgrade_copies(values:Dictionary,kind:String)->int:
	return int(values.get(CARD_BAG_GROUP,{}).get(kind+"_upgrade_copies",SKILL_UPGRADE_TYPES[kind]))

static func skill_upgrade_step(values:Dictionary,skill:String,kind:String)->float:
	return float(skill_card_profile(values,skill).get(kind+"_upgrade_gain",SKILL_UPGRADE_DEFAULTS[kind]))

static func skill_upgrade_cap(values:Dictionary,skill:String,kind:String)->int:
	return int(skill_card_profile(values,skill).get(kind+"_upgrade_max_rank",SKILL_UPGRADE_RANK_CAP))

static func skill_upgrade_gain(values:Dictionary,target:String,rarity:int)->float:
	if skill_upgrade_type(target) in ["explosion","count"]:return skill_upgrade_step(values,skill_upgrade_id(target),skill_upgrade_type(target))
	return skill_upgrade_step(values,skill_upgrade_id(target),skill_upgrade_type(target))*CARD_LEVELS[rarity]

func skill_upgrade_value(kind:String,skill:String,base:float)->float:
	if not survival_card_upgrades or skill_upgrade_bonuses.is_empty():return base
	return maxf(0.0,base-float(skill_upgrade_bonuses.get(kind+":"+skill,0.0)))

func skill_upgrade_available(target:String,current:float)->bool:
	var kind=skill_upgrade_type(target)
	if kind not in ["explosion","count"] and (not survival_card_upgrades or current<=0.0001):return false
	var skill=skill_upgrade_id(target)
	if kind=="count" and (skill.get_slice("/",1) not in ["fire","ice","wind","meteor"] or current>=128.0):return false
	if kind=="explosion" and skill.get_slice("/",1) not in ["combo","sure-strike","double-edge"]:return false
	return bool(skill_card_profile(balance_cards,skill).get("enabled",1)) and skill_upgrade_copies(balance_cards,kind)>0 and skill_upgrade_step(balance_cards,skill,kind)>0.0 and int(skill_upgrade_ranks.get(target,0))<skill_upgrade_cap(balance_cards,skill,kind)

func draw_skill_upgrade_kind(eligible:Array)->String:
	if not skill_upgrade_bag.any(func(kind):return kind in eligible):
		skill_upgrade_bag.clear()
		for kind in SKILL_UPGRADE_TYPES:
			for marble in skill_upgrade_copies(balance_cards,kind):skill_upgrade_bag.append(kind)
		shuffle_bag(skill_upgrade_bag)
	for i in range(skill_upgrade_bag.size()-1,-1,-1):
		if skill_upgrade_bag[i] in eligible:
			var kind=skill_upgrade_bag[i]
			skill_upgrade_bag.remove_at(i)
			return kind
	return ""

func roll_offer(targets:Array[String],stats:Array[String]=[]):
	offer.clear();offer_rarities.clear()
	var available=targets.duplicate() if rarity_counts(balance_cards).max()>0 else []
	if survival_card_upgrades:
		available=available.filter(func(id):return skill_upgrade_copies(balance_cards,skill_upgrade_type(id))>0)
	var remaining=stats.filter(stat_card_available)
	var skill_slots=3 if remaining.is_empty() else 2
	for slot in mini(skill_slots,available.size()):
		if available.is_empty():break
		var group=available if slot==2 else available.filter(func(id):return id.contains("|")==(slot==1))
		if group.is_empty():group=available
		if group.any(func(id):return skill_upgrade_type(id) in ["explosion","count"] or (survival_card_upgrades and skill_upgrade_type(id)!="level")):
			var kind=draw_skill_upgrade_kind(group.map(skill_upgrade_type))
			group=group.filter(func(id):return skill_upgrade_type(id)==kind)
		var id:String=group[rng.randi_range(0,group.size()-1)]
		offer.append(id);offer_rarities.append(draw_rarity())
		var family=SkillLevels.family(skill_upgrade_id(id))
		available=available.filter(func(target):return SkillLevels.family(skill_upgrade_id(target))!=family)
	for slot in mini(3-offer.size(),remaining.size()):
		var id=draw_stat_card(remaining)
		if id.is_empty():break
		offer.append("stat/"+id);offer_rarities.append(-1);remaining.erase(id)

func can_choose(id:String,offered_level:int)->bool:
	return cards_enabled and pending()>0 and offered_level==choice_level() and offer.has(id)
func choose(id:String,offered_level:int)->bool:
	if not can_choose(id,offered_level):return false
	if id.begins_with("stat/"):
		var stat=id.trim_prefix("stat/")
		var rank_:int=int(stat_card_ranks.get(stat,0))+1
		stat_card_ranks[stat]=rank_
		stat_card_bonuses[stat]=stat_card_bonus(stat)+stat_card_rank_gain(balance_cards,stat,rank_)
	elif skill_upgrade_type(id)!="level":
		var rarity:int=offer_rarities[offer.find(id)]
		skill_upgrade_ranks[id]=int(skill_upgrade_ranks.get(id,0))+1
		skill_upgrade_bonuses[id]=float(skill_upgrade_bonuses.get(id,0.0))+skill_upgrade_gain(balance_cards,id,rarity)
	choices+=1;offer.clear();offer_rarities.clear()
	return true
