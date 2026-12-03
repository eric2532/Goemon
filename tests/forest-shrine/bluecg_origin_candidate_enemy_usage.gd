extends SceneTree
## Read-only usage inventory. A name-index candidate is not origin confirmation.
const INPUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Stone Age Origin Research/classic-name-index-and-current-joins.json"
const OUTPUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Stone Age Origin Research/current-survival-candidate-uses.json"
const Catalog=preload("res://scripts/forest/east_gate_survival_catalog.gd")
const Dimensions=preload("res://scripts/forest/crowd/pet_dimensions.gd")
const Pets=preload("res://scripts/forest/pet_catalog.gd")

func _initialize():run.call_deferred()

func run():
 var confirmed="--confirmed"in OS.get_cmdline_user_args()
 var raw=FileAccess.get_file_as_string("res://tools/crossgate_pet_origin_exclusions.json"if confirmed else INPUT)
 var source:Dictionary=JSON.parse_string(raw)
 var candidates={}
 if confirmed:
  for key in source.forms:candidates[Dimensions.base_form(key)]=true
 else:
  for row in source.matched_current_keys:candidates[Dimensions.base_form(row.key)]=true
 var catalog:Array=Catalog.build()
 var uses=[]
 for encounter in catalog:
  var bank:String=encounter.bank.ROOT.trim_prefix("res://assets/characters/crossgate/").trim_suffix("/")
  for phase in encounter.phases.size():
   for row in encounter.phases[phase]:
    record_use(uses,candidates,encounter,bank,row,"phase",phase)
  for row in encounter.reinforcements:record_use(uses,candidates,encounter,bank,row,"reinforcement",-1)
 var report={"scope":"Actual current Survival catalog uses; original confirmed policy"if confirmed else "Actual current Survival catalog uses only; candidate origin remains unconfirmed.","candidate_input_sha256":raw.sha256_text(),"encounters":catalog.size(),"uses":uses}
 var file=FileAccess.open(OUTPUT.replace("candidate-uses","confirmed-origin-uses")if confirmed else OUTPUT,FileAccess.WRITE)
 file.store_string(JSON.stringify(report,"  ")+"\n");file.close()
 print("Candidate origin Survival usage: ",uses.size()," rows / ",catalog.size()," encounters")
 quit(0)

func record_use(uses:Array,candidates:Dictionary,encounter:Dictionary,bank:String,row:Dictionary,kind:String,phase:int):
 var canonical_key=""
 var enemy_key=bank+":"+str(row.skin)
 if int(row.role)==Dimensions.Roles.GATEKEEPER_HOUND:
  canonical_key=Dimensions.base_form(Pets.key(int(row.skin)))
 else:
  canonical_key=Dimensions.base_form(Dimensions.world_sizes().get("canonical_enemies",{}).get(enemy_key,{}).get("key",""))
 if not candidates.has(canonical_key):return
 uses.append({"encounter_key":encounter.key,"encounter_name":encounter.name,"floor":encounter.floor,"bank":bank,"kind":kind,"phase":phase,"role":row.role,"skin":row.skin,"name":row.name,"level":row.level,"canonical_form":canonical_key,"enemy_key":enemy_key})
