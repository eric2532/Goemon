extends SceneTree
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Progression=preload("res://scripts/forest/team_progression.gd")
var checks=0
var failures=0
func check(passed:bool,message:String):
 checks+=1
 if not passed:failures+=1;printerr("FAIL "+message)
func _initialize():call_deferred("run")
func run():
 var source=Pets.motions();var counts={};var progression=Progression.new()
 check(Pets.normalized_race("精灵族")=="精靈族" and Pets.normalized_race("精灵系")=="精靈族","Simplified/variant elf race labels unify")
 check(Pets.source_category({"pet_profile":{"fields":{"种族":"精灵族"}},"source_pet_data":{"profiles":[{"race":"野獸系"}]}},"灰熊厲害")=="精靈族","A numbered identity's own source race takes priority")
 check(Pets.source_category({"source_pet_data":{"profiles":[{"race":"精靈族"},{"race":"野獸系"}]}},"贊助")==Pets.UNKNOWN_RACE,"Ambiguous source races are not guessed from acquisition")
 for i in Pets.COUNT:
  var family:String=source.variants[i].get("category","Hounds"if i<21 else "Mantises"if i<41 else "Dragon lizards"if i<61 else "Bees")
  check(Pets.family(i)==family,"Original gameplay family retained: "+Pets.key(i))
  check(Pets.passive(i)==Pets.PASSIVES.get(family,{}),"Original passive retained: "+Pets.key(i))
  check(Pets.has_bee_dodge(i)==(family=="Bees"),"Bee dodge does not spread to the insect category")
  var key_=Pets.key(i);progression.award_pet_enemy(key_,80*10*9)
  var growth=progression.pet_growth(key_,1.0)
  check(is_equal_approx(progression.pet_health_bonus(key_),Pets.BASE_HEALTH*growth*(.16 if family=="Dragon lizards"else .08)),"HP growth preserved: "+key_)
  check(is_equal_approx(progression.pet_damage_bonus(key_),Pets.BASE_DAMAGE*growth*(.20 if family in ["Mantises","Bees"]else .10)),"Damage growth preserved: "+key_)
  if Pets.listed(i):
   var race=Pets.category(i);counts[race]=int(counts.get(race,0))+1
   check(race in Pets.RACES or race==Pets.UNKNOWN_RACE,"Every listed pet has one primary race")
 var categories=Pets.categories()
 check(categories.count("精靈族")==1 and "精灵族"not in categories and "精灵系"not in categories,"Exactly one elf filter")
 check("Hounds"not in categories and "Mantises"not in categories and "Dragon lizards"not in categories and "Bees"not in categories,"Original pets join the same race filters")
 check("灰熊厲害"in categories and "贊助"in categories,"Existing acquisition filters remain available")
 for key_ in ["puk2:788","original:3215","original:3216","joy-ex:52","joy-ex:960","joy-ex:965","puk3:206"]:
  check(Pets.category(Pets.skin(key_))=="精靈族","Previously scattered elf is discoverable: "+key_)
 print("PET_RACE_CATEGORY_COUNTS ",JSON.stringify(counts))
 print("PET_RACE_CATEGORIES_RESULT checks=",checks," failures=",failures," forms=",Pets.COUNT)
 quit(1 if failures else 0)
