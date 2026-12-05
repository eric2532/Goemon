extends SceneTree

const Title=preload("res://scenes/forest_title.tscn")
const Lab=preload("res://scripts/forest/balance_lab_values.gd")
const UI=preload("res://scripts/forest/balance_lab_ui.gd")
const Data=UI.Data
const OUTPUT="res://build/Other Files/Asset Toolkit/Balance Lab/"
var checks=0
var failures=0
var store="/tmp/east-gate-lab-fixture-%d.json"%OS.get_process_id()
var preferences="/tmp/east-gate-lab-fixture-%d.cfg"%OS.get_process_id()

func _initialize():
	create_timer(180,true,false,true).timeout.connect(func():printerr("BALANCE_LAB_TIMEOUT");quit(1))
	run.call_deferred()

func expect(test:bool,description:String):
	checks+=1
	if test:print("PASS ",description)
	else:failures+=1;printerr("FAIL ",description)

func button(root_:Node,words:String)->Button:
	for child in root_.get_children():
		if child is Button and child.text.nocasecmp_to(words)==0:return child
		var found=button(child,words)
		if found!=null:return found
	return null

func field_row(editor:Control,key:String)->HBoxContainer:
	for line in editor.rows.get_children():
		if line.get_meta("row").key==key:return line
	return null

func enter_number(row:HBoxContainer,number:String):
	var input:LineEdit=row.get_child(2)
	input.text=number
	input.text_submitted.emit(number)

func next_scene(previous:Node)->Node:
	var previous_id=previous.get_instance_id()
	for i in 240:
		await process_frame
		if current_scene!=null and current_scene.get_instance_id()!=previous_id:
			for j in 6:await physics_frame
			return current_scene
	return null

func screenshot(filename:String):
	if DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(OUTPUT+filename)==OK,"Rendered "+filename)

