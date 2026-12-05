extends "res://tests/forest-shrine/balance_lab_custom_waves_test.gd"
const MIXED_OUT="res://build/Other Files/Asset Toolkit/Mixed Waves/"
const RubyFX=preload("res://scripts/forest/crowd/ruby_boss_sprites.gd")

func add_fight(editor,id:String,count_:int):
	var tools=editor.wave_tools
	tools.fight_search.clear();tools.refresh_fights()
	for i in tools.fight.item_count:
		if tools.fight.get_item_metadata(i)!=id:continue
		tools.fight.select(i);tools.copies.value=count_;tools.add_fight();return
	check(false,"Boss selector contains "+id)

func size_cell(editor,key:String)->LineEdit:
	for line in editor.rows.get_children():
		if line.get_meta("member","")==key:return line.get_child(6)
	return null

func set_size(editor,key:String,amount:String):
	var input=size_cell(editor,key)
	check(input!=null and input.editable,"Wave exposes boss size: "+key)
	if input!=null:input.text=amount;input.text_submitted.emit(amount)

func run():
	DirAccess.make_dir_recursive_absolute(MIXED_OUT)
	root.size=Vector2i(1280,800)
	game=load("res://scenes/forest_title.tscn").instantiate()
	game.settings_path=settings_path;game.balance_lab_path=preset_path
	root.add_child(game);current_scene=game
	for i in 4:await process_frame
	game.show_balance_lab()
	var editor=game.find_child("BalanceLab",true,false)
	editor.change_category(UI.WAVES_TAB)
	var tools=editor.wave_tools
	tools.add_wave()
	var wave_key:String=tools.selected_key
	check(tools.enemy.item_count==Custom.Enemies.build().size() and tools.enemy.item_count>500,"Add enemy exposes the expanded prepared roster")
	check(tools.fight.item_count==Custom.boss_fights().size()+Custom.unavailable_boss_fights().size(),"Boss picker accounts for playable and oversized encounters")
	tools.fight_search.text="native:4";tools.refresh_fights();tools.add_fight()
	check(Custom.fights(editor.catalog.encounters[0]).is_empty(),"Oversized disabled boss cannot be assigned from a filtered picker")
	var capacity={Custom.GROUP:{"enabled":true,"waves":[{"key":"custom:1","encounter":"","extra_enemies":Custom.Enemies.build().keys()}]}}
	check(not Custom.validation_error(capacity).is_empty(),"A wave exceeding native sprite capacity is rejected before play")
	capacity["wave_roster/custom:1"]={}
	for id in Custom.Enemies.build():capacity["wave_roster/custom:1"]["extra/"+id]={"count":0}
	check(Custom.validation_error(capacity).is_empty(),"Zero-count enemy rows do not consume native sprite capacity")
	tools.enemy_search.text="Snow region"
	tools.enemy_search.text_changed.emit(tools.enemy_search.text)
	check(tools.enemy.item_count>0 and tools.enemy.item_count<Custom.Enemies.build().size(),"Enemy search filters the regional roster")
	var extra:String=tools.enemy.get_item_metadata(0)
	tools.add_enemy();tools.add_enemy()
	tools.enemy_search.text="Thirstquencher Sword";tools.enemy_search.text_changed.emit(tools.enemy_search.text);tools.add_enemy()
	tools.enemy_search.clear();tools.refresh_enemies();tools.enemy.select(0);tools.add_enemy()
	add_fight(editor,"habaru",1)
	add_fight(editor,"modified-zombie",1)
	add_fight(editor,"black-prayer-ruby",1)
	var roster_key="wave_roster/"+wave_key
	var ruby_key="fight_black-prayer-ruby_phase_0/0"
	check(editor.find_children("*","BaseButton",true,false).all(func(control):return control.text!="Advanced tuning"),"Wave Advanced tuning is absent")
	set_size(editor,"phase_0/0","50")
	set_size(editor,ruby_key,"150")
	for invalid in ["0","201","nan","inf"]:set_size(editor,"phase_0/0",invalid)
	check(editor.draft[roster_key]["phase_0/0"]["size"]==50,"Invalid boss sizes retain the saved percentage")
	set_size(editor,"phase_0/0","")
	check(not editor.draft.get(roster_key,{}).get("phase_0/0",{}).has("size") and size_cell(editor,"phase_0/0").text=="100","Clearing boss size restores original proportions")
	set_size(editor,"phase_0/0","50")
	var escort_key="phase_0/1"
	check(not size_cell(editor,escort_key).editable,"Escorts retain their own original size")
	for invalid in [0,201,INF,NAN]:
		check(editor.catalog.sanitize({Custom.GROUP:editor.draft[Custom.GROUP],roster_key:{"phase_0/0":{"size":invalid}}}).get(roster_key,{}).is_empty(),"Preset rejects invalid boss size: "+str(invalid))
	var boundary=editor.catalog.sanitize({Custom.GROUP:editor.draft[Custom.GROUP],roster_key:{"phase_0/0":{"size":10},ruby_key:{"size":200},escort_key:{"size":50}}})
	check(boundary.get(roster_key,{})=={"phase_0/0":{"size":10.0},ruby_key:{"size":200.0}},"Size bounds survive validation and cannot resize an escort")
	tools.duplicate_wave()
	var duplicate:String=tools.selected_key
	check(editor.draft["wave_roster/"+duplicate]["phase_0/0"]["size"]==50,"Duplicating a wave retains its boss sizes")
	set_size(editor,"phase_0/0","75")
	check(editor.draft[roster_key]["phase_0/0"]["size"]==50,"Editing another wave keeps the original boss size")
	tools.remove_wave()
	add_fight(editor,"parukes",1)
	add_fight(editor,"falken",1)
	add_fight(editor,"undersea",1)
	var guardian="decree:%d"%Custom.Catalog.Waves.Winter.Decree.GUARDIAN_FLOORS[-1]
	add_fight(editor,guardian,1)
	check(Custom.fights(editor.catalog.encounters[0]).size()==7,"Add boss fight appends different fights to the same wave")
	add_fight(editor,"habaru",1)
	check(editor.draft["wave/"+wave_key].boss_copies==2,"Adding the same fight increases its independent count")
	tools.set_fight_count("habaru",1)
	tools.set_fight_count("modified-zombie",2)
	tools.remove_fight("modified-zombie")
	check(Custom.fights(editor.catalog.encounters[0]).size()==6,"Remove boss fight preserves the other fights")
	add_fight(editor,"modified-zombie",1)
	editor.draft.get_or_add("wave/"+wave_key,{})["elite_rate"]=0
	editor.draft["wave/"+wave_key].live_cap=128
	editor.wave_gap.text="0";editor.spawn_gap.text="0"
	editor.preset_name.text="Mixed arena";editor.save_named();editor.apply_preset()
	var saved=editor.catalog.sanitize(UI.Lab.read(preset_path).presets["Mixed arena"])
	check(saved==editor.catalog.sanitize(editor.draft),"Presets retain mixed enemy assignments, fights and counts")
	check(editor.catalog.sanitize(JSON.parse_string(JSON.stringify(saved)))==saved,"Mixed lineups survive JSON round trips")
	var preview=editor.catalog.wave_roster(editor.draft,0)
	var expected=0
	for group in preview:
		for member in group.members:expected+=int(member.count)
	check(expected>20,"Roster preview includes each formation and added enemy count")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(MIXED_OUT+"mixed-editor.png")
	editor.play(false);await next_scene(game);freeze_game()
	var s=game.east_gate_survival
	flush_arrivals();game.army_runtime.import_arrivals()
	check(s.stage=="bosses" and s.sides.size()==7,"All seven boss fights start together in the same native wave")
	var future=0
	for side in s.sides:
		for phase in side.spec.phases.slice(1):future+=phase.size()
	check(s.live().size()+s.pending.size()+future==expected,"Runtime and deferred phases schedule exactly the previewed mixed roster")
	var primary=s.live().filter(func(row):return row.get("survival_primary",false))
	for row in primary:
		var expected_size=0.5 if row.enemy_name.begins_with("熊弟") else 1.5 if "露比" in row.enemy_name else 1.0
		var handle:int=game.army_runtime.handles[row.id]
		check(is_equal_approx(game.army_runtime.unit_state(handle).body_scale,expected_size),"Native wave receives independent boss size: "+row.enemy_name)
		var actor=game.army_runtime.enemy_target(row.id)
		var original_box=UI.Data.Survival.Dimensions.bounds(game.army_runtime.pet_geometry,row.variant,row.skin)
		check(actor.local_combat_box().size.is_equal_approx(original_box.size*expected_size),"Player contact box follows the boss size: "+row.enemy_name)
	check(primary.size()==7 and primary.map(func(row):return row.enemy_name).any(func(name_):return "熊弟" in name_) and primary.map(func(row):return row.enemy_name).any(func(name_):return "露比" in name_),"Different named bosses are alive together")
	check(s.live().any(func(row):return row.get("survival_source_bank","").ends_with("snow_region_sprites.gd")) and s.live().any(func(row):return row.variant==0),"Regional and existing rigid enemies join the same arena")
	check(s.live().all(func(row):return game.army_runtime.handles.has(row.id)),"Every mixed enemy uses the existing native lifecycle")
	var mixed=UI.Data.Survival.MixedSprites
	var rules={}
	for row in primary:rules[row.enemy_name]=[mixed.rules[row.skin*3],mixed.rules[row.skin*3+1]]
	check(rules.values().any(func(rule):return rule[0]&1) and rules.values().any(func(rule):return rule[0]&2) and rules.values().any(func(rule):return rule[0]&8),"Habaru, Zombie and Ruby retain independent native boss rules")
	var guardian_profiles=[]
	for i in mixed.records.size():guardian_profiles.append(mixed.rules[i*3+2])
	check(rules.values().any(func(rule):return rule[0]&16) and rules.values().any(func(rule):return rule[0]&32) and 6 in guardian_profiles and 7 in guardian_profiles,"Falken, Undersea and both final guardian profiles remain prepared")
	for record in mixed.records:
		var skin=mixed.skin(record.bank,record.floor,record.row.skin)
		var original=UI.Data.Survival.Dimensions.geometry(record.bank,true,UI.Data.Survival.Roles.MAP_ENEMY_SCALE)
		var from=UI.Data.Survival.Dimensions.offset(20,record.row.skin);var to=UI.Data.Survival.Dimensions.offset(20,skin)
		check(original.slice(from,from+7)==mixed.fitted.slice(to,to+7),"Mixed body and source scale remain exact: "+record.row.name)
	game.army_runtime.integration_tick(.1)
	for i in primary.size():
		var at=game.player.position+Vector3(6.0,0,0).rotated(Vector3.UP,TAU*i/primary.size());at.y=game.model.surface_height(at.x,at.z)
		game.army_runtime.native.set_pose(game.army_runtime.handles[primary[i].id],at,atan2(at.x-game.player.position.x,at.z-game.player.position.z))
	var shared_heals=0
	for i in 180:
		game.army_runtime.integration_tick(1.0/30.0)
		for event in game.army_runtime.presentation_events:
			if event.kind=="status" and int(event.get("action_index",0)) in [RubyFX.HEAL_EFFECT,RubyFX.RECOVER_TICK] and event.target_id!=event.source_id:shared_heals+=1
		game.army_runtime.flush_presentation()
		if i%30==0:await process_frame
	check(shared_heals>0,"Native mixed-party healing retains its caster through presentation events")
	check(primary.all(func(row):return game.army_runtime.unit_state(game.army_runtime.handles.get(row.id,0)).get("hp",0)>0),"All boss owners survive simultaneous native combat and spell clocks")
	game.crowd.present_army(game.army_runtime.render_snapshot(),[]);game.forest_ui.sync()
	if DisplayServer.get_name()!="headless":
		game.camera_rig.set_process(false);game.camera_rig.set_physics_process(false)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(MIXED_OUT+"player-camera.png")
		game.camera_rig.camera.global_position=game.player.position+Vector3(24,30,38);game.camera_rig.camera.fov=40;game.camera_rig.camera.look_at(game.player.position)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(MIXED_OUT+"seven-boss-fights.png")
	var reached_second=false
	for i in 180:
		if s.stage=="reward":break
		eliminate(s.live());s.tick(.3);flush_arrivals();game.army_runtime.integration_tick(.05)
		reached_second=reached_second or s.sides.any(func(side):return side.phase==1)
	check(reached_second,"Multi-phase boss advances independently inside the mixed wave")
	check(s.stage=="reward" and s.pending.is_empty(),"The mixed wave clears only after every fight and enemy finishes")
	var reuse=[]
	for attempt in 3:
		game.army_runtime.clear();game.model.enemies.clear();game.balance_lab_values=saved
		game.balance_lab_trial.spawn_gap=0.0
		s.setup();game.model.phase="preparing";s.begin();flush_arrivals();game.army_runtime.integration_tick(.05);game.army_runtime.flush_presentation()
		for frame in 3:await process_frame
		check(s.live().filter(func(row):return row.get("survival_primary",false)).size()==7,"Repeated mixed-wave setup retains all seven boss owners: %d"%attempt)
		reuse.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
	check(reuse[2][0]==reuse[1][0] and reuse[2][1]==reuse[1][1],"Warmed mixed-wave retries retain stable nodes and resources")
	print("MIXED_WAVES_REUSE nodes/resources=",reuse)
	for id in ["native:18","beast-maze"]:
		for size_ in [50.0,100.0,150.0]:
			game.army_runtime.clear();game.model.enemies.clear()
			var value={Custom.GROUP:{"enabled":true,"waves":[{"key":"custom:1","name":"Native boss","encounter":id}]},"wave_roster/custom:1":{"phase_0/0":{"size":size_}}}
			game.balance_lab_values=value;game.balance_lab_trial.spawn_gap=0.0
			s.setup();game.model.phase="preparing";s.begin();flush_arrivals();game.army_runtime.import_arrivals()
			check(s.live().size()==1 and s.pending.is_empty(),"Additional boss spawns at %s%%: %s"%[size_,id])
			if s.live().is_empty():continue
			var row:Dictionary=s.live()[0];var handle:int=game.army_runtime.handles[row.id]
			check(is_equal_approx(game.army_runtime.unit_state(handle).body_scale,size_/100.0),"Native boss body scale is configured: "+id)
			var actor=game.army_runtime.enemy_target(row.id)
			var original_box=UI.Data.Survival.Dimensions.bounds(game.army_runtime.pet_geometry,row.variant,row.skin) if row.variant!=18 else preload("res://scripts/forest/forest_enemy_contact.gd").shapes(18,false,game.army_runtime.enemy_size)[0].bounds
			check(actor.local_combat_box().size.is_equal_approx(original_box.size*(size_/100.0)),"Native boss contact box matches its scale: "+id)
			if DisplayServer.get_name()!="headless":
				game.camera_rig.camera.global_position=row.pos+Vector3(1,1.1,1.6)*maxf(6.0,original_box.size.y*1.8)
				game.camera_rig.camera.look_at(row.pos+Vector3.UP*original_box.size.y*.6)
				game.crowd.present_army(game.army_runtime.render_snapshot(),[])
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png(MIXED_OUT+id.replace(":","-")+"-size-%d.png"%int(size_))==OK,"Rendered boss size: %s at %s%%"%[id,size_])
	for path in [preset_path,settings_path]:DirAccess.remove_absolute(path)
	print("MIXED_WAVES_RESULT checks=%d failures=%d enemies=%d fights=%d"%[checks,failures,Custom.Enemies.build().size(),Custom.boss_fights().size()])
	quit(1 if failures else 0)
