extends RefCounted
## Serialization and the food catalog used by both the Lab and Survival loot.
const Nutrition=preload("res://scripts/forest/chest_food.gd")
const ITEM_PREFIX="food/"
const DROP_GROUP="food_drop/global"
const DEFAULT_CHANCE=25.0
const IDS=["bread","roast-chicken","bento","hot-pot","hearty-stew","noodles","fruit-salad","dumplings","oyakodon","melon-bread","red-jello","blue-jello","green-jello"]
const ACTIVE_IDS=["red-jello","blue-jello","green-jello","bread","mana-soup"]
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

static func item_ids()->Array:return ACTIVE_IDS

static func all_item_ids()->Array:return IDS+Nutrition.ITEMS.keys()

static func id_for(kind:int)->String:
	return IDS[kind] if kind<IDS.size() else Nutrition.ITEMS.keys()[kind-IDS.size()]

static func kind_for(id:String)->int:
	if id in IDS:return IDS.find(id)
	var index=Nutrition.ITEMS.keys().find(id)
	return IDS.size()+index if index>=0 else -1

static func item_tune(values:Dictionary,id:String)->Dictionary:
	return values.get(ITEM_PREFIX+id,{})

static func drop_tune(values:Dictionary)->Dictionary:
	return values.get(DROP_GROUP,{})

static func tickets(id:String,tune:Dictionary)->int:
	return int(tune.get("percent/"+id,20)) if id in ACTIVE_IDS else 0

static func percentage_total(values:Dictionary)->int:
	var total=0
	for id in ACTIVE_IDS:total+=tickets(id,drop_tune(values))
	return total

static func validation_error(values:Dictionary)->String:
	var tune:Variant=values.get(DROP_GROUP,{})
	if not tune is Dictionary:return "Food drop settings must be a set of percentages."
	for row in fields(DROP_GROUP):
		var value:Variant=tune.get(row.key,row.stock)
		if not (value is int or value is float) or not is_finite(float(value)) or value<row.min or value>row.max or (row.step==1 and float(value)!=roundf(float(value))):
			return "Enter a valid percentage for "+row.title+"."
	var total=percentage_total(values)
	return "Food percentages must total 100%% (currently %d%%)."%total if total!=100 else ""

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
		var configured:Array=[float(spec.restore_mana)*100.0,"MP restored (% of max MP)"] if spec.has("restore_mana") else NUTRITION_STATS.get(id,[levels,"Pet levels via XP" if spec.has("pet_levels") else "Character levels via XP"])
		catalog[id]={"name":spec.name,"icon":Nutrition.ICONS[id],"effect":configured[1],"amount":configured[0],
			"timed":levels==0 and not spec.has("restore_mana"),"stackable":true,"lifetime":loot.FOOD_LIFETIME,"seconds":hero.FOOD_BUFF_SECONDS}
	return catalog

static func entries(_spec:Dictionary={})->Array:
	var result=[{"key":DROP_GROUP,"label":"Food drop settings","search":"overall drop rate chance percentages mix"}]
	for id in item_ids():
		var item:Dictionary=catalog_items()[id]
		result.append({"key":ITEM_PREFIX+id,"label":item.name,"icon":item.icon,"search":item.effect+" "+("timed" if item.timed else "instant")})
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
	if key!=DROP_GROUP:return []
	result.append(field("chance","Overall food drop chance (%)",DEFAULT_CHANCE,"Chance per defeated enemy · shared by all waves and enemy types",0,100,.01))
	for id in ACTIVE_IDS:
		result.append(field("percent/"+id,catalog_items()[id].name+" (%)",20,"Share of food drops · the five percentages must total 100%",0,100,1))
	for row in result:row.unit="%"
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
	if key!=DROP_GROUP:return null
	return drop_tune(values).get(field_key,DEFAULT_CHANCE if field_key=="chance" else 20)

static func effective_source(key:String,field_key:String,values:Dictionary,wave:Dictionary)->String:
	if key.begins_with(ITEM_PREFIX):
		if values.get(key,{}).has(field_key):return "Food draft · applies on pickup or ground spawn"
		var id=key.trim_prefix(ITEM_PREFIX)
		if field_key=="regen" and id=="vitality-bread" or field_key=="amount" and CHARACTER_STEPS.has(id):
			return "Character growth · uses the selected fighter's stat gain per rank."
		return "Original food effect or ground lifetime"
	return "Shared across all waves and enemy types. Food percentages total %d%%."%percentage_total(values)

static func summary(key:String,values:Dictionary)->String:
	var chance:float=drop_tune(values).get("chance",DEFAULT_CHANCE)
	if key==DROP_GROUP:
		var error=validation_error(values)
		return "%s%% chance per defeated enemy · same settings for every wave.\nFood mix: %d%% total%s\nChest food uses the same mix; gear and weapon rewards keep their own rules."%[String.num(chance,2).trim_suffix(".0"),percentage_total(values),"" if error.is_empty() else " · "+error]
	var id=key.trim_prefix(ITEM_PREFIX)
	var item:Dictionary=catalog_items().get(id,{})
	if item.is_empty():return ""
	return "%s · %s\n%d%% of food drops. Change the mix in Food drop settings."%[item.effect,"Timed effect" if item.timed else "Instant effect",tickets(id,drop_tune(values))]

static func sanitize(data:Dictionary,_encounters:Array)->Dictionary:
	var result={}
	for key in data:
		if not key is String or not data[key] is Dictionary:continue
		if key.begins_with(ITEM_PREFIX):
			if not key.trim_prefix(ITEM_PREFIX) in all_item_ids():continue
		elif key==DROP_GROUP:pass
		else:continue
		var clean={}
		for row in fields(key):
			var value=data[key].get(row.key)
			if not (value is int or value is float) or not is_finite(float(value)) or value<row.min or value>row.max:continue
			if row.step==1 and float(value)!=roundf(float(value)):continue
			clean[row.key]=roundi(value) if row.step==1 else float(value)
		if not clean.is_empty():result[key]=clean
	if not validation_error(result).is_empty():result.erase(DROP_GROUP)
	return result
