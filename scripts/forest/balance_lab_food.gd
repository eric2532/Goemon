extends RefCounted
## Serialization and the food catalog used by both the Lab and Survival loot.
const Nutrition=preload("res://scripts/forest/chest_food.gd")
const ITEM_PREFIX="food/"
const DROP_PREFIX="food_drop/"
const IDS=["bread","roast-chicken","bento","hot-pot","hearty-stew","noodles","fruit-salad","dumplings","oyakodon","melon-bread","red-jello","blue-jello","green-jello"]
const SOURCES={"swarm":"Ordinary swarm","escort":"Boss escorts","reinforcement":"Boss reinforcements","boss":"Bosses","chest":"Elite and enemy gear chests"}
const REGULAR_STATS=["","","","Damage (%)","Max HP (%)","Attack speed (%)","Move speed (%)","Defense (points)","Skill size and hit radius (%)","Map enemy attraction","Damage (%)","Magic damage (%)","Attack speed (%)"]
const NUTRITION_STATS={
	"vitality-bread":[100.0,"Max HP (points)"],"power-steak":[15.0,"Physical damage (%)"],"sage-jelly":[15.0,"Magic damage (%)"],
	"swift-sushi":[10.0,"Attack speed (%)"],"iron-meatballs":[10.0,"Defense (points)"],"ward-jelly":[10.0,"Magic defense (points)"],
	"lucky-cake":[1.0,"Critical chance (points)"],"feather-parfait":[1.0,"Dodge chance (points)"],"duelist-fish":[1.0,"Counter chance (points)"],
	"focus-riceball":[1.0,"Accuracy (points)"],"pet-stew":[30.0,"Pet max HP (points)"],"pet-skewers":[5.0,"Pet attack (points)"],"pet-melon":[10.0,"Pet max MP (points)"],
}
const CHARACTER_STEPS={
	"vitality-bread":["vitality_health",1.0],"power-steak":["attack_per_rank",100.0],"sage-jelly":["magic_per_rank",100.0],
	"swift-sushi":["speed_per_rank",100.0],"iron-meatballs":["defense_per_rank",1.0],"ward-jelly":["magic_defense_per_rank",1.0],
	"lucky-cake":["chance_per_rank",1.0],"feather-parfait":["chance_per_rank",1.0],"duelist-fish":["chance_per_rank",1.0],
	"focus-riceball":["chance_per_rank",1.0],
}
static var catalog:Dictionary

static func item_ids()->Array:return IDS+Nutrition.ITEMS.keys()

static func id_for(kind:int)->String:
	return IDS[kind] if kind<IDS.size() else Nutrition.ITEMS.keys()[kind-IDS.size()]

static func kind_for(id:String)->int:
	if id in IDS:return IDS.find(id)
	var index=Nutrition.ITEMS.keys().find(id)
	return IDS.size()+index if index>=0 else -1

static func item_tune(values:Dictionary,id:String)->Dictionary:
	return values.get(ITEM_PREFIX+id,{})

static func drop_tune(values:Dictionary,source:String,wave_key:String)->Dictionary:
	var global_key=DROP_PREFIX+source
	var scoped:Dictionary=values.get(global_key+"/"+wave_key,{})
	if scoped.is_empty():return values.get(global_key,{})
	var base:Dictionary=values.get(global_key,{}).duplicate()
	base.merge(scoped,true)
	return base

static func stock_tickets(source:String,id:String,gated:bool=false)->int:
	if source=="chest":return int(Nutrition.ITEMS.has(id))
	return 8 if id=="melon-bread" and not gated else 1

static func tickets(source:String,id:String,tune:Dictionary,gated:bool=false)->int:
	return int(tune.get("bag/"+id,stock_tickets(source,id,gated)))

static func uses_legacy_gate(rate:int,explicit:bool,non_slime:bool)->bool:
	return rate!=20 or explicit and non_slime

