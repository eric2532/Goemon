extends RefCounted
## Read and edit the two bags and the cards consumed by TeamProgression.
const Team=preload("res://scripts/forest/team_progression.gd")
const Skills=preload("res://scripts/spells/skill_balance.gd")
const Spells=Skills.Catalog
const Pets=Team.Pets
const Gear=preload("res://scripts/forest/equipment.gd")
const Lab=preload("res://scripts/forest/balance_lab_values.gd")
const HeroScript=preload("res://scripts/player.gd")
const Icons=preload("res://scripts/forest/forest_hud_icons.gd")
const PREFIX="card/"
const BAG=Team.CARD_BAG_GROUP
const STAT=Team.STAT_CARD_PREFIX
const SKILL=Team.SKILL_CARD_PREFIX
const STAT_MAX=Team.MAX_LEVEL-1
const SKILL_MAX=Skills.Levels.MAX_LEVEL
const MAX_COPIES=100
static var known_skills:Array[String]=[]

static func skill_ids()->Array[String]:
	if not known_skills.is_empty():return known_skills
	var ids:Array[String]=[]
	for id in Skills.all():
		if Lab.canonical_skill(id)!=id:continue
		var native:bool=Skills.all()[id].get("native",false) and Spells.Roster.is_crossgate_fighter(Skills.all()[id].source)
		if Skills.Levels.stats(id,1).is_empty() and Spells.mana_cost(id)==0 and Skills.stock_cooldown(id)<0.0:continue
		if (Spells.all().has(id) and Spells.available(Spells.all()[id])) or Pets.SKILLS.has(id) or native:
			ids.append(id)
	known_skills=ids
	return ids

static func entries()->Array:
	var result=[{"key":BAG,"label":"Offer bags","search":"rarity tokens stat bag silver gold diamond refill"}]
	for stat in Team.stat_card_ids(true):
		var card=Team.stat_card(stat)
		result.append({"key":STAT+stat,"label":card.title,
			"search":stat+" stat common", "icon":Icons.STATS[card.get("icon","defense" if stat=="magic_defense" else stat)]})
	for id in skill_ids():
		var spec:Dictionary=Skills.all()[id]
		var texture:Texture2D=Spells.KAZI_ICONS.get(id)
		if id==Spells.KAGEROU:texture=Spells.KAGEROU_ICON
		result.append({"key":SKILL+id,"label":spec.name,"search":id+" skill silver gold diamond","icon":texture})
	return result

static func row(key:String,title:String,stock:Variant,source:String,low:float,high:float,step:float=1.0)->Dictionary:
	return {"key":key,"title":title,"stock":stock,"source":source,"min":low,"max":high,"step":step}