func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verify-lab-restart="):
			var path=arg.trim_prefix("--verify-lab-restart=")
			var saved=Lab.read(path)
			expect(saved.get("presets",{}).get("Habaru Trial",{}).get("boss/habaru",{}).get("hp_per_level")==100.0 and Lab.active(path).is_empty(),"A new process reads the named preset and restored stock")
			var growth:Dictionary=saved.get("presets",{}).get("Habaru Trial",{}).get(Lab.ATTACK_SPEED_GROUP,{})
			expect(growth.get("health_per_level")==25.0 and is_equal_approx(float(growth.get("attack_per_level",0)),.05)
				and growth.get("points_per_level")==2,"A new process reads the saved shared level-up gains")
			DirAccess.remove_absolute(path)
			quit(1 if failures else 0)
			return
	var retained_store=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--retain-lab-preset="):retained_store=arg.trim_prefix("--retain-lab-preset=")
	if not retained_store.is_empty():store=retained_store
	root.size=Vector2i(1280,800)
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	var title=Title.instantiate()
	title.settings_path=preferences
	title.balance_lab_path=store
	root.add_child(title);current_scene=title
	for i in 3:await process_frame
	var stock_hp:float=title.balance_value(Data.Roster.KAZI_ID,"max_hp")
	var menu=title.find_child("ForestBalanceLab",true,false)
	expect(menu is Button,"Development mode menu offers Balance Lab")
	if menu==null:quit(1);return
	menu.pressed.emit()
	var editor=title.find_child("BalanceLab",true,false)
	expect(editor is UI,"Menu opens the working editor")
	if editor==null or editor.catalog==null:quit(1);return
	var xp_group=Data.Team.XP_BALANCE_GROUP
	expect(editor.catalog.entries[0].size()==Data.Roster.CROSSGATE.size()+2 and editor.catalog.entry(xp_group).label=="Shared XP thresholds","Fighters have one XP editor and one base attack speed editor")
	expect(editor.catalog.entries[2].size()==21,"Every equipped weapon is indexed")
	expect(editor.catalog.encounters.size()==Data.Survival.Catalog.build().size(),"All retained Survival waves are indexed")
	var migrated_fight=editor.catalog.sanitize({"wave/9001":{"enemy_count":20,"live_cap":10},"wave/9000":{"live_cap":14},
		"phase/9002/0/east_region_sprites/19/241":{"level":4},"wave_roster/9019":{"phase_0/0":{"hp":777}},
		"wave_roster/9000":{"phase_0/0":{"damage":33}}})
	expect(migrated_fight.get("wave/9000",{})=={"enemy_count":20,"live_cap":14} and migrated_fight.has("phase/9000/0/east_region_sprites/19/241")
		and migrated_fight.get("wave_roster/9000",{}).get("phase_0/0",{})=={"damage":33.0,"hp":777.0},
		"Presets for equivalent fights transfer to the retained fight with its edits taking priority")
	expect(editor.catalog.entries[3].size()>20 and editor.catalog.entries[1].size()>300,"Enemy types, boss phases and supported skills are indexed")
	var fighter:int=Data.Roster.KAZI_ID
	var character="character/%d"%fighter
	var second_fighter:int=Data.Roster.RUBY_ID
	var second_character="character/%d"%second_fighter
	var base_damage_field=Data.Skills.BASE_ATTACK_DAMAGE_FIELD
	var enemy_defaults=Data.Survival.ENEMY_DEFAULTS_GROUP
	var speed_group=Lab.ATTACK_SPEED_GROUP
	var speed_field=Lab.ATTACK_SPEED_FIELD
	expect(editor.catalog.entry(speed_group).label=="Shared attack speed & level-up stats","Shared level-up gains are grouped with base attack speed")
	var prior_speed={character:{"attack_speed":1.25},second_character:{"attack_speed":1.25}}
	expect(editor.catalog.sanitize(prior_speed).get(speed_group,{}).get(speed_field)==125.0,"Matching older attack speeds carry over in percent")
	prior_speed[second_character].attack_speed=1.5
	expect(editor.catalog.sanitize(prior_speed).is_empty(),"Conflicting older attack speeds inherit 100%")
	prior_speed[speed_group]={speed_field:80}
	expect(editor.catalog.sanitize(prior_speed)[speed_group][speed_field]==80.0,"An explicit shared attack speed has priority")
	prior_speed.erase(second_character)
	prior_speed[speed_group]={Lab.HIT_COMBO_SPEED_FIELD:0}
	var migrated_speed:Dictionary=editor.catalog.sanitize(prior_speed)[speed_group]
	expect(migrated_speed.get(speed_field)==125.0 and migrated_speed.get(Lab.HIT_COMBO_SPEED_FIELD)==0.0,"Adding a zero combo bonus preserves the migrated base speed")
	var old_growth={character:{"health_per_level":25.0,"defense_per_level":4.0,"vitality_health":125.0},
		second_character:{"health_per_level":25.0,"defense_per_level":5.0}}
	var converted:Dictionary=editor.catalog.sanitize(old_growth)
	expect(converted.get(speed_group,{}).get("health_per_level")==25.0
		and not converted.get(speed_group,{}).has("defense_per_level")
		and converted.get(character,{})=={"vitality_health":125.0} and not converted.has(second_character),
		"Legacy matching gains become shared, conflicting gains inherit stock, and rank gains stay on their fighter")
	old_growth[speed_group]={"health_per_level":30.0,"defense_per_level":6.0}
	converted=editor.catalog.sanitize(old_growth)
	expect(converted.get(speed_group,{})=={"health_per_level":30.0,"defense_per_level":6.0},"Shared level-up gains take precedence over legacy values")
	var old_xp={"character_xp/%d"%fighter:{"9":99,"10":100},"character_xp/%d"%second_fighter:{"9":125,"10":100},
		character:{"xp_per_level":20,"xp_flat":5,"max_hp":750}}
	var migrated=editor.catalog.sanitize(old_xp)
	var inherited:Dictionary=migrated.get(xp_group,{})
	var character_edits:Dictionary=migrated.get(character,{})
	expect(inherited.get("10")==100 and inherited.get("xp_per_level")==20 and inherited.get("xp_flat")==5 and not inherited.has("9")
		and character_edits.get("max_hp")==750 and character_edits.size()==1 and migrated.size()==2,
		"Older presets keep matching XP and other edits, and inherit for conflicting thresholds: "+str(migrated))
	old_xp[xp_group]={"9":110}
	expect(editor.catalog.sanitize(old_xp)[xp_group]["9"]==110,"Explicit shared XP wins over older values")
	expect(editor.catalog.sanitize({character:{"damage_mult":1.5}})[character].get("damage_mult")==1.5,"Older multiplier presets keep their damage")
	expect(editor.catalog.sanitize({character:{"damage_mult":1.5,base_damage_field:75}})[character]=={base_damage_field:75},"A direct base number replaces the older multiplier")
	var wave:int=editor.catalog.encounters.find_custom(func(row):return row.key=="habaru")+1
	expect(wave>1,"熊弟 is selectable")
	editor.recipe.merge({"character":fighter,"weapon":"weapon:sword","level":9,"wave":wave,"skill_level":4,"skills":{"equip":Data.Spells.MEDITATION}},true)
	editor.refresh_loadout()
	editor.level_picker.value=9
	editor.wave_picker.select(wave-1)
	editor.skill_level_picker.value=4
	editor.selected=character;editor.refresh_editor()
	var hp_row:HBoxContainer
	for line in editor.rows.get_children():
		if line.get_meta("row").key=="max_hp":hp_row=line
	expect(hp_row!=null,"Character base HP has its own editable field")
	if hp_row==null:quit(1);return
	expect(hp_row.find_child("StatIcon",true,false).texture==UI.Icons.STATS.vitality,"Character HP reuses the heart from Equipment")
	expect(not editor.catalog.fields(editor.catalog.entry(character),editor.recipe).any(func(row):return row.key=="attack_speed"),"Fighter rows omit the old individual base attack speed control")
	expect(not editor.catalog.fields(editor.catalog.entry(character),editor.recipe).any(func(row):return row.key in [
		"health_per_level","attack_per_level","magic_per_level","defense_per_level","magic_defense_per_level","points_per_level"]),
		"Fighter rows omit the shared automatic growth controls")
	var hp_field=hp_row.get_child(2)
	hp_field.text="750"
	hp_field.text_submitted.emit(hp_field.text)
	expect(editor.draft.get(character,{}).get("max_hp")==750,"Editing the visible field changes the draft")
	hp_row.get_child(4).pressed.emit()
	expect(not editor.draft.has(character),"Reset restores the original field")
	hp_field.text="750"
	hp_field.text_submitted.emit(hp_field.text)
	var base_row:=field_row(editor,base_damage_field)
	expect(base_row!=null and float(base_row.get_child(1).text)==50.0,"Character base damage shows the actual stock number")
	if base_row==null:quit(1);return
	expect(base_row.find_child("StatIcon",true,false).texture==UI.Icons.STATS.attack,"Base attack damage uses the sword icon")
	enter_number(base_row,"75")
	expect(base_row.get_child(3).text=="75","Character base damage accepts a direct number")
	base_row.get_child(4).pressed.emit()
	expect(float(base_row.get_child(3).text)==50.0,"Reset shows the original base damage")
	enter_number(base_row,"75")
	editor.selected=xp_group;editor.refresh_editor()
	var flat_xp:=field_row(editor,Data.Team.XP_BALANCE_FLAT_FIELD)
	expect(flat_xp!=null and flat_xp.get_child(3).text=="144","Default XP starts with the stock amount at the selected level")
	if flat_xp==null:quit(1);return
	enter_number(flat_xp,"120")
	var xp_row:HBoxContainer
	for line in editor.rows.get_children():
		if line.get_meta("row").key=="9":xp_row=line
	expect(xp_row!=null and xp_row.get_child(3).text=="120","The shared row inherits the direct XP amount at level nine")
	if xp_row==null:quit(1);return
	var xp_field=xp_row.get_child(2)
	xp_field.text="99"
	xp_field.text_submitted.emit(xp_field.text)
	expect(xp_row.get_child(3).text=="99","Editing a level threshold takes priority over the default")
	xp_row.get_child(4).pressed.emit()
	expect(xp_row.get_child(3).text=="120","Reset inherits the shared XP amount")
	xp_field.text="99"
	xp_field.text_submitted.emit(xp_field.text)
	for entry in [character,second_character]:
		editor.selected=entry;editor.refresh_editor()
		expect("99 XP to next level" in editor.summary.text,"The fighter preview uses the shared threshold: "+entry)
	editor.selected=speed_group;editor.refresh_editor()
	var speed_row=editor.rows.get_child(0)
	var speed_icon=speed_row.find_child("StatIcon",true,false)
	expect(speed_icon!=null and speed_icon.texture==UI.Icons.STATS.attack_speed,"Shared speed uses the lightning icon from Equipment")
	expect(speed_row.get_child(1).text=="100%" and speed_row.get_child(3).text=="100%","Stock attack speed displays as 100%")
	var speed_input=speed_row.get_child(2)
	speed_input.text="150%"
	speed_input.text_submitted.emit(speed_input.text)
	expect(speed_row.get_child(3).text=="150%" and editor.draft[speed_group][speed_field]==150.0,"The editor accepts a percent value")
	speed_row.get_child(4).pressed.emit()
	expect(speed_row.get_child(3).text=="100%","Reset restores 100% base attack speed")
	speed_input.text="150"
	speed_input.text_submitted.emit(speed_input.text)
	for i in [1,2]:
		var row=editor.rows.get_child(i)
		var original="10%" if i==1 else "5%"
		var revised="12.5%" if i==1 else "7.5%"
		expect(row.get_child(1).text==original and row.get_child(3).text==original,"Combo bonus shows its original percentage")
		var input=row.get_child(2)
		input.text=revised
		input.text_submitted.emit(revised)
		expect(row.get_child(3).text==revised,"Combo bonus accepts the edited percentage")
		row.get_child(4).pressed.emit()
		expect(row.get_child(3).text==original,"Reset restores the original combo bonus")
		input.text=revised
		input.text_submitted.emit(revised)
	var growth_attack=field_row(editor,"attack_per_level")
	var growth_hp=field_row(editor,"health_per_level")
	expect(growth_hp!=null and growth_attack!=null,"The shared panel exposes automatic HP and attack growth")
	if growth_hp==null or growth_attack==null:quit(1);return
	expect(growth_attack.get_child(1).text=="3%" and growth_attack.get_child(3).text=="3%","Stock attack growth is shown as three percent per level")
	enter_number(growth_attack,"5%")
	expect(growth_attack.get_child(3).text=="5%" and is_equal_approx(float(editor.draft[speed_group].attack_per_level),.05),
		"The shared panel accepts percent growth and stores the gameplay multiplier")
	growth_attack.get_child(4).pressed.emit()
	expect(growth_attack.get_child(3).text=="3%","Reset restores the stock percentage growth")
	enter_number(growth_attack,"5%")
	expect(float(growth_hp.get_child(3).text)==20.0,"Stock HP growth is 20 per level")
	enter_number(growth_hp,"25")
	enter_number(field_row(editor,"magic_per_level"),"7%")
	enter_number(field_row(editor,"defense_per_level"),"4")
	enter_number(field_row(editor,"magic_defense_per_level"),"5")
	enter_number(field_row(editor,"points_per_level"),"2")
	var old_resource_gains={"mana_per_level":4.0,"mana_regen_per_level":.25,"health_regen_per_level":.5}
	expect(old_resource_gains.keys().all(func(key):return field_row(editor,key)==null)
		and editor.catalog.sanitize({speed_group:old_resource_gains}).is_empty(),
		"Automatic resource gains are absent from the shared editor and ignored on preset load")
	editor.search.text="shared attack speed";editor.refresh_entries()
	expect(editor.entries.item_count==1,"Shared attack speed is searchable")
	editor.search.clear();editor.refresh_entries()
	await screenshot("Shared attack speed.png")
	editor.change_category(0)
	editor.selected=character;editor.refresh_entries()
	expect("Base attack speed 150" in editor.summary.text,"Fighter previews show the shared base attack speed")
	await screenshot("Character stat icons.png")
	editor.set_override("weapon/weapon:sword","attack",175.0)
	editor.set_override("character_weapon/%d/weapon:sword"%fighter,"attack",230.0)
	editor.set_override("skill/kazi/qigong","count",5)
	editor.set_override("skill/shin/meditation","cooldown",3.0)
	editor.set_override("weapon_skill/weapon:sword/shin/meditation","cooldown",2.0)
	editor.set_override("boss/habaru","hp_per_level",100.0)
	editor.set_override("boss/habaru","defense",.5)
	editor.set_override("boss/habaru","move_scale",1.5)
	editor.set_override("wave/habaru","level_offset",2)
	editor.set_override("wave/habaru","hp_scale",1.5)
	editor.set_override("wave/habaru","enemy_count",0)
	editor.set_override("wave/habaru","themed_count",0)
	editor.set_override("wave/habaru","reward","weapon:SW016")
	editor.change_category(3)
	editor.selected="skill/shin/meditation";editor.refresh_entries()
	var flat_heal:=field_row(editor,"flat_heal")
	expect(flat_heal!=null and float(flat_heal.get_child(3).text)==0.0,"明鏡止水 starts with zero flat healing")
	if flat_heal==null:quit(1);return
	enter_number(flat_heal,"35")
	editor.pair.button_pressed=true
	flat_heal=field_row(editor,"flat_heal")
	expect(float(flat_heal.get_child(3).text)==35.0,"The sword pairing inherits the shared flat heal")
	enter_number(flat_heal,"50")
	expect("Heal 50 HP + 8% of missing HP" in editor.summary.text,"The preview adds flat HP to the level-four missing-HP heal")
	var missing_heal:=field_row(editor,"rule_healing")
	enter_number(missing_heal,"0")
	expect("Heal 50 HP + 0% of missing HP" in editor.summary.text,"A zero healing multiplier previews a flat-only heal")
	missing_heal.get_child(4).pressed.emit()
	await screenshot("Meditation flat heal.png")
	editor.pair.button_pressed=false
	editor.selected="skill/kazi/fire";editor.refresh_editor()
	expect("75 × 8 = 600 damage" in editor.summary.text,"Fire shows the fighter base times its skill-level coefficient")
	editor.selected="skill/kazi/qigong";editor.refresh_editor()
	editor.show_compatibility()
	var info:AcceptDialog
	for child in editor.get_children():
		if child is AcceptDialog:info=child
	expect(info!=null and "Fighters:" in info.get_child(0).text,"Skill compatibility lists fighters and weapons in a readable dialog")
	if info!=null:info.hide();info.queue_free()
	editor.change_category(1)
	expect(editor.selected==enemy_defaults,"Shared defaults open at the top of Enemies & bosses")
	var enemy_damage:=field_row(editor,"damage")
	var enemy_xp:=field_row(editor,"xp")
	if enemy_damage==null or enemy_xp==null:quit(1);return
	var inherited_enemy_damage:float=float(enemy_damage.get_child(3).text)
	enter_number(enemy_damage,"75")
	enter_number(enemy_xp,"12")
	expect(float(enemy_damage.get_child(3).text)==75 and float(enemy_xp.get_child(3).text)==12,"Enemy defaults preview damage and XP as numbers")
	enemy_damage.get_child(4).pressed.emit()
	expect(is_equal_approx(float(enemy_damage.get_child(3).text),inherited_enemy_damage),"Reset restores the inherited enemy damage at the selected wave's edited level")
	enter_number(enemy_damage,"75")
	editor.set_override("wave/habaru","enemy_xp",14.0)
	editor.set_override("boss/habaru","damage",65.0)
	editor.search.text="熊弟";editor.refresh_entries()
	editor.selected="boss/habaru";editor.refresh_editor()
	expect("4,050" in editor.summary.text or "4050" in editor.summary.text,"熊弟 preview resolves 27 × 100 HP × 1.5 per copy")
	await screenshot("Editor.png")
	var roster:Array=editor.catalog.wave_roster(editor.draft,wave-1)
	expect(roster.size()==1 and roster[0].members.size()==2,"A wave roster groups identical escorts and excludes disabled arrivals")
	var roster_boss:Dictionary=roster[0].members[0]
	expect(roster_boss.count==4 and roster_boss.hp==4050.0 and roster_boss.damage==65.0 and roster_boss.xp==14.0
		and is_equal_approx(roster_boss.speed,5.7),"The wave roster shows the resolved stats and count per boss type")
	var stock_roster:Array=editor.catalog.wave_roster({},wave-1)
	expect(stock_roster[1].members[0].count==64,"The stock 熊弟 wave includes all scheduled themed reinforcements")
	var totals_match=true
	for at in editor.catalog.encounters.size():
		var scheduled:Array=editor.catalog.wave_roster({},at)
		var roster_total:=0
		for group in scheduled:
			for member in group.members:roster_total+=int(member.count)
		var spec:Dictionary=editor.catalog.encounters[at]
		var wave_defaults=Data.Survival.wave_values({},spec,at)
		var phase_members:int=spec.phases.reduce(func(total,phase):return total+phase.size(),0)
		totals_match=totals_match and roster_total==wave_defaults.enemy_count+wave_defaults.boss_copies*(wave_defaults.themed_count+phase_members)
	expect(totals_match,"Every wave roster accounts for its full scheduled spawn budget")
	button(editor,"Waves").pressed.emit()
	expect(editor.wave_heading.visible and not editor.field_heading.visible and editor.entries.item_count==editor.catalog.encounters.size(),"Waves opens to the roster with boss size")
	expect(editor.rows.get_child(1).get_child(1).text=="4" and editor.rows.get_child(1).get_child(2).text=="4050","The visible row shows four copies and HP per copy")
	expect(button(editor,"Advanced tuning")==null,"Wave Advanced tuning is removed")
	editor.selected="wave/default";editor.refresh_entries()
	expect(editor.selected=="wave/habaru","An older advanced-page selection reopens on the chosen wave")
	await screenshot("Wave roster.png")
	var tuned_draft:Dictionary=editor.draft
	editor.draft={}
	editor.refresh_editor()
	await screenshot("Stock wave roster.png")
	editor.draft=tuned_draft
	editor.refresh_editor()
	var roster_key=Data.Survival.ROSTER_PREFIX+"habaru"
	var boss_line:HBoxContainer=editor.rows.get_child(1)
	var boss_id:String=boss_line.get_meta("member")
	var boss_count:LineEdit=boss_line.get_child(1)
	boss_count.text="0"
	boss_count.text_submitted.emit(boss_count.text)
	expect(boss_count.text=="0" and "36 scheduled enemies" in editor.summary.text,"The count field can remove every scheduled copy of a boss")
	boss_count.clear()
	boss_count.text_submitted.emit(boss_count.text)
	expect(boss_count.text=="4" and not editor.draft.has(roster_key),"Clearing the count restores the inherited four copies")
	var new_values=["3","4100","68","16","4.2"]
	for i in new_values.size():
		var cell:LineEdit=boss_line.get_child(i+1)
		cell.text=new_values[i]
		cell.text_submitted.emit(cell.text)
	var edited:Dictionary=editor.catalog.sanitize(editor.draft)[roster_key][boss_id]
	expect(edited=={"count":3,"hp":4100.0,"damage":68.0,"xp":16.0,"speed":4.2},"The five roster cells persist as wave-specific numeric edits")
	var invalid={roster_key:{"phase_999/0":{"hp":12},"swarm/0":{"count":1.5,"speed":999}}}
	expect(editor.catalog.sanitize(invalid).is_empty(),"Imports reject invalid roster rows, fractional counts and unreachable speeds")
	await screenshot("Editable wave roster.png")
	editor.preset_name.text="Habaru Trial"
	editor.save_named()
	var saved=Lab.read(store)
	expect(editor.catalog.sanitize(saved.presets.get("Habaru Trial",{}))==editor.catalog.sanitize(editor.draft),"Named preset survives a fresh read")
	expect(Lab.active(store).is_empty(),"Saving a preset leaves Survival on stock")
	var export_path=store+".export.json"
	expect(Lab.write(export_path,{"name":"Habaru Trial","overrides":editor.draft})==OK and editor.catalog.sanitize(Lab.read(export_path).overrides)==editor.catalog.sanitize(editor.draft),"Export and import preserve all values")
	expect(editor.catalog.sanitize({"wave/habaru":{"live_cap":999,"reward":"invalid"}}).is_empty(),"Import rejects invalid values")
	var wave_settings=button(editor,"Wave settings")
	expect(wave_settings!=null and wave_settings.get_index()==button(editor,"Waves").get_index()+1,"Wave settings appears directly after Waves")
	if wave_settings==null:quit(1);return
	wave_settings.pressed.emit()
	expect(editor.wave_settings_panel.visible and not editor.editor_split.visible,"Wave settings opens the playtest panel")
	editor.wave_range.text="30-10"
	expect(not editor.save_wave_settings(),"A reversed range shows an input error")
	editor.wave_range.text="10-30"
	editor.wave_range.text_submitted.emit(editor.wave_range.text)
	expect(editor.recipe.wave_start==10 and editor.recipe.wave_end==30,"A typed range includes both endpoints")
	editor.wave_range.text="%d-%d"%[wave,wave+1]
	editor.wave_gap.text="2"
	editor.wave_gap.text_submitted.emit(editor.wave_gap.text)
	expect(editor.recipe.wave_start==wave and editor.recipe.wave_end==wave+1 and editor.recipe.wave_gap==2.0,"The playtest remembers the range and countdown")
	editor.spawn_gap.text="-1"
	expect(not editor.save_wave_settings() and not editor.recipe.has("spawn_gap"),"A negative spawn interval is rejected")
	editor.spawn_gap.text="0.4"
	editor.spawn_gap.text_submitted.emit(editor.spawn_gap.text)
	expect(editor.recipe.get("spawn_gap")==0.4,"The playtest accepts a fractional spawn interval in seconds")
	editor.recipe.wave=wave+2
	await screenshot("Wave settings.png")
	editor.play(false)
	var game=await next_scene(title)
	expect(game!=null and game.model.phase=="wave","Play Draft enters the real Survival fight")
	if game==null:quit(1);return
	expect(game.east_gate_survival.index==wave-1 and game.model.team_progression.level==9,"Selected wave and level reach the fight")
	expect(game.east_gate_survival.last_wave_index()==wave and game.east_gate_survival.wave_settings.intermission==2.0,"Draft starts at the range's first wave with the chosen countdown")
	expect(game.east_gate_survival.arrival_gap_override==0.4,"Draft uses the chosen spawn interval")
	expect(game.model.team_progression.kills_required()==99,"The level-nine XP threshold reaches progression")
	expect(game.player.max_hp==950 and game.player.hp==950,"Base HP and per-level growth reach the live character")
	var progress=game.model.team_progression
	expect(progress.stat_health_bonus()==200 and is_equal_approx(progress.stat_damage_multiplier(),1.4)
		and is_equal_approx(progress.stat_magic_multiplier(),1.56) and progress.stat_defense()==32
		and progress.stat_magic_defense()==40 and progress.stat_points==16,"The selected level uses the shared HP, attack, magic, defenses and stat point gains")
	expect(is_equal_approx(game.player.base_attack_speed_multiplier(),2.07) and game.player.accessory_bonuses.get("attack_speed")==.15,"150% base speed keeps the sword's original +15% bonus")
	expect(Data.Roster.CROSSGATE.keys().all(func(id):return game.balance_value(id,"attack_speed")==1.5),"Every Cross Gate fighter resolves the same base attack speed")
	expect(game.player.accessory_bonuses.get("attack")==230.0 and Data.Skills.basic_damage({},game.player)==305.0,"Normal damage adds the unchanged weapon bonus to the new character base")
	expect(is_equal_approx(Data.Skills.damage(game.player,{"skill_rules":{"damage":1.1}},250.0),605.0*1.1),"Physical skill damage scales the base before adding the weapon bonus")
	expect(is_equal_approx(game.player.magic_spell_damage(400.0),600.0*game.player.base_damage_multiplier()+game.player.base_magic_damage()),"The live spell uses base times its skill coefficient plus existing magic power")
	expect(Data.Skills.effective(game.player,"kazi/qigong","count")==5,"A skill count override replaces the authored level count")
	expect(Data.Skills.level_for(game.player,Data.Spells.MEDITATION)==4,"Selected skill level reaches the live loadout")
	for i in 60:
		if game.player.is_on_floor():break
		await physics_frame
	game.player.hp-=100
	game.player.spell_loadout.number_input(1,true)
	game.player.spell_loadout.number_input(1,false)
	expect(game.player.active_ability.shin_meditation_cooldown>1.8 and game.player.active_ability.shin_meditation_cooldown<=2.0,"Real skill activation uses the weapon–skill cooldown")
	expect(game.player.mana<game.player.max_mana,"Real cast spends mana")
	var meditation=game.player.active_ability
	expect(game.player.hp==game.player.max_hp-100 and meditation.ticket.get("meditation_flat_heal")==50,"Numbered cast snapshots the sword flat heal before restoring HP")
	game.player.hp-=50
	meditation.tick(meditation.duration)
	expect(is_equal_approx(game.player.hp,game.player.max_hp-88),"Completion restores 50 HP plus 8% of the 150 HP missing when the cast finishes")
	var meditation_pair:Dictionary=game.balance_lab_values["weapon_skill/weapon:sword/shin/meditation"]
	meditation_pair.rule_healing=0.0
	meditation.clear_cooldowns()
	game.player.hp=game.player.max_hp-100
	game.player.spell_loadout.number_input(1,true)
	game.player.spell_loadout.number_input(1,false)
	meditation_pair.erase("rule_healing")
	meditation.tick(meditation.duration)
	expect(game.player.hp==game.player.max_hp-50,"A zero multiplier at cast start restores exactly the flat HP")
	meditation.clear_cooldowns()
	game.player.hp=game.player.max_hp-20
	game.player.spell_loadout.number_input(1,true)
	game.player.spell_loadout.number_input(1,false)
	meditation.tick(meditation.duration)
	expect(game.player.hp==game.player.max_hp,"The combined heal caps at maximum HP")
	var survival=game.east_gate_survival
	for i in 120:
		if survival.live().filter(func(row):return row.survival_primary).size()==3:break
		await physics_frame
	var bosses=survival.live().filter(func(row):return row.survival_primary)
	expect(bosses.size()==3 and survival.themed_arrivals==[0,0,0,0],"The boss phase uses exactly the three copies entered in the roster")
	game.army_runtime.finish_integration();game.army_runtime.import_arrivals()
	expect(bosses.size()==3 and bosses.all(func(row):return game.army_runtime.unit_state(game.army_runtime.handles[row.id]).max_hp==4100.0),"Each native 熊弟 receives the 4,100 HP entered in the roster")
	for i in 240:
		if survival.live().any(func(row):return not row.survival_primary):break
		await physics_frame
	var escorts=survival.live().filter(func(row):return not row.survival_primary)
	var source_damage:float=survival.bank.STATS.damage
	expect(not escorts.is_empty() and escorts.all(func(row):return is_equal_approx(row.damage_scale*source_damage,75.0)),"Spawned escorts inherit the shared enemy damage")
	expect(not bosses.is_empty() and bosses.all(func(row):return is_equal_approx(row.damage_scale*source_damage,68.0)),"Each spawned boss uses the attack damage entered in the roster")
	expect(not bosses.is_empty() and is_equal_approx(bosses[0].survival_tune[1]*survival.bank.STATS.speed,4.2),"Native imports the move speed entered in the roster")
	expect(bosses.all(func(row):return row.xp_reward_tenths==160) and escorts.all(func(row):return row.xp_reward_tenths==140),"Roster XP affects the boss while escorts inherit the wave amount")
	if not bosses.is_empty():
		var handle:int=game.army_runtime.handles[bosses[0].id]
		var hit:Dictionary=game.army_runtime.apply_hit(handle,{"amount":100.0,"accuracy":100.0,"magical":true})
		expect(is_equal_approx(hit.hp,4050.0),"Native enemy defense mitigates damage")
	await screenshot("Draft fight.png")
	game.player.active_ability.cancel(true)
	game.player.active_ability.start_attack(false,false)
	expect(game.player.active_ability.ticket.get("normal_attack_damage")==305.0,"A real attack snapshots the new base plus its weapon damage")
	var combo=game.player.active_ability
	var chain=game.player.attack_chain
	chain.confirm(combo.ticket)
	chain.confirm(combo.ticket)
	expect(combo.primary_combo_speed()==1.125 and chain.multiplier()==1.0,"The first confirmed attack adds one edited hit step and starts the attack chain")
	combo.cancel(true)
	combo.start_attack(false,false)
	expect(combo.ticket.primary_combo_speed==1.125,"The next normal attack uses the edited hit-combo speed")
	chain.confirm(combo.ticket)
	expect(combo.primary_combo_speed()==1.25 and is_equal_approx(chain.multiplier(),1.075),"The second confirmed attack uses both edited bonus amounts")
	combo.cancel(true)
	combo.start_attack(false,false)
	expect(is_equal_approx(combo.primary_attack_tempo(),2.07*1.25*1.075),"Both bonuses multiply the live attack tempo")
	game.player.select_character(second_fighter)
	expect(game.player.combat_tuning("attack_speed")==1.5,"The shared attack speed survives a fighter switch in combat")
	expect(game.player.character_id==second_fighter and progress.kills_required()==99,"Changing fighters keeps the live XP threshold")
	expect(Data.Skills.character_base_damage(game.player)==50.0,"Another fighter retains their original base damage")
	expect(progress.stat_health_bonus()==200 and is_equal_approx(progress.stat_damage_multiplier(),1.4)
		and is_equal_approx(progress.stat_magic_multiplier(),1.56) and progress.stat_defense()==32
		and progress.stat_magic_defense()==40 and progress.stat_points==16,"Changing fighters retains all shared growth")
	var max_hp_before_level:float=game.player.max_hp
	var resources_before_level=[game.player.max_mana,game.player.mana_regeneration(),game.player.health_regeneration()]
	game.award_team_kill(980)
	expect(progress.level==9,"The live fight stays below the shared XP threshold")
	game.award_team_kill(10)
	expect(progress.level==10,"The live run levels up at the shared threshold")
	expect(is_equal_approx(game.player.max_hp,max_hp_before_level+25) and progress.stat_health_bonus()==225
		and is_equal_approx(progress.stat_damage_multiplier(),1.45) and is_equal_approx(progress.stat_magic_multiplier(),1.63)
		and progress.stat_defense()==36 and progress.stat_magic_defense()==45 and progress.stat_points==18,
		"The live level-up grants the configured shared increases to the second fighter")
	expect(resources_before_level==[game.player.max_mana,game.player.mana_regeneration(),game.player.health_regeneration()],
		"Leveling up leaves mana and regeneration at their current values until a card is picked")
	game.show_pause()
	var retry=button(game,"Retry same setup")
	expect(retry!=null,"Trial pause offers an exact retry")
	if retry==null:quit(1);return
	retry.pressed.emit()
	var retried=await next_scene(game)
	expect(retried!=null and retried.player.max_hp==950 and retried.run_seed==90824,"Retry keeps the setup and seed")
	if retried==null:quit(1);return
	expect(retried.east_gate_survival.index==wave-1 and retried.east_gate_survival.last_wave_index()==wave,"Retry starts the selected range again")
	expect(retried.east_gate_survival.arrival_gap_override==0.4,"Retry preserves the spawn interval")
	retried.show_pause()
	var compare=button(retried,"Switch to stock and retry")
	expect(compare!=null,"Trial pause offers stock comparison")
	if compare==null:quit(1);return
	compare.pressed.emit()
	var stock=await next_scene(retried)
	expect(stock!=null and stock.balance_lab_values.is_empty(),"Stock comparison bypasses the draft")
	if stock==null:quit(1);return
	stock.set_physics_process(false)
	var arrivals=stock.east_gate_survival
	var on_schedule:bool=arrivals.arrival_clock>0.0
	var all_sides:bool=false
	for i in arrivals.pending.size():
		var before:int=arrivals.live().size()
		arrivals.tick(arrivals.arrival_clock-.01)
		on_schedule=on_schedule and arrivals.live().size()==before
		arrivals.tick(.011)
		on_schedule=on_schedule and arrivals.live().size()==before+1 and arrivals.arrival_clock==0.4
		all_sides=range(4).all(func(side):return not arrivals.live(side).is_empty())
		if not on_schedule or all_sides:break
	expect(on_schedule and all_sides,"Stock playtest releases real enemies from all four sides on the same 0.4-second timer")
	stock.set_physics_process(true)
	expect(stock.east_gate_survival.group_budget==Data.Survival.wave_values({},stock.east_gate_survival.encounters[wave-1],wave-1).enemy_count and stock.player.max_hp!=950,"Stock comparison retains authored wave and character values")
	expect(stock.model.team_progression.kills_required()==144,"Stock retains the original level-nine XP threshold")
	var stock_progress=stock.model.team_progression
	expect(stock_progress.stat_health_bonus()==160 and is_equal_approx(stock_progress.stat_damage_multiplier(),1.24)
		and is_equal_approx(stock_progress.stat_magic_multiplier(),1.24) and stock_progress.stat_defense()==16
		and stock_progress.stat_magic_defense()==16 and stock_progress.stat_points==8,"Stock retains the original automatic growth")
	expect(Data.Skills.character_base_damage(stock.player)==50.0,"Stock retains the original base damage")
	expect(is_equal_approx(stock.player.base_attack_speed_multiplier(),1.38),"Stock retains the original sword tempo")
	expect(Lab.attack_speed_step(stock,Lab.HIT_COMBO_SPEED_FIELD,.1)==.1 and Lab.attack_speed_step(stock,Lab.ATTACK_CHAIN_SPEED_FIELD,.05)==.05,"Stock keeps the original bonus steps")
	for i in 60:
		if stock.player.is_on_floor():break
		await physics_frame
	stock.player.hp=stock.player.max_hp-100
	stock.player.spell_loadout.number_input(1,true)
	stock.player.spell_loadout.number_input(1,false)
	stock.player.active_ability.tick(stock.player.active_ability.duration)
	expect(is_equal_approx(stock.player.hp,stock.player.max_hp-92),"Stock restores only the original 8% of missing HP")
	var range_trial=stock.east_gate_survival
	expect(range_trial.index==wave-1 and range_trial.wave_settings.intermission==2.0,"Stock comparison keeps the same range and timing")
	stock.set_physics_process(false)
	range_trial.award_weapon()
	range_trial.tick(1.9)
	expect(range_trial.index==wave-1 and range_trial.stage=="reward","The next wave waits for the configured two-second break")
	stock.player.position=stock.model.world_point(Vector2.ZERO,.15)
	expect(stock.exploration_loot.open_nearest(),"The weapon remains claimable during the short break")
	range_trial.tick(.11)
	expect(range_trial.index==wave and range_trial.live().any(func(row):return row.survival_wave==wave),"The next wave spawns when the countdown ends")
	range_trial.award_weapon()
	range_trial.tick(31.0)
	expect(range_trial.index==wave and range_trial.stage=="reward","The last selected wave never spawns a wave beyond the range")
	stock.player.position=stock.model.world_point(Vector2.ZERO,.15)
	var claimed:bool=stock.exploration_loot.open_nearest()
	range_trial.tick(.01)
	expect(claimed and stock.model.phase=="victory","Claiming the last selected wave's weapon completes the trial")
	button(stock,"Return to Balance Lab").pressed.emit()
	var returned=await next_scene(stock)
	var resumed=returned.find_child("BalanceLab",true,false) if returned!=null else null
	expect(resumed!=null and resumed.draft.get("boss/habaru",{}).has("hp_per_level"),"Return opens the draft in the Lab without a process restart")
	if resumed==null:quit(1);return
	expect(resumed.wave_settings_panel.visible and resumed.wave_range.text=="%d-%d"%[wave,wave+1] and float(resumed.wave_gap.text)==2.0,"Returning to the Lab preserves Wave settings")
	expect(float(resumed.spawn_gap.text)==0.4,"Returning to the Lab preserves the spawn interval")
	button(resumed.spawn_gap.get_parent(),"Reset").pressed.emit()
	expect(resumed.spawn_gap.text.is_empty() and not resumed.recipe.has("spawn_gap"),"Reset restores the authored arrival schedule")
	returned.balance_lab_path=store
	returned.settings_path=preferences
	resumed.storage=Lab.read(store)
	resumed.preset_name.text="Habaru Trial"
	resumed.apply_preset()
	expect(Lab.active(store).has("boss/habaru"),"Apply publishes the saved Survival snapshot")
	expect(Lab.active(store).get(roster_key,{}).get(boss_id,{}).get("count")==3,"Apply publishes the roster edits with the preset")
	returned.begin_east_gate_survival()
	returned.choose_rogue_character(fighter)
	returned.equipment_hub.enter_map()
	for i in 6:await physics_frame
	expect(returned.east_gate_survival.enabled() and returned.player.max_hp==750.0,"Normal Survival uses the applied preset after a fresh launch")
	expect(returned.east_gate_survival.index==0 and returned.east_gate_survival.last_wave_index()==returned.east_gate_survival.encounters.size()-1 and returned.east_gate_survival.wave_settings.intermission==2.0,"Normal Survival retains the full range and uses the applied wave break")
	expect(returned.east_gate_survival.arrival_gap_override<0.0,"Normal Survival keeps its original arrival timing")
	expect(returned.model.team_progression.kills_required()==120,"Normal Survival uses the applied shared XP amount")
	expect(Data.Skills.character_base_damage(returned.player)==75.0,"Normal Survival uses the applied character base damage")
	expect(returned.east_gate_survival.live().all(func(row):return row.xp_reward_tenths==(360 if row.get("elite",false) else 120)),
		"Normal Survival uses shared enemy XP and retains the elite multiplier outside the individual wave")
	expect(returned.balance_value(second_fighter,"attack_speed")==1.5,"Normal Survival uses the applied shared attack speed")
	expect(returned.model.team_progression.balance("health_per_level")==25.0
		and returned.model.team_progression.balance("points_per_level")==2.0,"Applied shared level-up gains reach regular Survival")
	returned.show_title()
	returned.begin_saved_falan("res://assets/maps/falan/web_adventure.json")
	expect(returned.rogue_roster_open,"Explore still opens its standard character selection")
	returned.choose_rogue_character(fighter)
	returned.equipment_hub.enter_map()
	for i in 6:await physics_frame
	expect(not returned.east_gate_survival.enabled() and returned.balance_lab_values.is_empty() and returned.balance_value(fighter,"max_hp")==stock_hp,"Explore bypasses the applied preset")
	expect(returned.model.team_progression.kills_required()==16,"Explore keeps its original XP threshold")
	expect(Data.Skills.character_base_damage(returned.player)==50.0,"Explore keeps its original base damage")
	expect(returned.balance_value(second_fighter,"attack_speed")==1.0,"Explore keeps its original base attack speed")
	expect(returned.model.team_progression.balance("health_per_level")==20.0
		and returned.model.team_progression.balance("points_per_level")==1.0,"Explore keeps its original automatic level-up gains")
	returned.show_title()
	returned.show_balance_lab()
	await process_frame
	resumed=returned.find_child("BalanceLab",true,false)
	if resumed==null:quit(1);return
	resumed.restore_stock()
	expect(Lab.active(store).has("boss/habaru"),"Restoring the draft alone leaves active balance independent")
	resumed.apply_preset()
	expect(Lab.active(store).is_empty() and Lab.read(store).presets.has("Habaru Trial"),"Applying the reset restores stock and preserves the named preset")
	returned.show_settings(false)
	expect(["CharacterBalanceButton","EnemyBalanceButton","SkillBalanceButton"].all(func(id):return returned.menu.find_child(id,true,false)==null),"The old balance editors are hidden from Settings")
	if retained_store.is_empty():DirAccess.remove_absolute(store)
	DirAccess.remove_absolute(export_path);DirAccess.remove_absolute(preferences)
	print("BALANCE_LAB_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
