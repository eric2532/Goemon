extends "res://tests/forest-shrine/balance_lab_test.gd"

const Spells=preload("res://scripts/spells/spell_catalog.gd")

func select_option(picker:OptionButton,value:Variant)->bool:
	for index in picker.item_count:
		if picker.get_item_metadata(index)!=value:continue
		picker.select(index)
		picker.item_selected.emit(index)
		return true
	return false

func press_number(key:Key):
	var event=InputEventKey.new()
	event.physical_keycode=key;event.pressed=true
	root.push_input(event,true)
	event=event.duplicate();event.pressed=false;root.push_input(event,true)

func click_attack(game:Node):
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true
	event.position=game.crosshair_screen_position();event.global_position=event.position
	root.push_input(event,true)
	event=event.duplicate();event.pressed=false;root.push_input(event,true)

func run():
	root.size=Vector2i(1280,800)
	var title=Title.instantiate()
	title.settings_path=preferences;title.balance_lab_path=store
	root.add_child(title);current_scene=title
	for i in 4:await process_frame
	title.find_child("ForestBalanceLab",true,false).pressed.emit()
	var editor=title.find_child("BalanceLab",true,false)
	var missing:Array=[]
	for id in editor.catalog.skill_ids:
		var fields:Array=editor.catalog.fields(editor.catalog.entry("skill/"+id),editor.recipe)
		if not fields.any(func(row):return row.key=="cooldown"):missing.append(id)
	expect(missing.is_empty(),"Every Lab skill has a cooldown in seconds. Missing: %s"%[missing])
	for id in [Spells.ASSASSINATION,"saizo/assassination"]:
		var fields:Array=editor.catalog.fields(editor.catalog.entry("skill/"+id),editor.recipe)
		expect(not fields.any(func(row):return row.key in ["damage","rule_damage","mana_cost"])
			and not Data.Skills.supports(id,"damage"),id+" has no attack damage or mana cost controls")
		expect(editor.skill_damage_preview(id,"weapon:sword",Data.Skills.Levels.stats(id,30)).is_empty(),id+" has no attack damage preview")
	var mismatches:Array=[]
	for id in Data.Roster.CROSSGATE:
		var routes=Data.Gear.allowed(id,editor.catalog.settings_for(id))
		for item in editor.catalog.weapons_for(id):
			var weapon:String=Data.Gear.ITEMS[item].weapon
			var family:String=routes[weapon].get("base_weapon",weapon)
			var melee=family in ["sword","polearm","axe","staff","unarmed"]
			if editor.catalog.skill_compatible(Spells.ASSASSINATION,item,id,true)!=melee:mismatches.append([id,item])
	expect(mismatches.is_empty(),"Assassination follows melee weapon eligibility across the Cross Gate roster. Mismatches: %s"%[mismatches])
	var fighter=Data.Roster.SAIZO_ID
	var item_id="weapon:sword"
	if "--assassination-spear" in OS.get_cmdline_user_args():
		fighter=Data.Roster.SHIN_ID;item_id="weapon:polearm"
	if "--assassination-staff" in OS.get_cmdline_user_args():
		fighter=Data.Roster.RUBY_ID;item_id="weapon:staff"
	var fighter_name:String=Data.Roster.name_for(fighter)
	expect(select_option(editor.character_picker,fighter),fighter_name+" is available for the playtest")
	expect(select_option(editor.weapon_picker,item_id),fighter_name+" equips "+Data.Gear.ITEMS[item_id].name+" in the Lab")
	var slot:OptionButton=editor.skill_pickers[3]
	expect(select_option(slot,Spells.ASSASSINATION) and slot.get_item_icon(slot.selected)==Spells.KAZI_ICONS[Spells.ASSASSINATION],"Slot 4 offers Assassination with Saizo's KILL icon")
	select_option(editor.skill_pickers[5],Spells.KAGEROU)
	editor.change_category(3)
	editor.selected="skill/"+Spells.KAGEROU;editor.refresh_entries()
	enter_number(field_row(editor,"cooldown"),"6")
	editor.selected="skill/"+Spells.ASSASSINATION;editor.refresh_entries()
	expect(not editor.summary.text.contains("damage"),"Assassination's summary shows its trigger chance instead of attack damage")
	var row=field_row(editor,"cooldown")
	expect(float(row.get_meta("row").stock)==0.0,"Assassination's starting cooldown is zero")
	var cooldown_seconds=12.0
	enter_number(row,str(cooldown_seconds))
	enter_number(field_row(editor,"size"),"1.5")
	editor.skill_level_picker.value=30
	await screenshot("Assassination cooldown.png")
	button(editor,"Play draft").pressed.emit()
	var game=await next_scene(title)
	if game==null:expect(false,"Play Draft loads Survival");quit(1);return
	var player=game.player
	for i in 60:
		if player.is_on_floor():break
		await physics_frame
	game.set_physics_process(false)
	game.army_runtime.finish_integration();game.army_runtime.import_arrivals()
	var point:Vector3=player.global_position+Vector3.FORWARD*3.4
	point.y=game.model.surface_height(point.x,point.z)
	var target:Dictionary=game.model.waves.spawn_enemy(Data.Survival.Roles.SLIME,point,-1,Data.Patrols.GOBLIN)
	game.army_runtime.import_arrivals()
	game.model.update_vision(player.global_position)
	await physics_frame
	var loadout=player.spell_loadout
	var kit=player.active_ability
	kit.primary_tab_target=weakref(game.army_runtime.enemy_target(target.id))
	var tune:Dictionary=game.balance_lab_values["skill/"+Spells.ASSASSINATION]
	for sample in [[1,1.0,91.0],[10,1.0,168.0],[19,1.0,272.0],[30,1.0,357.0],[30,1.5,357.0]]:
		var level_:int=sample[0]
		tune.size=sample[1]
		Data.Skills.set_level(player,Spells.ASSASSINATION,level_)
		kit.assassination_odds=Data.Skills.Levels.assassination_percent(Data.Skills.Levels.stats(Spells.ASSASSINATION,level_).chance)
		kit.assassination_bag.assign([true])
		click_attack(game)
		var glow:Sprite3D=player.model.combo_glow
		var cell:Vector2=glow.texture.get_size()/Vector2(glow.hframes,glow.vframes)
		var size:float=maxf(cell.x,cell.y)*glow.pixel_size*glow.global_basis.get_scale().x
		var expected:float=Data.Skills.BASE_DIAMETER*sample[2]/357.0*sample[1]
		expect(kit.assassinating() and glow.visible and is_equal_approx(size,expected)
			and glow.global_position.is_equal_approx(player.model.qi_blast_chest()),"Assassination Lv%d at %.1fx visual size uses its tier size at the chest"%[level_,sample[1]])
		if DisplayServer.get_name()!="headless" and level_ in [1,30]:
			for i in 27:await physics_frame
			await screenshot("Assassination shine Lv%d %.1fx.png"%[level_,sample[1]])
		kit.cancel(true)
		loadout.clear_cooldowns()
	for odds:int in [25,99]:
		var draws=0
		for i in 100:
			if kit.draw_assassination(odds):draws+=1
		expect(draws==odds,"A full shuffle bag contains %d triggers in 100 draws"%odds)
	kit.primary_tab_target=weakref(game.army_runtime.enemy_target(target.id))
	kit.assassination_bag.assign([true,false])
	player.mana=0.0
	press_number(KEY_4)
	expect(not kit.is_attacking() and loadout.cooldown_for("special_4")==0.0,"The numbered slot equips a passive without casting it")
	click_attack(game)
	expect(kit.normal_swing(),"A failed trigger proceeds with a regular melee attack")
	kit.cancel(true)
	click_attack(game)
	expect(kit.assassinating() and loadout.cooldown_for("special_4")>cooldown_seconds-.1,"A regular attack can trigger Assassination and start the chosen cooldown")
	expect(player.mana==0.0 and player.skill_mana_cost(Spells.ASSASSINATION)==0.0,"Assassination triggers with zero mana and costs 0 MP")
	game.forest_ui.sync()
	expect(game.forest_ui.helper_portraits[3].texture==Spells.KAZI_ICONS[Spells.ASSASSINATION],"The live hotbar shows Saizo's KILL icon")
	game.camera_rig.set_process(false)
	var camera=game.camera_rig.camera
	camera.global_position=player.global_position+Vector3(8,6,7)
	camera.look_at(player.global_position+Vector3(0,1,-2))
	var pass_motion=false
	var attack_motion=false
	var pass_captures=0
	var kill_captured=false
	var markers:Array=[]
	for i in 600:
		if not kit.assassinating():break
		if kit.marker not in markers:markers.append(kit.marker)
		attack_motion=attack_motion or player.model.current_clip.begins_with("5:")
		if kit.marker==3:
			pass_motion=pass_motion or (player.model.current_clip.begins_with("3:") and not player.global_position.is_equal_approx(kit.assassination_rear))
			if DisplayServer.get_name()!="headless" and pass_captures<3:
				pass_captures+=1
				await screenshot("Assassination pass %s %d.png"%[fighter_name,pass_captures])
		if kit.marker==5 and not kill_captured:
			kill_captured=true
			game.crowd.army.presentation.draw_effects()
			await screenshot("Assassination KILL smaller.png")
		await physics_frame
	expect(pass_motion and not attack_motion,"Assassination runs straight through without an attack motion. Markers %s"%[markers])
	expect(not kit.assassinating(),"Assassination finishes its full recovery before the next attack")
	expect(float(game.model.enemies.get(target.id,{}).get("hp",0.0))<=0.0,"Level 30 Assassination kills the reachable non-boss")
	target=game.model.waves.spawn_enemy(Data.Survival.Roles.SLIME,point,-1,Data.Patrols.GOBLIN)
	game.army_runtime.import_arrivals()
	await physics_frame
	kit.primary_tab_target=weakref(game.army_runtime.enemy_target(target.id))
	kit.assassination_bag.assign([true])
	click_attack(game)
	expect(kit.normal_swing() and loadout.cooldown_for("special_4")>0.0,"Attacking during the passive's cooldown still swings normally")
	kit.cancel(true)
	player.mana=player.max_mana
	press_number(KEY_6)
	expect(kit.kagerou_enabled and loadout.cooldown_for("special_6")>5.9,"Kagerou starts its own 6-second cooldown")
	press_number(KEY_6);press_number(KEY_6)
	expect(not kit.kagerou_enabled,"Kagerou can turn off and waits before reactivation")
	await screenshot("Assassination hotbar.png")
	loadout.tick(loadout.cooldown_for("special_4")+.01)
	click_attack(game)
	expect(kit.assassinating() and loadout.cooldown_for("special_4")>cooldown_seconds-.1,"Assassination can trigger again after the cooldown expires")
	kit.cancel(true)
	game.show_equipment_hub(true)
	var equipment=game.equipment_hub
	if equipment==null:expect(false,"Equipment opens in the fight");quit(1);return
	equipment.show_page("skills")
	var item="skill:"+Spells.ASSASSINATION
	expect(item in equipment.available_items() and equipment.item_data(item).icon==Spells.KAZI_ICONS[Spells.ASSASSINATION],fighter_name+"'s Equipment Skills list offers Assassination with the KILL icon")
	equipment.hide()
	game.show_skill_balance(true,Spells.ASSASSINATION)
	var balance=game.menu.find_child("SkillBalance",true,false)
	expect(balance.find_child("Skill_damage",true,false)==null and balance.find_child("Skill_travel_speed",true,false)==null
		and balance.find_child("RunSkill_bonus",true,false)==null and balance.find_child("Skill_size",true,false)!=null,
		"Ordinary Skill Balance shows Assassination's relevant controls without damage, travel speed or extra hits")
	await screenshot("Assassination Skill Balance.png")
	print("BALANCE_LAB_SKILL_COOLDOWNS_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