static func fields(key:String,_values:Dictionary={},_context:Dictionary={})->Array:
	var rows=[]
	if key==BAG:
		for kind in Team.SKILL_UPGRADE_TYPES:
			rows.append(row(kind+"_upgrade_copies",upgrade_label(kind)+" offer tokens",Team.SKILL_UPGRADE_TYPES[kind],
				"TeamProgression · tokens drawn without replacement when a player skill upgrade is eligible",0,MAX_COPIES))
		for i in Team.RARITY_KEYS.size():
			var rarity:String=Team.RARITIES[i]
			var field:String=Team.RARITY_KEYS[i]
			rows.append(row(field+"_copies",rarity+" tokens",Team.RARITY_MARBLES[i],"TeamProgression · tokens per full skill rarity bag",0,MAX_COPIES))
			rows.append(row(field+"_gain",rarity+" skill levels",Team.CARD_LEVELS[i],"TeamProgression · default levels gained from this rarity, before individual card edits and skill rank cap",1,SKILL_MAX))
		return rows
	var stat=key.trim_prefix(STAT)
	var id=key.trim_prefix(SKILL)
	if key.begins_with(STAT) and not Team.stat_card(stat).is_empty():
		var unit=_unit(stat)
		rows.append(row("enabled","Can appear (0/1)",1,"TeamProgression · stat eligibility",0,1))
		rows.append(row("copies","Tokens per stat bag",1,"TeamProgression · shuffle and draw without replacement",0,MAX_COPIES))
		rows.append(row("gain","First rank gain (%s)"%unit,Team.stat_card(stat).gain,"TeamProgression · applied by the live picker",0,10000,.01))
		rows.append(row("gain_per_rank","Extra gain per rank (%s)"%unit,0,"Added to the next rank's gain for each existing rank",0,10000,.01))
		rows.append(row("max_rank","Maximum card rank",STAT_MAX,"One stat card can be picked at most once per character level. Chance and speed may cap sooner.",0,STAT_MAX))
	elif key.begins_with(SKILL) and id in skill_ids():
		rows.append(row("enabled","Can appear (0/1)",1,"Equipped skill on the real level-up picker",0,1))
		if not Skills.Levels.stats(id,1).is_empty():
			rows.append(row("max_rank","Maximum skill level",SKILL_MAX,"Offers cap the learned skill level. Equipment-granted levels can already exceed this cap.",1,SKILL_MAX))
			rows.append(row("gain_scale","Level gain multiplier",1.0,"Multiplies the rarity gain and rounds to the nearest level, minimum one",.1,10,.01))
			for i in Team.RARITY_KEYS.size():
				rows.append(row(Team.RARITY_KEYS[i]+"_gain",Team.RARITIES[i]+" skill levels",Team.CARD_LEVELS[i],"Inherits the global rarity gain unless edited. Effective includes the selected target's rank and the multiplier.",1,SKILL_MAX))
		for kind in Skills.UPGRADE_KINDS:
			if not supports_upgrade(id,kind):continue
			if kind=="explosion":
				rows.append(row("explosion_upgrade_gain","Extra random explosion targets per pick",Team.SKILL_UPGRADE_DEFAULTS[kind],
					"Each real hit draws this many distinct nearby enemies. Every rarity grants the same count. Explosions cannot chain.",0,32))
			elif kind=="count":
				rows.append(row("count_upgrade_gain","Extra attacks per pick",Team.SKILL_UPGRADE_DEFAULTS[kind],
					"Every rarity adds the same number of single-target attacks. Prepared before the next cast; splash follows spell level.",0,32))
			else:
				var units="MP" if kind=="mana" else "seconds"
				rows.append(row(kind+"_upgrade_gain","%s reduction per Silver (%s)"%[upgrade_label(kind),units],Team.SKILL_UPGRADE_DEFAULTS[kind],
					"Gold reduces triple this value and Diamond reduces five times it. The equipped player's cost or cooldown floors at zero.",0,100,.01))
			rows.append(row(kind+"_upgrade_max_rank","Maximum %s picks"%upgrade_label(kind).to_lower(),Team.SKILL_UPGRADE_RANK_CAP,
				"Set to 0 to disable this upgrade for this skill.",0,MAX_COPIES))
	return rows

static func supports_upgrade(id:String,kind:String)->bool:
	if kind=="count":return Skills.Levels.family(id) in Skills.Levels.ELEMENTS
	if kind=="explosion":return Skills.Levels.family(id) in Skills.EXPLOSION_FAMILIES
	return Spells.mana_cost(id)>0 if kind=="mana" else Skills.stock_cooldown(id)>=0.0

static func upgrade_label(kind:String)->String:
	return {"level":"Skill level","mana":"Mana cost","cooldown":"Cooldown","explosion":"Explosion","count":"Extra attack"}[kind]

static func _unit(stat:String)->String:
	var unit:String=Team.stat_card(stat).get("unit","")
	return "HP" if stat=="vitality" else "points" if unit.is_empty() else unit.strip_edges()

static func sanitize(data:Variant)->Dictionary:
	var result={}
	if not data is Dictionary:return result
	data=Lab.shared_skill_keys(data)
	for key in data:
		if not key is String or not key.begins_with(PREFIX) or not data[key] is Dictionary:continue
		var clean={}
		for definition in fields(key):
			var value:Variant=data[key].get(definition.key)
			if not (value is float or value is int) or not is_finite(float(value)) or value<definition.min or value>definition.max:continue
			if definition.step==1.0:
				if float(value)!=roundf(value):continue
				clean[definition.key]=int(value)
			else:clean[definition.key]=float(value)
		if not clean.is_empty():result[key]=clean
	return result

