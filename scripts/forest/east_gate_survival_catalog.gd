extends RefCounted
const Waves=preload("res://scripts/forest/forest_waves.gd")
const Regional=preload("res://scripts/forest/forest_university_region.gd")
const Routes=preload("res://scripts/forest/forest_explore_routes.gd")
const East=preload("res://scripts/forest/crowd/east_region_sprites.gd")
const University=preload("res://scripts/forest/crowd/university_region_sprites.gd")
const Elsa=preload("res://scripts/forest/crowd/elsa_region_sprites.gd")
static var encounter_cache:Array=[]
static var duplicate_keys:Dictionary={}
const Roles=preload("res://scripts/forest/forest_enemy_roles.gd")
static func profile(row:Array,skin:int,boss:bool=false)->Dictionary:
 return {"name":row[0],"level":int(row[1]),"hp_per_level":row[2],"skin":skin,"role":Roles.SLIME,"boss":boss}
static func encounter(key:String,bank:Script,floor_:int,phases:Array)->Dictionary:
 var head:Dictionary=phases[0][0]
 var level=int(head.level)
 # Order encounters by the original opening boss; later phases stay in that fight.
 return {"key":key,"name":head.name,"level":level,"bank":bank,"floor":floor_,"phases":phases}
static func specialized()->Array:
 var p=Waves.CaveProgression # Profiles and formations stay owned by Explore.
 var result=[]
 var formation=preload("res://assets/maps/falan/freyja_destinations_data.gd")
 var rows=[profile(p.HABARU[0],0,true)]
 for i in range(1,formation.HABARU_FORMATION.size()):rows.append(profile(p.HABARU[1],1))
 result.append(encounter("habaru",Waves.Habaru,11004,[rows]))
 rows=[profile(p.HABARU[3],3,true)]
 result.append(encounter("venoa",Waves.Habaru,11002,[rows]))
 rows=[profile(p.UNDERSEA[0],0,true)]
 for row in Waves.Undersea.ESCORTS:rows.append(profile(p.UNDERSEA[row[1]],row[1]))
 result.append(encounter("undersea",Waves.Undersea,Waves.Undersea.SOKIA,[rows]))
 rows=[]
 for row in formation.ZOMBIE_FORMATIONS[Waves.Zombie.FINAL]:rows.append(profile(p.ZOMBIE[row[1]],row[1],row[1]==0))
 result.append(encounter("modified-zombie",Waves.Zombie,Waves.Zombie.FINAL,[rows]))
 rows=[]
 for row in formation.CAPTAIN_FORMATION:rows.append(profile(p.CAPTAIN[row[1]],row[1],row[1]==0))
 result.append(encounter("captain",Waves.Captain,Waves.Captain.ROOM,[rows]))
 rows=[]
 for row in formation.RUBY_FORMATION:rows.append(profile(p.RUBY[row[1]],row[1],row[1]==0))
 result.append(encounter("black-prayer-ruby",Waves.Ruby,Waves.Ruby.ROOM,[rows]))
 result.append(encounter("parukes",Waves.Grave,Waves.Grave.ROOM,[[profile(p.GRAVE[0],0,true),profile(p.GRAVE[1],1),profile(p.GRAVE[1],1)],[profile(p.GRAVE[2],2,true),profile(p.GRAVE[3],3),profile(p.GRAVE[3],3)]]))
 rows=[profile(Waves.Falken.PROFILES[0],0,true)]
 for x in range(19,28,2):rows.append(profile(Waves.Falken.PROFILES[1 if x%4==3 else 2],1 if x%4==3 else 2))
 result.append(encounter("falken",Waves.Falken,Waves.Falken.ROOM,[rows]))
 for floor_:int in Waves.Winter.Decree.GUARDIAN_FLOORS:
  rows=[]
  for row in Waves.Winter.Decree.encounters(floor_,42):
   var bank=preload("res://scripts/forest/crowd/cursed_maze_sprites.gd")
   var skin:int=bank.KEYS.find(row[1]);var role=Roles.SLIME if skin>=0 else Roles.GATEKEEPER_HOUND
   var member=profile([row[2],row[3],660 if row[4] else 280],maxi(0,skin),row[4]);member.role=role
   if skin<0:member.skin=Waves.Pets.skin(row[1])
   if row[4]:rows.push_front(member)
   else:rows.append(member)
  # The paired final guardians remain one encounter with one primary and its required partner.
  for i in rows.size():rows[i].stat_boss=rows[i].boss;rows[i].boss=i==0
  result.append(encounter("decree:%d"%floor_,preload("res://scripts/forest/crowd/cursed_maze_sprites.gd"),floor_,[rows]))
 return result
