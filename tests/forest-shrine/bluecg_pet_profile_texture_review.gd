extends "res://tests/forest-shrine/bluecg_pet_enemy_scale_review.gd"
const East=preload("res://scripts/forest/crowd/east_region_sprites.gd")
const CANDIDATE="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/canonical-enemy-candidate.json"
var reviewed_candidate_sha=""
var source_pins={}
func review_profile()->Dictionary:
 for path in ["res://scripts/forest/crowd/hound_sprites.gd","res://assets/materials/hound_sprite.gdshaderinc","res://assets/characters/crossgate/guard_pets/motions.json"]:source_pins[path]=FileAccess.get_sha256(path)
 if "--candidate" not in OS.get_cmdline_user_args():return Dimensions.world_sizes()
 var raw=FileAccess.get_file_as_string(CANDIDATE);reviewed_candidate_sha=raw.sha256_text()
 return JSON.parse_string(raw)
func review_mode_name()->String:return "survival" if "--survival" in OS.get_cmdline_user_args() else "explore"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Final Profile Review/"+review_mode_name()+"/"
func review_roles()->Array:return [Dimensions.enemy_role_scale()]
func review_pairs()->Array:
 var pairs=PAIRS+[{"key":"original:2971","title":"Rebound original:2971 / East87: shared base","source":East,"skin":87},{"key":"ex:506","title":"Newly matched ex:506 / East222 source form","source":East,"skin":222}]
 for row in [{"key":"joy:716","title":"New Lei / East252: proved shared form","source":East,"skin":252},{"key":"ex:350","title":"New Rajafar / East244: proved shared form","source":East,"skin":244},{"key":"puk2:62","title":"New purple plant / East129: proved shared form","source":East,"skin":129}]:
  if Pets.skin(row.key)>=0:pairs.append(row)
 for row in pairs:check(Pets.available(Pets.skin(row.key)),"Final review companion is available: "+row.key)
 return pairs
func finish_review():
 var report={"checks":checks,"failures":failures,"mode":review_mode_name(),"profile_encoding":"RGBAF scale/origin/flag table + RF original-page/slice map","source_pins":source_pins,"catalog_count":Pets.COUNT,"source_scale_status":"provisional","enemy_role_scale":Dimensions.enemy_role_scale()}
 if "--candidate" in OS.get_cmdline_user_args():report.candidate_sha256=reviewed_candidate_sha
 FileAccess.open(review_path()+"review.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 if report.has("candidate_sha256"):
  var total={"checks":0,"failures":0,"candidate_sha256":report.candidate_sha256,"source_pins":source_pins,"catalog_count":Pets.COUNT,"modes":[],"mode_evidence":{}}
  for mode in ["explore","survival"]:
   var path=review_path().get_base_dir().get_base_dir()+"/"+mode+"/review.json"
   if not FileAccess.file_exists(path):continue
   var row:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
   if row.get("candidate_sha256","")!=report.candidate_sha256 or row.get("source_pins",{})!=source_pins or row.get("catalog_count",0)!=Pets.COUNT:continue
   total.checks+=row.checks;total.failures+=row.failures;total.modes.append(mode)
   total.mode_evidence[mode]={"checks":row.checks,"execution_status":row.get("execution_status","Fresh actual rendered mode run"),"input_equality_proof":row.get("input_equality_proof",{})}
  if total.modes.size()==2:FileAccess.open(CANDIDATE.get_base_dir()+"/canonical-enemy-rendered-review.json",FileAccess.WRITE).store_string(JSON.stringify(total,"  "))
