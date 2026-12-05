extends "res://tests/forest-shrine/east_gate_survival_progression_test.gd"
const Food=preload("res://scripts/forest/balance_lab_food.gd")
const Catalog=preload("res://scripts/forest/balance_lab_catalog.gd")
const Values=preload("res://scripts/forest/balance_lab_values.gd")
const Evidence="res://build/Other Files/Asset Toolkit/Simple Food Drops/"

func _initialize():
 create_timer(180,true,false,true).timeout.connect(func():printerr("SIMPLE_FOOD_TIMEOUT");quit(1))
 run.call_deferred()

func mix(chance:float,percentages:Array)->Dictionary:
 var result={"chance":chance}
 for i in Food.ACTIVE_IDS.size():result["percent/"+Food.ACTIVE_IDS[i]]=percentages[i]
 return result

func enter_percent(ui,key:String,words:String)->bool:
 for row in ui.rows.get_children():
  if row.get_meta("row",{}).get("key","")!=key:continue
  var edit:LineEdit=row.get_child(2);edit.text=words;edit.text_submitted.emit(words)
  return true
 return false

func run():
 DirAccess.make_dir_recursive_absolute(Evidence);root.size=Vector2i(1440,1000);root.set_flag(Window.FLAG_NO_FOCUS,true)
 Food.catalog.clear()
 check(Food.fields(Food.DROP_GROUP).size()==6,"Food drops expose exactly one chance and five percentages from a cold catalog")
 check(Food.entries({"key":"habaru"}).size()==6 and Food.entries()[0].key==Food.DROP_GROUP,"The list contains one settings page and five food effects, with no source or wave rows")
 check(Food.percentage_total({})==100 and Food.DEFAULT_CHANCE==25,"Stock uses 25 percent overall and 20 percent per food")
 check(not Food.validation_error({Food.DROP_GROUP:{"percent/bread":30}}).is_empty(),"The mix must total 100 percent")
 for bad in ["invalid",{"chance":NAN},{"percent/bread":-1},{"percent/bread":20.5}]:
  check(not Food.validation_error({Food.DROP_GROUP:bad}).is_empty(),"Invalid imported percentages are rejected")
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/simple-food-settings-%d.cfg"%OS.get_process_id();game.balance_lab_path="/tmp/simple-food-presets-%d.json"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 var p=game.player;var army=game.army_runtime;var loot=game.exploration_loot;var survival=game.east_gate_survival
 game.set_process(false);game.set_physics_process(false);p.set_physics_process(false);army.set_process(false);army.set_physics_process(false);loot.set_process(false)
 for node in [game,p,game.camera_rig]:node.set_process_input(false);node.set_process_unhandled_input(false)
 root.gui_disable_input=true;game.tuning.invincible=true
 var home:Vector3=p.position;home.y=game.model.world_height(home.x,home.z)+.05;p.position=home
 check(loot.available() and game._ryo_clear_path(home+Vector3.UP,home+Vector3.UP+Vector3.RIGHT*.1),"Pickups use the original clear entry stand")
 for test_mix in [mix(100,[20,20,20,20,20]),mix(100,[50,25,15,10,0])]:
  loot.food_item_bags.clear();var counts={}
  for i in 100:
   var id=Food.id_for(loot.draw_lab_food(test_mix));counts[id]=int(counts.get(id,0))+1
  check(Food.ACTIVE_IDS.all(func(id):return counts.get(id,0)==test_mix["percent/"+id]),"A full food shuffle matches each configured percentage exactly")
 loot.food_gate_bags.clear();var successful=0
 for i in 10000:
  if loot.draw_lab_food(mix(23.45,[20,20,20,20,20]))>=0:successful+=1
 check(successful==2345,"A complete chance bag yields exactly 23.45 percent food drops")
 check(loot.draw_lab_food(mix(0,[20,20,20,20,20]))==-1,"Zero percent disables food drops")
 var catalog=Catalog.new(game)
 var legacy={"food_drop/swarm/habaru":{"chance":0},"food_drop/boss":{"chance":0},"wave/default":{"food_rate":0},"enemy/0":{"food_rate":0}}
 var bread=mix(100,[0,0,0,100,0]);legacy[Food.DROP_GROUP]=bread
 var clean=catalog.sanitize(legacy)
 check(clean.get(Food.DROP_GROUP)==bread and not clean.has("food_drop/boss") and not clean.get("wave/default",{}).has("food_rate"),"Old source, wave and enemy food overrides are removed from active presets")
 for at in [0,8]:
  survival.index=at
  for flags in [{},{"survival_side":0},{"survival_side":0,"survival_phase":0},{"survival_side":0,"survival_themed":true},{"survival_side":0,"survival_primary":true}]:
   for role in [0,20]:
    army.clear();game.model.enemies.clear();loot.clear();game.balance_lab_values=legacy
    var row=game.model.waves.spawn_enemy(role,home);row.merge(flags,true)
    army.import_arrivals();army.sync_targets()
    army.apply_hit(army.handles[row.id],{"amount":row.max_hp*2,"magical":true,"accuracy":100.0})
    var drops=loot.slots.filter(func(slot):return slot.active and not slot.chest)
    check(drops.size()==1 and drops[0].kind==0,"Wave %d / kind %d / %s uses the same overall rate and mix"%[at,role,str(flags)])
 game.balance_lab_values={Food.DROP_GROUP:mix(100,[0,0,0,0,100])}
 loot.food_item_bags.clear()
 for i in 10:check(loot.draw_reward()=="mana-soup","Chest food uses the same five-food percentages")
 loot.clear();p.mana=0;loot.spawn_food(Food.kind_for("mana-soup"),home);loot._process(.01);loot._process(loot.CONSUME_TIME)
 check(is_equal_approx(p.mana,p.max_mana*.25),"MP soup still restores current mana through the shared pickup path")
 loot.clear();p.hp=1;loot.spawn_food(0,home);loot._process(.01);loot._process(loot.CONSUME_TIME)
 check(is_equal_approx(p.hp,minf(p.max_hp,1+p.max_hp*.25)),"HP bread retains its recovery effect")
 var ui=preload("res://scripts/forest/balance_lab_ui.gd").new();ui.game=game;root.add_child(ui);ui.change_category(Catalog.FOOD_TAB)
 check(ui.selected==Food.DROP_GROUP and ui.rows.get_child_count()==6,"Food & Drops opens directly on the six shared controls")
 check(ui.entries.item_count==6 and not ui.summary.text.contains("tickets"),"The actual panel has no source, wave or ticket controls")
 var before=FileAccess.get_sha256(game.balance_lab_path) if FileAccess.file_exists(game.balance_lab_path) else ""
 check(enter_percent(ui,"chance","35%") and enter_percent(ui,"percent/red-jello","50%"),"The six controls accept typed percentages")
 check(Food.percentage_total(ui.draft)==130 and "130%" in ui.summary.text,"Editing a percentage immediately updates the displayed total")
 ui.preset_name.text="Simple food";ui.apply_preset();ui.save_named()
 var after=FileAccess.get_sha256(game.balance_lab_path) if FileAccess.file_exists(game.balance_lab_path) else ""
 check(before==after and "130%" in ui.status.text,"Apply and Save reject a mix that does not total 100 percent")
 for pair in [["blue-jello","25%"],["green-jello","15%"],["bread","10%"],["mana-soup","0%"]]:enter_percent(ui,"percent/"+pair[0],pair[1])
 check(Food.percentage_total(ui.draft)==100 and ui.status.text=="Food percentages total 100%.","Balancing the other four values clears the error")
 ui.save_named();ui.apply_preset()
 check(catalog.sanitize(Values.active(game.balance_lab_path)).get(Food.DROP_GROUP)==ui.draft[Food.DROP_GROUP],"A valid custom mix saves and applies without source or wave overrides")
 ui.recipe.wave=9;ui.context_changed()
 check(ui.selected==Food.DROP_GROUP and ui.rows.get_child_count()==6 and "35%" in ui.summary.text,"Changing the playtest wave keeps the same shared food settings")
 ui.restore_stock();ui.apply_preset();ui.refresh_editor()
 if DisplayServer.get_name()!="headless":
  game.forest_ui.hide()
  await process_frame;await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(Evidence+"food-drop-settings.png")==OK,"Captured the six-control food settings page")
 ui.queue_free()
 print("SIMPLE_FOOD_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
