extends RefCounted

const Lab=preload("res://scripts/forest/balance_lab_values.gd")
const Survival=preload("res://scripts/forest/east_gate_survival.gd")
const CustomWaves=Survival.CustomWaves
const Gear=preload("res://scripts/forest/equipment.gd")
const Roster=Gear.Roster
const Spells=Gear.Spells
const Skills=preload("res://scripts/spells/skill_balance.gd")
const Team=preload("res://scripts/forest/team_progression.gd")
const Patrols=Survival.Patrols
const Combat=preload("res://scripts/crossgate_combat.gd")
const Qi=preload("res://scripts/qigong_combat.gd")
const Dodge=preload("res://scripts/forest/timed_dodge.gd")
const Maze=preload("res://scripts/maze_combat.gd")
const HeroScript=preload("res://scripts/player.gd")

const CATEGORIES=["Characters","Enemies & bosses","Weapons","Skills","Waves"]
const WAVE_SETTINGS_TAB=5
const FOOD_TAB=6
const CARDS_TAB=7
const WEAPON_FIELDS={
	"damage_scale":["Damage ×",1.0,0.01,10,.01],
	"range_scale":["Reach / projectile range ×",1.0,.1,4,.05],
	"tempo_scale":["Attack tempo ×",1.0,.1,5,.05],
}
const TITLES={
	"max_hp":"Base maximum HP","jump_speed":"Jump launch (m/s)","walk_speed":"Run (m/s)","sprint_speed":"Sprint (m/s)",
	"attack_speed":"Attack speed","critical_chance":"Critical chance (percentage points)","counter_chance":"Counter chance (percentage points)",
	"dodge_chance":"Dodge chance (percentage points)","health_per_level":"HP added per level","starting_points":"Starting unspent points",
	"attack_per_level":"Attack damage bonus per level","magic_per_level":"Magic damage bonus per level",
	"defense_per_level":"Physical defense added per level","magic_defense_per_level":"Magic defense added per level",
	"points_per_level":"Stat points awarded per level",
	"starting_hp_fraction":"Starting HP (fraction of max)","starting_mana_fraction":"Starting MP (fraction of max)",
	"elite_rate":"Elite arrivals (%)","level_offset":"Source level offset (levels)",
	"enemy_count":"Ordinary enemies (total)","live_cap":"Maximum living enemies","pack":"Ordinary pack per side",
	"themed_count":"Themed reinforcements per boss copy","themed_opening":"Themed opening per boss copy","themed_pack":"Themed refill per boss copy",
	"reinforcement_interval":"Ordinary refill (s)","themed_interval":"Themed refill (s)","intermission":"Intermission (s)",
	"boss_copies":"Boss formation copies","move_scale":"Movement ×","chase_speed_delta":"Chase speed adjustment (m/s)",
	"acceleration_scale":"Close-in acceleration ×","windup_scale":"Attack wind-up duration ×","recovery_scale":"Attack recovery duration ×",
	"hp_scale":"Health ×","xp":"XP reward per kill","damage":"Attack damage",
	"hp":"HP before multipliers","hp_per_level":"Health per source level (HP)","elite_chest_rate":"Elite chest chance (%)","gear_drop_rate":"Additional gear chest chance (%)",
	"defense":"Incoming damage reduction (fraction)","weapon_level":"Level on item label",
}
var game
var encounters:Array=[]
var stock_encounters:Array=[]
var current_sequence:Dictionary={}
var entries:Array=[[],[],[],[],[]]
var groups:Dictionary={}
var skill_ids:Array[String]=[]
var item_ids:Array[String]=[]

func _init(owner):
	game=owner
	encounters=Survival.Catalog.build()
	stock_encounters=encounters
	add(0,Lab.ATTACK_SPEED_GROUP,"Shared attack speed & level-up stats",{})
	add(0,Team.XP_BALANCE_GROUP,"Shared XP thresholds",{})
	for id in Roster.CROSSGATE:
		add(0,"character/%d"%id,Roster.name_for(id),{"id":id})
	for id in Gear.ITEMS:
		if not Gear.ITEMS[id].has("weapon"):continue
		item_ids.append(id)
		add(2,"weapon/"+id,Gear.ITEMS[id].name,{"item":id})
	for id in Skills.all():
		var spec:Dictionary=Skills.all()[id]
		if not Spells.available(spec):continue
		if not Spells.all().has(id) and Skills.Levels.family(id) not in ["two-birds","blade-dance","assassination"]:continue
		skill_ids.append(id)
		var label:String=spec.name
		var icon:Texture2D=Spells.KAZI_ICONS.get(Lab.canonical_skill(id)) if Skills.Levels.family(id)=="assassination" else null
		add(3,"skill/"+id,label,{"skill":id,"icon":icon})
	add(1,Survival.ENEMY_DEFAULTS_GROUP,"Shared enemy defaults",{})
	for skin in Patrols.NAMES.size():
		add_enemy(Patrols,Survival.patrol_profile(skin),-1,-1)
	add(4,"wave/default","All waves",{"index":-1})
	for index in encounters.size():
		var spec:Dictionary=encounters[index]
		add(4,"wave/"+spec.key,"%d · %s · Lv%d"%[index+1,spec.name,spec.level],{"index":index,"spec":spec})
		add(1,"boss/"+spec.key,"%s · Wave %d · all primary phases"%[spec.name,index+1],{"index":index,"phase":-1,"bank":spec.bank,"row":spec.phases[0][0]})
		for phase in spec.phases.size():
			var rows:Array=spec.phases[phase]
			for row in rows:
				add_enemy(spec.bank,row,index,phase)
				var key=Survival.enemy_key(spec.bank,row)
				add(1,"phase/%s/%d/%s"%[spec.key,phase,key],"%s · Wave %d / Phase %d · %s"%[spec.name,index+1,phase+1,row.name],
					{"index":index,"phase":phase,"bank":spec.bank,"row":row})
		for original in spec.reinforcements:
			var row:Dictionary=original.duplicate()
			row.boss=false
			add_enemy(spec.bank,row,index,-1)
	for detail in entries[1]:
		if detail.get("index",-1)>=0:detail.spec=encounters[detail.index]
	for detail in CustomWaves.Enemies.build().values():
		var enemy_key="enemy/"+detail.key
		if not groups.has(enemy_key):
			add_enemy(detail.bank,detail.row,-1,-1)
			groups[enemy_key].spec=CustomWaves.Enemies.encounter(detail.key)
		groups[enemy_key].search=detail.search

