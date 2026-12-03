@static_unload
extends RefCounted
## Authored species proportions relative to Kaz, not atlas borders or attack effects.
const KAZ_HEIGHT=preload("res://scripts/character_proportions.gd").GOEMON_HEIGHT
const Roles=preload("res://scripts/forest/forest_enemy_roles.gd")
const COMPANION_SKINS=2560
const CAVE_SKINS=304
static var extra_profiles:Array=[]
static var world_profiles:Dictionary={}
const MANTIS_SCALE=.85
const BEE_SCALE=.8
# Reviewed standing bodies in source pixels, excluding weapons, shadows and aura.
const CHARACTER_BODY_PIXELS={
 "joy-ex:821":84,"original:2797":94,"ex:745":85,"joy:436":69,
 "joy:773":78,"joy:901":81,"ex:674":73,"ex:718":71,
 "ch1:412":52,"original:2759":94,"ch1:483":146,"v3:341":105,
 "ch1:71":89,"v3:464":106,"v3:521":106,"puk3:206":135,
 "ex:722":73,"original:2769":76,"original:2738":80,"ex:688":86,
 "puk2:33":113,"joy:863":103,"puk3:70":148,"puk3:71":148,
}
# Core body fits in source pixels; tails, scythes, antennae, snow and aura are not hurt regions.
const HOUND_BODY=Vector3(58,68,76)
const DRAGON_BODY=Vector3(62,55,80)
const BEE_BODY=Vector3(32,52,34)
const MANTIS_BODIES=[Vector3(46,92,48),Vector3(48,97,50),Vector3(46,92,48),Vector3(48,94,50),Vector3(46,92,48)]
const MANTIS_FITS=[0,1,2,3,4,1,1,1,0,0,0,1,0,0,0,0,1,2,3,4]
const HEIGHTS={
 "university_region":[.7,.7,1.,2.,1.8,1.1,1.1,1.1,.8,.6,.8,.85,1.2,.7,.7,.7,.8],
 "elsa_region":[1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.],
 "snow_region":[1.6,.85,1.0,1.0,.85,.8,1.1,1.9,1.9,.8,.7,1.05,.7,1.0,1.1,1.1,1.4,.85,1.,.8,.7],
 "shalena":[1.6,.85,1.0,1.0,.85,.8,1.1,1.9,1.9,.8,.7,1.05,.7,1.0,1.1,1.1],
 "falan_encounters":preload("res://assets/maps/falan/map_encounter_data.gd").HEIGHTS,
 "habaru":[2.0,2.1,.65,1.65,1.35],
 "venoa_route":[2.0,2.1,.65,1.65,1.35,.75],
 "zombie_cave":[1.15,1.0,1.0,.85],
 "pirate_cave":[1.1,.80,1.0],
 "forest_grave":[1.35,1.0,1.55,.75],
 "black_prayer":[1.1,1.15,1.15],
 "falken":[1.3,1.0,1.05],
 "cursed_maze":[.8,.6,2.1937499999999996,2.1937499999999996,2.1937499999999996],
 "beast_maze":[.6],
 "undersea":[1.4,1.05,1.05],
}
static func exploring(model:RefCounted)->bool:
 return not model.falan_area.is_empty() or model.terrain_detail in [model.FreyjaTerrain.ID,model.EastSurvivalTerrain.ID]
static func size_variant_scale(skin:int)->float:
 if skin<21 or skin>=82:return 1.0
 return 1.5 if (skin>=36 and skin<41) or (skin>=57 and skin<61) or skin>=77 else .9
static func world_sizes()->Dictionary:
 if world_profiles.is_empty():
  world_profiles=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/crossgate/pet_world_scales.json"))
 return world_profiles
static func form_key(root:String,data:Dictionary,skin:int)->String:
 var row:Dictionary=data.variants[skin]
 var family=root.trim_suffix("/").get_file()
 if family=="guard_pets":return str(row.get("key",""))
 var canonical=canonical_enemy(root,skin)
 if not canonical.is_empty():return str(canonical.key)
 # Enemy keys and IDs can refer to superseded or different archive artwork.
 # Only an explicit proved mapping may inherit an adjustable companion value.
 return str(world_sizes().get("enemy_forms",{}).get(family+":"+str(skin),""))
static func base_form(key:String)->String:
 var forms:Dictionary=world_sizes().get("forms",{});var seen={}
 while forms.get(key,{}).has("base_form"):
  assert(not seen.has(key),"Cyclic pet base form: "+key)
  if seen.has(key):return ""
  seen[key]=true;key=str(forms[key].base_form)
 return key
static func world_scale(key:String)->float:
 var value=float(world_sizes().get("forms",{}).get(base_form(key),{}).get("world_scale",1.0))
 assert(is_finite(value) and value>0.0,"Invalid pet world scale: "+key)
 return value if is_finite(value) and value>0.0 else 1.0
static func scaled_body(box:AABB,factor:float)->AABB:
 return AABB(box.position*factor,box.size*factor)