static func _settings(context:Dictionary)->Dictionary:
	var game=context.get("game")
	var catalog=context.get("catalog")
	if catalog!=null and context.has("character"):return catalog.settings_for(int(context.character))
	return game.settings.duplicate() if is_instance_valid(game) else {}

static func _skill_selection(context:Dictionary)->Dictionary:
	var result={}
	var settings=_settings(context)
	var slots:Dictionary=context.get("skills",{})
	for slot in Spells.SLOTS:
		var id:String=slots.get(slot,"")
		if not id.is_empty():result[Spells.canonical_id(id)]="Player"
	var pet_skills:Dictionary=Pets.sanitized_skills(context.get("pet_skills",settings.get("forest_pet_skills",{})))
	for pet in Pets.sanitized(context.get("pets",settings.get("forest_pet_loadout",[]))):
		for id in Pets.skill_slots(pet_skills,pet):
			if not id.is_empty():result[id+"|"+pet]=Pets.display_name(Pets.skin(pet),settings.get("forest_pet_names",{}))
	return result

static func _gear(values:Dictionary,context:Dictionary)->Dictionary:
	var settings=_settings(context)
	var character:int=context.get("character",Spells.Roster.KAZI_ID)
	var item:String=context.get("item","")
	var owner=Gear.character_key(character)
	var slots:Dictionary=settings.get("gear_loadouts",{}).get(owner,{}).duplicate() if context.get("saved_gear",false) else {}
	if item.is_empty():return {}
	if item in Gear.CHEST_WEAPONS:
		settings.chest_swords=settings.get("chest_swords",[]).duplicate()
		if item not in settings.chest_swords:settings.chest_swords.append(item)
	slots["1"]=item
	slots.active_weapon="1"
	return Gear.bonuses({owner:slots},owner,settings,"",values)

static func _progress(values:Dictionary,context:Dictionary):
	var progress=Team.new()
	progress.set_survival_balance(values,int(context.get("character",Spells.Roster.KAZI_ID)))
	progress.prepare_balance_start(int(context.get("level",1)))
	progress.prepare_card_trial(context.get("card_ranks",{}))
	return progress

static func _stat_reason(stat:String,values:Dictionary,context:Dictionary,progress,gear:Dictionary)->String:
	var options=Team.stat_card_profile(values,stat)
	if not bool(options.get("enabled",1)):return "Disabled by the draft"
	if int(options.get("copies",1))==0:return "No tokens in the stat bag"
	if int(progress.stat_card_ranks.get(stat,0))>=int(options.get("max_rank",STAT_MAX)):return "Maximum card rank reached"
	var current=_uncapped_combat_stat(stat,values,context,progress,gear)
	if stat=="attack_speed" and current>=HeroScript.ATTACK_SPEED_CAP:return "Attack speed is already at the combat cap"
	if stat.ends_with("_chance") and current>=100.0:return "Already at 100%"
	return ""

static func _uncapped_combat_stat(stat:String,values:Dictionary,context:Dictionary,progress,gear:Dictionary)->float:
	if not stat.ends_with("_chance") and stat!="attack_speed":return 0.0
	var game=context.get("game")
	if not is_instance_valid(game):return 0.0
	var character:int=context.get("character",Spells.Roster.KAZI_ID)
	var stock:float=game.CharacterBalance.value(game.tuning,game.character_tuning,character,stat)
	if stat=="attack_speed":
		var item:String=context.get("item","")
		var model_weapon:String=Gear.ITEMS.get(item,{}).get("weapon","")
		var routes=Gear.allowed(character,_settings(context))
		model_weapon=routes.get(model_weapon,{}).get("base_weapon",model_weapon)
		var melee:float=1.0 if model_weapon in ["bow","kunai","boomerang"] else HeroScript.CROSSGATE_MELEE_SPEED
		if model_weapon=="unarmed":melee*=HeroScript.CROSSGATE_FIST_SPEED
		var base:float=stock if values.is_empty() else Lab.attack_speed_percent(values)/100.0
		return melee*base*progress.stat_attack_multiplier()*(1.0+float(gear.get(stat,0.0)))*Lab.weapon_value(values,character,item,"tempo_scale",1.0)
	var setting:float=Lab.get_value(values,"character/%d"%character,stat,stock)
	var chance:float=setting+float(gear.get(stat,0.0))+progress.stat_chance_bonus(stat)
	if stat!="counter_chance":
		var settings=_settings(context)
		chance+=progress.party_passive_bonus(Pets.sanitized(context.get("pets",settings.get("forest_pet_loadout",[]))),stat)
	return chance