func set_waves(values:Dictionary):
	var sequence=CustomWaves.sanitize(values)
	current_sequence={} if sequence.is_empty() else {CustomWaves.GROUP:sequence}
	for key in groups.keys():
		if key.begins_with("wave/custom:"):groups.erase(key)
	var custom=CustomWaves.specs(sequence)
	for i in custom.size():
		var spec:Dictionary=custom[i]
		groups["wave/"+spec.key]={"key":"wave/"+spec.key,"label":"%d · %s"%[i+1,spec.name],"category":4,"index":i,"spec":spec}
	encounters=custom if sequence.get("enabled",false) else stock_encounters
	entries[4]=[groups["wave/default"]]
	for spec in encounters:entries[4].append(groups["wave/"+spec.key])

func add(category:int,key:String,label:String,detail:Dictionary):
	if groups.has(key):return
	detail.merge({"key":key,"label":label,"category":category})
	groups[key]=detail
	entries[category].append(detail)

func add_enemy(bank:Script,row:Dictionary,index:int,phase:int):
	var key="enemy/"+Survival.enemy_key(bank,row)
	add(1,key,"%s · %s"%[row.name,"Opening swarm" if index<0 else bank.resource_path.get_file().get_basename().replace("_sprites","").capitalize()],
		{"bank":bank,"row":row,"index":index,"phase":phase})

func entry(key:String)->Dictionary:
	if groups.has(key):return groups[key]
	var parts=key.split("/")
	if parts.size()==3 and parts[0]=="character_weapon" and parts[1].is_valid_int() and Roster.CROSSGATE.has(int(parts[1])) and parts[2] in item_ids:
		return {"key":key,"category":2,"label":Roster.name_for(int(parts[1]))+" · "+Gear.ITEMS[parts[2]].name,"item":parts[2],"character":int(parts[1])}
	if parts.size()==4 and parts[0]=="weapon_skill" and parts[1] in item_ids:
		var id=parts[2]+"/"+parts[3]
		if id in skill_ids:return {"key":key,"category":3,"label":Gear.ITEMS[parts[1]].name+" · "+Skills.all()[id].name,"item":parts[1],"skill":id}
	return {}

func extension_entries(category:int,recipe:Dictionary)->Array:
	var script:Script=extension_script(category)
	if script==null:return []
	var entries_:Array=script.entries(encounters[int(recipe.wave)-1]) if category==FOOD_TAB else script.entries()
	for detail in entries_:detail.category=category
	return entries_

func extension_script(category:int)->Script:
	match category:
		FOOD_TAB:return load("res://scripts/forest/balance_lab_food.gd")
		CARDS_TAB:return load("res://scripts/forest/balance_lab_cards.gd")
	return null

func food_context(_values:Dictionary,recipe:Dictionary)->Dictionary:
	return {"character":int(recipe.character)}

func card_context(recipe:Dictionary)->Dictionary:
	var context=recipe.duplicate()
	context.item=active_item(recipe)
	var settings:Dictionary=settings_for(recipe.character)
	context.pets=settings.get("forest_pet_loadout",[])
	context.pet_skills=settings.get("forest_pet_skills",{})
	context.game=game
	context.catalog=self
	return context

func extension_fields(detail:Dictionary,values:Dictionary,recipe:Dictionary)->Array:
	var script=extension_script(detail.category)
	var context=food_context(values,recipe) if detail.category==FOOD_TAB else card_context(recipe)
	return script.fields(detail.key,values,context)

func extension_final(detail:Dictionary,definition:Dictionary,values:Dictionary,recipe:Dictionary)->Variant:
	var script=extension_script(detail.category)
	var context=food_context(values,recipe) if detail.category==FOOD_TAB else card_context(recipe)
	return script.effective(detail.key,definition.key,values,context)

func extension_summary(detail:Dictionary,values:Dictionary,recipe:Dictionary)->String:
	var script=extension_script(detail.category)
	if detail.category==FOOD_TAB:
		return script.summary(detail.key,values)
	return script.summary(detail.key,values,card_context(recipe))

func extension_source(detail:Dictionary,definition:Dictionary,values:Dictionary,recipe:Dictionary)->String:
	var script=extension_script(detail.category)
	var context=food_context(values,recipe) if detail.category==FOOD_TAB else card_context(recipe)
	return script.effective_source(detail.key,definition.key,values,context)

func settings_for(id:int)->Dictionary:
	var settings:Dictionary=game.settings.duplicate()
	var skins=preload("res://scripts/kaz_skins.gd")
	if id==Roster.MAZE_ID:settings.kaz_skin=skins.MAZE
	elif id==Roster.KAZI_ID and settings.kaz_skin==skins.MAZE:settings.kaz_skin=skins.DEFAULT
	return settings