static func catalog_items()->Dictionary:
	if not catalog.is_empty():return catalog
	var loot:Script=load("res://scripts/forest/exploration_loot.gd")
	var hero:Script=load("res://scripts/player.gd")
	for kind in IDS.size():
		var label:String=REGULAR_STATS[kind]
		var amount:float=0.0
		if kind<3:
			label="Healing (% of max HP)"
			amount=loot.HEAL[kind]*100.0
		elif kind==loot.OYAKODON:amount=5.0
		elif kind==7:amount=hero.FOOD_DEFENSE_PER_STACK
		else:amount=(float(hero.FOOD_MULTIPLIERS.get(loot.BUFFS[kind],1.0))-1.0)*100.0
		catalog[IDS[kind]]={"name":loot.FOOD_NAMES[kind],"icon":loot.FOODS[kind],"effect":label,"amount":snappedf(amount,.01),
			"timed":kind>=3,"stackable":kind!=loot.MELON_BREAD,"lifetime":loot.FOOD_LIFETIME,"seconds":hero.FOOD_BUFF_SECONDS}
	for id in Nutrition.ITEMS:
		var spec:Dictionary=Nutrition.ITEMS[id]
		var levels:int=spec.get("levels",spec.get("pet_levels",0))
		var configured:Array=NUTRITION_STATS.get(id,[levels,"Pet levels via XP" if spec.has("pet_levels") else "Character levels via XP"])
		catalog[id]={"name":spec.name,"icon":Nutrition.ICONS[id],"effect":configured[1],"amount":configured[0],
			"timed":levels==0,"stackable":true,"lifetime":loot.FOOD_LIFETIME,"seconds":hero.FOOD_BUFF_SECONDS}
	return catalog

static func entries(spec:Dictionary={})->Array:
	var result=[]
	for id in catalog_items():
		var item:Dictionary=catalog[id]
		result.append({"key":ITEM_PREFIX+id,"label":item.name,"icon":item.icon,"search":item.effect+" "+("timed" if item.timed else "instant")})
	for source in SOURCES:
		result.append({"key":DROP_PREFIX+source,"label":SOURCES[source]+" · All waves","search":"food drop chance bag source"})
		if not spec.is_empty():result.append({"key":DROP_PREFIX+source+"/"+spec.key,"label":SOURCES[source]+" · This wave","search":"food drop chance bag source"})
	return result

static func field(key:String,title:String,stock:Variant,source:String,low:float,high:float,step:float)->Dictionary:
	return {"key":key,"title":title,"stock":stock,"source":source,"min":low,"max":high,"step":step}

static func fields(key:String,_values:Dictionary={},_wave:Dictionary={})->Array:
	var result=[]
	if key.begins_with(ITEM_PREFIX):
		var id=key.trim_prefix(ITEM_PREFIX)
		if not catalog_items().has(id):return []
		var item:Dictionary=catalog[id]
		if id!="melon-bread":
			var levels:bool="levels" in item.effect
			result.append(field("amount",item.effect,item.amount,"Food pickup · "+("temporary" if item.timed else "instant"),0,98 if levels else 10000,1 if levels else .01))
		else:result.append(field("attract","Attract map enemies (0 or 1)",1,"Native army uses an on/off attraction flag",0,1,1))
		if id=="vitality-bread":result.append(field("regen","HP regenerated per second",1.0,"Food pickup · temporary",0,1000,.01))
		if item.timed:
			result.append(field("seconds","Effect duration (seconds)",item.seconds,"Food pickup · gameplay time",.1,3600,.1))
			if item.stackable:result.append(field("stack","Stack on repeat (0 or 1)",1,"Food pickup · 0 keeps one serving",0,1,1))
			result.append(field("refresh","Refresh timer (0 or 1)",1,"Food pickup · 0 preserves the running timer",0,1,1))
		result.append(field("lifetime","Ground lifetime (seconds)",item.lifetime,"Ground loot · begins at spawn",.1,3600,.1))
		return result
	var source=key.trim_prefix(DROP_PREFIX).get_slice("/",0)
	if not SOURCES.has(source):return []
	if source=="chest":
		result.append(field("elite_chest","Elite death creates a chest (%)",100,"Elite death chest gate · separate from food selection",0,100,1))
		result.append(field("enemy_chest","Extra chest chance per enemy death (%)",0,"Enemy death chest gate · separate from food selection",0,100,1))
		result.append(field("chance","Gear roll before the food bag (%)",1,"Elite chest · 1 gear ticket out of 100",0,100,1))
	else:
		result.append(field("chance","Food drop gate (%)",36.0*100.0/145.0,"Stock shared death bag · 36 food and 109 miss tickets",0,100,.01))
	for id in catalog_items():
		if source=="chest" and not Nutrition.ITEMS.has(id):continue
		result.append(field("bag/"+id,catalog[id].name+" · bag tickets",stock_tickets(source,id),"Food picker · copies drawn without replacement",0,100,1))
	return result

