extends "res://tests/forest-shrine/east_gate_survival_progression_test.gd"

const UI=preload("res://scripts/forest/balance_lab_ui.gd")
const Custom=UI.Data.CustomWaves
const OUTPUT="res://build/Other Files/Asset Toolkit/Custom Waves/"
var preset_path="/tmp/custom-waves-%d.json"%OS.get_process_id()
var settings_path="/tmp/custom-waves-%d.cfg"%OS.get_process_id()

func _initialize():
	if "--verify-custom-wave-preset" in OS.get_cmdline_user_args():
		var saved=UI.Lab.read(OUTPUT+"saved-preset.json").get("active",{})
		check(Custom.build(saved).size()==2 and Custom.build(saved)[1].encounter=="habaru","A fresh process loads the saved custom fights")
		check(UI.Lab.wave_settings(saved,2)=={"wave_start":1,"wave_end":2,"wave_gap":2.5,"spawn_gap":0.4},"A fresh process loads the saved wave and spawn seconds")
		print("CUSTOM_WAVES_RESTART_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
		return
	create_timer(240,true,false,true).timeout.connect(func():printerr("CUSTOM_WAVES_TIMEOUT");quit(1))
	run.call_deferred()

func next_scene(previous:Node):
	var id=previous.get_instance_id()
	for i in 600:
		await process_frame
		if current_scene!=null and current_scene.get_instance_id()!=id:
			game=current_scene
			for j in 6:await physics_frame
			return
	check(false,"Trial changes scene")

func snapshot(filename:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT+filename)==OK,"Rendered "+filename)

func select_wave(editor,index:int):
	editor.recipe.wave=index+1
	editor.selected="wave/"+editor.catalog.encounters[index].key
	editor.refresh_wave_choices();editor.refresh_entries()

func freeze_game():
	game.set_physics_process(false);game.player.set_physics_process(false);game.set_process(false)
	game.exploration_loot.set_process(false);game.tuning.invincible=true