func weapons_for(id:int)->Array:
	var routes=Gear.allowed(id,settings_for(id))
	return item_ids.filter(func(item):return routes.has(Gear.ITEMS[item].weapon))

func active_item(recipe:Dictionary)->String:
	if not str(recipe.get("weapon","")).is_empty():return recipe.weapon
	var id:int=recipe.character
	var settings=settings_for(id)
	var saved=Gear.equipped(settings.gear_loadouts,id) if recipe.get("saved_gear",false) else ""
	if not saved.is_empty() and saved in weapons_for(id):return saved
	return "weapon:"+Gear.default_weapon(id,settings)

func sanitize_loadout(data:Variant)->Dictionary:
	if not data is Dictionary:return {}
	var id=data.get("character")
	if not (id is int or id is float) or not valid_number(id,{"min":0,"max":1000}) or id!=roundf(id) or not Roster.CROSSGATE.has(int(id)):return {}
	id=int(id)
	var item=data.get("weapon","")
	if not item is String or (not item.is_empty() and item not in weapons_for(id)):item=""
	var result={"character":id,"weapon":item,"skills":{},"skill_level":1,"level":1,"saved_gear":data.get("saved_gear",false)==true}
	for key in ["level","skill_level"]:
		var value=data.get(key)
		if valid_number(value,{"min":1,"max":Skills.Levels.MAX_LEVEL if key=="skill_level" else 99}) and value==roundf(value):result[key]=int(value)
	var slots=data.get("skills",{})
	if slots is Dictionary:
		for slot in Spells.SLOTS:
			var skill=slots.get(slot,"")
			if not skill is String:continue
			skill=Spells.canonical_id(skill)
			if skill in skill_ids and skill_compatible(skill,active_item(result),id,not item.is_empty()):result.skills[slot]=skill
	return result

func skill_compatible(id:String,item:String,character:int,explicit_gear:bool=false)->bool:
	if item=="weapon:beast-master":return false
	var family:String=Gear.ITEMS.get(item,{}).get("weapon","")
	if family=="three-weapon":family="sword"
	if family=="water-dragon-boomerang":family="boomerang"
	if not Spells.all().has(id):
		var native_id:String=Roster.crossgate_profile(character).get("id","")+"/"+Skills.Levels.family(id)
		if not Skills.all().has(native_id) or Lab.canonical_skill(native_id)!=Lab.canonical_skill(id):return false
		match Skills.Levels.family(id):
			"two-birds":return family=="polearm"
			"assassination":return Spells.weapon_matches("melee",family)
			"blade-dance":return family=="kunai" and not explicit_gear
			_:return false
	var spec:Dictionary=Spells.all()[id]
	var required:String=spec.get("required_weapon","")
	return (required.is_empty() or Spells.weapon_matches(required,family)) and (id!=Spells.KAGEROU or Roster.is_crossgate_fighter(character))

func weapon_names_for(skill:String)->String:
	var native=not Spells.all().has(skill)
	var spec:Dictionary=Skills.all()[skill]
	var allowed:Array=Roster.CROSSGATE.keys().filter(func(id):return weapons_for(id).any(func(item):return skill_compatible(skill,item,id)))
	var names:Array=item_ids.filter(func(item):
		return allowed.any(func(id):return skill_compatible(skill,item,id) and item in weapons_for(id))
	).map(func(item):return Gear.ITEMS[item].name)
	var characters:Array=allowed.map(Roster.name_for)
	if native and names.is_empty():
		return "%s · native route (%s)"%[Roster.name_for(spec.source),skill]
	return "Weapons: "+", ".join(names)+"
Fighters: "+", ".join(characters)

static func field(key:String,original:Variant,source:String,low:float=0,high:float=1000000,step:float=.01,title:String="")->Dictionary:
	return {"key":key,"title":TITLES.get(key,key.replace("_"," ").capitalize()) if title.is_empty() else title,
		"stock":original,"source":source,"min":low,"max":high,"step":step}

func enemy_context(detail:Dictionary,wave_index:int)->Dictionary:
	var at:int=detail.index if detail.index>=0 else wave_index
	var spec:Dictionary=detail.get("spec",encounters[wave_index])
	var row:Dictionary=detail.row
	var phase:int=detail.phase
	if detail.key.begins_with("enemy/") and detail.bank==encounters[wave_index].bank:
		var candidate:Dictionary=encounters[wave_index]
		for n in candidate.phases.size():
			for member in candidate.phases[n]:
				if Survival.enemy_key(candidate.bank,member)!=detail.key.trim_prefix("enemy/"):continue
				return {"at":wave_index,"spec":candidate,"row":member,"phase":n}
	return {"at":at,"spec":spec,"row":row,"phase":phase}

func enemy_result(values:Dictionary,detail:Dictionary,wave_index:int)->Dictionary:
	var context=enemy_context(detail,wave_index)
	var wave=Survival.wave_values(values,context.spec,context.at)
	return Survival.resolve_member(values,context.spec,wave,detail.bank,context.row,context.phase)

const ROSTER_FIELDS={
	"count":[0,1024],"hp":[1,100000000],"damage":[.01,100000000],"xp":[0,100000000],"size":[10,200],
}