static func source_phases(bank:Script,id:int,groups_field:String="groups",bosses_field:String="bosses",payload_:Dictionary={})->Array:
 var payload:Dictionary=bank.data() if payload_.is_empty() else payload_;var phases=[];var seen={}
 while id>0 and not seen.has(id):
  seen[id]=true
  var zone:Dictionary=payload[bosses_field].get(str(id),{}) if payload[bosses_field] is Dictionary else payload[bosses_field][id]
  if zone.is_empty()or zone.get("groups",[]).is_empty()or not zone.get("preparation_blockers",[]).is_empty():return []
  var group:Dictionary=payload[groups_field][str(zone.groups[0][0])];var rows=[]
  for row in group.get("details",[]):
   var species:Dictionary=payload.species[int(row.species)] if row.has("species") else {"skin":row.skin,"bank":row.bank,"key":Waves.Pets.key(int(row.pet_skin)) if int(row.pet_skin)>=0 else ""}
   if species.get("bank","")=="unavailable" or bank==East and not East.available(int(row.species)):return []
   var companion:bool=species.get("bank","")=="companion"
   if companion and row.has("pet_skin"):species=species.duplicate();species.skin=int(row.pet_skin)
   for n in int(row.count[0]):
    rows.append({"name":row.name,"level":int(row.level[0]),"hp_per_level":660 if rows.is_empty() else 280,"skin":int(species.skin) if species.has("skin") else int(row.species),"role":Roles.GATEKEEPER_HOUND if companion else Roles.SLIME,"boss":rows.is_empty(),"enemy":str(row.get("enemy","")),"pet_key":str(species.get("key","")) if companion else ""})
  if rows.is_empty():return []
  phases.append(rows);id=int(zone.get("next_encounter",0)) if int(zone.get("next_probability",0))>0 else 0
 return phases
static func reinforcement_profiles(spec:Dictionary,encounters:Array,level_index:Dictionary)->Array:
 var result=[];var seen={}
 for row in spec.phases[0]:
  if row.boss or row.get("stat_boss",false):continue
  var key=Vector2i(row.role,row.skin)
  if not seen.has(key):seen[key]=true;result.append(row)
 if not result.is_empty():return result
 if spec.bank==Waves.Habaru:return [profile(Waves.CaveProgression.HABARU[1],1)]
 if spec.bank==Waves.Zombie:return [profile(Waves.CaveProgression.ZOMBIE[1],1)]
 if spec.bank==preload("res://scripts/forest/crowd/cursed_maze_sprites.gd"):
  var decree=Waves.Winter.Decree
  for row in decree.encounters(decree.floor_id(decree.floor_number(spec.floor)-1),42):
   if row[4]:continue
   var skin:int=spec.bank.KEYS.find(row[1]);var member=profile([row[2],row[3],280],skin)
   if skin<0:member.skin=Waves.Pets.skin(row[1]);member.role=Roles.GATEKEEPER_HOUND;member.pet_key=row[1]
   if not result.any(func(old):return old.skin==member.skin and old.role==member.role):result.append(member)
  return result
 var source:Script=spec.bank
 var payload:Dictionary=preload("res://scripts/forest/forest_sokia_cape.gd").data() if source==preload("res://scripts/forest/crowd/sokia_region_sprites.gd") else source.data()
 var families=["熊","龍龙蜥","殭僵尸骷骨鬼","蜂螂蟲虫","鼠","蝙蝠鳥鸟","蟹蠍蝎","草花樹树精","兵騎骑盜盗賊贼"]
 var family=families[-1]
 for characters in families:
  if Array(characters.split("")).any(func(letter):return letter in spec.name):family=characters;break
 var matching=[];var fallback=[];var head:Dictionary=spec.phases[0][0]
 var originals={}
 for other in encounters:
  if other.bank!=source:continue
  for phase in other.phases:
   for row in phase:
    if row.boss or row.get("stat_boss",false):continue
    var key=Vector2i(row.role,row.skin)
    if not originals.has(key)or absi(row.level-spec.level)<absi(originals[key].level-spec.level):originals[key]=row
 for i in payload.species.size():
  var species:Dictionary=payload.species[i]
  if species.get("bank","")=="unavailable"or source==East and not East.available(i):continue
  var companion:bool=species.get("bank","")=="companion"
  var role=Roles.GATEKEEPER_HOUND if companion else Roles.SLIME
  var skin=int(species.get("skin",i))
  if skin==head.skin and role==head.role:continue
  var key=Vector2i(role,skin)
  var row:Dictionary=originals.get(key,{}).duplicate()
  if row.is_empty():
   if not level_index.has(source):
    var by_species={}
    for group in payload.get("groups",{}).values():
     for member in group.get("members",[]):
      by_species.get_or_add(int(member[0]),[]).append(int(member[1]))
     for member in group.get("details",[]):
      if member.has("species"):by_species.get_or_add(int(member.species),[]).append(int(member.level[0]))
    level_index[source]=by_species
   var levels:Array=level_index[source].get(i,[]).duplicate()
   if levels.is_empty():continue
   levels.sort_custom(func(a,b):return absi(a-spec.level)<absi(b-spec.level))
   row=profile([species.name,levels[0],300],skin);row.role=role
  if companion:row.pet_key=species.key
  fallback.append(row)
  if Array(family.split("")).any(func(letter):return letter in species.name):matching.append(row)
 return (matching if not matching.is_empty()else fallback).slice(0,3)