static func canonical_enemy(root:String,skin:int)->Dictionary:
 var family=root.trim_suffix("/").get_file()
 return world_sizes().get("canonical_enemies",{}).get(family+":"+str(skin),{})
static func enemy_role_scale()->float:
 return float(world_sizes().get("enemy_role_scale",1.0))
static func base_skin(skin:int)->int:
 var pets=load("res://scripts/forest/pet_catalog.gd")
 var base:int=pets.skin(base_form(pets.key(skin)))
 return base if base>=0 else skin
static func companion_scale(skin:int)->float:
 skin=base_skin(skin)
 if skin>=82:return float(extras()[skin-82].visual_scale)
 return (MANTIS_SCALE if skin>=21 and skin<41 else BEE_SCALE if skin>=61 else 1.0)*size_variant_scale(skin)
static func skin_for_form(key:String)->int:
 var pets=load("res://scripts/forest/pet_catalog.gd")
 var skin:int=pets.skin(key)
 if skin>=0:return skin
 for index in pets.motions().variants.size():
  if base_form(pets.key(index))==base_form(key):return index
 return -1
static func canonical_enemy_scale(row:Dictionary)->float:
 var skin=skin_for_form(row.key)
 assert(skin>=0,"Missing canonical companion form: "+row.key)
 return float(row.pet_pixel_size)*Roles.HOUND_SCALE*companion_scale(skin)/float(row.enemy_pixel_size)*world_scale(row.key)
static func origin_offsets(root:String,data:Dictionary)->PackedVector3Array:
 var result=PackedVector3Array();result.resize(COMPANION_SKINS)
 for skin in data.variants.size():
  var row=canonical_enemy(root,skin)
  if not row.is_empty():result[skin]=Vector3(row.origin_delta[0],row.origin_delta[1],1.0)
 return result
static func scales(root:String,data:Dictionary,apply_world_scale:bool=true)->PackedFloat32Array:
 var result=PackedFloat32Array();result.resize(COMPANION_SKINS);result.fill(1.0)
 var family=root.trim_suffix("/").get_file()
 if family=="guard_pets":
  for skin in COMPANION_SKINS:result[skin]=companion_scale(skin)
 if HEIGHTS.has(family):
  assert(HEIGHTS[family].size()==data.variants.size())
  for skin in data.variants.size():result[skin]=KAZ_HEIGHT*HEIGHTS[family][skin]/float(data.variants[skin].standing_height)
 elif family=="east_region":
  assert(data.variant_heights.size()==data.variants.size() and data.variants.size()<=CAVE_SKINS)
  for skin in data.variants.size():result[skin]=KAZ_HEIGHT*float(data.variant_heights[skin])/float(data.variants[skin].standing_height)
 if apply_world_scale:
  for skin in data.variants.size():
   var canonical=canonical_enemy(root,skin)
   if not canonical.is_empty():result[skin]=canonical_enemy_scale(canonical)
   else:result[skin]*=world_scale(form_key(root,data,skin))
 return result
static func companion_body(skin:int)->AABB:
 assert(skin>=0 and skin<COMPANION_SKINS)
 var base=base_skin(skin)
 if base!=skin:return companion_body(base)
 var factor=world_scale(load("res://scripts/forest/pet_catalog.gd").key(skin))
 if skin>=82:
  var row:Array=extras()[skin-82].body
  var low=Vector3(row[0],row[1],row[2])
  return scaled_body(AABB(low,Vector3(row[3],row[4],row[5])-low),factor)
 var size_=HOUND_BODY
 if skin==19:size_=Vector3(80,92,100)
 elif skin==20:size_=Vector3(78,82,86)
 elif skin>=61:size_=BEE_BODY*BEE_SCALE
 elif skin>=41:size_=DRAGON_BODY
 elif skin>=21:size_=MANTIS_BODIES[MANTIS_FITS[skin-21]]*MANTIS_SCALE
 size_*=Roles.HOUND_PIXEL_SIZE*Roles.HOUND_SCALE
 var hover=24*Roles.HOUND_PIXEL_SIZE*Roles.HOUND_SCALE*BEE_SCALE if skin>=61 else 0.0
 factor*=size_variant_scale(skin)
 return AABB(Vector3(-size_.x*.5,hover,-size_.z*.5)*factor,size_*factor)
static func extras()->Array:
 if extra_profiles.is_empty():
  extra_profiles=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/crossgate/companions/catalog.json")).profiles
  var variants:Array=load("res://scripts/forest/pet_catalog.gd").motions().variants
  for skin in range(82,COMPANION_SKINS):
   var key:String=base_form(variants[skin].key)
   if not CHARACTER_BODY_PIXELS.has(key):continue
   var profile:Dictionary=extra_profiles[skin-82]
   var scale_=KAZ_HEIGHT/(CHARACTER_BODY_PIXELS[key]*Roles.HOUND_PIXEL_SIZE*Roles.HOUND_SCALE)
   var factor=scale_/float(profile.visual_scale)
   for axis in 6:profile.body[axis]*=factor
   profile.body[4]=profile.body[1]+KAZ_HEIGHT
   profile.visual_scale=scale_
 return extra_profiles
