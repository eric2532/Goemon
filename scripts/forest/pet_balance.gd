extends RefCounted

const Pets=preload("res://scripts/forest/pet_catalog.gd")
const SIZE_FIELD=["size","Size (%)",10.0,200.0,1.0]
const FIELDS=[
 ["hp","HP",1.0,100000.0,1.0],
 ["mana","MP",0.0,1030.0,1.0],
 ["attack_speed","Attack speed (%)",10.0,1100.0,.1],
 ["damage","Damage",0.0,100000.0,.1],
 ["defense","Defense",0.0,100000.0,.1],
]

static func defaults(key:String)->Dictionary:
 var family=Pets.family(Pets.skin(key))
 return {"size":100.0,"hp":Pets.BASE_HEALTH,"mana":Pets.BASE_MANA,"attack_speed":100.0,"damage":Pets.BASE_DAMAGE,"defense":0.0,
  "hp_per_level":Pets.BASE_HEALTH*(.16 if family=="Dragon lizards" else .08),"mana_per_level":3.0,
  "attack_speed_per_level":0.0,"damage_per_level":Pets.BASE_DAMAGE*(.20 if family in ["Mantises","Bees"] else .10),"defense_per_level":0.0}

static func sanitize(value:Variant)->Dictionary:
 var result={}
 if not value is Dictionary:return result
 for key in value:
  if not key is String or Pets.skin(key)<0 or not value[key] is Dictionary:continue
  var stats={}
  for row in [SIZE_FIELD]+FIELDS:
   for growth in ([false] if row==SIZE_FIELD else [false,true]):
    var field:String=row[0]+("_per_level" if growth else "")
    var amount:Variant=value[key].get(field)
    if (amount is float or amount is int) and is_finite(amount) and amount>=(0.0 if growth else row[2]) and amount<=row[3]:stats[field]=float(amount)
  if not stats.is_empty():result[key]=stats
 return result
