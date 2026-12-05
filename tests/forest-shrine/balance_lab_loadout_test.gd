extends SceneTree
const Title=preload("res://scenes/forest_title.tscn")
const UI=preload("res://scripts/forest/balance_lab_ui.gd")
const OUTPUT="res://build/Other Files/Asset Toolkit/Saved Lab Skills/"
var failures=0
var checks=0
var store="/tmp/saved-lab-skills-%d.json"%OS.get_process_id()
var preferences="/tmp/saved-lab-skills-%d.cfg"%OS.get_process_id()

func check(ok:bool,message:String):
	checks+=1
	if ok:print("PASS ",message)
	else:failures+=1;printerr("FAIL ",message)

func _initialize():
	if "--verify-lab-skill-restart" in OS.get_cmdline_user_args():
		var saved=UI.Lab.read(OUTPUT+"saved-preset.json")
		var setup:Dictionary=saved.get("preset_loadouts",{}).get("Kaz skills",{})
		check(setup.get("skills",{}).size()==6 and setup.get("skill_level")==9,"A fresh process reads all six saved skill slots and their level")
		check(setup.get("character")==UI.Data.Roster.KAZI_ID and setup.get("weapon")=="weapon:sword","A fresh process reads the compatible fighter and weapon")
		print("LAB_SKILL_RESTART_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0);return
	create_timer(180).timeout.connect(func():printerr("LAB_LOADOUT_TIMEOUT");quit(1))
	run.call_deferred()

func choose_preset(editor,label:String):
	for i in editor.presets.item_count:
		if editor.presets.get_item_metadata(i)==label:editor.presets.select(i);editor.presets.item_selected.emit(i);return
	check(false,"Preset exists: "+label)

func run():
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	root.size=Vector2i(1280,800)
	var game=Title.instantiate();game.settings_path=preferences;game.balance_lab_path=store
	root.add_child(game);current_scene=game
	for i in 4:await process_frame
	game.show_balance_lab()
	var editor=game.find_child("BalanceLab",true,false)
	editor.select_playtest_character(UI.Data.Roster.KAZI_ID)
	editor.recipe.weapon="weapon:sword";editor.refresh_loadout()
	var skills=["kazi/combo","kazi/fire","kazi/ice","kazi/qigong","shin/meditation","kazi/moon"]
	for slot in skills.size():
		var picker:OptionButton=editor.skill_pickers[slot]
		var found=false
		for i in picker.item_count:
			if picker.get_item_metadata(i)!=skills[slot]:continue
			picker.select(i);picker.item_selected.emit(i);found=true;break
		check(found,"Selected skill slot %d through the actual picker"%(slot+1))
	editor.skill_level_picker.value=9;editor.level_picker.value=7
	editor.recipe.weapon=""
	check(editor.preset_loadout().weapon==editor.catalog.active_item(editor.recipe),"Native/saved weapon choice stores the actual compatible weapon")
	editor.recipe.weapon="weapon:sword"
	editor.preset_name.text="Kaz skills";editor.save_named()
	var expected:Dictionary=editor.catalog.sanitize_loadout(editor.recipe)
	var saved=UI.Lab.read(store)
	check(editor.catalog.sanitize_loadout(saved.get("preset_loadouts",{}).get("Kaz skills",{}))==expected,"Save preset retains skill slots, fighter, weapon and levels")
	check(UI.Lab.write(OUTPUT+"saved-preset.json",saved)==OK,"Retained a disposable preset for fresh-process verification")
	editor.select_playtest_character(UI.Data.Roster.LANCELOT_ID);editor.recipe.skills={};editor.recipe.weapon="weapon:bow"
	editor.skill_level_picker.value=1;editor.refresh_loadout()
	choose_preset(editor,"Kaz skills")
	check(editor.catalog.sanitize_loadout(editor.recipe)==expected,"Opening a preset restores the complete compatible playtest loadout")
	check(editor.skill_pickers.all(func(picker):return not str(picker.get_selected_metadata()).is_empty()) and editor.character_picker.get_selected_metadata()==expected.character,"Visible skill pickers and fighter match the reopened preset")
	editor.select_file(true)
	var dialog:FileDialog=editor.get_children().filter(func(node):return node is FileDialog)[0]
	dialog.file_selected.emit(store+".export.json");await process_frame
	check(editor.catalog.sanitize_loadout(UI.Lab.read(store+".export.json").get("loadout"))==expected,"JSON export includes the selected skills")
	editor.recipe.skills={};editor.skill_level_picker.value=1;editor.refresh_loadout()
	editor.select_file(false)
	dialog=editor.get_children().filter(func(node):return node is FileDialog)[0]
	dialog.file_selected.emit(store+".export.json");await process_frame
	check(editor.catalog.sanitize_loadout(editor.recipe)==expected,"JSON import restores selected skills and their level")
	editor.recipe.skills={};editor.refresh_loadout();editor.preset_name.text="Empty skills";editor.save_named()
	choose_preset(editor,"Kaz skills");choose_preset(editor,"Empty skills")
	check(editor.recipe.skills.is_empty() and editor.skill_pickers.all(func(picker):return picker.get_selected_metadata()==""),"An intentionally empty saved loadout clears all six slots")
	var bad={"character":expected.character,"weapon":"unknown","skills":{"equip":"bad","surge":42,"special_4":"shin/qigong","bogus":"kazi/fire"},"skill_level":INF}
	var cleaned=editor.catalog.sanitize_loadout(bad)
	check(cleaned.weapon=="" and cleaned.skill_level==1 and cleaned.skills=={"special_4":"kazi/qigong"},"Imports reject unknown skills, slots and levels and migrate valid aliases")
	editor.storage.presets["Older preset"]={"character/%d"%expected.character:{"max_hp":750}}
	editor.refresh_presets("Kaz skills")
	choose_preset(editor,"Kaz skills")
	choose_preset(editor,"Older preset")
	check(editor.catalog.sanitize_loadout(editor.recipe)==expected,"Older presets without a saved loadout keep the current skill setup")
	choose_preset(editor,"Kaz skills")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(OUTPUT+"saved-six-skills.png")==OK,"Rendered the restored six-slot setup")
	var previous=game.get_instance_id()
	editor.play(false)
	for i in 600:
		await process_frame
		if current_scene!=null and current_scene.get_instance_id()!=previous:break
	var trial=current_scene
	for i in 6:await physics_frame
	check(trial.balance_lab_trial.get("skills")==expected.skills and trial.balance_lab_trial.get("skill_level")==9,"Play draft receives the restored six skills and their saved level")
	check(trial.player.model.current_weapon()=="sword" and trial.player.character_id==expected.character,"The restored loadout reaches actual gameplay with its compatible weapon")
	check(trial.player.spell_loadout.numbered_slots.size()==6 and trial.player.spell_loadout.numbered_slots.map(func(slot):return trial.player.spell_loadout.spell_for(expected.character,slot[1]))==skills,"All six saved skills reach the real numbered HUD slots")
	check(skills.all(func(skill):return UI.Skills.level_for(trial.player,skill)==9),"The saved skill level applies to all six actual gameplay routes")
	for path in [store,store+".export.json",preferences]:DirAccess.remove_absolute(path)
	print("LAB_LOADOUT_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