func run():
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	root.size=Vector2i(1280,800)
	game=load("res://scenes/forest_title.tscn").instantiate()
	game.settings_path=settings_path;game.balance_lab_path=preset_path
	root.add_child(game);current_scene=game
	for i in 4:await process_frame
	game.show_balance_lab()
	var editor=game.find_child("BalanceLab",true,false)
	editor.change_category(UI.WAVES_TAB)
	var tools=editor.wave_tools
	check(editor.catalog.encounters.size()==Custom.Catalog.build().size(),"Stock ladder remains available")
	tools.add_wave()
	check(editor.catalog.encounters.size()==1 and tools.enabled.button_pressed and tools.details.visible,"Add wave creates and selects a custom sequence")
	var first:String=tools.selected_key
	check(editor.catalog.wave_roster(editor.draft,0).is_empty(),"A new wave starts with no unassigned enemies or bosses")
	tools.wave_name.text="Slime warmup";tools.wave_name.text_submitted.emit(tools.wave_name.text)
	tools.add_enemy();tools.add_enemy()
	tools.enemy.select(3);tools.add_enemy()
	var roster=editor.catalog.wave_roster(editor.draft,0)
	check(roster.size()==1 and roster[0].members.size()==2 and roster[0].members[0].count==2,"Add enemy schedules exactly the chosen types and counts")
	var hp:LineEdit=editor.rows.get_child(1).get_child(2)
	hp.text="123";hp.text_submitted.emit(hp.text)
	var speed:LineEdit=editor.rows.get_child(1).get_child(5)
	speed.text="4.2";speed.text_submitted.emit(speed.text)
	tools.add_wave()
	var second:String=tools.selected_key
	var fight_index=-1
	for i in tools.fight.item_count:
		if tools.fight.get_item_metadata(i)=="habaru":fight_index=i;break
	check(fight_index>0,"Existing 熊弟 fight can be assigned")
	tools.fight.select(fight_index);tools.copies.value=2;tools.add_fight()
	tools.wave_name.text="Bear showdown";tools.wave_name.text_submitted.emit(tools.wave_name.text)
	check(editor.catalog.encounters[1].encounter=="habaru" and editor.catalog.wave_roster(editor.draft,1)[0].members[0].count==2,"Boss selection retains its original formation with the chosen copy count")
	tools.duplicate_wave()
	check(editor.catalog.encounters.size()==3 and tools.copies.value==2,"Duplicate preserves independent wave setup")
	tools.move_wave(-1)
	check(editor.catalog.encounters[1].key==tools.selected_key,"Move up reorders the sequence and keeps selection")
	tools.move_wave(1)
	tools.remove_wave()
	check(editor.catalog.encounters.size()==2 and editor.catalog.encounters[1].key==second,"Remove deletes only the selected draft wave")
	tools.enabled.button_pressed=false
	check(editor.catalog.encounters.size()==Custom.Catalog.build().size(),"Disabling custom waves restores the stock ladder")
	tools.enabled.button_pressed=true
	check(editor.catalog.encounters.size()==2 and editor.catalog.encounters[0].name=="Slime warmup","Enabling restores the saved custom order and names")
	editor.wave_range.text="1-2";editor.wave_gap.text="2.5";editor.spawn_gap.text="0.4"
	check(editor.save_wave_settings(),"Wave seconds and range validate before saving")
	editor.draft.get_or_add("wave/"+first,{})["elite_rate"]=0
	var draft:Dictionary=editor.catalog.sanitize(editor.draft)
	check(editor.catalog.sanitize(JSON.parse_string(JSON.stringify(draft)))==draft,"JSON round trip preserves wave identities, assignments and numeric overrides")
	var bad={Custom.GROUP:{"enabled":true,"waves":[{"key":"custom:1","encounter":"missing"},{"key":"bad","encounter":""}]}}
	check(Custom.sanitize(bad).is_empty(),"Unknown fights and invalid custom identities are rejected")
	var attack_detail=editor.catalog.entry("boss/habaru")
	check(editor.catalog.enemy_result(draft,attack_detail,0).hp>0,"Stock boss editor remains valid beside a shorter custom sequence")
	check(editor.catalog.encounters.size()==2,"Sanitizing another preset does not change the editor's selected sequence")
	editor.preset_name.text="Custom wave fixture";editor.save_named();editor.apply_preset()
	check(editor.catalog.sanitize(UI.Lab.read(preset_path).presets["Custom wave fixture"])==draft,"Named preset retains the complete custom sequence")
	check(editor.catalog.sanitize(UI.Lab.active(preset_path))==draft,"Apply to Survival publishes the complete sequence")
	var saved_timers=UI.Lab.wave_settings(UI.Lab.active(preset_path),2)
	check(saved_timers=={"wave_start":1,"wave_end":2,"wave_gap":2.5,"spawn_gap":0.4},"Saved preset retains fractional wave seconds, spawn seconds and range")
	check(UI.Lab.write(OUTPUT+"saved-preset.json",UI.Lab.read(preset_path))==OK,"Retained disposable preset for a fresh-process check")
	check(UI.Lab.wave_settings({UI.Lab.WAVE_SETTINGS_GROUP:{"wave_gap":-1,"spawn_gap":INF,"wave_start":2,"wave_end":1}},2).is_empty(),"Invalid timers and reversed ranges are rejected")
	check(UI.Lab.write(preset_path+".export.json",{"overrides":draft})==OK and editor.catalog.sanitize(UI.Lab.read(preset_path+".export.json").overrides)==draft,"Exported custom waves import without losing assignments")
	editor.restore_stock();editor.presets.select(1);editor.load_named()
	check(editor.catalog.encounters.size()==2 and editor.wave_picker.item_count==2,"Loading a preset rebuilds the wave picker and roster")
	check(editor.wave_gap.text=="2.5" and editor.spawn_gap.text=="0.4" and editor.wave_range.text=="1-2","Reopening the saved preset restores visible timers and range")
	select_wave(editor,1)
	await snapshot("wave-editor.png")
	editor.change_category(editor.wave_settings_tab)
	await snapshot("saved-wave-seconds.png")
	editor.change_category(UI.WAVES_TAB)
	select_wave(editor,0)
	editor.wave_gap.text="0";editor.spawn_gap.text="0"
	editor.play(false)
	await next_scene(game)
	freeze_game()
	var s=game.east_gate_survival
	flush_arrivals();game.army_runtime.import_arrivals()
	check(s.encounters.size()==2 and s.encounters[0].name=="Slime warmup" and s.group_budget==3,"Draft launches the authored wave sequence")
	check(s.live().size()==3 and s.live().filter(func(row):return row.get("survival_source_skin",row.skin)==0).size()==2 and s.live().filter(func(row):return row.get("survival_source_skin",row.skin)==3).size()==1,"Native arrivals match the exact custom enemy mix")
	check(s.live().filter(func(row):return row.get("survival_source_skin",row.skin)==0).all(func(row):return row.max_hp==123.0),"Custom enemies receive their wave-specific HP")
	check(s.live().all(func(row):return game.army_runtime.handles.has(row.id)),"Custom enemies reuse the native army lifecycle")
	eliminate(s.live());s.tick(.01)
	check(s.stage=="reward" and s.pending.is_empty() and s.sides.is_empty(),"Enemy-only wave clears without inserting a fallback boss")
	s.tick(.01);flush_arrivals();s.tick(.01);flush_arrivals()
	check(s.index==1 and s.encounters[1].key==second and s.stage=="bosses","Zero gap advances to the assigned boss fight")
	var bosses=s.live().filter(func(row):return row.get("survival_primary",false))
	check(bosses.size()==2 and bosses.all(func(row):return row.enemy_name.begins_with("熊弟")),"Native boss stage spawns exactly two assigned 熊弟")
	check(s.live().size()==2*s.encounters[1].phases[0].size() and s.themed_arrivals==[0,0],"Boss copies retain source escorts without unassigned themed packs")
	for i in 60:
		if s.stage=="reward":break
		eliminate(s.live());s.tick(.2);flush_arrivals()
	check(s.stage=="reward" and s.index==s.last_wave_index(),"Custom sequence ends after its last authored wave")
	game.switch_balance_trial()
	await next_scene(game);freeze_game()
	s=game.east_gate_survival;flush_arrivals()
	check(game.balance_lab_trial.stock and s.encounters.size()==2 and s.group_budget==3,"Stock comparison keeps the authored sequence and exact counts")
	check(s.live().filter(func(row):return row.get("survival_source_skin",row.skin)==0).all(func(row):return row.max_hp==s.Patrols.progression(0,0).hp*(3.0 if row.get("elite",false) else 1.0)),"Stock comparison restores source stats")
	game.switch_balance_trial()
	await next_scene(game);freeze_game()
	s=game.east_gate_survival;flush_arrivals()
	check(not game.balance_lab_trial.stock and s.group_budget==3 and s.live().filter(func(row):return row.get("survival_source_skin",row.skin)==0).all(func(row):return row.max_hp==123.0),"Repeated retry restores draft composition and stats")
	game.world.sync(0);game.army_runtime.flush_presentation();game.forest_ui.sync()
	await snapshot("custom-wave-native.png")
	game.show_main_menu();await next_scene(game)
	game.settings_path=settings_path
	game.balance_lab_path=preset_path
	game.begin_east_gate_survival();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
	game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false
	game.equipment_hub.enter_map()
	for i in 4:await physics_frame
	freeze_game();s=game.east_gate_survival
	check(s.encounters.size()==2 and s.index==0 and s.last_wave_index()==1,"Normal Survival adopts the applied custom sequence")
	check(s.wave_settings.intermission==2.5 and s.arrival_gap_override==0.4,"Normal Survival adopts the saved wave and spawn seconds")
	for path in [preset_path,preset_path+".export.json",settings_path]:DirAccess.remove_absolute(path)
	print("CUSTOM_WAVES_RESULT checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