static func build()->Array:
 if not encounter_cache.is_empty():return encounter_cache.duplicate()
 Routes.data()
 # Goemon's invented dungeon-end guards are not original Cross Gate encounters.
 var result=specialized();var used={};var chained={};var excluded={}
 # The specialized native encounters own these source listings, including alternate maps.
 for floor_ in [11004,11002,15505,16503,47017,Waves.Ruby.ROOM,Waves.Undersea.SOKIA,Waves.Falken.ROOM]+Waves.Winter.Decree.GUARDIAN_FLOORS:
  for listing in Routes.catalog.bosses.get(str(floor_),[]):
   for declaration in listing.declarations:
    for id in preload("res://scripts/forest/forest_east_battles.gd").encounter_choices(declaration):excluded[id]=true
 var candidates=[]
 for key in Regional.BOSSES:
  var spec:Dictionary=Regional.BOSSES[key]
  candidates.append({"id":int(spec.encounter),"bank":University,"floor":int(spec.map)})
 for listings in Routes.catalog.bosses.values():
  for listing in listings:
   for declaration in listing.declarations:
    for id in preload("res://scripts/forest/forest_east_battles.gd").encounter_choices(declaration):
     if East.data().bosses.has(str(id)):candidates.append({"id":id,"bank":East,"floor":0})
 var cape=preload("res://scripts/forest/forest_sokia_cape.gd")
 for id in cape.data().bosses:
  candidates.append({"id":int(id),"bank":preload("res://scripts/forest/crowd/sokia_region_sprites.gd"),"floor":0,"payload":cape.data()})
 for candidate in candidates:
  var identity=str(candidate.id)
  if excluded.has(candidate.id)or used.has(identity):continue
  var payload_:Dictionary=candidate.payload if candidate.has("payload") else candidate.bank.data()
  var phases=source_phases(candidate.bank,candidate.id,"groups","bosses",payload_)
  if phases.is_empty():continue
  used[identity]=true
  var next=candidate.id;var seen={}
  while next>0 and not seen.has(next):
   seen[next]=true
   var zone:Dictionary=payload_.bosses.get(str(next),{})
   next=int(zone.get("next_encounter",0)) if int(zone.get("next_probability",0))>0 else 0
   if next>0:chained[str(next)]=true
  result.append(encounter(identity,candidate.bank,candidate.floor,phases))
 var payload:Dictionary=Elsa.data()
 for i in payload.get("battles",[]).size():
  var spec:Dictionary=payload.battles[i]
  var identities=preload("res://scripts/forest/forest_east_battles.gd").encounter_choices(str(spec.get("command","")))
  if identities.any(func(id):return used.has(str(id))or chained.has(str(id))):continue
  for id in identities:used[str(id)]=true
  var phases=source_phases(Elsa,i,"battle_groups","battles")
  if not phases.is_empty():result.append(encounter("elsa:%d"%i,Elsa,int(spec.map),phases))
 result=result.filter(func(row):return not chained.has(row.key))
 var formations={};var unique=[]
 for row in result:
  var signature=[]
  for phase in row.phases:
   signature.append(phase.map(func(member):return [member.get("enemy",member.name),member.level,member.role,member.skin]))
  var identity=JSON.stringify(signature)
  if formations.has(identity):continue
  formations[identity]=true;unique.append(row)
 result=unique
 result.sort_custom(func(a,b):return a.level<b.level if a.level!=b.level else a.key.naturalnocasecmp_to(b.key)<0)
 var level_index={}
 var playable=[]
 var fights={}
 for slot in result.size():
  var spec:Dictionary=result[slot]
  spec.reinforcements=reinforcement_profiles(spec,result,level_index)
  assert(not spec.reinforcements.is_empty(),"Every boss needs a themed regular pack: "+spec.key+" · "+spec.bank.resource_path)
  var identity=fight_signature(spec)
  if fights.has(identity):
   duplicate_keys[spec.key]=fights[identity]
   continue
  fights[identity]=spec.key
  spec.stock_slot=slot
  playable.append(spec)
 encounter_cache=playable
 return playable.duplicate()

static func fight_signature(spec:Dictionary)->String:
 # A source ID alone has no effect on Survival. Bank and floor select native combat kits.
 var formations=[]
 for phase in spec.phases+[spec.reinforcements]:
  formations.append(phase.map(func(row):
   return [row.name,row.level,row.role,row.skin,row.hp_per_level,row.boss,row.get("stat_boss",row.boss),row.get("pet_key","")]))
 return JSON.stringify([spec.bank.resource_path,spec.floor,formations])