static func _skill_rank(target:String,context:Dictionary,gear:Dictionary)->int:
	if target==Spells.BARRAGE_SHADOWS and gear.get("barrage_shadows_max",0)>0:return SKILL_MAX
	var fallback:int=1 if target.contains("|") else int(context.get("skill_level",1))
	var ranks:Dictionary=context.get("card_skill_ranks",{})
	if target.contains("|"):return clampi(int(ranks.get(target,fallback)),1,SKILL_MAX)
	var slots:Array=context.get("skills",{}).values()
	var family=Skills.Levels.family(target)
	for saved in ranks:
		if saved in slots and Skills.Levels.family(saved)==family:fallback=int(ranks[saved])
	return clampi(fallback,1,SKILL_MAX)

static func _skill_reason(target:String,values:Dictionary,context:Dictionary,gear:Dictionary)->String:
	var options=Team.skill_card_profile(values,target)
	if not bool(options.get("enabled",1)):return "Disabled by the draft"
	if Team.rarity_counts(values).max()==0:return "No tokens in the rarity bag"
	if Team.skill_upgrade_copies(values,"level")==0:return "No tokens for skill levels"
	if Skills.Levels.stats(target.get_slice("|",0),1).is_empty():return "This skill has no level-based upgrade"
	if _skill_rank(target,context,gear)>=int(options.get("max_rank",SKILL_MAX)):return "Maximum skill level reached"
	if not target.contains("|"):
		var catalog=context.get("catalog")
		if catalog!=null and not catalog.skill_compatible(target,context.get("item",""),int(context.get("character",Spells.Roster.KAZI_ID)),not str(context.get("weapon","")).is_empty()):
			return "Incompatible with the selected fighter or weapon"
	return ""

static func upgrade_baseline(skill:String,kind:String,values:Dictionary,context:Dictionary,gear:Dictionary)->float:
	if kind in ["explosion","count"]:return Team.skill_upgrade_step(values,skill,kind)
	var stock:float=Spells.mana_cost(skill) if kind=="mana" else Skills.cooldown_baseline(skill,gear)
	if stock<0.0:return 0.0
	var key="mana_cost" if kind=="mana" else "cooldown"
	return Lab.skill_value(values,context.get("item",""),skill,key,stock)

static func upgrade_reason(skill:String,kind:String,values:Dictionary,context:Dictionary,gear:Dictionary,selected:Dictionary)->String:
	if int(context.get("level",1))>=Team.MAX_LEVEL:return "Fighter is already at maximum level"
	if not selected.has(skill):return "Equip this skill on the player"
	var catalog=context.get("catalog")
	if catalog!=null and not catalog.skill_compatible(skill,context.get("item",""),int(context.get("character",Spells.Roster.KAZI_ID)),not str(context.get("weapon","")).is_empty()):
		return "Incompatible with the selected fighter or weapon"
	if not bool(Team.skill_card_profile(values,skill).get("enabled",1)):return "Disabled by the draft"
	if Team.rarity_counts(values).max()==0:return "No tokens in the rarity bag"
	if Team.skill_upgrade_copies(values,kind)==0:return "No tokens for this upgrade type"
	if Team.skill_upgrade_cap(values,skill,kind)==0:return "Disabled by the pick limit"
	if Team.skill_upgrade_step(values,skill,kind)<=0.0:return "No gain configured"
	if upgrade_baseline(skill,kind,values,context,gear)<=0.0001:return "There is no cost to reduce" if kind=="mana" else "There is no cooldown to reduce"
	return ""