func wave_roster(values:Dictionary,at:int,spec_:Dictionary={},prefix:String="",copies:int=-1)->Array[Dictionary]:
	var spec:Dictionary=spec_ if not spec_.is_empty() else encounters[at]
	var wave=Survival.wave_values(values,spec,at)
	if copies>=0:wave.boss_copies=copies
	var edits:Dictionary=values.get(Survival.ROSTER_PREFIX+spec.key,{})
	if not prefix.is_empty():
		var scoped={}
		for key in edits:
			if key.begins_with(prefix):scoped[key.trim_prefix(prefix)]=edits[key]
		edits=scoped
	var speeds=Survival.bank_speeds(spec.bank,spec)
	var result:Array[Dictionary]=[]
	for phase in spec.phases.size():
		if spec.get("no_boss",false):break
		var label="Boss & escorts" if spec.phases.size()==1 else "Boss & escorts · Phase %d"%(phase+1)
		var rows:Array=spec.phases[phase]
		var stage_key="phase_%d"%phase
		var counts=roster_counts(Survival.phase_pattern(rows),edits,stage_key,int(wave.boss_copies))
		var members=[]
		for id in counts:
			var key="%s/%d"%[stage_key,id]
			members.append(roster_member(values,spec,wave,spec.bank,rows[id],speeds,key,counts[id],edits.get(key,{}),phase))
		result.append({"label":label,"members":members})
	var themed=[]
	var counts=roster_counts(Survival.themed_pattern(spec,wave),edits,"themed",int(wave.boss_copies))
	for id in counts:
		var row:Dictionary=spec.reinforcements[id].duplicate()
		row.boss=false
		var key="themed/%d"%id
		themed.append(roster_member(values,spec,wave,spec.bank,row,speeds,key,counts[id],edits.get(key,{})))
	if not themed.is_empty():result.append({"label":"Themed reinforcements","members":themed})
	var swarm=[]
	var swarm_speeds=Survival.bank_speeds(Patrols,spec)
	counts=roster_counts(Survival.swarm_pattern(spec,wave,at),edits,"swarm",1)
	for skin in counts:
		var key="swarm/%d"%skin
		var row=Survival.patrol_profile(skin)
		var edits_:Dictionary=edits.get(key,{})
		var entry=roster_member(values,spec,wave,Patrols,row,swarm_speeds,key,counts[skin],edits_)
		if int(wave.elite_rate)>0:
			row.elite=true
			entry.elite=roster_member(values,spec,wave,Patrols,row,swarm_speeds,key,counts[skin],edits_)
		swarm.append(entry)
	if not swarm.is_empty():result.append({"label":"Swarm","members":swarm})
	if not prefix.is_empty():
		for group in result:
			for member in group.members:member.key=prefix+member.key
	if spec_.is_empty() and spec.get("custom",false):
		for fight in CustomWaves.fights(spec):
			if fight.prefix.is_empty():continue
			var sub:Dictionary=fight.spec.duplicate();sub.key=spec.key;sub.custom=true
			for group in wave_roster(values,at,sub,fight.prefix,int(fight.copies)):
				group.label=fight.spec.name+" · "+group.label
				result.append(group)
		var extras=[]
		for key in spec.get("extra_enemies",[]):
			var entry:Dictionary=CustomWaves.Enemies.build()[key]
			var row_key="extra/"+key
			var stats:Dictionary=values.get(Survival.ROSTER_PREFIX+spec.key,{}).get(row_key,{})
			extras.append(roster_member(values,spec,wave,entry.bank,entry.row,Survival.bank_speeds(entry.bank,CustomWaves.Enemies.encounter(key)),row_key,int(stats.get("count",1)),stats))
		if not extras.is_empty():result.append({"label":"Added enemies","members":extras})
	return result

static func roster_counts(sequence:Array,edits:Dictionary,stage_key:String,copies:int)->Dictionary:
	var counts={}
	for id in sequence:counts[id]=counts.get(id,0)+copies
	for key in edits:
		if not key.begins_with(stage_key+"/"):continue
		var id=int(key.get_slice("/",1))
		counts[id]=int(edits[key].get("count",counts.get(id,0)))
	return counts

static func roster_member(values:Dictionary,spec:Dictionary,wave:Dictionary,source:Script,row:Dictionary,speeds:PackedFloat32Array,
	key:String,count_:int,edits:Dictionary,phase:int=-1)->Dictionary:
	var stats=Survival.resolve_member(values,spec,wave,source,row,phase,edits,speeds)
	var base_speed=Survival.move_speed(source,row,speeds,Survival.UNIT_FIELDS)
	return {"name":row.name,"type":Survival.enemy_key(source,row),"key":key,"count":count_,"hp":stats.hp,"damage":stats.damage,
		"boss":row.boss,"size":float(edits.get("size",100.0)) if row.boss else 100.0,
		"xp":stats.xp_reward_tenths/10.0,"speed":Survival.move_speed(source,row,speeds,stats.tune),"base_speed":base_speed}

static func roster_limits(stat:String,base_speed:float)->Array:
	if stat=="speed":return [snappedf(base_speed*.05,.001),snappedf(base_speed*5.0,.001)]
	return ROSTER_FIELDS[stat]

static func roster_base_speed(spec:Dictionary,key:String)->float:
	if key.begins_with("extra/"):
		var id=key.trim_prefix("extra/")
		if id not in spec.get("extra_enemies",[]):return 0.0
		var entry:Dictionary=CustomWaves.Enemies.build()[id]
		return Survival.move_speed(entry.bank,entry.row,Survival.bank_speeds(entry.bank,CustomWaves.Enemies.encounter(id)),Survival.UNIT_FIELDS)
	for fight in CustomWaves.fights(spec) if spec.get("custom",false) else []:
		if not fight.prefix.is_empty() and key.begins_with(fight.prefix):return roster_base_speed(fight.spec,key.trim_prefix(fight.prefix))
	var parts=key.split("/")
	if parts.size()!=2 or not parts[1].is_valid_int():return 0.0
	var id=int(parts[1])
	if id<0 or parts[1]!=str(id):return 0.0
	var source:Script=spec.bank
	var row:Dictionary
	if parts[0]=="swarm" and id<Patrols.NAMES.size():
		source=Patrols
		row=Survival.patrol_profile(id)
	elif parts[0]=="themed" and id<spec.reinforcements.size():
		row=spec.reinforcements[id]
	elif parts[0].begins_with("phase_") and parts[0].trim_prefix("phase_").is_valid_int():
		if spec.get("no_boss",false):return 0.0
		var phase=int(parts[0].trim_prefix("phase_"))
		if phase<0 or phase>=spec.phases.size() or parts[0]!="phase_%d"%phase:return 0.0
		var rows:Array=spec.phases[phase]
		if id>=rows.size() or rows.find(rows[id])!=id:return 0.0
		row=rows[id]
	else:return 0.0
	return Survival.move_speed(source,row,Survival.bank_speeds(source,spec),Survival.UNIT_FIELDS)

