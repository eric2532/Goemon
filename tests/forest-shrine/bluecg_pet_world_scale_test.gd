extends SceneTree
const Dimensions=preload("res://scripts/forest/crowd/pet_dimensions.gd")
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Enemy=preload("res://scripts/forest/crowd/zombie_sprites.gd")
const Hound=preload("res://scripts/forest/crowd/hound_sprites.gd")
var checks=0
var failures=0
const BANK_SCRIPTS={"beast_maze":"beast_maze","black_prayer":"ruby_boss","cursed_maze":"cursed_maze","east_region":"east_region","elsa_region":"elsa_region","falan_encounters":"falan_frontier","falken":"falken","forest_grave":"grave","habaru":"habaru","pirate_cave":"captain","shalena":"shalena","snow_region":"snow_region","sokia_region":"sokia_region","undersea":"undersea","university_region":"university_region","venoa_route":"venoa_route","zombie_cave":"zombie"}
const CANDIDATE="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/canonical-enemy-candidate.json"

func _initialize():run.call_deferred()
func check(ok:bool,message:String):
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",message)

func run():
 var original=Dimensions.world_sizes()
 var candidate_sha=""
 if "--candidate" in OS.get_cmdline_user_args():
  var raw=FileAccess.get_file_as_string(CANDIDATE);candidate_sha=raw.sha256_text()
  original=JSON.parse_string(raw);Dimensions.world_profiles=original
 check(original.forms.keys().all(func(key):return is_finite(Dimensions.world_scale(key)) and Dimensions.world_scale(key)>0.0),"Every art form has one valid adjustable world value")
 var keys=["original:2812","original:2818","original:2876"]
 check(keys.all(func(key):return Dimensions.world_scale(key)==1.0),"The user-preserved small/medium/large review values remain unchanged")
 var skins=keys.map(func(key):return Pets.skin(key))
 var baseline=Dimensions.scales(Pets.ROOT,Pets.motions())
 var companion_origins=Dimensions.origin_offsets(Pets.ROOT,Pets.motions())
 var encoded_profiles=Hound.profile_texture(baseline,companion_origins).get_image()
 check(encoded_profiles.get_width()==Pets.COUNT and encoded_profiles.get_height()==1 and encoded_profiles.get_format()==Image.FORMAT_RGBAF,"Full roster uses one exact RGBAF setup table")
 for skin in Pets.COUNT:
  var pixel=encoded_profiles.get_pixel(skin,0)
  check(is_equal_approx(pixel.r,baseline[skin]) and Vector3(pixel.g,pixel.b,pixel.a)==companion_origins[skin],"RGBAF profile preserves the full roster scale/origin tuple")
 var pet_rows=FileAccess.get_file_as_bytes(Pets.ROOT+"frames.bin")
 var pet_geometry=Dimensions.geometry(Enemy,true)
 var pet_geometries=[Dimensions.geometry(Enemy,false),pet_geometry]
 var EffectModel=preload("res://scripts/forest/pet_skill_model.gd")
 var base_effect=EffectModel.new();var alias_effect=EffectModel.new();root.add_child(base_effect);root.add_child(alias_effect)
 for alias_key in original.forms:
  if not original.forms[alias_key].has("base_form"):continue
  var alias_skin=Pets.skin(alias_key)
  if alias_skin<0:continue
  var base_skin=Dimensions.skin_for_form(original.forms[alias_key].base_form)
  check(base_skin>=0 and not original.forms[alias_key].has("world_scale"),"Shared-art pet number has one authoritative base value: "+alias_key)
  if base_skin<0:continue
  var base_density=pet_rows.decode_float(base_skin*6*8*16+12)*Dimensions.Roles.HOUND_SCALE*baseline[base_skin]
  var alias_density=pet_rows.decode_float(alias_skin*6*8*16+12)*Dimensions.Roles.HOUND_SCALE*baseline[alias_skin]
  check(is_equal_approx(alias_density,base_density),"Shared-art pet numbers have identical prepared shader density")
  for geometry_mode in pet_geometries:
   check(Dimensions.bounds(geometry_mode,19,alias_skin).is_equal_approx(Dimensions.bounds(geometry_mode,19,base_skin)),"Shared-art body is identical across native world-size modes")
  base_effect.bounds=Dimensions.companion_body(base_skin);alias_effect.bounds=Dimensions.companion_body(alias_skin)
  check(alias_effect.qi_blast_chest().is_equal_approx(base_effect.qi_blast_chest()) and alias_effect.qi_blast_height()==base_effect.qi_blast_height(),"Shared-art effects use the same native body anchor")
  check(pet_geometry[Dimensions.offset(19,alias_skin)+6]==pet_geometry[Dimensions.offset(19,base_skin)+6],"Shared-art pet numbers inherit the unchanged base attack factor")
 base_effect.queue_free();alias_effect.queue_free()
 var boxes=skins.map(func(skin):return Dimensions.companion_body(skin))
 var enemy_scale=Dimensions.scales(Enemy.ROOT,Enemy.motions())
 var enemy_box=Dimensions.body(Enemy,3)
 var geometry=Dimensions.geometry(Enemy,true)
 Dimensions.world_profiles=original.duplicate(true)
 Dimensions.world_profiles.forms["test:tarot#pet-1"]={"base_form":keys[0]}
 Dimensions.world_profiles.forms["test:tarot#pet-2"]={"base_form":keys[0]}
 for key in keys:Dimensions.world_profiles.forms[key].world_scale=1.25
 check(Dimensions.world_scale("test:tarot#pet-1")==1.25 and Dimensions.world_scale("test:tarot#pet-2")==1.25,"Distinct pet IDs with identical source art share one adjustable base form")
 var changed=Dimensions.scales(Pets.ROOT,Pets.motions())
 var next_geometry=Dimensions.geometry(Enemy,true)
 for i in skins.size():
  var skin:int=skins[i]
  check(is_equal_approx(changed[skin],baseline[skin]*1.25),"One form value scales the prepared renderer: "+keys[i])
  var expected=Dimensions.scaled_body(boxes[i],1.25)
  check(Dimensions.companion_body(skin).is_equal_approx(expected),"The body and original foot/hover origin share the form value")
  check(Dimensions.bounds(next_geometry,19,skin).is_equal_approx(expected),"The native collision body shares the form value")
 for offset in range(6,geometry.size(),7):
  check(is_equal_approx(geometry[offset],next_geometry[offset]),"Review scale preserves native range/stride factor")
 var model=load("res://scripts/forest/forest_model.gd").new()
 for mode in ["explore","survival","arena"]:
  model.falan_area="east_gate" if mode=="explore" else ""
  model.terrain_detail=model.EastSurvivalTerrain.ID if mode=="survival" else ""
  check(Dimensions.scales(Pets.ROOT,Pets.motions())==changed,"Every gameplay mode shares one per-form companion scale: "+mode)
 check(Dimensions.form_key(Enemy.ROOT,Enemy.motions(),3)==keys[1],"An unambiguous enemy uses its matching pet form")
 check(is_equal_approx(Dimensions.scales(Enemy.ROOT,Enemy.motions())[3],enemy_scale[3]*1.25),"The same form adjustment reaches the existing enemy renderer")
 check(Dimensions.body(Enemy,3).is_equal_approx(Dimensions.scaled_body(enemy_box,1.25)),"The same form adjustment reaches the existing enemy body")
 check(Dimensions.form_key("res://fake/",{"variants":[{"id":101930}]},0).is_empty(),"A shared sprite ID cannot silently select one of several boss appearances")
 Dimensions.world_profiles=original
 var banks={};var before_ranges={};var canonical_profiles={}
 for name in BANK_SCRIPTS:
  banks[name]=load("res://scripts/forest/crowd/"+BANK_SCRIPTS[name]+"_sprites.gd")
  Dimensions.world_profiles=original.duplicate(true);Dimensions.world_profiles.canonical_enemies={}
  before_ranges[name]=[Dimensions.geometry(banks[name],false,Dimensions.Roles.MAP_ENEMY_SCALE),Dimensions.geometry(banks[name],true,Dimensions.Roles.MAP_ENEMY_SCALE)]
 Dimensions.world_profiles=original
 for mismatch in [["black_prayer",0,"original:2769"],["forest_grave",3,"original:2841"],["venoa_route",0,"original:2759"]]:
  var source:Script=banks[mismatch[0]];var enemy_skin=int(mismatch[1]);var pet_key:String=mismatch[2]
  var old_scale=Dimensions.scales(source.ROOT,source.motions())[enemy_skin]
  var old_body=Dimensions.body(source,enemy_skin)
  Dimensions.world_profiles=original.duplicate(true)
  Dimensions.world_profiles.forms[pet_key].world_scale=Dimensions.world_scale(pet_key)*1.75
  check(Dimensions.form_key(source.ROOT,source.motions(),enemy_skin).is_empty(),"Different source-art enemy cannot inherit a pet value by ID: "+str(mismatch))
  check(Dimensions.scales(source.ROOT,source.motions())[enemy_skin]==old_scale and Dimensions.body(source,enemy_skin)==old_body,"Nonunit pet adjustment preserves the unproved enemy's existing fit")
  Dimensions.world_profiles=original
 Dimensions.world_profiles=original.duplicate(true)
 Dimensions.world_profiles.forms["puk2:62"]={"world_scale":1.75}
 check(Dimensions.form_key("res://assets/characters/crossgate/unproved_enemy/",{"variants":[{"key":"puk2:62","id":110392}]},0).is_empty(),"An enemy source key without same-form proof cannot inherit a companion scale")
 Dimensions.world_profiles=original
 for name in BANK_SCRIPTS:
  canonical_profiles[name]=Hound.profile_texture(Dimensions.scales(banks[name].ROOT,banks[name].motions()),Dimensions.origin_offsets(banks[name].ROOT,banks[name].motions())).get_image()
  for use_world in [false,true]:
   var after_rows=Dimensions.geometry(banks[name],use_world,Dimensions.Roles.MAP_ENEMY_SCALE)
   for offset in range(6,after_rows.size(),7):
    check(is_equal_approx(before_ranges[name][1 if use_world else 0][offset],after_rows[offset]),"Canonical base preserves the previous native range/stride in every mode: "+name)
 for role_scale in [1.0,Dimensions.Roles.MAP_ENEMY_SCALE]:
  Dimensions.world_profiles=original.duplicate(true);Dimensions.world_profiles.enemy_role_scale=role_scale
  for mapping in original.canonical_enemies:
   var parts=mapping.split(":");var source:Script=banks[parts[0]];var enemy_skin=int(parts[1]);var form:Dictionary=original.canonical_enemies[mapping]
   var pet_skin=Dimensions.skin_for_form(form.key)
   var pet_density=float(form.pet_pixel_size)*Dimensions.Roles.HOUND_SCALE*baseline[pet_skin]
   var actual=float(form.enemy_pixel_size)*Dimensions.scales(source.ROOT,source.motions())[enemy_skin]
   check(is_equal_approx(actual,pet_density),"Exact source pixels share the companion base density: "+mapping)
   check(Dimensions.body(source,enemy_skin).is_equal_approx(Dimensions.companion_body(pet_skin)),"Exact same form shares its fitted base body: "+mapping)
   check(Dimensions.origin_offsets(source.ROOT,source.motions())[enemy_skin]==Vector3(form.origin_delta[0],form.origin_delta[1],1),"The proved source anchor correction reaches the shader")
   var pixel:Color=canonical_profiles[parts[0]].get_pixel(enemy_skin,0)
   check(is_equal_approx(pixel.r,Dimensions.scales(source.ROOT,source.motions())[enemy_skin]) and Vector3(pixel.g,pixel.b,pixel.a)==Vector3(form.origin_delta[0],form.origin_delta[1],1),"RGBAF table preserves canonical source scale/anchor/flag")
   var native_rows=Dimensions.geometry(source,true,Dimensions.Roles.MAP_ENEMY_SCALE)
   check(Dimensions.bounds(native_rows,20,enemy_skin).is_equal_approx(Dimensions.scaled_body(Dimensions.companion_body(pet_skin),role_scale)),"Native body follows the reviewed enemy role policy")
   var unadjusted=native_rows
   Dimensions.world_profiles.enemy_role_scale=1.0 if role_scale!=1.0 else Dimensions.Roles.MAP_ENEMY_SCALE
   var adjusted=Dimensions.geometry(source,true,Dimensions.Roles.MAP_ENEMY_SCALE)
   check(is_equal_approx(unadjusted[Dimensions.offset(20,enemy_skin)+6],adjusted[Dimensions.offset(20,enemy_skin)+6]),"Enemy role review preserves the previous native reach")
   check(Dimensions.bounds(unadjusted,21,4).is_equal_approx(Dimensions.bounds(adjusted,21,4)),"The enemy role choice does not resize summoned bears")
   Dimensions.world_profiles.enemy_role_scale=role_scale
 Dimensions.world_profiles=original
 check(Dimensions.scales(Pets.ROOT,Pets.motions())==baseline,"Restoring review data restores every current size")
 check(FileAccess.get_file_as_string("res://export_presets.cfg").count("assets/characters/crossgate/pet_world_scales.json")==6,"All six export presets include the runtime scale registry")
 print("BLUECG_PET_WORLD_SCALE_RESULT checks=",checks," failures=",failures)
 if "--candidate" in OS.get_cmdline_user_args():
  var report=FileAccess.open(CANDIDATE.get_base_dir()+"/canonical-enemy-preflight.json",FileAccess.WRITE)
  report.store_string(JSON.stringify({"checks":checks,"failures":failures,"candidate_sha256":candidate_sha,"native_range_stride_preserved":true,"pet_world_scales_preserved":true},"  "))
 quit(1 if failures else 0)