static func preview_pool(values:Dictionary,context:Dictionary)->Dictionary:
	var progress=_progress(values,context)
	var gear=_gear(values,context)
	var stat_reasons={}
	var stat_counts={}
	var max_level:bool=int(context.get("level",1))>=Team.MAX_LEVEL
	for id in Team.stat_card_ids(true):
		var reason="Fighter is already at maximum level" if max_level else _stat_reason(id,values,context,progress,gear)
		stat_reasons[id]=reason
		if reason.is_empty():stat_counts[id]=int(Team.stat_card_profile(values,id).get("copies",1))
	var skill_reasons={}
	var selected=_skill_selection(context)
	var eligible:Array[String]=[]
	var upgrades:Array[String]=[]
	var families={}
	var ids=skill_ids()
	for target in selected:
		var id:String=Spells.canonical_id(target.get_slice("|",0))
		if not id in ids:continue
		var reason="Fighter is already at maximum level" if max_level else _skill_reason(target,values,context,gear)
		var family=Skills.Levels.family(id)
		if reason.is_empty() and not target.contains("|"):
			if families.has(family):reason="The loadout already has an eligible card for this skill family"
			else:families[family]=true
		skill_reasons[target]=reason
		if reason.is_empty():eligible.append(target)
		if target.contains("|"):continue
		for kind in Skills.UPGRADE_KINDS:
			if not supports_upgrade(id,kind):continue
			var key:String=kind+":"+id
			var upgrade_issue=upgrade_reason(id,kind,values,context,gear,selected)
			skill_reasons[key]=upgrade_issue
			if upgrade_issue.is_empty():upgrades.append(key)
	return {"stats":stat_counts,"stat_reasons":stat_reasons,"skills":eligible,"skill_reasons":skill_reasons,
		"upgrades":upgrades,"gear":gear,"selected":selected,"rarity":Team.rarity_counts(values)}

static func effective(key:String,field:String,values:Dictionary,context:Dictionary)->Variant:
	var raw:Dictionary=values.get(key,{})
	if key==BAG:
		var pool=preview_pool(values,context)
		if field.ends_with("_upgrade_copies"):
			var kind=field.trim_suffix("_upgrade_copies")
			var eligible:bool=not pool.skills.is_empty() if kind=="level" else pool.upgrades.any(func(target):return Team.skill_upgrade_type(target)==kind)
			return Team.skill_upgrade_copies(values,kind) if eligible else 0
		var rarity=Team.RARITY_KEYS.find(field.get_slice("_",0))
		if rarity<0:return 0
		if field.ends_with("_gain"):return int(raw.get(field,Team.CARD_LEVELS[rarity]))
		return Team.rarity_counts(values)[rarity] if not pool.skills.is_empty() or not pool.upgrades.is_empty() else 0
	if key.begins_with(STAT):
		var stat=key.trim_prefix(STAT)
		var rank_:int=context.get("card_ranks",{}).get(stat,0)
		if field=="gain":
			if int(context.get("level",1))>=Team.MAX_LEVEL:return 0.0
			var gain=Team.stat_card_rank_gain(values,stat,rank_+1)
			var progress=_progress(values,context)
			var gear=_gear(values,context)
			if not _stat_reason(stat,values,context,progress,gear).is_empty():return 0.0
			var before=_uncapped_combat_stat(stat,values,context,progress,gear)
			if stat.ends_with("_chance"):return minf(maxf(0.0,100.0-maxf(0.0,before)),gain)
			if stat=="attack_speed" and before>0.0:
				return minf(gain,maxf(0.0,(HeroScript.ATTACK_SPEED_CAP-before)*progress.stat_attack_multiplier()*100.0/before))
			return gain
		if field in ["copies","enabled"]:
			var copies:int=preview_pool(values,context).stats.get(stat,0)
			return copies if field=="copies" else int(copies>0)
		return raw.get(field,STAT_MAX if field=="max_rank" else 0)
	var id=key.trim_prefix(SKILL)
	var pool=preview_pool(values,context)
	var target=""
	for candidate in pool.skills:
		if candidate.get_slice("|",0)==id:
			target=candidate
			break
	if field=="enabled":return int(not target.is_empty() or pool.upgrades.any(func(upgrade):return Team.skill_upgrade_id(upgrade)==id))
	if field=="max_rank":return int(raw.get(field,SKILL_MAX))
	if field=="gain_scale":return float(raw.get(field,1.0))
	if "_upgrade_" in field:
		var kind=field.get_slice("_",0)
		if field.ends_with("_max_rank"):return Team.skill_upgrade_cap(values,id,kind)
		if not kind+":"+id in pool.upgrades:return 0.0
		return minf(Team.skill_upgrade_step(values,id,kind),upgrade_baseline(id,kind,values,context,pool.gear))
	var rarity=Team.RARITY_KEYS.find(field.get_slice("_",0))
	if rarity<0 or Team.rarity_counts(values)[rarity]==0 or target.is_empty():return 0
	var rank_=_skill_rank(target,context,pool.gear)
	var cap:int=raw.get("max_rank",SKILL_MAX)
	return maxi(0,mini(cap-rank_,Team.skill_card_gain(values,id,rarity)))

