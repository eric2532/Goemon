extends "res://tests/forest-shrine/balance_lab_test.gd"

func select_lab_entry(editor:Control,key:String)->bool:
	for index in editor.entries.item_count:
		if editor.entries.get_item_metadata(index)!=key:continue
		editor.entries.select(index)
		editor.entries.item_selected.emit(index)
		return true
	return false

func logged(channel:String,words:String)->bool:
	var report:Dictionary=get_meta(Lab.TRIAL_LOG,{})
	return report.get("events",[]).any(func(row):return row.channel==channel and words.to_lower() in row.message.to_lower())

func run():
	var keep_preset=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verify-extension-restart="):
			var path=arg.trim_prefix("--verify-extension-restart=")
			var library:Dictionary=Lab.read(path)
			var saved:Dictionary=library.get("presets",{}).get("Food and cards trial",{})
			expect(saved.get("food/red-jello",{}).get("amount")==80.0
				and saved.get("card/stat/attack",{}).get("gain")==62.0
				and saved.get("card/stat/attack",{}).get("copies")==4
				and Lab.active(path).is_empty(),"A fresh process reads both pages' saved edits and stock active balance")
			DirAccess.remove_absolute(path)
			quit(1 if failures else 0)
			return
		if arg.begins_with("--keep-extension-preset="):keep_preset=arg.trim_prefix("--keep-extension-preset=")
	if not keep_preset.is_empty():store=keep_preset
	root.size=Vector2i(1280,800)
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	var config=ConfigFile.new()
	config.set_value("fixture","unchanged",true)
	config.set_value("settings","forest_skill_level_up_cards",false)
	expect(config.save(preferences)==OK,"Prepare a separate regular save fixture")
	var checksum=FileAccess.get_sha256(preferences)
	var title=Title.instantiate()
	title.settings_path=preferences
	title.balance_lab_path=store
	root.add_child(title);current_scene=title
	for i in 4:await process_frame
	title.find_child("ForestBalanceLab",true,false).pressed.emit()
	var editor=title.find_child("BalanceLab",true,false)
	if editor==null:expect(false,"Open Balance Lab");quit(1);return

	button(editor,"Food & Drops").pressed.emit()
	expect(select_lab_entry(editor,"food/red-jello"),"Food & Drops lists Red jello")
	expect(editor.entries.get_item_icon(editor.entries.get_selected_items()[0])!=null,"The food catalog shows its actual icon")
	var duration=field_row(editor,"seconds")
	var lifetime=field_row(editor,"lifetime")
	expect(duration!=null and lifetime!=null,"Duration and ground lifetime are separate fields")
	if duration==null:quit(1);return
	enter_number(field_row(editor,"amount"),"80")
	enter_number(duration,"1")
	var wave:int=editor.catalog.encounters.find_custom(func(spec):return spec.key=="habaru")+1
	editor.wave_picker.select(wave-1)
	editor.wave_picker.item_selected.emit(wave-1)
	expect(select_lab_entry(editor,"food_drop/reinforcement/habaru"),"Food & Drops lists a scoped 熊弟 reinforcement source")
	expect("穴熊" in editor.summary.text,"The selected wave preview names the actual 熊弟 reinforcement")
	expect("1/36 tickets" in field_row(editor,"bag/bread").get_child(3).tooltip_text,"The Final bag field exposes source and conditional share")
	await screenshot("Food and Drops.png")
	select_lab_entry(editor,"food/red-jello")
	editor.preset_name.text="Food and cards trial"
	editor.save_named()
	button(editor,"Test this food").pressed.emit()
	var fight=await next_scene(title)
	if fight==null:expect(false,"Food action launches the real game");quit(1);return
	expect(fight.model.wave==wave and logged("food","spawned"),"Food action spawns the chosen item in the selected real wave")
	var saw_gain=false
	for i in 210:
		saw_gain=saw_gain or is_equal_approx(fight.player.food_multiplier("jelly_damage"),1.8)
		if logged("food","expired"):break
		await physics_frame
	expect(saw_gain and logged("food","expired") and fight.player.food_multiplier("jelly_damage")==1.0,"Actual pickup applies the configured effect and expiry retires it")
	expect(FileAccess.get_sha256(preferences)==checksum,"The food trial leaves the separate regular save byte-identical")
	fight.show_main_menu()
	title=await next_scene(fight)
	if title==null:expect(false,"Return after the food trial");quit(1);return
	editor=title.find_child("BalanceLab",true,false)
	if editor==null:expect(false,"Return opens the same Lab");quit(1);return
	title.settings_path=preferences
	title.balance_lab_path=store
	editor.storage=Lab.read(store)

	button(editor,"Level-Up Cards").pressed.emit()
	expect(select_lab_entry(editor,"card/stat/attack"),"Level-Up Cards lists the actual Attack card")
	var gain=field_row(editor,"gain")
	if gain==null:expect(false,"Attack card has an editable gain");quit(1);return
	enter_number(gain,"62")
	enter_number(field_row(editor,"max_rank"),"2")
	enter_number(field_row(editor,"copies"),"4")
	for stat in Data.Team.stat_card_ids(true):
		if stat!="attack":editor.set_override("card/stat/"+stat,"copies",0)
	editor.card_ranks.get_child(1).value=1
	editor.preset_name.text="Food and cards trial"
	editor.save_named()
	var saved:Dictionary=Lab.read(store).presets["Food and cards trial"]
	expect(saved["food/red-jello"].amount==80.0 and saved["card/stat/attack"].gain==62.0 and Lab.active(store).is_empty(),"Named preset saves both pages while normal Survival stays on stock")
	await screenshot("Level-Up Cards.png")
	button(editor,"Test next offer").pressed.emit()
	fight=await next_scene(title)
	if fight==null:expect(false,"Card action launches the real game");quit(1);return
	var progress=fight.model.team_progression
	expect(is_instance_valid(fight.team_upgrade_picker) and progress.offer==["stat/attack"],"Quick test triggers the real picker using the configured stat bag")
	expect(progress.stat_card_ranks.get("attack",0)==1,"The playtest starts from the selected rank")
	var chosen:bool=fight.choose_team_upgrade("stat/attack",progress.choice_level())
	expect(chosen and progress.stat_card_ranks.get("attack",0)==2 and progress.stat_card_bonus("attack")==124.0,"Picking Attack changes the real bonus and reaches the configured rank")
	expect(not progress.stat_card_available("attack"),"The selected card is ineligible after reaching its cap")
	expect(logged("cards","attack"),"The playtest log records the real offer or choice")
	expect(FileAccess.get_sha256(preferences)==checksum,"The card trial leaves the separate regular save byte-identical")
	fight.show_main_menu()
	title=await next_scene(fight)
	if title==null:expect(false,"Return after the card trial");quit(1);return
	editor=title.find_child("BalanceLab",true,false)
	title.settings_path=preferences
	title.balance_lab_path=store
	editor.storage=Lab.read(store)
	button(editor,"Reset page").pressed.emit()
	expect(not editor.draft.has("card/stat/attack") and editor.draft.has("food/red-jello"),"Page reset clears only that page's draft edits")
	editor.refresh_presets("Food and cards trial")
	editor.load_named()
	editor.apply_preset()
	expect(Lab.active(store).has("food/red-jello") and Lab.active(store).has("card/stat/attack"),"Apply activates both pages together")
	title.begin_east_gate_survival()
	title.choose_rogue_character(Data.Roster.KAZI_ID)
	title.equipment_hub.enter_map()
	for i in 6:await physics_frame
	expect(title.balance_lab_trial.is_empty() and title.exploration_loot.food_tune("red-jello").get("amount")==80.0
		and title.model.team_progression.stat_card_rank_gain(title.model.team_progression.balance_cards,"attack",1)==62.0,
		"Normal Survival loads applied food and card changes through the live owners")
	title.show_title()
	title.begin_saved_falan("res://assets/maps/falan/web_adventure.json")
	title.choose_rogue_character(Data.Roster.KAZI_ID)
	title.equipment_hub.enter_map()
	for i in 6:await physics_frame
	expect(title.exploration_loot.food_tune("red-jello").is_empty() and title.model.team_progression.balance_cards.is_empty(),
		"Explore uses neither page's applied values")
	title.show_title()
	title.show_balance_lab()
	editor=title.find_child("BalanceLab",true,false)
	editor.restore_stock()
	editor.apply_preset()
	expect(Lab.active(store).is_empty() and Lab.read(store).presets.has("Food and cards trial"),"Applying the stock draft clears live changes and keeps the named preset")
	if keep_preset.is_empty():DirAccess.remove_absolute(store)
	DirAccess.remove_absolute(preferences)
	print("BALANCE_LAB_FOOD_CARDS_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
