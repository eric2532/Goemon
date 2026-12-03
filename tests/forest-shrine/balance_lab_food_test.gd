extends "res://tests/forest-shrine/east_gate_survival_progression_test.gd"
const Food=preload("res://scripts/forest/balance_lab_food.gd")
const Catalog=preload("res://scripts/forest/balance_lab_catalog.gd")
const Values=preload("res://scripts/forest/balance_lab_values.gd")

func _initialize():
 create_timer(180,true,false,true).timeout.connect(func():printerr("BALANCE_LAB_FOOD_TIMEOUT");quit(1))
 run.call_deferred()

func run():
 game=load("res://scenes/forest_title.tscn").instantiate()
 game.settings_path="/tmp/food-lab-settings-%d.cfg"%OS.get_process_id()
 game.balance_lab_path="/tmp/food-lab-presets-%d.json"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false;game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 game.set_physics_process(false);game.player.set_physics_process(false);game.set_process(false);game.exploration_loot.set_process(false);game.tuning.invincible=true
 var loot=game.exploration_loot
 var player=game.player
 var survival=game.east_gate_survival
 var mix={}
 for i in 145:
  var kind:int=loot.draw_food_drop(true)
  mix[kind]=int(mix.get(kind,0))+1
 check(mix.size()==30 and mix.get(-1)==109 and mix.get(loot.MELON_BREAD)==8,"Complete stock bag contains 29 foods, eight melon bread tickets and 109 misses")
 var edit={}
 for id in Food.item_ids():edit["bag/"+id]=0
 edit["bag/hot-pot"]=2
 edit["bag/bread"]=1
 edit.chance=100
 for refill in 2:
  var edited={}
  for i in 3:
   var kind:int=loot.draw_lab_food("swarm",edit)
   edited[kind]=int(edited.get(kind,0))+1
  check(edited=={0:1,3:2},"Edited food bag draws exactly 1 bread and 2 hot pot on refill %d"%refill)
 var draws:=0
 for i in 100:
  if loot.draw_lab_food("escort",{"chance":23.0})>=0:draws+=1
 # A fractional precision gate has a full 10,000-ticket cycle.
 for i in 9900:
  if loot.draw_lab_food("escort",{"chance":23.0})>=0:draws+=1
 check(draws==2300,"A complete gate shuffle yields exactly 23% successful drops")
 loot.food_gate_bags.clear()
 loot.food_item_bags.clear()
 edit["bag/bread"]=0
 var only_hot={ "food_drop/swarm":edit, "food/hot-pot":{"amount":85,"seconds":.8,"stack":0,"refresh":0,"lifetime":7}}
 var catalog=Catalog.new(game)
 var first:Dictionary=catalog.encounters[0]
 var early_wave:Dictionary=survival.wave_values(only_hot,first,0)
 early_wave.key=first.key;early_wave.roster=catalog.wave_roster(only_hot,0)
 check("Ordinary swarm" in Food.summary("food_drop/swarm",only_hot,first,early_wave) and not Food.wave_sources(first,early_wave,only_hot).swarm.is_empty(),"Early wave lists real scheduled swarm enemy types")
 game.balance_lab_values=only_hot
 game.balance_lab_trial={"stock":false}
 set_meta(Values.TRIAL_LOG,{"events":[]})
 loot.clear()
 survival.arrival_clock=0.0
 survival.release_pending()
 var enemy:Dictionary=survival.live().front()
 game.army_runtime.import_arrivals()
 eliminate([enemy])
 var meal:Dictionary={}
 for slot in loot.slots:
  if slot.active and not slot.chest:meal=slot;break
 check(not meal.is_empty() and meal.kind==3 and meal.left==7.0,"An actual native swarm death drops the configured hot pot with seven seconds on the ground")
 if meal.is_empty():quit(1);return
 player.position=meal.pos
 loot._process(.01);loot._process(loot.CONSUME_TIME)
 check(not meal.active and is_equal_approx(player.food_multiplier("damage_mult"),1.85),"Actual pickup applies the configured 85 percent attack effect")
 player.tick_food_buffs(.5)
 check(loot.spawn_test_food("hot-pot"),"Quick food test uses the ordinary ground pickup path")
 loot._process(.01);loot._process(loot.CONSUME_TIME)
 check(player.food_buff_stacks.damage_mult==1 and is_equal_approx(player.food_buffs.damage_mult,.3),"Repeat pickup preserves duration and one stack when both toggles are off")
 player.tick_food_buffs(.31)
 check(is_equal_approx(player.food_multiplier("damage_mult"),1.0),"Configured hot pot expires through the player effect timer")
 var events:Array=get_meta(Values.TRIAL_LOG).events
 check(events.any(func(event):return "Ordinary swarm" in event.message and "Spawned Hot pot" in event.message)
  and events.any(func(event):return "Picked up" in event.message and "85%" in event.message)
  and events.any(func(event):return event.message=="Effect expired · Hot pot"),"Trial log preserves source, spawn, pickup, effect and expiry")
 loot.clear()
 var at:int=catalog.encounters.find_custom(func(spec):return spec.key=="habaru")
 var habaru:Dictionary=catalog.encounters[at]
 var same=only_hot.duplicate(true)
 same["wave/habaru"]={"enemy_count":0}
 same["food_drop/swarm"]={"chance":0}
 same["food_drop/reinforcement/habaru"]=edit
 same["food/vitality-bread"]={"amount":35,"regen":2,"seconds":.5}
 var chest_tune={"enemy_chest":100,"chance":0}
 for id in loot.Nutrition.ITEMS:chest_tune["bag/"+id]=int(id=="vitality-bread")
 same["food_drop/chest/habaru"]=chest_tune
 game.balance_lab_values=same
 var habaru_wave:Dictionary=survival.wave_values(same,habaru,at)
 habaru_wave.key="habaru";habaru_wave.roster=catalog.wave_roster(same,at)
 check(not Food.wave_sources(habaru,habaru_wave,same).reinforcement.is_empty()
  and Food.wave_sources(habaru,habaru_wave,same).swarm.is_empty(),"熊弟 preview identifies its boss reinforcements and disabled ordinary swarm")
 eliminate(survival.live());game.army_runtime.flush_presentation()
 survival.index=at;survival.start_wave();survival.tick(.01);flush_arrivals()
 var extras:Array=survival.live().filter(func(row):return row.survival_themed)
 check(not extras.is_empty(),"熊弟's native boss reinforcement arrivals spawn")
 if not extras.is_empty():
  loot.clear();eliminate([extras.front()])
  check(loot.slots.any(func(slot):return slot.active and not slot.chest and slot.kind==3)
   and events.any(func(event):return "Boss reinforcements" in event.message and "Spawned Hot pot" in event.message),"Scoped reinforcement drops and log come from actual 熊弟 arena reinforcements")
  var chests:Array=loot.slots.filter(func(slot):return slot.active and slot.chest)
  check(chests.size()==1 and chests[0].drop_wave=="habaru","Enemy chest gate creates a chest and retains its original wave")
  if not chests.is_empty():
   survival.index=0
   player.position=chests[0].pos
   check(loot.open_nearest() and chests[0].get("reward")=="vitality-bread","Opening the chest on a later wave uses the original scoped food bag")
   loot._process(loot.CONSUME_TIME)
   check(events.any(func(event):return "Boss reinforcements" in event.message and "Chest offered Vitality bread" in event.message),"Chest log traces the original reinforcement source")
   player.tick_food_buffs(.51)
   survival.index=at
 loot.clear()
 var before:float=player.max_hp
 check(loot.spawn_test_food("vitality-bread"),"A named nutrition food can also use the quick test pickup")
 loot._process(.01);loot._process(loot.CONSUME_TIME)
 check(is_equal_approx(player.max_hp,before+35.0) and is_equal_approx(player.health_regeneration(),2.0),"Nutrition pickup applies separate HP and regeneration values")
 player.tick_food_buffs(.51)
 check(is_equal_approx(player.max_hp,before) and is_zero_approx(player.health_regeneration()),"Nutrition duration expires both fields")
 var saved:Dictionary=catalog.sanitize(same).get("food/vitality-bread",{})
 check(saved.get("amount")==35.0 and saved.get("regen")==2.0 and saved.get("seconds")==.5,"Preset validation keeps all configured food fields: "+str(saved))
 check(catalog.sanitize({"food/hot-pot":{"amount":-1},"food_drop/swarm/unknown":{"chance":100},"food_drop/swarm":{"bag/hot-pot":.5}}).is_empty(),"Invalid food values, wave keys and fractional tickets are rejected")
 print("BALANCE_LAB_FOOD_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
