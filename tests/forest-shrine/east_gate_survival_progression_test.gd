extends "res://tests/forest-shrine/east_gate_survival_test.gd"
const Loot=preload("res://scripts/forest/exploration_loot.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Survival/"
var report=[]
func _initialize():
 create_timer(1800,true,false,true).timeout.connect(func():printerr("SURVIVAL_PROGRESSION_TIMEOUT");quit(1))
 run.call_deferred()
func eliminate(rows:Array):
 game.army_runtime.import_arrivals()
 for row in rows:
  var handle:int=game.army_runtime.handles.get(row.id,0)
  if handle!=0:game.army_runtime.apply_hit(handle,{"amount":row.max_hp*2,"magical":true,"accuracy":100.0})
func flush_arrivals():
 # Progression checks fast-forward queues; the arrival fixture verifies actual timing.
 var s=game.east_gate_survival
 for i in s.live_cap():
  if s.pending.is_empty()or s.live().size()>=s.live_cap():return
  s.arrival_clock=0.;s.release_pending()
func drain_groups():
 var s=game.east_gate_survival
 for i in 64:
  if s.stage!="groups":return
  eliminate(s.live());s.tick(s.reinforcement_interval()+.01);flush_arrivals();game.army_runtime.integration_tick(1./60.)
func capture(label_:String):
 if DisplayServer.get_name()=="headless":return
 game.world.sync(0);game.army_runtime.flush_presentation();game.forest_ui.sync()
 for i in 3:await process_frame
 RenderingServer.force_draw()
 root.get_texture().get_image().save_png(OUT+label_+".png")
func run():
 DirAccess.make_dir_recursive_absolute(OUT)
 root.size=Vector2i(1280,800)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-gate-survival-progression-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit()
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false
 game.equipment_hub.enter_map()
 for i in 4:await physics_frame
 game.set_physics_process(false);game.player.set_physics_process(false);game.set_process(false)
 game.exploration_loot.set_process(false);game.tuning.invincible=true
 var s=game.east_gate_survival;var loot=game.exploration_loot;var keys={}
 for i in 10000:
  var food=loot.draw_food_drop(true)
  if food>=0:keys[food]=true
 check(keys.size()==Loot.FoodLab.item_ids().size() and Loot.FoodLab.item_ids().all(func(id):return keys.has(Loot.FoodLab.kind_for(id))),"Drop shuffle bag includes exactly the five active foods")
 for food in Loot.FOODS.size():
  loot.clear();game.player.clear_food_buffs();game.player.hp=1
  loot.spawn_food(food,game.player.position)
  loot._process(.1);loot._process(Loot.CONSUME_TIME)
  check(not loot.slots[0].active,"Normal pickup consumes food %d"%food)
  check(game.model.team_progression.skill_food_stacks>0 if food==Loot.OYAKODON else game.model.waves.swarm_active if food==Loot.MELON_BREAD else game.player.hp>1 if food<3 or food==4 else game.player.food_buffs[Loot.BUFFS[food]]>0,"Original effect applies for food %d"%food)
 for i in Loot.Nutrition.ITEMS.size():
  loot.clear();var id:String=Loot.Nutrition.ITEMS.keys()[i]
  check(Loot.Nutrition.eligible(game,id),"Nutrition meal is eligible: "+id)
  loot.spawn_food(Loot.FOODS.size()+i,game.player.position)
  loot._process(.1);loot._process(Loot.CONSUME_TIME)
  check(not loot.slots[0].active,"Enemy nutrition meal uses original pickup/effect: "+id)
 game.player.hp=game.player.max_hp;loot.clear()
 var unique={};var sorted=true;var previous=0
 for spec in s.encounters:
  check(not unique.has(spec.key),"Unique encounter "+spec.key);unique[spec.key]=true
  var opening_level:int=spec.phases[0][0].level
  sorted=sorted and opening_level>=previous and spec.level==opening_level;previous=opening_level
 check(sorted,"Boss encounters are ordered by original opening boss level")
 var wave_total=s.encounters.size()
 for wave in wave_total:
  var spec:Dictionary=s.encounters[wave]
  check(s.index==wave and s.stage=="groups","Wave %d starts regular groups"%(wave+1))
  var peak=s.live().size()
  drain_groups()
  var initial=s.live().filter(func(e):return e.get("survival_primary",false))
  check(initial.size()==4 and initial.all(func(e):return e.skin==initial[0].skin and e.variant==initial[0].variant and e.enemy_name==initial[0].enemy_name),"Wave %d has four copies of the same boss"%(wave+1))
  if spec.key=="habaru":
   check(initial.all(func(e):return e.skin==0 and e.enemy_name.begins_with("熊弟")),"熊弟 wave has four original 熊弟")
   await capture("four-habaru")
  var round_=0
  while s.stage=="bosses"and round_<100:
   peak=maxi(peak,s.live().size())
   if round_==0:
    eliminate(initial)
    s.tick(.8);flush_arrivals()
    if not s.live().is_empty():check(s.stage=="bosses","Escorts and phases block wave completion "+spec.key)
   else:
    game.army_runtime.integration_tick(.5)
    eliminate(s.live());s.tick(.8);flush_arrivals()
   round_+=1
  check(s.stage=="reward","Every required phase and escort clears "+spec.key)
  check(peak<=s.live_cap(),"Normal/mega active cap holds "+spec.key)
  if s.stage!="reward":printerr("BLOCKED ",spec.key," ",s.pending," live=",s.live()," sides=",s.sides," phase=",game.model.phase," hp=",game.player.hp);break
  var rewards=loot.slots.filter(func(slot):return slot.active and slot.get("boss",false))
  check(rewards.size()==1,"Exactly one wave weapon "+spec.key)
  var chest:Dictionary=rewards[0]
  game.player.position=chest.pos+Vector3.UP*.15
  if wave==0:
   var path=game.settings_path;game.settings_path="user://missing-survival-folder/preferences.cfg"
   loot.open_nearest();s.tick(.8)
   check(chest.active and not loot.opened_chests.has(s.reward_key)and s.stage=="reward","Failed save preserves chest during the collection break")
   game.settings_path=path
  loot.open_nearest();s.tick(.8)
  check(loot.opened_chests.has(s.reward_key),"Normal weapon save completes "+spec.key)
  report.append({"wave":wave+1,"encounter":spec.key,"name":spec.name,"phases":spec.phases.size(),"peak":peak,"reward":chest.sword})
  if wave==wave_total-1:
   check(s.stage=="victory"and game.model.phase=="victory"and game.won,"Final weapon leads to clear victory")
   await capture("victory")
  else:
   var previous_index=s.index
   s.tick(s.intermission_left-.01)
   check(s.index==previous_index and s.stage=="reward","Collection break lasts thirty seconds")
   loot.clear();s.tick(.02)
   check(s.index==previous_index+1 and s.stage=="groups","Countdown starts the next wave automatically")
  if wave%10==0:print("SURVIVAL_PROGRESS ",wave+1,"/",wave_total)
  await process_frame
 # Retry uses the real scene-change callback and restores the original mode at wave one.
 game.restart_area();await scene_changed;game=current_scene
 game.settings_path="/tmp/east-gate-survival-retry-%d.cfg"%OS.get_process_id()
 for i in 6:await physics_frame
 s=game.east_gate_survival
 check(s.enabled()and s.index==0 and game.model.wave==1 and game.model.phase=="wave"and game.player.hp>0,"Victory retry launches a fresh Survival run")
 check(Vector2(game.player.position.x,game.player.position.z).length()<1.,"Retry returns to the arena center")
 game.player.hp=0;game.defeat();game.set_phase_view()
 check(game.model.phase=="defeat"and is_instance_valid(game.forest_ui.overlay),"Defeat offers the shared retry/menu screen")
 await capture("defeat")
 game.restart_area();await scene_changed;game=current_scene
 game.settings_path="/tmp/east-gate-survival-retry2-%d.cfg"%OS.get_process_id()
 for i in 6:await physics_frame
 check(game.east_gate_survival.enabled()and game.model.wave==1 and game.player.hp>0,"Defeat retry also resets Survival")
 game.show_main_menu();await scene_changed;game=current_scene
 game.settings_path="/tmp/east-gate-survival-menu-%d.cfg"%OS.get_process_id()
 for i in 3:await process_frame
 check(game.find_child("ForestEastGateSurvival",true,false)is Button and not game.model.has_meta("east_gate_survival"),"Return to menu retires Survival state")
 var output=FileAccess.open(OUT+"progression.json",FileAccess.WRITE)
 output.store_string(JSON.stringify({"checks":checks,"failures":failures,"waves":report},"  "));output.close()
 print("SURVIVAL_PROGRESSION_RESULT waves=",report.size()," checks=",checks," failures=",failures)
 quit(1 if failures else 0)