static func effective(key:String,field_key:String,values:Dictionary,wave:Dictionary={})->Variant:
	if key.begins_with(ITEM_PREFIX):
		var id=key.trim_prefix(ITEM_PREFIX)
		for row in fields(key):
			if row.key!=field_key:continue
			var stock:Variant=row.stock
			var character:Dictionary=values.get("character/%d"%int(wave.get("character",-1)),{})
			if field_key=="regen" and id=="vitality-bread":stock=character.get("vitality_regen",stock)
			elif field_key=="amount" and CHARACTER_STEPS.has(id):
				var step:Array=CHARACTER_STEPS[id]
				if character.has(step[0]):stock=float(character[step[0]])*float(step[1])
			return values.get(key,{}).get(field_key,stock)
		return null
	var source=key.trim_prefix(DROP_PREFIX).get_slice("/",0)
	var wave_key=key.trim_prefix(DROP_PREFIX).get_slice("/",1)
	if wave_key.is_empty():wave_key=str(wave.get("key",""))
	var tune=drop_tune(values,source,wave_key)
	if field_key=="elite_chest":return tune.get(field_key,100)
	if field_key=="enemy_chest":return tune.get(field_key,0)
	if field_key=="chance":
		var stock_chance=1.0 if source=="chest" else float(wave.get("food_rate",20.0))
		if source!="chest" and stock_chance==20.0:stock_chance=36.0*100.0/145.0
		return tune.get("chance",stock_chance)
	return tickets(source,field_key.trim_prefix("bag/"),tune,source!="chest" and float(wave.get("food_rate",20.0))!=20.0)

static func effective_source(key:String,field_key:String,values:Dictionary,wave:Dictionary)->String:
	if key.begins_with(ITEM_PREFIX):
		if values.get(key,{}).has(field_key):return "Food draft · applies on pickup or ground spawn"
		var id=key.trim_prefix(ITEM_PREFIX)
		if field_key=="regen" and id=="vitality-bread" or field_key=="amount" and CHARACTER_STEPS.has(id):
			return "Character growth · uses the selected fighter's stat gain per rank."
		return "Original food effect or ground lifetime"
	var source=key.trim_prefix(DROP_PREFIX).get_slice("/",0)
	var scope=DROP_PREFIX+source
	var scoped=scope+"/"+str(wave.get("key",""))
	var label="Original picker"
	if values.get(scoped,{}).has(field_key):label="This wave override"
	elif values.get(scope,{}).has(field_key):label="All waves override"
	elif source!="chest" and wave.get("food_rate",20.0)!=20.0:label="Inherited wave food gate · uniform conditional picker"
	if field_key.begins_with("bag/"):
		var count=int(effective(key,field_key,values,wave))
		var total=bag_total(key,values,wave)
		return "%s · %d/%d tickets (%.2f%% of the full food bag)"%[label,count,total,100.0*count/maxi(1,total)]
	if field_key in ["elite_chest","enemy_chest"]:return label+" · checked on enemy death; independent of the chest's food bag."
	if source=="chest":return "%s · gear chance before an eligibility-filtered food draw"%label
	return label+" · chance for any food; per-enemy legacy gates can differ."

static func bag_total(key:String,values:Dictionary,wave:Dictionary)->int:
	var count=0
	for id in item_ids():count+=int(effective(key,"bag/"+id,values,wave))
	return count

static func wave_member_profile(spec:Dictionary,member:Dictionary,survival:Script)->Dictionary:
	var stage:String=member.key.get_slice("/",0)
	var id:int=int(member.key.get_slice("/",1))
	if stage=="swarm":return {"source":"swarm","bank":survival.Patrols,"row":survival.patrol_profile(id),"phase":-1}
	if stage=="themed":return {"source":"reinforcement","bank":spec.bank,"row":spec.reinforcements[id],"phase":-1}
	var phase=int(stage.trim_prefix("phase_"))
	var row:Dictionary=spec.phases[phase][id]
	return {"source":"boss" if row.boss else "escort","bank":spec.bank,"row":row,"phase":phase}

static func wave_sources(spec:Dictionary,wave:Dictionary,values:Dictionary)->Dictionary:
	var result={"swarm":[],"reinforcement":[],"escort":[],"boss":[],"chest":[]}
	if spec.is_empty():return result
	var survival:Script=load("res://scripts/forest/east_gate_survival.gd")
	var chest=drop_tune(values,"chest",spec.key)
	for group in wave.get("roster",[]):
		for member in group.members:
			if int(member.count)<=0:continue
			var profile=wave_member_profile(spec,member,survival)
			if member.name not in result[profile.source]:result[profile.source].append(member.name)
			var tune:Dictionary=survival.resolve_member(values,spec,wave,profile.bank,profile.row,profile.phase).tune
			var gear_chance:float=chest.get("enemy_chest",tune.get("gear_drop_rate",0))
			var elite_chance:float=chest.get("elite_chest",tune.get("elite_chest_rate",100))
			if gear_chance>0 or profile.source=="swarm" and wave.get("elite_rate",0)>0 and elite_chance>0:
				if member.name not in result.chest:result.chest.append(member.name)
	if spec.key=="falken" or spec.key=="decree:51025":
		for phase in spec.phases:
			for row in phase:
				if not row.boss and row.name not in result.reinforcement:result.reinforcement.append(row.name+" (summoned)")
	return result

