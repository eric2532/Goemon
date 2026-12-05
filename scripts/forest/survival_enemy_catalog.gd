extends RefCounted
const Catalog=preload("res://scripts/forest/east_gate_survival_catalog.gd")
const Patrols=Catalog.Waves.Patrols
const Roles=Catalog.Roles
static var cache:Dictionary={}
static var excluded:Array=[]

static func native_profile(kind:int,boss:bool=false)->Dictionary:
	var catalog=load("res://scripts/forest/core_balance.gd")
	var name_:String=catalog.ENEMIES[catalog.TYPES.find(kind)]
	var stats=Roles.stats(kind)
	return {"name":name_,"level":1,"role":kind,"skin":0,"boss":boss,"native_stats":true,"field_stats":{"level":1,"hp":stats.hp,"damage":stats.damage,"xp_reward_tenths":10}}

static func identity(bank:Script,row:Dictionary)->String:
	return "%s/%d/%d"%[bank.resource_path.get_file().get_basename(),row.role,row.skin]

static func add(result:Dictionary,bank:Script,row:Dictionary,floor_:int=0):
	if row.get("boss",false):return
	var key=identity(bank,row)
	if result.has(key):return
	var region="Original enemies" if row.get("native_stats",false) else bank.resource_path.get_file().get_basename().trim_suffix("_sprites").replace("_"," ").capitalize()
	var source_id=str(bank.motions().variants[row.skin].get("id","")) if row.role==Roles.SLIME else str(row.get("pet_key",""))
	result[key]={"key":key,"bank":bank,"row":row,"floor":floor_,"label":"%s · %s"%[row.name,region],"search":row.name+" "+region+" "+key+" "+source_id}

static func build()->Dictionary:
	if not cache.is_empty():return cache
	for skin in Patrols.NAMES.size():
		add(cache,Patrols,{"name":Patrols.NAMES[skin],"skin":skin,"role":Roles.SLIME,"boss":false,"field_stats":Patrols.progression(skin,0)})
	for spec in Catalog.build():
		for phase in spec.phases+[spec.reinforcements]:
			for row in phase:add(cache,spec.bank,row,spec.floor)
	var sources=[Catalog.East,Catalog.University,Catalog.Elsa,preload("res://scripts/forest/crowd/snow_region_sprites.gd")]
	for bank in sources:
		var payload:Dictionary=bank.data()
		var levels={}
		for group in payload.get("groups",{}).values():
			for row in group.get("members",[]):
				var id=int(row[0]);levels[id]=mini(levels.get(id,999),int(row[1]))
			for row in group.get("details",[]):
				if row.has("species"):
					var id=int(row.species);levels[id]=mini(levels.get(id,999),int(row.level[0]))
		for id in payload.species.size():
			var species:Dictionary=payload.species[id]
			if species.get("bank","")=="unavailable" or bank==Catalog.East and not bank.available(id):
				excluded.append({"bank":bank.resource_path,"species":id,"name":species.name});continue
			if not levels.has(id):continue
			var companion=species.get("bank","")=="companion"
			var skin=int(species.get("skin",id))
			if skin<0:continue
			var row=Catalog.profile([species.name,levels[id],300],skin)
			if companion:row.role=Roles.GATEKEEPER_HOUND;row.pet_key=species.key
			add(cache,bank,row)
	var shalena=preload("res://scripts/forest/crowd/shalena_sprites.gd")
	var levels={}
	for zone in shalena.Data.ZONES.values():
		for member in zone[2]:levels[int(member[0])]=mini(levels.get(int(member[0]),999),int(member[1]))
	for skin in shalena.Data.SPECIES.size():
		if levels.has(skin):add(cache,shalena,Catalog.profile([shalena.Data.SPECIES[skin].name,levels[skin],300],skin))
	var south=load("res://scripts/forest/forest_south_kili_population.gd").data()
	var southern_levels={}
	for group in south.groups.values():
		for member in group.get("members",[]):southern_levels[int(member[0])]=mini(southern_levels.get(int(member[0]),999),int(member[1]))
	var families={"falan_encounters":Patrols,"venoa_route":preload("res://scripts/forest/crowd/venoa_route_sprites.gd"),"undersea":Catalog.Waves.Undersea,"sokia_region":preload("res://scripts/forest/crowd/sokia_region_sprites.gd"),"black_prayer":Catalog.Waves.Ruby}
	for id in south.species.size():
		var species:Dictionary=south.species[id]
		if not southern_levels.has(id) or not families.has(species.get("family","")):continue
		var hp=int(species.get("native_hp_per_level",500 if id==0 else 450 if id==2 else 400 if id==3 else 300))
		add(cache,families[species.family],Catalog.profile([species.name,southern_levels[id],hp],int(species.skin)))
	var beast=preload("res://scripts/forest/forest_beast_maps.gd")
	var bank=preload("res://scripts/forest/crowd/beast_maze_sprites.gd")
	for member in beast.Art.data().beast_encounters.patrols:
		var skin=bank.KEYS.find(member[0]);var row=Catalog.profile([member[1],beast.Art.data().beast_encounters.levels[0],280],maxi(0,skin))
		if skin<0:row.role=Roles.GATEKEEPER_HOUND;row.skin=Catalog.Waves.Pets.skin(member[0]);row.pet_key=member[0]
		add(cache,bank,row)
	for kind in [0,1,3,Roles.VAMBEE,Roles.HAYA_WOLF,Roles.VAMBEE_TORSO,Roles.SLOW_GUY]:add(cache,Patrols,native_profile(kind))
	for pair in [[Catalog.Waves.Habaru,Catalog.Waves.CaveProgression.HABARU],[Catalog.Waves.Zombie,Catalog.Waves.CaveProgression.ZOMBIE],[Catalog.Waves.Captain,Catalog.Waves.CaveProgression.CAPTAIN]]:
		for skin in pair[1].size():
			if not pair[1][skin][3]:add(cache,pair[0],Catalog.profile(pair[1][skin],skin))
	return cache

static func encounter(key:String)->Dictionary:
	var entry:Dictionary=build().get(key,{})
	if entry.is_empty():return {}
	var row:Dictionary=entry.row
	return {"key":key,"name":row.name,"level":row.get("level",row.get("field_stats",{}).get("level",1)),"bank":entry.bank,"floor":entry.floor,"phases":[[row]],"reinforcements":[],"custom":true,"stock_slot":0}