static func roster_boss(spec:Dictionary,key:String)->bool:
	for fight in CustomWaves.fights(spec) if spec.get("custom",false) else []:
		if not fight.prefix.is_empty() and key.begins_with(fight.prefix):return roster_boss(fight.spec,key.trim_prefix(fight.prefix))
	if not key.begins_with("phase_"):return false
	return spec.phases[int(key.get_slice("/",0).trim_prefix("phase_"))][int(key.get_slice("/",1))].boss

func sanitize_roster(at:int,source:Dictionary,spec_:Dictionary={})->Dictionary:
	var result={}
	var spec:Dictionary=spec_ if not spec_.is_empty() else encounters[at]
	for key in source:
		if not key is String or not source[key] is Dictionary:continue
		var base_speed=roster_base_speed(spec,key)
		if base_speed<=0.0:continue
		var member={}
		for stat in ["count","hp","damage","xp","speed","size"]:
			if stat=="size" and not roster_boss(spec,key):continue
			var value=source[key].get(stat)
			var limits=roster_limits(stat,base_speed)
			if valid_number(value,{"min":limits[0],"max":limits[1]}) and (stat!="count" or float(value)==roundf(float(value))):
				member[stat]=int(value) if stat=="count" else snappedf(float(value),.1) if stat=="xp" else float(value)
		if not member.is_empty():result[key]=member
	return result

static func xp_fields(level_:int)->Array:
	var result=[field(Team.XP_BALANCE_FLAT_FIELD,Team.Experience.xp_required(mini(level_,Team.MAX_LEVEL-1)),
		"TeamProgression · one XP amount for all levels unless a level has an override",1,1000000,1,"Default XP to level up")]
	for level in range(1,Team.MAX_LEVEL):
		result.append(field(str(level),Team.Experience.xp_required(level),"ExperienceProgression · next level from here",1,1000000,1,"Level %d → %d · XP"%[level,level+1]))
	return result

static func shared_level_fields()->Array:
	var result=[]
	for key in Team.SHARED_LEVEL_KEYS:
		var stock=Team.BALANCE_DEFAULTS[key]
		var row=field(key,stock,"TeamProgression · automatic gain each level for every Survival fighter",0,1000,1 if stock is int else .01)
		if key in Team.PERCENT_LEVEL_KEYS:
			row.unit="%"
			row.display_scale=100.0
		result.append(row)
	return result

func opening_boss_stats(values:Dictionary,at:int,spec_:Dictionary={})->Dictionary:
	var spec:Dictionary=spec_ if not spec_.is_empty() else encounters[at]
	return Survival.resolve_member(values,spec,Survival.wave_values(values,spec,at),spec.bank,spec.phases[0][0],0)

static func enemy_speed_field(prefix:String="")->Dictionary:
	var row=field(prefix+Survival.ENEMY_SPEED_FIELD,100.0,"Native army · attack and cast clock relative to the original rate",10,500,.1,"Enemy attack speed")
	row.unit="%"
	return row

func enemy_default_fields(at:int,prefix:String="",spec_:Dictionary={})->Array:
	var stock=opening_boss_stats({},at,spec_)
	return [
		field(prefix+"damage",stock.damage,"Survival · default attack damage before type, phase and elite bonuses",.01,10000000,.1,"Default enemy attack damage"),
		field(prefix+"xp",stock.xp_reward_tenths/10.0,"Survival · default XP per kill before type, phase and elite bonuses",0,10000000,.1,"Default enemy XP per kill"),
		enemy_speed_field(prefix),
	]