static func legacy_gate_examples(values:Dictionary,spec:Dictionary,wave:Dictionary,source:String)->Array:
	var result={}
	var survival:Script=load("res://scripts/forest/east_gate_survival.gd")
	var scoped:Dictionary=values.get("wave/"+str(spec.get("key","")),{})
	var global:Dictionary=values.get("wave/default",{})
	var wave_explicit=scoped.has("food_rate") or global.has("food_rate")
	var food=drop_tune(values,source,str(spec.get("key","")))
	for group in wave.get("roster",[]):
		for member in group.members:
			if int(member.count)<=0:continue
			var profile=wave_member_profile(spec,member,survival)
			if profile.source!=source:continue
			var tune:Dictionary=survival.resolve_member(values,spec,wave,profile.bank,profile.row,profile.phase).tune
			var rate=roundi(tune.get("food_rate",wave.get("food_rate",20.0)))
			var gated=uses_legacy_gate(rate,tune.has("food_rate") or wave_explicit,profile.row.role!=survival.Roles.SLIME)
			var chance:float=food.get("chance",float(rate) if gated else 36.0*100.0/145.0)
			var label="%.2f%% · %s"%[chance,"uniform base item tickets" if gated else "eight base melon tickets"]
			result.get_or_add(label,[]).append(member.name)
	var examples=[]
	for label in result:examples.append("%s · %s"%[label,", ".join(result[label])])
	return examples

static func summary(key:String,values:Dictionary,spec:Dictionary,wave:Dictionary)->String:
	var origins=wave_sources(spec,wave,values)
	if key.begins_with(ITEM_PREFIX):
		var id=key.trim_prefix(ITEM_PREFIX)
		var item:Dictionary=catalog_items().get(id,{})
		if item.is_empty():return ""
		var sources=[]
		for source in SOURCES:
			if source=="chest" and not Nutrition.ITEMS.has(id):continue
			var scope=DROP_PREFIX+source+"/"+str(spec.get("key",""))
			var count=int(effective(scope,"bag/"+id,values,wave))
			var chance=float(effective(scope,"chance",values,wave))
			var total=bag_total(scope,values,wave)
			var gate=(100.0-chance) if source=="chest" else chance
			if origins[source].is_empty():sources.append(SOURCES[source]+" no source")
			elif count==0 or gate<=0:sources.append(SOURCES[source]+" disabled")
			elif gate*.01*float(count)/float(maxi(1,total))<.05:sources.append("%s rare (%d/%d)"%[SOURCES[source],count,total])
			else:sources.append("%s %d/%d"%[SOURCES[source],count,total])
		return "%s · %s\n%s\nWave clear · no food source (weapon reward)"%[item.effect,"Timed effect" if item.timed else "Instant effect"," · ".join(sources)]
	var source=key.trim_prefix(DROP_PREFIX).get_slice("/",0)
	var timing="Ordinary swarm" if source=="swarm" else "On opening" if source=="chest" else "Boss phase"
	var origins_text="No source on this wave" if origins[source].is_empty() else ", ".join(origins[source])
	var note="Skips ineligible food; if the edited bag has none, the chest yields gear." if source=="chest" else "Wave clear · weapon reward, no food source."
	if source!="chest" and (float(wave.get("food_rate",20.0))!=20.0 or values.values().any(func(value):return value is Dictionary and value.has("food_rate"))):
		var examples=legacy_gate_examples(values,spec,wave,source)
		if not examples.is_empty():note="Effective gates by enemy: "+" · ".join(examples)+"\n"+note
	return "%s · %s\n%d effective food tickets. Hover a Final ticket count for its share.\n%s"%[timing,origins_text,bag_total(key,values,wave),note]

static func sanitize(data:Dictionary,encounters:Array)->Dictionary:
	var result={}
	var waves={}
	for spec in encounters:waves[spec.key]=true
	for key in data:
		if not key is String or not data[key] is Dictionary:continue
		if key.begins_with(ITEM_PREFIX):
			if not key.trim_prefix(ITEM_PREFIX) in item_ids():continue
		elif key.begins_with(DROP_PREFIX):
			var parts=key.trim_prefix(DROP_PREFIX).split("/")
			if parts.size()>2 or not SOURCES.has(parts[0]) or (parts.size()==2 and not waves.has(parts[1])):continue
		else:continue
		var clean={}
		for row in fields(key):
			var value=data[key].get(row.key)
			if not (value is int or value is float) or not is_finite(float(value)) or value<row.min or value>row.max:continue
			if row.step==1 and float(value)!=roundf(float(value)):continue
			clean[row.key]=roundi(value) if row.step==1 else float(value)
		if not clean.is_empty():result[key]=clean
	return result
