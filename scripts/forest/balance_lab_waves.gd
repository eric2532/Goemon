extends VBoxContainer

const Custom=preload("res://scripts/forest/survival_custom_waves.gd")
var lab
var enabled:CheckButton
var tools:Array[Button]=[]
var details:VBoxContainer
var wave_name:LineEdit
var fight:OptionButton
var copies:SpinBox
var enemy:OptionButton
var fight_search:LineEdit
var enemy_search:LineEdit
var fight_rows:VBoxContainer
var fight_scroll:ScrollContainer
var selected_key=""
var syncing=false

func _ready():
	var bar=HFlowContainer.new();add_child(bar)
	bar.add_theme_constant_override("h_separation",8)
	enabled=CheckButton.new();enabled.text="Use custom waves";bar.add_child(enabled)
	enabled.toggled.connect(toggle_custom)
	lab.button(bar,"Add wave",add_wave)
	tools.append(lab.button(bar,"Duplicate",duplicate_wave))
	tools.append(lab.button(bar,"Move up",move_wave.bind(-1)))
	tools.append(lab.button(bar,"Move down",move_wave.bind(1)))
	tools.append(lab.button(bar,"Remove wave",remove_wave))
	details=VBoxContainer.new();add_child(details)
	var naming=HBoxContainer.new();details.add_child(naming)
	lab.add_label(naming,"Name",15)
	wave_name=LineEdit.new();wave_name.custom_minimum_size.x=210;wave_name.max_length=80;naming.add_child(wave_name)
	wave_name.text_submitted.connect(func(_text):rename_wave())
	wave_name.focus_exited.connect(rename_wave)
	fight_search=LineEdit.new();fight_search.placeholder_text="Search boss fights";fight_search.custom_minimum_size.x=170;naming.add_child(fight_search)
	fight=lab.picker(naming,290)
	fight_search.text_changed.connect(func(_text):refresh_fights())
	refresh_fights()
	lab.add_label(naming,"Copies",15)
	copies=lab.number(naming,1,12,1,1)
	lab.button(naming,"Add boss fight",add_fight)
	var enemies=HBoxContainer.new();details.add_child(enemies)
	enemy_search=LineEdit.new();enemy_search.placeholder_text="Search enemies or source";enemy_search.custom_minimum_size.x=260;enemies.add_child(enemy_search)
	enemy=lab.picker(enemies,470)
	enemy_search.text_changed.connect(func(_text):refresh_enemies())
	refresh_enemies()
	lab.button(enemies,"Add enemy",add_enemy)
	fight_scroll=ScrollContainer.new();fight_scroll.custom_minimum_size.y=68;details.add_child(fight_scroll)
	fight_rows=VBoxContainer.new();fight_rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL;fight_scroll.add_child(fight_rows)
	var hint=lab.add_label(self,"Add enemies and boss fights to the same wave. Added fights run together, retaining their own phases and escorts. Save preset keeps the lineup.",15)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var coverage=lab.add_label(details,"%d enemy entries · %d playable boss fights · %d unavailable source entries"%[Custom.Enemies.build().size(),Custom.boss_fights().size(),Custom.Enemies.excluded.size()],14)
	coverage.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	coverage.tooltip_text="Unavailable source entries:\n"+"\n".join(Custom.Enemies.excluded.map(func(entry):return entry.name))

func refresh_fights():
	var previous=fight.get_selected_metadata() if fight.item_count>0 else ""
	fight.clear()
	for spec in Custom.boss_fights()+Custom.unavailable_boss_fights():
		var label="%s · Lv%d · %s"%[spec.name,spec.level,spec.key]
		if not fight_search.text.is_empty() and not (fight_search.text.to_lower() in label.to_lower()):continue
		lab.choice(fight,label,spec.key,spec.key==previous)
		if spec.has("unavailable"):
			fight.set_item_disabled(fight.item_count-1,true)
			fight.set_item_tooltip(fight.item_count-1,spec.unavailable)

func refresh_enemies():
	var previous=enemy.get_selected_metadata() if enemy.item_count>0 else ""
	enemy.clear()
	for entry in Custom.Enemies.build().values():
		if not enemy_search.text.is_empty() and not (enemy_search.text.to_lower() in entry.search.to_lower()):continue
		lab.choice(enemy,entry.label,entry.key,entry.key==previous)
		enemy.set_item_tooltip(enemy.item_count-1,entry.search)

func sequence()->Dictionary:
	return lab.draft.get(Custom.GROUP,{})

func selected_index()->int:
	return sequence().get("waves",[]).find_custom(func(row):return row.key==selected_key)

func sync():
	syncing=true
	enabled.set_pressed_no_signal(sequence().get("enabled",false))
	selected_key=lab.selected.trim_prefix("wave/") if lab.selected.begins_with("wave/custom:") else ""
	var at=selected_index()
	details.visible=at>=0 and enabled.button_pressed
	for tool in tools:tool.disabled=not details.visible
	if details.visible:
		var row:Dictionary=sequence().waves[at]
		wave_name.text=row.name
		tools[1].disabled=at==0
		tools[2].disabled=at==sequence().waves.size()-1
		for child in fight_rows.get_children():fight_rows.remove_child(child);child.queue_free()
		var spec:Dictionary=lab.catalog.encounters[at]
		for added in Custom.fights(spec):
			var line=HBoxContainer.new();fight_rows.add_child(line)
			line.set_meta("fight",added.spec.key)
			lab.column(line,added.spec.name,330,15)
			var count_=lab.number(line,1,12,1,lab.draft.get("wave/"+selected_key,{}).get("boss_copies",1) if added.prefix.is_empty() else added.copies)
			count_.value_changed.connect(func(value):set_fight_count(added.spec.key,int(value)))
			lab.button(line,"Remove boss fight",remove_fight.bind(added.spec.key))

	syncing=false