func fields(detail:Dictionary,recipe:Dictionary)->Array:
	var result=[]
	var key:String=detail.key
	var at:int=int(recipe.get("wave",1))-1
	if key==Team.XP_BALANCE_GROUP:return xp_fields(int(recipe.get("level",1)))
	if key==Survival.ENEMY_DEFAULTS_GROUP:return enemy_default_fields(at)
	if key==Lab.ATTACK_SPEED_GROUP:
		var speeds=[
			field(Lab.ATTACK_SPEED_FIELD,Lab.ATTACK_SPEED_DEFAULT,"Hero · base animation speed before equipment, ranks and buffs",10,1000,.1,"Base attack speed"),
			field(Lab.HIT_COMBO_SPEED_FIELD,100*Combat.PRIMARY_COMBO_SPEED_PER_HIT,"Hit combo · one step per confirmed normal attack",0,100*(HeroScript.ATTACK_SPEED_CAP-1.0),.1,"Hit combo bonus per hit"),
			field(Lab.ATTACK_CHAIN_SPEED_FIELD,100*AttackChain.SPEED_PER_LINK,"Attack chain · from the second confirmed link onward",0,100*(AttackChain.MAX_MULTIPLIER-1.0),.1,"Attack-chain bonus per link"),
		]
		for speed in speeds:speed.unit="%"
		speeds.append_array(shared_level_fields())
		return speeds
	match int(detail.category):
		0:
			var character:int=detail.id
			var rows:Array=game.CharacterBalance.COMMON_ROWS+game.CharacterBalance.special_rows(character)
			for row in rows:
				if row[0]=="attack_speed":continue
				if row[0]=="damage_mult":
					result.append(field(Skills.BASE_ATTACK_DAMAGE_FIELD,Skills.BASIC_ATTACK_DAMAGE,
						"SkillBalance · damage per normal attack contact and the starting number for damaging skills",
						0,1000000,1,"Base attack damage"))
					continue
				result.append(field(row[0],game.CharacterBalance.value(game.tuning,game.character_tuning,character,row[0]),"CharacterBalance and saved stock tuning",row[2],row[3],row[4],row[1]))
			var base={
				"base_defense":[0.0,"Base physical defense",0.0,10000.0], "base_magic_defense":[0.0,"Base magic defense",0.0,10000.0],
				"health_on_kill":[9.0,"HP recovered on player kill",0.0,1000.0],
				"base_mana":[HeroScript.BASE_MANA,"Maximum MP",0.0,10000.0], "base_magic":[HeroScript.BASE_MAGIC_DAMAGE,"Base magic power",0.0,10000.0],
				"mana_regen":[HeroScript.MANA_REGEN,"MP recovered per second",0.0,1000.0], "health_regen":[0.0,"Flat HP recovered per second",0.0,1000.0],
				"dodge_window":[Dodge.WINDOW,"Timed dodge warning (s)",.05,.55],"dodge_recovery":[Dodge.RECOVERY,"Timed dodge recovery (s)",0,10],
				"dodge_mana":[Dodge.MANA_RESTORE,"MP restored by timed dodge",0,1000],"dodge_distance":[1.0,"Timed dodge distance ×",.1,4],
				"movement_response":[1.0,"Movement acceleration ×",.1,5]}
			for name in base:
				var property:Array=base[name]
				result.append(field(name,property[0],"Hero / TimedDodge",property[2],property[3],.01,property[1]))
			for name in Team.BALANCE_DEFAULTS:
				if name in Team.SHARED_LEVEL_KEYS:continue
				var original=Team.BALANCE_DEFAULTS[name]
				var low=1 if name=="starting_level" else 0
				var high:float=99 if name=="starting_level" else 1 if name.ends_with("_fraction") else 1000
				result.append(field(name,original,"TeamProgression · applied at run start or level-up",low,high,1 if original is int else .01))
			for name in Team.STAT_NAMES:
				result.append(field("starting_"+name,0,"TeamProgression · allocated ranks at run start",0,99,1,"Starting "+Team.STAT_NAMES[name]+" ranks"))
		1:
			var context=enemy_context(detail,at)
			var row:Dictionary=context.row
			var stock=enemy_result({},detail,at)
			var source:String=str(detail.bank.resource_path).get_file()+" + "+("field progression" if row.has("field_stats") else "CaveProgression / encounter formation")
			if not row.has("field_stats"):result.append(field("hp_per_level",row.hp_per_level,source,1,100000,1))
			for name in ["level","hp","damage","xp"]:
				var original=stock.xp_reward_tenths/10.0 if name=="xp" else stock[name]
				result.append(field(name,original,source,0 if name=="xp" else .01 if name=="damage" else 1,999 if name=="level" else 10000000,1 if name=="level" else .1))
			result.append(enemy_speed_field())
			for name in Survival.UNIT_FIELDS:
				if name in ["damage_scale","xp_scale",Survival.ENEMY_SPEED_FIELD]:continue
				var original=Survival.UNIT_FIELDS[name]
				var low:float=-10 if name=="chase_speed_delta" else 0 if name in ["defense","acceleration_scale"] else .1
				var high:float=.99 if name=="defense" else 10 if name in ["chase_speed_delta","hp_scale"] else 5
				result.append(field(name,original,"Survival member resolver" if name=="hp_scale" else "Native army · per spawned unit",low,high))
			if row.has("field_stats"):result.append(field("elite_chest_rate",100,"Survival elites · stock guaranteed",0,100,1))
			result.append(field("gear_drop_rate",0,"Extra gear chest · enemy death loot",0,100,1))
		2:
			var item:Dictionary=Gear.ITEMS[detail.item]
			for name in item.effects:
				var original:float=item.effects[name]
				var low=-10000 if name in ["attack","accuracy","dodge_chance"] else 0
				var integer=name in ["sword_fire","axe_sure_strike","sword_repeat","barrage_shadows_max"]
				var high=30 if name in ["sword_fire","axe_sure_strike"] else 1 if name in ["sword_repeat","barrage_shadows_max"] else 10000
				result.append(field(name,original,"Equipment.ITEMS · ranks and accessory bonuses applied in combat",low,high,1 if integer else .01,
					{"attack":"Base ATK bonus","attack_speed":"Attack speed bonus (fraction)","sword_fire":"On-hit Fire level","axe_sure_strike":"On-hit Sure Strike level","sword_repeat":"Repeat normal attack (0/1)","barrage_shadows_max":"Barrage Shadows Lv30 / free cooldown (0/1)"}.get(name,"")))
			result.append(field("accuracy_adjustment",-10.0 if item.weapon=="axe" else 0.0,"Hero · weapon accuracy added after gear and ranks",-100,100,.1,"Weapon accuracy adjustment"))
			for name in WEAPON_FIELDS:
				var rule:Array=WEAPON_FIELDS[name]
				result.append(field(name,rule[1],"Normal attack / equipped weapon runtime",rule[2],rule[3],rule[4],rule[0]))
		3:
			var id:String=detail.skill
			var family=Skills.Levels.family(id)
			for row in Skills.rows(id):
				if Skills.supports(id,row[0]):result.append(field(row[0],Skills.value(game,id,row[0]),"SkillBalance · saved stock and level rules",row[2],row[3],row[4],row[1]))
			if family!="assassination" and Spells.MANA_COSTS.has(id.get_slice("/",1)) and id!=Spells.BODYGUARD:
				result.append(field("mana_cost",Spells.mana_cost(id),"SpellCatalog · player mana",0,1000,1,"Mana cost (MP)"))
			var cooldown=skill_cooldown(id)
			if cooldown>=0:
				var source="Skill loadout · time between activations" if cooldown==0.0 else "Existing cast controller · base cooldown"
				result.append(field("cooldown",cooldown,source,0,120,.05,"Cooldown (s)"))
			if family in ["qigong","moon","fire","ice","wind","meteor","spirit","combo","assassination","blade-dance","random-shot","blink-flurry"]:
				result.append(field("range_scale",1.0,"Existing cast target and projectile range",.1,4,.05,"Target / flight range ×"))
			if family in ["qigong","moon","fire","ice","wind","meteor","spirit","combo","assassination","random-shot","blink-flurry","guard-break","sure-strike","double-edge","meditation","two-birds","recovery"]:
				result.append(field("cast_tempo",1.0,"Existing cast animation clock",.25,4,.05,"Cast tempo ×"))
			var rules=Skills.Levels.stats(id,1)
			for name in Skills.RULE_SCALES:
				if not rules.has(name):continue
				var label:String="Missing-HP healing ×" if id==Spells.MEDITATION and name=="healing" else Skills.RULE_SCALES[name]
				if family=="assassination" and name=="chance":label="Trigger chance from skill level ×"
				result.append(field("rule_"+name,1.0,"SkillLevels · applied to the authored level curve",0,10,.01,label))
			if id==Spells.MEDITATION:result.append(field("flat_heal",0,"CrossGateCombat · added when the cast completes",0,1000000,1,"Flat heal (HP)"))
			if id==Spells.BODYGUARD:result.append(field("rescue_reach",12.0,"Native army rescue target search",0,48,.05,"Rescue range (m)"))
			if family in ["mirror-image","barrage-shadows"]:result.append(field("status_seconds",Spells.Warcraft.MIRROR_TIME,"WarcraftMirrors · existing copy lifetime",1,120,.1,"Copy lifetime (s)"))
			if family=="double-edge":result.append(field("status_seconds",10.0,"CrossGateCombat · temporary defense penalty",0,120,.05,"Defense penalty duration (s)"))
			if family=="kagerou":result.append(field("mana_drain",Spells.KAGEROU_MANA_PER_SECOND,"Hero + SpellCatalog · while active",0,100,.05,"Active drain (MP/s)"))
			if family=="ice":result.append(field("ice_pulses",3,"Element projectile · ice hit marks",1,30,1,"Ice hit pulses per impact"))
		4:
			at=int(detail.index) if detail.index>=0 else at
			var spec:Dictionary=detail.get("spec",encounters[mini(at,encounters.size()-1)])
			var defaults=Survival.wave_values({},spec,at)
			result.append_array(enemy_default_fields(at,"enemy_",spec))
			if detail.index>=0 and not spec.reinforcements.is_empty():
				var options=[["Cycle the authored theme",-1]]
				var profiles:Array=spec.reinforcements
				for i in profiles.size():options.append([profiles[i].name,i])
				var choice=field("themed_roster",-1,"Prepared thematic species in the encounter's native sprite bank",-1,profiles.size()-1,1,"Themed reinforcement species")
				choice.options=options
				result.append(choice)
			for name in defaults:
				if name in ["damage_scale","xp_scale"]:continue
				var title:=str(TITLES.get(name,""))
				if name.begins_with("open_"):title=Survival.SIDE_NAMES[int(name.right(1))]+" · opening enemy count"
				if name.begins_with("pace_"):title=Survival.SIDE_NAMES[int(name.right(1))]+" · arrival gap ×"
				var low:float=-99 if name=="level_offset" else 1 if name in ["live_cap","pack","boss_copies","themed_pack"] else 0
				var high:float=100
				var step:float=1
				if name.begins_with("pace_"):low=.05;high=10;step=.05
				elif name=="hp_scale":low=.01;high=10;step=.01
				elif name in ["enemy_count"]:high=1024
				elif name=="live_cap":high=128
				elif name=="boss_copies":high=12
				elif name in ["intermission","reinforcement_interval","themed_interval"]:step=.05
				var row=field(name,defaults[name],"EastGateSurvival · wave schedule and original formation",low,high,step,title)
				if name=="reward":
					row.options=[["Shuffle bag","shuffle bag"]]
					for item in Gear.CHEST_WEAPONS:row.options.append([item.trim_prefix("weapon:"),item])
				result.append(row)
	return result

