extends SceneTree
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Progression=preload("res://scripts/forest/team_progression.gd")
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",message)
func run():
 var source=Pets.motions();var excluded=[];var allowed=""
 for index in Pets.COUNT:
  if source.variants[index].get("user_excluded",false):
   excluded.append(index)
   check(not Pets.available(index) and not Pets.listed(index),"Excluded origin is unavailable in acquisition/picker")
   check(Pets.skin(Pets.key(index))==index,"Exclusion retains the stable saved identity")
  elif Pets.listed(index) and allowed.is_empty():allowed=Pets.key(index)
 check(not excluded.is_empty(),"Confirmed user origin exclusions are published")
 if not excluded.is_empty():
  var chosen:int=excluded[0];var key_=Pets.key(chosen)
  check(Pets.sanitized([key_,allowed])==[allowed],"Saved selection cannot summon an excluded origin")
  check(Pets.portrait(chosen)==null,"Excluded entry cannot expose a picker portrait")
  check(Pets.sanitized_names({key_:"Retained name"}).has(key_),"Exclusion preserves stored custom names")
  check(Pets.sanitized_skills({key_:[Pets.SKILLS.keys()[0]]}).has(key_),"Exclusion preserves stored skill assignments")
 check(Pets.available(Pets.skin(allowed)),"An allowed Cross Gate pet remains available")
 var progression=Progression.new()
 for family in Pets.PASSIVES:
  for index in Pets.COUNT:
   if not Pets.available(index) or Pets.family(index)!=family:continue
   var key_=Pets.key(index);var stat:String=Pets.PASSIVES[family].stat
   var before:float=progression.party_passive_bonus([key_],stat)
   check(before>0.0,"Allowed companion retains its party passive")
   var had_flag:bool=source.variants[index].has("user_excluded")
   source.variants[index].user_excluded=true
   check(progression.party_passive_bonus([key_],stat)==0.0,"Excluded companion in an old raw loadout grants no passive")
   if had_flag:source.variants[index].user_excluded=false
   else:source.variants[index].erase("user_excluded")
   check(progression.party_passive_bonus([key_],stat)==before,"Availability restoration preserves the passive amount")
   break
 print("BLUECG_PET_ORIGIN_EXCLUSIONS_RESULT excluded=",excluded.size()," checks=",checks," failures=",failures)
 quit(1 if failures else 0)
