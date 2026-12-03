extends SceneTree
const Survival=preload("res://scripts/forest/east_gate_survival.gd")
func _initialize():
 var owner=load("res://scripts/forest/east_gate_survival_catalog.gd")
 var catalog=owner.build();var previous=0;var keys={};var report=[]
 var formations={};var late_openings={};var late_mixes={};var late_refills={}
 print("SURVIVAL_CATALOG ",catalog.size())
 for row in catalog:
  assert(row.level==row.phases[0][0].level and row.level>=previous,"Opening boss levels must never decrease")
  assert(not row.key.begins_with("endpoint:")and not row.name.begins_with("Goemon 新遭遇"),"Invented dungeon guards must not enter the original-boss ladder")
  assert(not keys.has(row.key),"Encounter IDs must be unique")
  var formation=owner.fight_signature(row)
  assert(not formations.has(formation),"Equivalent bosses, escorts and reinforcements should appear once")
  formations[formation]=true
  var at=report.size()
  var wave=Survival.wave_values({},row,at)
  var opening=Survival.swarm_batch(wave,wave.enemy_count,true)
  var pattern=Survival.swarm_pattern(row,wave,at)
  assert(pattern.size()==wave.enemy_count and pattern==Survival.swarm_pattern(row,wave,at),"The full swarm is deterministic for the Lab and retries")
  if at>=80 and at<100:
   assert(opening.reduce(func(total,count_):return total+count_,0)==(96 if row.stock_slot%2 else 16),"Opening pressure changes keep the original enemy count")
   late_openings[str(opening)]=true
   late_refills[wave.reinforcement_interval]=true
   var mix={}
   for skin in pattern:mix[skin]=true
   var species=mix.keys()
   species.sort()
   late_mixes[str(species)]=true
  keys[row.key]=true;previous=row.level
  report.append({"key":row.key,"name":row.name,"level":row.level,"bank":row.bank.resource_path,"floor":row.floor,"phases":row.phases})
  print(row.key," ",row.name," Lv",row.level," phases=",row.phases.size())
 var parukes:Dictionary=catalog[catalog.find_custom(func(row):return row.key=="parukes")]
 for id in ["9001","9002","9019","9020"]:
  assert(owner.duplicate_keys.get(id)=="9000" and not keys.has(id),"The repeated level-one 腐尸 fights share one retained wave")
 assert(late_openings.size()>=8 and late_mixes.size()>=15 and late_refills.size()>=4,"Late waves vary their lanes, enemy lineups and refill timing")
 assert(parukes.level==80 and parukes.phases[1][0].level==90,"Later phases keep their source levels without changing the opening rank")
 DirAccess.make_dir_recursive_absolute("res://build/Other Files/Asset Toolkit/East Gate Survival/BlueCG Source")
 var out=FileAccess.open("res://build/Other Files/Asset Toolkit/East Gate Survival/BlueCG Source/playable-catalog.json",FileAccess.WRITE)
 assert(out!=null,"The source audit must receive the playable roster")
 out.store_string(JSON.stringify(report,"  "))
 print("SURVIVAL_CATALOG_ORDER_PASS encounters=",catalog.size())
 quit()
