extends RefCounted

const Catalog=preload("res://scripts/forest/east_gate_survival_catalog.gd")
const Enemies=preload("res://scripts/forest/survival_enemy_catalog.gd")
const GROUP="wave_sequence"
const MAX_WAVES=512

static func boss_fights()->Array:
	var result=Catalog.build()
	for kind in [Catalog.Roles.DARK_LUMINA_3]:
		var row=Enemies.native_profile(kind,true)
		result.append({"key":"native:%d"%kind,"name":row.name,"level":1,"bank":Catalog.Waves.Patrols,"floor":0,"phases":[[row]],"reinforcements":[],"stock_slot":0})
	var beast=preload("res://scripts/forest/forest_beast_maps.gd")
	var source=preload("res://scripts/forest/crowd/beast_maze_sprites.gd")
	var original:Array=beast.encounters(beast.BOSS_ROOM)[0]
	var row=Catalog.profile([original[2],original[3],660],0,true)
	row.role=Catalog.Roles.GATEKEEPER_HOUND;row.skin=Catalog.Waves.Pets.skin(original[1]);row.pet_key=original[1]
	result.append({"key":"beast-maze","name":row.name,"level":row.level,"bank":source,"floor":beast.BOSS_ROOM,"phases":[[row]],"reinforcements":[],"stock_slot":0})
	return result

static func unavailable_boss_fights()->Array:
	var result=[]
	for kind in [Catalog.Roles.BOSS,Catalog.Roles.DARK_LUMINA_2]:
		var row=Enemies.native_profile(kind,true)
		result.append({"key":"native:%d"%kind,"name":row.name,"level":1,"unavailable":"Original body cannot navigate the Survival forest. Original art and size are preserved."})
	return result

static func sanitize(values:Dictionary)->Dictionary:
	var source=values.get(GROUP)
	if not source is Dictionary or not source.get("waves") is Array:return {}
	var stock=boss_fights()
	var keys={}
	for spec in stock:keys[spec.key]=true
	var waves=[]
	var seen={}
	for row in source.waves.slice(0,MAX_WAVES):
		if not row is Dictionary:return {}
		var key=row.get("key","")
		var encounter=row.get("encounter","")
		if not key is String or not key.begins_with("custom:"):continue
		var custom_id=key.trim_prefix("custom:")
		if not custom_id.is_valid_int() or int(custom_id)<1 or str(int(custom_id))!=custom_id or seen.has(key):continue
		if not encounter is String:continue
		encounter=Catalog.duplicate_keys.get(encounter,encounter)
		if not encounter.is_empty() and not keys.has(encounter):continue
		var label=row.get("name","")
		label=label.strip_edges().left(80) if label is String else ""
		var clean={"key":key,"name":label if not label.is_empty() else "My wave %d"%(waves.size()+1),"encounter":encounter}
		var fights=[]
		if row.get("extra_fights") is Array:
			for fight in row.extra_fights.slice(0,MAX_WAVES):
				if not fight is Dictionary or not fight.get("encounter") is String:continue
				var id=Catalog.duplicate_keys.get(fight.encounter,fight.encounter)
				var count_=fight.get("copies",1)
				if not keys.has(id) or id==encounter or fights.any(func(old):return old.encounter==id):continue
				if not (count_ is int or count_ is float) or not is_finite(float(count_)) or count_!=roundf(count_) or count_<1 or count_>12:continue
				fights.append({"encounter":id,"copies":int(count_)})
		if not fights.is_empty():clean.extra_fights=fights
		var enemies=[]
		if row.get("extra_enemies") is Array:
			for id in row.extra_enemies:
				if id is String and Enemies.build().has(id) and id not in enemies:enemies.append(id)
		if not enemies.is_empty():clean.extra_enemies=enemies
		waves.append(clean)
		seen[key]=true
	if waves.is_empty():return {}
	return {"enabled":source.get("enabled",true)==true,"waves":waves}

static func specs(sequence:Dictionary)->Array:
	var stock=boss_fights()
	var lookup={}
	for spec in stock:lookup[spec.key]=spec
	var result=[]
	for row in sequence.get("waves",[]):
		var spec:Dictionary
		if row.encounter.is_empty():
			var patrols=Catalog.Waves.Patrols
			# Keep a preview profile; enemy-only waves skip the boss stage entirely.
			var head={"name":patrols.NAMES[0],"skin":0,"role":Catalog.Roles.SLIME,"boss":false,"field_stats":patrols.progression(0,0)}
			spec={"bank":patrols,"floor":0,"level":1,"phases":[[head]],"reinforcements":[],"no_boss":true}
		else:spec=lookup[row.encounter].duplicate()
		spec.merge({"key":row.key,"name":row.name,"encounter":row.encounter,"custom":true,"stock_slot":0},true)
		spec.extra_fights=row.get("extra_fights",[])
		spec.extra_enemies=row.get("extra_enemies",[])
		result.append(spec)
	return result

static func fights(spec:Dictionary)->Array:
	var result=[]
	var stock=boss_fights()
	if not spec.get("encounter","").is_empty():result.append({"spec":stock.filter(func(row):return row.key==spec.encounter)[0],"prefix":"","copies":-1})
	for fight in spec.get("extra_fights",[]):
		result.append({"spec":stock.filter(func(row):return row.key==fight.encounter)[0],"prefix":"fight_"+fight.encounter+"_","copies":fight.copies})
	return result

static func validation_error(values:Dictionary)->String:
	for spec in specs(sanitize(values)):
		var forms={}
		var edits:Dictionary=values.get("wave_roster/"+spec.key,{})
		for fight in fights(spec):
			for phase in fight.spec.phases+[fight.spec.reinforcements]:
				for row in phase:
					if row.role==Catalog.Roles.SLIME:forms["%s:%d:%d"%[fight.spec.bank.resource_path,fight.spec.floor,row.skin]]=true
		for id in spec.extra_enemies:
			if int(edits.get("extra/"+id,{}).get("count",1))<=0:continue
			var entry:Dictionary=Enemies.build()[id]
			if entry.row.role==Catalog.Roles.SLIME:forms["%s:%d:%d"%[entry.bank.resource_path,entry.floor,entry.row.skin]]=true
		var survival=load("res://scripts/forest/east_gate_survival.gd")
		var swarm:Array=survival.edited_sequence(survival.swarm_pattern(spec,survival.wave_values(values,spec,0),0),edits,"swarm")
		for skin in swarm:forms["%s:0:%d"%[(Catalog.Waves.Patrols as Script).resource_path,skin]]=true
		if forms.size()>304:return "%s uses %d sprite forms; the native wave limit is 304. Split the lineup across waves."%[spec.name,forms.size()]
	return ""

static func build(values:Dictionary)->Array:
	var sequence=sanitize(values)
	return specs(sequence) if sequence.get("enabled",false) else Catalog.build()

static func stock_values(values:Dictionary)->Dictionary:
	var sequence=sanitize(values)
	if not sequence.get("enabled",false):return {}
	var result={GROUP:sequence}
	for wave in sequence.waves:
		var roster={}
		for key in values.get("wave_roster/"+wave.key,{}):
			var member:Dictionary=values["wave_roster/"+wave.key][key]
			if member.has("count"):roster[key]={"count":member.count}
		if not roster.is_empty():result["wave_roster/"+wave.key]=roster
		var layout={}
		for field in ["enemy_count","boss_copies","themed_count","themed_roster"]:
			if values.get("wave/"+wave.key,{}).has(field):layout[field]=values["wave/"+wave.key][field]
		if not layout.is_empty():result["wave/"+wave.key]=layout
	return result