static func effective_source(key:String,field:String,values:Dictionary,_context:Dictionary)->String:
	var text="Draft override for this card or bag" if values.get(key,{}).has(field) else "TeamProgression stock defaults"
	if key.begins_with(SKILL) and field.ends_with("_upgrade_gain"):
		text+=" · Identical whole count for every rarity" if field in ["explosion_upgrade_gain","count_upgrade_gain"] else " · Shown for Silver, capped by the equipped player's cost or cooldown"
	elif key.begins_with(SKILL) and field.ends_with("_gain") and not values.get(key,{}).has(field):
		if values.get(BAG,{}).has(field):text="Inherited from the draft Offer bags"
		text+=" · The first eligible matching target's current level can cap the gain"
	elif key.begins_with(STAT) and field=="gain":text+=" · Current card rank and the live combat cap determine the next gain"
	elif field in ["copies","enabled"] or field.ends_with("_copies"):text+=" · Effective applies eligibility for this setup"
	return text

static func summary(key:String,values:Dictionary,context:Dictionary)->String:
	var pool=preview_pool(values,context)
	if key==BAG:
		var total=pool.stats.values().reduce(func(sum,count):return int(sum)+int(count),0)
		var stock: Array[int]=Team.rarity_counts({})
		var before=" / ".join(stock.map(str))
		var after=" / ".join(pool.rarity.map(str))
		var effective_rarity=after if not pool.skills.is_empty() or not pool.upgrades.is_empty() else "0 / 0 / 0"
		return "Silver / Gold / Diamond · stock %s · draft %s · effective %s\n%d eligible stat types (%d tokens), %d skill-level targets, %d special skill upgrades."%[before,after,effective_rarity,pool.stats.size(),total,pool.skills.size(),pool.upgrades.size()]
	if key.begins_with(STAT):
		var stat=key.trim_prefix(STAT)
		var rank_:int=context.get("card_ranks",{}).get(stat,0)
		var reason:String=pool.stat_reasons[stat]
		return "Common stat · rank %d · +%s %s from existing cards\n%s"%[rank_,String.num(Team.stat_card_total(values,stat,rank_),3),_unit(stat),
			"Eligible for the selected setup" if reason.is_empty() else reason]
	var id=key.trim_prefix(SKILL)
	var lines=PackedStringArray()
	for target in pool.selected:
		if target.get_slice("|",0)!=id:continue
		var reason:String=pool.skill_reasons.get(target,"Unavailable on this fighter")
		lines.append("%s · Lv %d · %s"%[pool.selected[target],_skill_rank(target,context,pool.gear),"Eligible" if reason.is_empty() else reason])
	if lines.is_empty():
		var spec:Dictionary=Skills.all()[id]
		var required:String=spec.get("required_weapon","")
		var catalog=context.get("catalog")
		var reason="Equip this skill on the selected fighter or companion"
		if catalog!=null and not catalog.skill_compatible(id,context.get("item",""),int(context.get("character",Spells.Roster.KAZI_ID)),not str(context.get("weapon","")).is_empty()):
			reason="Unavailable on the selected fighter or weapon" + (" · Requires "+required if not required.is_empty() else "")
		lines.append(reason)
	for kind in Skills.UPGRADE_KINDS:
		if supports_upgrade(id,kind):lines.append(upgrade_summary(id,kind,values,context,pool))
	return "Skill · Silver / Gold / Diamond\n"+" | ".join(lines)