static func body(source:Script,skin:int)->AABB:
 var family:String=source.ROOT.trim_suffix("/").get_file()
 var canonical=canonical_enemy(source.ROOT,skin)
 if not canonical.is_empty():
  return companion_body(skin_for_form(canonical.key))
 if family=="east_region":
  var original:Variant=source.motions().variant_sources[skin]
  if original!=null:
   var owners={"falan_encounters":"falan_frontier","forest_grave":"grave","habaru":"habaru","venoa_route":"venoa_route","shalena":"shalena","snow_region":"snow_region","sokia_region":"sokia_region","university_region":"university_region","elsa_region":"elsa_region","cursed_maze":"cursed_maze","beast_maze":"beast_maze"}
   assert(owners.has(original.bank),"Retain the approved source body owner for copied East frames")
   return body(load("res://scripts/forest/crowd/"+owners[original.bank]+"_sprites.gd"),int(original.skin))
 var box:AABB=source.BODY
 match family:
  "falan_encounters","shalena","snow_region":
   if source.tree(skin):box=source.TREE_BODY
  "habaru","venoa_route":
   box=source.CHAMBER_BODY if skin<2 else source.SLIME_BODY if skin==2 else source.VENOA_BOSS_BODY if skin==3 else source.BODY
  "forest_grave":
   if skin==2:box=source.FINAL_BODY
  "cursed_maze":
   # These guardian boxes are already fitted world bounds from the shared companion bank.
   if skin>=2:return companion_body(load("res://scripts/forest/pet_catalog.gd").skin(source.KEYS[skin]))
  "black_prayer":
   if skin>0:box=source.ESCORT_BODY
  "undersea":
   if skin==0:box=source.BOSS_BODY
 var scale_=scales(source.ROOT,source.motions(),false)[skin]
 box=AABB(box.position*scale_,box.size*scale_)
 if HEIGHTS.has(family):box.size.y=KAZ_HEIGHT*HEIGHTS[family][skin]
 elif family=="east_region":box.size.y=KAZ_HEIGHT*float(source.motions().variant_heights[skin])
 elif family=="sokia_region" and source.motions().variants[skin].has("height"):
  box.size.y=KAZ_HEIGHT*float(source.motions().variants[skin].height)
 return scaled_body(box,world_scale(form_key(source.ROOT,source.motions(),skin)))
static func offset(kind:int,skin:int)->int:
 return (skin+(COMPANION_SKINS if kind==Roles.SLIME else COMPANION_SKINS+CAVE_SKINS if kind==Roles.CAVE_BEAR else 0))*7
static func geometry(cave:Script,world_sizes:bool=true,enemy_scale:float=1.0)->PackedFloat32Array:
 var rows=PackedFloat32Array()
 for kind in [Roles.GATEKEEPER_HOUND,Roles.SLIME,Roles.CAVE_BEAR]:
  var source:Script=load("res://scripts/forest/crowd/habaru_sprites.gd") if kind==Roles.CAVE_BEAR else cave if kind==Roles.SLIME else null
  # Visual/body review must not change the existing native attack range.
  var factors=scales(source.ROOT,source.motions(),false) if source!=null else PackedFloat32Array()
  for skin in (COMPANION_SKINS if kind==Roles.GATEKEEPER_HOUND else CAVE_SKINS if kind==Roles.SLIME else 5):
   var box:AABB
   var factor=1.0
   if kind==Roles.GATEKEEPER_HOUND:
    box=companion_body(skin);factor=companion_scale(skin)
   elif source!=null and (world_sizes or not canonical_enemy(source.ROOT,mini(skin,source.motions().variants.size()-1)).is_empty()):
    var fitted=mini(skin,source.motions().variants.size()-1)
    box=body(source,fitted)
    if world_sizes:factor=factors[fitted]
   else:box=source.BODY if kind==Roles.CAVE_BEAR else AABB(Vector3(-.84,0,-.84)*Roles.SLIME_SCALE,Vector3(1.68,1.8,1.68)*Roles.SLIME_SCALE)
   if kind==Roles.SLIME:
    var body_scale=enemy_role_scale() if source!=null and not canonical_enemy(source.ROOT,mini(skin,source.motions().variants.size()-1)).is_empty() else enemy_scale
    box=AABB(box.position*body_scale,box.size*body_scale)
    factor*=enemy_scale
   for point in [box.position,box.end]:rows.append_array(PackedFloat32Array([point.x,point.y,point.z]))
   rows.append(factor)
 return rows
static func bounds(rows:PackedFloat32Array,kind:int,skin:int)->AABB:
 var at=offset(kind,skin)
 var low=Vector3(rows[at],rows[at+1],rows[at+2])
 return AABB(low,Vector3(rows[at+3],rows[at+4],rows[at+5])-low)
