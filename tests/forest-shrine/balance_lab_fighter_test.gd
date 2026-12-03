extends "res://tests/forest-shrine/balance_lab_test.gd"

func choose_entry(editor:Control,key:String)->bool:
	for index in editor.entries.item_count:
		if editor.entries.get_item_metadata(index)!=key:continue
		editor.entries.select(index)
		editor.entries.item_selected.emit(index)
		return true
	return false

func choose_playtest_fighter(editor:Control,id:int)->bool:
	var picker:OptionButton=editor.character_picker
	for index in picker.item_count:
		if picker.get_item_metadata(index)!=id:continue
		picker.select(index)
		picker.item_selected.emit(index)
		return true
	return false

func run():
	root.size=Vector2i(1280,800)
	var previous_fighter=Data.Roster.RUBY_ID
	var requested=Data.Roster.SHIN_SPECIAL_ID
	set_meta("forest_fighter",previous_fighter)
	var title=Title.instantiate()
	title.settings_path=preferences
	title.balance_lab_path=store
	root.add_child(title);current_scene=title
	for i in 4:await process_frame
	title.find_child("ForestBalanceLab",true,false).pressed.emit()
	var editor=title.find_child("BalanceLab",true,false)
	if editor==null:expect(false,"The development menu opens the Lab");quit(1);return
	expect(editor.character_picker.get_selected_metadata()==previous_fighter,"A new Lab session starts with the current game fighter")
	editor.search.text="character/%d"%requested
	editor.search.text_changed.emit(editor.search.text)
	for i in 2:await process_frame
	if editor.entries.item_count!=1:expect(false,"Find Shin Special in the Characters list");quit(1);return
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.position=editor.entries.get_global_position()+editor.entries.get_item_rect(0).get_center()
	click.pressed=true
	root.push_input(click,true)
	click=click.duplicate()
	click.pressed=false
	root.push_input(click,true)
	expect(editor.character_picker.get_selected_metadata()==requested and editor.recipe.character==requested,
		"Clicking a highlighted search result chooses that fighter for the trial")
	editor.search.text=""
	editor.search.text_changed.emit(editor.search.text)
	choose_entry(editor,Lab.ATTACK_SPEED_GROUP)
	expect(editor.character_picker.get_selected_metadata()==requested,"Opening shared stats keeps the selected fighter")
	button(editor,"Play draft").pressed.emit()
	var fight=await next_scene(title)
	if fight==null:expect(false,"Play Draft opens the real Survival scene");quit(1);return
	expect(fight.model.phase=="wave" and fight.player.character_id==requested and fight.balance_lab_trial.character==requested,
		"Play Draft starts live Survival with the fighter chosen in Characters")
	await screenshot("Draft fighter selection.png")
	fight.show_pause()
	var retry=button(fight,"Retry same setup")
	if retry==null:expect(false,"The trial offers Retry same setup");quit(1);return
	retry.pressed.emit()
	var retried=await next_scene(fight)
	if retried==null:expect(false,"Retry opens the real Survival scene");quit(1);return
	expect(retried.player.character_id==requested and get_meta("forest_fighter")==previous_fighter,
		"Retry keeps the draft fighter and preserves the regular fighter selection")
	retried.show_main_menu()
	title=await next_scene(retried)
	if title==null:expect(false,"Return to the Lab title");quit(1);return
	editor=title.find_child("BalanceLab",true,false)
	if editor==null:expect(false,"Return opens the same Lab");quit(1);return
	expect(editor.character_picker.get_selected_metadata()==requested,"Return restores the selected Lab fighter")
	expect(choose_playtest_fighter(editor,Data.Roster.MAZE_ID),"Choose Maze directly in the Playtest dropdown")
	button(editor,"Play draft").pressed.emit()
	fight=await next_scene(title)
	if fight==null:expect(false,"The dropdown choice launches a new trial");quit(1);return
	expect(fight.player.character_id==Data.Roster.MAZE_ID and fight.settings.kaz_skin==fight.KazSkins.MAZE,
		"The dropdown launches Maze with the correct appearance")
	print("BALANCE_LAB_FIGHTER_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