func changed(key:String):
	lab.selected="wave/"+key
	lab.search.clear()
	lab.refresh_wave_choices(true)
	lab.refresh_entries()
	lab.remember()

func toggle_custom(pressed:bool):
	if sequence().is_empty():
		if pressed:add_wave()
		return
	sequence().enabled=pressed
	changed(sequence().waves[0].key if pressed else lab.catalog.stock_encounters[0].key)

func next_key()->String:
	var id=1
	for row in sequence().get("waves",[]):id=maxi(id,int(row.key.trim_prefix("custom:"))+1)
	return "custom:%d"%id

func add_wave():
	if sequence().get("waves",[]).size()>=Custom.MAX_WAVES:
		lab.msg("A preset can contain up to %d custom waves."%Custom.MAX_WAVES);return
	var key=next_key()
	var value=lab.draft.get_or_add(Custom.GROUP,{"enabled":true,"waves":[]})
	value.enabled=true
	value.waves.append({"key":key,"name":"My wave %d"%(value.waves.size()+1),"encounter":""})
	changed(key)

func duplicate_wave():
	var at=selected_index()
	if at<0 or sequence().waves.size()>=Custom.MAX_WAVES:return
	var key=next_key()
	var row:Dictionary=sequence().waves[at].duplicate(true)
	row.key=key;row.name=(row.name+" copy").left(80)
	sequence().waves.insert(at+1,row)
	for prefix in ["wave/","wave_roster/","boss/"]:
		if lab.draft.has(prefix+selected_key):lab.draft[prefix+key]=lab.draft[prefix+selected_key].duplicate(true)
	changed(key)

func move_wave(direction:int):
	var at=selected_index()
	var target=at+direction
	if at<0 or target<0 or target>=sequence().waves.size():return
	var row:Dictionary=sequence().waves[at]
	sequence().waves.remove_at(at);sequence().waves.insert(target,row)
	changed(row.key)

func remove_wave():
	var at=selected_index()
	if at<0:return
	for prefix in ["wave/","wave_roster/","boss/"]:lab.draft.erase(prefix+selected_key)
	sequence().waves.remove_at(at)
	if sequence().waves.is_empty():
		lab.draft.erase(Custom.GROUP)
		changed(lab.catalog.stock_encounters[0].key)
	else:changed(sequence().waves[mini(at,sequence().waves.size()-1)].key)

func rename_wave():
	var at=selected_index()
	if syncing or at<0:return
	var label=wave_name.text.strip_edges()
	if label.is_empty():wave_name.text=sequence().waves[at].name;return
	if label==sequence().waves[at].name:return
	sequence().waves[at].name=label
	changed(selected_key)

func add_fight():
	var index=selected_index()
	if index<0 or fight.item_count==0 or fight.selected<0 or fight.is_item_disabled(fight.selected):return
	var id:String=fight.get_selected_metadata()
	var wave:Dictionary=sequence().waves[index]
	if wave.encounter.is_empty():
		wave.encounter=id
		lab.draft.get_or_add("wave/"+selected_key,{})["boss_copies"]=int(copies.value)
	elif wave.encounter==id:
		var tuning=lab.draft.get_or_add("wave/"+selected_key,{})
		tuning.boss_copies=mini(12,int(tuning.get("boss_copies",1))+int(copies.value))
	else:
		var additions:Array=wave.get_or_add("extra_fights",[])
		var existing=additions.find_custom(func(row):return row.encounter==id)
		if existing>=0:additions[existing].copies=mini(12,int(additions[existing].copies)+int(copies.value))
		else:additions.append({"encounter":id,"copies":int(copies.value)})
	changed(selected_key)
	reveal_fight.call_deferred(id)

func reveal_fight(id:String):
	for line in fight_rows.get_children():
		if line.get_meta("fight")==id:fight_scroll.ensure_control_visible(line);break

func set_fight_count(id:String,count_:int):
	var wave:Dictionary=sequence().waves[selected_index()]
	if wave.encounter==id:lab.draft.get_or_add("wave/"+selected_key,{})["boss_copies"]=count_
	else:
		for added in wave.get("extra_fights",[]):
			if added.encounter==id:added.copies=count_
	changed(selected_key)

func remove_fight(id:String):
	var wave:Dictionary=sequence().waves[selected_index()]
	var prefix="fight_"+id+"_"
	if wave.encounter==id:
		wave.encounter=""
		var roster:Dictionary=lab.draft.get("wave_roster/"+selected_key,{})
		for key in roster.keys():
			if key.begins_with("phase_") or key.begins_with("themed/"):roster.erase(key)
	else:
		wave.extra_fights=wave.extra_fights.filter(func(row):return row.encounter!=id)
		var roster:Dictionary=lab.draft.get("wave_roster/"+selected_key,{})
		for key in roster.keys():
			if key.begins_with(prefix):roster.erase(key)
	changed(selected_key)

func add_enemy():
	if selected_index()<0 or enemy.item_count==0:return
	var id:String=enemy.get_selected_metadata()
	var entry:Dictionary=Custom.Enemies.build()[id]
	var key="swarm/%d"%entry.row.skin
	if entry.bank!=Custom.Catalog.Waves.Patrols or entry.row.role!=Custom.Catalog.Roles.SLIME:
		key="extra/"+id
		var wave:Dictionary=sequence().waves[selected_index()]
		var additions:Array=wave.get_or_add("extra_enemies",[])
		if id not in additions:additions.append(id)
	var edits=lab.draft.get_or_add("wave_roster/"+selected_key,{}).get_or_add(key,{})
	edits.count=mini(1024,int(edits.get("count",0))+1)
	changed(selected_key)
