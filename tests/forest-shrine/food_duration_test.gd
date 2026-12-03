extends "res://tests/forest-shrine/east_gate_survival_progression_test.gd"
func _initialize():
 create_timer(240,true,false,true).timeout.connect(func():printerr("FOOD_DURATION_TIMEOUT");quit(1))
 run.call_deferred()
func run():
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/food-duration-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false;game.equipment_hub.enter_map()
 for i in 4:await physics_frame
 game.set_physics_process(false);game.player.set_physics_process(false);game.set_process(false);game.exploration_loot.set_process(false)
 var p=game.player;var loot=game.exploration_loot;var state=game.model.team_progression;var army=game.army_runtime
 var summon=InputEventKey.new();summon.physical_keycode=KEY_P;summon.pressed=true;game._input(summon);army.import_arrivals();army.import_hounds();army.import_hounds()
 var native_pets=0
 for key in game.settings.forest_pet_loadout:
  if army.handles.has(army.HOUND_ID-game.model.waves.Pets.skin(key)):native_pets+=1
 check(native_pets==game.settings.forest_pet_loadout.size()and native_pets>0,"Duration test uses the full summoned native pet party")
 army.recall_hounds();Loot.Nutrition.reward(game,"pet-melon");army.queue_hounds();army.import_hounds();army.import_hounds()
 var boosted=true
 for key in game.settings.forest_pet_loadout:
  var skin=game.model.waves.Pets.skin(key);var handle=army.handles[army.HOUND_ID-skin];var live=army.unit_state(handle)
  boosted=boosted and is_equal_approx(live.max_mana,army.pet_stats(skin).max_mana)
  check(army.native.set_pet_mana(handle,live.max_mana),"Prepare a pet with full food-boosted mana")
 check(boosted,"Pets summoned after eating receive their active food bonus")
 army.recall_hounds();p.tick_food_buffs(20.01);army.queue_hounds();army.import_hounds();army.import_hounds()
 var capped=true
 for key in game.settings.forest_pet_loadout:
  var skin=game.model.waves.Pets.skin(key);var live=army.unit_state(army.handles[army.HOUND_ID-skin])
  capped=capped and is_equal_approx(live.max_mana,army.pet_stats(skin).max_mana)and live.mana<=live.max_mana
 check(capped,"Food expiring while pets are recalled restores mana within their current cap")
 for id in Loot.Nutrition.ITEMS:
  var item:Dictionary=Loot.Nutrition.ITEMS[id]
  var timed=item.has("stat")or item.has("pet_stat")
  var before_hp:float=p.max_hp
  loot.clear();loot.spawn_food(Loot.FOODS.size()+Loot.Nutrition.ITEMS.keys().find(id),p.position)
  loot._process(.01);loot._process(Loot.CONSUME_TIME)
  check(not loot.slots[0].active and loot.food_text.text.ends_with("20 sec"if timed else "Instant"),"Normal pickup reports the correct lifetime: "+id)
  check(not state.food_effects.is_empty()if timed else state.food_effects.is_empty(),"Only ongoing bonuses start a timer: "+id)
  var level=state.level;var pet_levels=state.pet_food_levels.duplicate()
  p.tick_food_buffs(19.9)
  if timed:check(state.food_effects.values().all(func(effect):return effect.left>0),"Bonus remains just before twenty seconds: "+id)
  p.tick_food_buffs(.11)
  check(state.food_effects.is_empty()and state.food_ranks.values().all(func(rank):return rank==0),"Ongoing player/pet bonus expires at twenty seconds: "+id)
  if item.has("pet_stat"):check(game.settings.forest_pet_loadout.all(func(key):return state.pet_food_ranks.get(key,{}).get(item.pet_stat,0)==0),"Expired food removes the bonus from every selected pet: "+id)
  check(state.level==level and state.pet_food_levels==pet_levels,"Expiry retains earned character/pet levels: "+id)
  if item.get("stat","")=="vitality":check(is_equal_approx(p.max_hp,before_hp)and p.hp<=p.max_hp,"Expired vitality restores and clamps player health")
  for key in game.settings.forest_pet_loadout:
   var skin=game.model.waves.Pets.skin(key);var handle=army.handles.get(army.HOUND_ID-skin,0)
   if handle==0:continue
   var expected=army.pet_stats(skin);var live=army.unit_state(handle)
   check(is_equal_approx(live.max_hp,expected.max_hp)and is_equal_approx(live.max_mana,expected.max_mana)and live.hp<=live.max_hp and live.mana<=live.max_mana,"Native pet growth and caps match after food expiry: "+id+" / "+key)
 loot.eat(Loot.OYAKODON)
 var ticket=p.attack_chain.make_ticket("kazi_combo")
 p.tick_food_buffs(19.9)
 check(state.skill_food_stacks==1 and ticket.skill_size>1.,"親子丼 skill growth lasts until twenty seconds")
 p.tick_food_buffs(.11);loot.sync_buffs()
 check(state.skill_food_stacks==0 and state.skill_food_multiplier()==1. and ticket.skill_size>1.,"Skill growth expires without changing an already-started cast snapshot")
 check(not loot.buff_tiles[Loot.BUFF_FOODS.find(Loot.OYAKODON)].visible,"Expired skill food removes its HUD icon")
 game.model.waves.spawn_clock=2.;loot.eat(Loot.MELON_BREAD);loot.eat(Loot.MELON_BREAD)
 p.tick_food_buffs(19.9)
 check(game.model.waves.swarm_active and game.model.waves.spawn_clock==10.,"Melon bread refreshes twenty-second attraction without multiplying the spawn clock twice")
 p.tick_food_buffs(.11)
 check(not game.model.waves.swarm_active and game.model.waves.spawn_clock==2.,"Melon-bread attraction expires and restores the ordinary spawn interval")
 Loot.Nutrition.reward(game,"power-steak");p.tick_food_buffs(10.);Loot.Nutrition.reward(game,"power-steak")
 p.tick_food_buffs(19.9)
 check(state.food_ranks.attack==2,"Another serving refreshes the same food's twenty-second timer")
 p.tick_food_buffs(.11)
 check(not state.food_ranks.has("attack"),"Refreshed food clears all of its stacks when it expires")
 Loot.Nutrition.reward(game,"power-steak");game.show_equipment_hub(true)
 var left:float=state.food_effects["stat:attack"].left
 p.set_physics_process(true)
 for i in 10:await physics_frame
 check(state.food_effects["stat:attack"].left==left,"Equipment pause freezes the food timer")
 p.set_physics_process(false);game.enter_equipped_map();state.reset()
 check(state.food_effects.is_empty()and state.food_ranks.is_empty(),"A fresh run clears food bonuses and timers")
 print("FOOD_DURATION_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