func skill_cooldown(id:String)->float:
	return Skills.stock_cooldown(id)

func sanitize(data:Variant)->Dictionary:
	var result={}
	if not data is Dictionary:return result
	var previous=current_sequence
	set_waves(data)
	var sequence=CustomWaves.sanitize(data)
	if not sequence.is_empty():result[CustomWaves.GROUP]=sequence
	var timing=Lab.wave_settings(data,encounters.size())
	if not timing.is_empty():result[Lab.WAVE_SETTINGS_GROUP]=timing
	data=with_wave_aliases(Lab.shared_skill_keys(data))
	for key in data:
		if not key is String or not data[key] is Dictionary:continue
		if key.begins_with(Survival.ROSTER_PREFIX):
			var wave=entry("wave/"+key.trim_prefix(Survival.ROSTER_PREFIX))
			if not wave.is_empty() and wave.index>=0:
				var roster=sanitize_roster(wave.index,data[key],wave.spec)
				if not roster.is_empty():result[key]=roster
			continue
		var detail=entry(key)
		if detail.is_empty():continue
		var edits={}
		for row in fields(detail,{"wave":1}):
			var value=data[key].get(row.key)
			if value==null:continue
			if row.key=="reward":
				if value in ["shuffle bag"]+Gear.CHEST_WEAPONS:edits[row.key]=value
			elif valid_number(value,row):
				edits[row.key]=roundi(value) if row.step==1 else float(value)
		if detail.category==0 and detail.has("id") and not edits.has(Skills.BASE_ATTACK_DAMAGE_FIELD):
			var legacy=game.CharacterBalance.sanitized(data[key],detail.id)
			if legacy.has("damage_mult"):edits.damage_mult=legacy.damage_mult
		if key==Team.XP_BALANCE_GROUP and not edits.has(Team.XP_BALANCE_FLAT_FIELD):
			for name in Team.XP_BALANCE_DEFAULTS:
				var value=data[key].get(name)
				if valid_number(value,field(name,0,"",0,1000,1)):edits[name]=roundi(value)
		if detail.category in [1,4]:
			for name in ["damage_scale","xp_scale"]:
				var value=data[key].get(name)
				var low=0.0 if name=="xp_scale" else (.01 if detail.category==4 else .1)
				if valid_number(value,field(name,1.0,"",low,10)):edits[name]=float(value)
		if not edits.is_empty():result[key]=edits
	if data.keys().any(func(key):return key is String and (key.begins_with("food/") or key.begins_with("food_drop/"))):
		result.merge(extension_script(FOOD_TAB).sanitize(data,encounters))
	if data.keys().any(func(key):return key is String and key.begins_with("card/")):
		result.merge(extension_script(CARDS_TAB).sanitize(data))
	var xp=shared_xp(data,result.get(Team.XP_BALANCE_GROUP,{}))
	if not xp.is_empty():result[Team.XP_BALANCE_GROUP]=xp
	var shared:Dictionary=result.get(Lab.ATTACK_SPEED_GROUP,{})
	var legacy:Array[Dictionary]=[]
	for id in Roster.CROSSGATE:
		var character=data.get("character/%d"%id)
		if character is Dictionary:legacy.append(character)
	if not shared.has(Lab.ATTACK_SPEED_FIELD):
		var speed=agreed_number(legacy,field("attack_speed",1.0,"",.1,10))
		if speed!=null:shared[Lab.ATTACK_SPEED_FIELD]=float(speed)*100.0
	for row in shared_level_fields():
		if shared.has(row.key):continue
		var gain=agreed_number(legacy,row)
		if gain!=null:shared[row.key]=gain
	if not shared.is_empty():result[Lab.ATTACK_SPEED_GROUP]=shared
	set_waves(previous)
	return result