static func upgrade_summary(skill:String,kind:String,values:Dictionary,context:Dictionary,pool:Dictionary)->String:
	var target=kind+":"+skill
	var issue:String=pool.skill_reasons.get(target,"Equip this skill on the player")
	if not issue.is_empty():return upgrade_label(kind)+" · "+issue
	var baseline=upgrade_baseline(skill,kind,values,context,pool.gear)
	if kind=="count":return "Attacks +%d per cast · separate nearby targets · splash follows spell level"%int(baseline)
	if kind=="explosion":return "Explosion +%d · distinct random nearby targets per hit · no chain explosions"%int(baseline)
	var costs=PackedStringArray()
	for rarity in Team.CARD_LEVELS.size():
		costs.append(String.num(maxf(0.0,baseline-Team.skill_upgrade_gain(values,target,rarity)),3).trim_suffix(".0")
			if pool.rarity[rarity]>0 else "—")
	return "%s · %s → %s %s (Silver / Gold / Diamond)"%[
		upgrade_label(kind),String.num(baseline,3).trim_suffix(".0")," / ".join(costs),"MP" if kind=="mana" else "s"]

static func rank_targets(key:String,context:Dictionary)->Array:
	if key.begins_with(STAT):
		var stat=key.trim_prefix(STAT)
		return [{"id":stat,"label":"Existing card rank","min":0,"max":STAT_MAX,"rank":int(context.get("card_ranks",{}).get(stat,0))}]
	if not key.begins_with(SKILL):return []
	var id=key.trim_prefix(SKILL)
	var result=[]
	var selected=_skill_selection(context)
	var gear=_gear({},context)
	for target in selected:
		if target.get_slice("|",0)==id:
			result.append({"id":target,"label":selected[target]+" skill level","min":1,"max":SKILL_MAX,"rank":_skill_rank(target,context,gear)})
	return result

