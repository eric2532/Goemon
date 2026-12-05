extends "res://tests/forest-shrine/balance_lab_test.gd"

const Pets=preload("res://scripts/forest/pet_catalog.gd")
const PetBalance=preload("res://scripts/forest/pet_balance.gd")

func edit_pet(panel:Control,key:String,amount:String):
 var field:LineEdit=panel.fields.find_child(key,true,false)
 expect(field!=null,"Pet editor exposes "+key)
 if field!=null:field.text=amount;field.text_submitted.emit(amount)

func run():
 root.size=Vector2i(1280,800)
 var title=Title.instantiate();title.settings_path=preferences;title.balance_lab_path=store
 root.add_child(title);current_scene=title
 for i in 3:await process_frame
 title.show_balance_lab()
 var editor=title.find_child("BalanceLab",true,false)
 expect(editor!=null,"Balance Lab opens with Pets tab")
 if editor==null:quit(1);return
 editor.change_category(UI.PETS_TAB)
 var panel=editor.pets_panel
 var first=Pets.key(0);var second=Pets.key(21)
 panel.selected=first;panel.target_slot=0;panel.assign_selected();panel.select_slot(0)
 expect(title.settings.forest_pet_loadout[0]==first and panel.selected==first,"Assign and edit in the same page")
 var base={"hp":80,"mana":15,"attack_speed":50,"damage":20,"defense":100}
 var gain={"hp_per_level":10,"mana_per_level":2,"attack_speed_per_level":5,"damage_per_level":3,"defense_per_level":20}
 for key in base:edit_pet(panel,key,str(base[key]))
 for key in gain:edit_pet(panel,key,str(gain[key]))
 expect(title.settings.forest_pet_balance[first].size()==10,"All five base stats and level gains save automatically")
 edit_pet(panel,"size","125")
 var size_input:LineEdit=panel.fields.find_child("size",true,false)
 expect(panel.fields.find_child("size_per_level",true,false)==null,"Size has no level growth field")
 size_input.get_parent().get_child(size_input.get_index()+2).pressed.emit()
 expect(not title.settings.forest_pet_balance[first].has("size") and title.settings.forest_pet_balance[first].size()==10 and size_input.text=="100.0","Size Reset restores original size and preserves other pet stats")
 edit_pet(panel,"size","150")
 for invalid_size in ["0","-10","201","nan","inf"]:edit_pet(panel,"size",invalid_size)
 expect(title.settings.forest_pet_balance[first]["size"]==150,"Invalid sizes retain the saved percentage")
 edit_pet(panel,"hp","nan")
 expect(title.settings.forest_pet_balance[first].hp==80,"Invalid text retains the saved value")
 panel.selected=second;panel.target_slot=1;panel.assign_selected();panel.select_slot(1)
 expect(panel.selected==second and not title.settings.forest_pet_balance.has(second),"Another assigned pet keeps its own defaults")
 panel.search.text=second;panel.refresh_entries()
 expect(panel.entries.item_count==1,"Find pets by stable source ID")
 panel.select_slot(0)
 expect(panel.fields.find_child("hp",true,false).text=="80.0","Assigned-slot shortcut opens saved stats despite browser filter")
 var saved=ConfigFile.new();expect(saved.load(preferences)==OK,"Pet defaults are persisted to the normal preference file")
 var reopened=Title.instantiate();reopened.settings_path=preferences;reopened.balance_lab_path=store;root.add_child(reopened)
 for i in 3:await process_frame
 expect(reopened.settings.forest_pet_balance.get(first,{})==title.settings.forest_pet_balance[first] and reopened.settings.forest_pet_loadout==title.settings.forest_pet_loadout,"Reopening loads the assigned pack and per-pet defaults")
 reopened.queue_free()
 var p=Data.Team.new();p.pet_defaults=title.settings.forest_pet_balance
 expect(p.pet_size(first)==1.5 and p.pet_size(second)==1.0,"Size is saved by exact pet identity with an original-size fallback")
 expect(p.pet_health_bonus(first)==-70 and p.pet_mana_bonus(first)==-35 and p.pet_damage_multiplier(first)==.4 and p.pet_attack_speed(first)==.5 and p.pet_defense(first)==100,"Lower starting stats and defense reach shared progression")
 expect(p.award_pet_enemy(first,160)==1,"Pet levels up through real XP")
 expect(p.pet_health_bonus(first)==-60 and p.pet_mana_bonus(first)==-33 and is_equal_approx(p.pet_damage_multiplier(first),.46) and p.pet_attack_speed(first)==.55 and p.pet_defense(first)==120,"All five configured gains apply on level-up")
 expect(p.pet_health_bonus(second)==0 and p.pet_defense(second)==0,"Growth remains isolated by pet identity")
 expect(p.pet_size(first)==1.5,"Level gains do not change configured size")
 edit_pet(panel,"hp_per_level","")
 expect(not title.settings.forest_pet_balance[first].has("hp_per_level"),"Clearing a gain restores the original growth curve")
 edit_pet(panel,"hp_per_level","10")
 var invalid=PetBalance.sanitize({first:{"hp":0,"damage":-1,"mana":INF,"defense":5,"unknown":4},"missing":{"hp":10}})
 expect(invalid=={first:{"defense":5.0}},"Persisted data rejects unknown pets, fields, nonfinite and out-of-range values")
 for amount in [0,-1,201,INF,NAN]:expect(PetBalance.sanitize({first:{"size":amount}}).is_empty(),"Saved size rejects invalid amount: "+str(amount))
 expect(PetBalance.sanitize({first:{"size":10,"size_per_level":5},second:{"size":200}})=={first:{"size":10.0},second:{"size":200.0}},"Size accepts both limits and ignores level growth")
 panel.search.clear();panel.refresh_entries();panel.select_slot(0)
 await screenshot("pets-editor.png")
 editor.play(false)
 var game=await next_scene(title)
 expect(game!=null,"Play draft starts with the assigned pack")
 if game!=null:
  game.set_process(false);game.set_physics_process(false)
  var army=game.army_runtime;game.model.team_progression.cards_enabled=false
  army.queue_hounds()
  for i in 180:
   army.integration_tick(1.0/60)
   if army.pending_hounds.is_empty():break
  var handle:int=army.handles.get(army.HOUND_ID,0)
  expect(handle!=0,"Assigned pet summons through native army")
  if handle!=0:
   paused=true
   expect(is_equal_approx(army.unit_state(handle).body_scale,1.5),"Native pet receives the configured size")
   var other:int=army.handles.get(army.HOUND_ID-21,0)
   expect(other!=0 and army.unit_state(other).body_scale==1.0,"The other summoned pet retains original size")
   var profile=army.pet_stats(0)
   expect(profile.max_hp==80 and profile.max_mana==15 and profile.damage==20 and profile.attack_speed==.5 and profile.defense==100,"Native pet and Equipment profile use the saved base stats")
   army.flush_presentation();await process_frame
   await screenshot("pets-size-150.png")
   game.model.team_progression.pet_defaults[first]["size"]=50.0
   army.apply_pet_growth(handle,first,false)
   expect(is_equal_approx(army.unit_state(handle).body_scale,.5),"Shrinking updates the native body from its original proportions")
   army.flush_presentation();await process_frame
   expect(is_equal_approx(army.latest.body_scales[army.latest.handles.find(handle)],.5),"The render snapshot refreshes immediately after a size change")
   await screenshot("pets-size-50.png")
   game.model.team_progression.pet_defaults[first]["size"]=150.0
   army.apply_pet_growth(handle,first,false)
   var before:float=army.unit_state(handle).hp
   army.apply_hit(handle,{"amount":20.0})
   expect(is_equal_approx(before-army.unit_state(handle).hp,10.0),"100 defense halves actual native incoming damage")
   game.model.team_progression.award_pet_enemy(first,160);army.apply_pet_growth(handle,first,true)
   profile=army.pet_stats(0)
   expect(profile.max_hp==90 and profile.max_mana==17 and profile.damage==23 and profile.attack_speed==.55 and profile.defense==120,"Live native pet receives all five level gains")
   for i in 100:army.apply_pet_growth(handle,first,false)
   expect(army.unit_state(handle).max_hp==90,"Repeated application does not stack defaults")
   expect(is_equal_approx(army.unit_state(handle).body_scale,1.5),"Repeated stat updates do not compound size")
   army.recall_pet(0);army.queue_hounds()
   for i in 180:
    army.integration_tick(1.0/60)
    if army.pending_hounds.is_empty():break
   expect(army.pet_stats(0).max_hp==90 and army.pet_stats(0).defense==120,"Recall and resummon preserve pet level and defaults")
   handle=army.handles.get(army.HOUND_ID,0)
   expect(handle!=0 and is_equal_approx(army.unit_state(handle).body_scale,1.5),"Recall and resummon restore size without compounding")
  paused=false
  game.queue_free();await process_frame
 DirAccess.remove_absolute(preferences);DirAccess.remove_absolute(store)
 print("BALANCE_LAB_PETS_RESULT: ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