static func with_wave_aliases(data:Dictionary)->Dictionary:
	var aliases=Survival.Catalog.duplicate_keys
	var merged={}
	for key in data:
		if not key is String or not data[key] is Dictionary:continue
		var parts=key.split("/")
		var slot=2 if parts[0]=="food_drop" else 1
		if parts[0] not in ["wave","wave_roster","boss","phase","food_drop"] or parts.size()<=slot:continue
		if not aliases.has(parts[slot]):continue
		parts[slot]=aliases[parts[slot]]
		var canonical="/".join(parts)
		merge_wave_preset(merged.get_or_add(canonical,{}),data[key],parts[0]=="wave_roster",false)
	for key in data:
		if merged.has(key) and data[key] is Dictionary:
			merge_wave_preset(merged[key],data[key],key.begins_with(Survival.ROSTER_PREFIX),true)
		else:
			merged[key]=data[key]
	return merged

static func merge_wave_preset(target:Dictionary,source:Dictionary,roster:bool,overwrite:bool):
	if not roster:
		target.merge(source,overwrite)
		return
	for member in source:
		if source[member] is Dictionary:
			target.get_or_add(member,{}).merge(source[member],overwrite)

static func valid_number(value:Variant,row:Dictionary)->bool:
	return (value is float or value is int) and is_finite(float(value)) and value>=row.min and value<=row.max

static func shared_xp(data:Dictionary,shared:Dictionary)->Dictionary:
	var legacy:Array[Dictionary]=[]
	for id in Roster.CROSSGATE:
		var curve={}
		var thresholds=data.get("character_xp/%d"%id)
		if thresholds is Dictionary:curve.merge(thresholds)
		var character=data.get("character/%d"%id)
		if character is Dictionary:
			for key in Team.XP_BALANCE_DEFAULTS:
				if character.has(key):curve[key]=character[key]
		if not curve.is_empty():legacy.append(curve)
	if legacy.is_empty():return shared
	var rows=xp_fields(1).slice(1)
	if not shared.has(Team.XP_BALANCE_FLAT_FIELD):
		for name in Team.XP_BALANCE_DEFAULTS:rows.append(field(name,0,"",0,1000,1))
	for row in rows:
		if shared.has(row.key):continue
		var agreed=agreed_number(legacy,row)
		if agreed!=null:shared[row.key]=agreed
	return shared

static func agreed_number(legacy:Array[Dictionary],row:Dictionary)->Variant:
	var agreed:Variant=null
	for profile in legacy:
		var value=profile.get(row.key)
		if not valid_number(value,row):continue
		var normalized:Variant=roundi(value) if row.step==1 else float(value)
		if agreed!=null and normalized!=agreed:return null
		agreed=normalized
	return agreed