static func rank_rows(key:String,values:Dictionary,context:Dictionary)->Array:
	var lines=[]
	if key==BAG:
		var then=preview_pool({},context)
		var pool=preview_pool(values,context)
		lines.append("Stat tokens per refill · stock → draft → eligible in this loadout")
		for stat in Team.stat_card_ids(true):
			var reason:String=pool.stat_reasons[stat]
			lines.append("%s · 1 → %d → %d%s"%[Team.stat_card(stat).title,int(Team.stat_card_profile(values,stat).get("copies",1)),
				int(pool.stats.get(stat,0))," · "+reason if not reason.is_empty() else ""])
		lines.append("")
		lines.append("Skill rarity tokens · %s → %s → %s"%[
			" / ".join(then.rarity.map(str))," / ".join(pool.rarity.map(str))," / ".join(pool.rarity.map(str)) if not pool.skills.is_empty() or not pool.upgrades.is_empty() else "0 / 0 / 0"])
		lines.append("Silver / Gold / Diamond. Tokens are drawn without replacement and reshuffled on refill. Skill targets are selected from eligible equipped skills.")
		for kind in Team.SKILL_UPGRADE_TYPES:
			var field=kind+"_upgrade_copies"
			lines.append("%s tokens per refill · %d → %d → %d"%[
				upgrade_label(kind),Team.SKILL_UPGRADE_TYPES[kind],Team.skill_upgrade_copies(values,kind),effective(BAG,field,values,context)])
		for target in pool.selected:
			var reason:String=pool.skill_reasons.get(target,"No level-based card")
			lines.append("%s · %s · %s"%[Skills.all().get(target.get_slice("|",0),{}).get("name",target),pool.selected[target],"Eligible" if reason.is_empty() else reason])
	elif key.begins_with(STAT):
		var stat=key.trim_prefix(STAT)
		var cap:int=Team.stat_card_profile(values,stat).get("max_rank",STAT_MAX)
		lines.append("Rank · stock gain → draft gain · running card bonus (%s)"%_unit(stat))
		var base_context=context.duplicate()
		var ranks:Dictionary=context.get("card_ranks",{}).duplicate()
		ranks.erase(stat)
		base_context.card_ranks=ranks
		var progress=_progress(values,base_context)
		var base=_uncapped_combat_stat(stat,values,base_context,progress,_gear(values,base_context))
		for rank_ in range(1,STAT_MAX+1):
			var total=Team.stat_card_total(values,stat,rank_)
			var info="rank capped" if rank_>cap else "+%s · total +%s"%[String.num(Team.stat_card_rank_gain(values,stat,rank_),3),String.num(total,3)]
			if rank_<=cap and stat.ends_with("_chance"):
				info+=" · %s%% chance in this setup"%String.num(clampf(base+total,0.0,100.0),3)
			if rank_<=cap and stat=="attack_speed":
				var speed:float=base*(1.0+.01*total/progress.stat_attack_multiplier())
				info+=" · %s× tempo in this setup"%String.num(minf(HeroScript.ATTACK_SPEED_CAP,speed),3)
			lines.append("Rank %d · +%s → %s"%[rank_,String.num(Team.stat_card_rank_gain({},stat,rank_),3),info])
	elif key.begins_with(SKILL):
		var id=key.trim_prefix(SKILL)
		var pool=preview_pool(values,context)
		for kind in Skills.UPGRADE_KINDS:
			if supports_upgrade(id,kind):lines.append(upgrade_summary(id,kind,values,context,pool))
		if Skills.Levels.stats(id,1).is_empty():return lines
		var cap:int=Team.skill_card_profile(values,id).get("max_rank",SKILL_MAX)
		var item:String=context.get("item","")
		lines.append("Rank · stock → draft levels gained by Silver / Gold / Diamond · authored rank effects before gear and status")
		for rank_ in range(1,SKILL_MAX+1):
			var stock=PackedStringArray()
			var draft=PackedStringArray()
			for rarity in 3:
				stock.append(str(maxi(0,mini(SKILL_MAX-rank_,Team.skill_card_gain({},id,rarity)))))
				draft.append(str(maxi(0,mini(cap-rank_,Team.skill_card_gain(values,id,rarity)))))
			var rules=Skills.Levels.stats(id,rank_)
			var effects=PackedStringArray()
			for stat in rules:
				if stat=="effect_tier":continue
				var value:float=rules[stat]
				if Skills.RULE_SCALES.has(stat):
					value*=Lab.skill_value(values,item,id,"rule_"+stat,1.0)
					if stat in ["healing","chance","defense_penalty","defense_bonus"]:value=clampf(value,0.0,1.0)
				effects.append("%s %s"%[stat.replace("_"," "),String.num(value,3)])
			lines.append("Lv %d · %s → %s%s"%[rank_," / ".join(stock)," / ".join(draft)," · "+", ".join(effects) if not effects.is_empty() else ""])
	return lines

static func prepare_skill_trial(game,trial:Dictionary):
	var ranks:Dictionary=trial.get("card_skill_ranks",{})
	var player_slots=Skills.active_slots(game.player)
	var pets=Pets.sanitized(game.settings.forest_pet_loadout)
	for target in ranks:
		if not target is String:continue
		var raw:Variant=ranks[target]
		if not (raw is int or raw is float) or not is_finite(float(raw)):continue
		var id=target.get_slice("|",0)
		var pet:String=game.skill_card_pet(target)
		var rank_=clampi(int(raw),1,SKILL_MAX)
		if pet.is_empty() and id in player_slots:Skills.set_level(game.player,id,rank_)
		elif pet in pets and id in Pets.skill_slots(game.settings.forest_pet_skills,pet):
			game.set_pet_skill_level(pet,id,rank_)
