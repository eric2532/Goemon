extends MarginContainer

const Data=preload("res://scripts/forest/balance_lab_catalog.gd")
const Lab=Data.Lab
const Skills=Data.Skills
const Spells=Data.Spells
const Icons=preload("res://scripts/forest/forest_hud_icons.gd")
const COLUMNS=[240,84,116,104,76]
const WAVES_TAB=4
const PETS_TAB=8
const WAVE_COLUMNS=["Enemy type","Count","HP","Attack damage","XP per kill","Move speed (m/s)","Size (%)"]
const WAVE_WIDTHS=[150,64,94,146,102,158,88]
const FIELD_ICONS={
	"max_hp":"vitality","hp":"vitality","hp_fraction":"vitality","health_per_level":"vitality",
	"vitality_health":"vitality","hp_per_level":"vitality","hp_scale":"vitality",
	"health_regen":"regeneration","health_on_kill":"regeneration","vitality_regen":"regeneration",
	"base_mana":"mana","mana_fraction":"mana","mana_regen":"mana","dodge_mana":"mana","mana_cost":"mana","mana_drain":"mana",
	"base_attack_damage":"attack","damage":"attack","enemy_damage":"attack","damage_scale":"attack","attack_per_level":"attack","attack_per_rank":"attack",
	"xp":"point","enemy_xp":"point","default_threshold":"point",
	"base_magic":"magic_power","magic_per_level":"magic_power","magic_per_rank":"magic_power",
	"base_defense":"defense","defense_per_level":"defense","defense_per_rank":"defense",
	"base_magic_defense":"magic_defense","magic_defense_per_level":"magic_defense","magic_defense_per_rank":"magic_defense",
	"attack_speed_percent":"attack_speed","speed_per_rank":"attack_speed","tempo_scale":"attack_speed","cast_tempo":"attack_speed",
	"hit_combo_speed_percent":"attack_speed","attack_chain_speed_percent":"attack_speed",
	"enemy_attack_speed_percent":"attack_speed",
	"accuracy_adjustment":"accuracy","points":"point","points_per_level":"point",
	"dodge_window":"dodge_chance","dodge_recovery":"dodge_chance","dodge_distance":"dodge_chance",
}

var game
var catalog
var root:VBoxContainer
var recipe:Dictionary
var storage:Dictionary
var draft:Dictionary
var category=0
var selected=""
var editing_pair=false
var entries:ItemList
var categories:HBoxContainer
var search:LineEdit
var title:Label
var summary:Label
var rows:VBoxContainer
var scroll:ScrollContainer
var pair:CheckButton
var compatibility:Button
var status:Label
var preset_name:LineEdit
var presets:OptionButton
var character_picker:OptionButton
var weapon_picker:OptionButton
var wave_picker:OptionButton
var level_picker:SpinBox
var skill_level_picker:SpinBox
var use_saved:CheckButton
var skill_pickers:Array[OptionButton]=[]
var editor_split:HSplitContainer
var wave_settings_tab:int=Data.WAVE_SETTINGS_TAB
var wave_settings_panel:VBoxContainer
var wave_range:LineEdit
var wave_gap:LineEdit
var spawn_gap:LineEdit
var wave_settings_error:Label
var wave_tools:Control
var wave_range_help:Label
var field_heading:HBoxContainer
var wave_heading:HBoxContainer
var extension_tools:HBoxContainer
var extension_test:Button
var extension_preview:Button
var pets_panel:Control
var card_ranks:HFlowContainer

func _ready():
	name="BalanceLab"
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop=ColorRect.new()
	backdrop.color=Color("#101821")
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(backdrop,false,Node.INTERNAL_MODE_FRONT)
	for edge in ["left","right","top","bottom"]:add_theme_constant_override("margin_"+edge,18)
	var frame=PanelContainer.new()
	frame.add_theme_stylebox_override("panel",preload("res://scripts/forest/preparation_skin.gd").panel())
	add_child(frame)
	root=VBoxContainer.new()
	root.add_theme_constant_override("separation",9)
	frame.add_child(root)
	catalog=Data.new(game)
	storage=Lab.read(game.balance_lab_path)
	if not storage.get("presets") is Dictionary:storage.presets={}
	if not storage.get("preset_loadouts") is Dictionary:storage.preset_loadouts={}
	var memory:Dictionary=get_tree().get_meta("balance_lab_session",{})
	draft=catalog.sanitize(memory.get("draft",{}))
	catalog.set_waves(draft)
	var fighter:int=game.player.character_id
	if not Data.Roster.CROSSGATE.has(fighter):fighter=Data.Roster.KAZI_ID
	recipe=memory.get("recipe",{"character":fighter,"weapon":"","wave":1,"level":1,"skill_level":1,"saved_gear":false,"skills":{}}).duplicate(true)
	recipe.wave=clampi(int(recipe.wave),1,catalog.encounters.size())
	category=clampi(int(memory.get("category",0)),0,PETS_TAB)
	selected=str(memory.get("selected",""))
	editing_pair=bool(memory.get("editing_pair",false))
	make_header()
	make_setup()
	make_editor()
	make_wave_settings()
	if draft.has(Lab.WAVE_SETTINGS_GROUP):load_wave_settings()
	pets_panel=preload("res://scripts/forest/balance_lab_pets.gd").new()
	pets_panel.game=game
	root.add_child(pets_panel)
	status=add_label(root,"",15)
	refresh_loadout()
	change_category(category,true)
	search.text=str(memory.get("query",""))
	refresh_entries()
	refresh_presets(str(memory.get("preset","")))
	msg("Active Survival preset  •  "+str(storage.get("active_name","Stock")))

func make_flow()->HFlowContainer:
	var flow=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",7)
	flow.add_theme_constant_override("v_separation",6)
	root.add_child(flow)
	return flow

func make_header():
	var heading=HBoxContainer.new()
	root.add_child(heading)
	var banner=add_label(heading,"Balance Lab",28)
	banner.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_label(heading,"East Gate Survival",17)
	button(heading,"Mode menu",func():remember();game.show_title())
	var bar=make_flow()
	presets=OptionButton.new();presets.custom_minimum_size.x=154;bar.add_child(presets)
	presets.item_selected.connect(func(_index):load_named())
	preset_name=LineEdit.new();preset_name.placeholder_text="Preset name";preset_name.max_length=80;preset_name.custom_minimum_size.x=135
	bar.add_child(preset_name)
	button(bar,"Save preset",save_named)
	button(bar,"Import",select_file.bind(false))
	button(bar,"Export",select_file.bind(true))

	button(bar,"Restore stock",restore_stock)
	button(bar,"Apply to Survival",apply_preset)

func make_setup():
	var bar=make_flow()
	add_label(bar,"Playtest",17)
	character_picker=picker(bar,148)
	for id in Data.Roster.CROSSGATE:
		choice(character_picker,Data.Roster.name_for(id),id,id==int(recipe.character))
	character_picker.item_selected.connect(func(i):
		select_playtest_character(character_picker.get_item_metadata(i))
		if category==0 and selected.begins_with("character/"):
			selected="character/%d"%int(recipe.character)
			search.set_text("")
		context_changed())
	weapon_picker=picker(bar,156)
	weapon_picker.item_selected.connect(func(i):
		recipe.weapon=weapon_picker.get_item_metadata(i)
		refresh_skill_slots()
		context_changed())
	add_label(bar,"Lv",15)
	level_picker=number(bar,1,99,1,int(recipe.level))
	level_picker.value_changed.connect(func(value):
		recipe.level=int(value)
		if selected==Data.Team.XP_BALANCE_GROUP or category==Data.CARDS_TAB:refresh_editor()
		else:update_summary()
		remember())
	add_label(bar,"Wave",15)
	wave_picker=picker(bar,198)
	for i in catalog.encounters.size():
		var spec:Dictionary=catalog.encounters[i]
		choice(wave_picker,"%d · %s"%[i+1,spec.name],i+1,i+1==int(recipe.wave))
	wave_picker.item_selected.connect(func(i):
		recipe.wave=wave_picker.get_item_metadata(i)
		if category==WAVES_TAB and selected!="wave/default":
			selected="wave/"+catalog.encounters[i].key
			search.set_text("")
			scroll.scroll_vertical=0
		context_changed())
	button(bar,"Play stock",play.bind(true))
	button(bar,"Play draft",play.bind(false))
	var gear_bar=make_flow()
	use_saved=CheckButton.new();use_saved.text="Use saved gear";use_saved.button_pressed=recipe.saved_gear
	use_saved.tooltip_text="Keep other weapon slots and accessories from your save. The selected weapon still takes slot 1."
	gear_bar.add_child(use_saved)
	use_saved.toggled.connect(func(pressed):recipe.saved_gear=pressed;refresh_skill_slots();context_changed())
	add_label(gear_bar,"Skill Lv",15)
	skill_level_picker=number(gear_bar,1,Skills.Levels.MAX_LEVEL,1,int(recipe.skill_level))
	skill_level_picker.value_changed.connect(func(value):
		recipe.skill_level=int(value)
		if category in [3,Data.CARDS_TAB]:refresh_editor()
		else:update_summary()
		remember())
	for i in Spells.SLOTS.size():
		var slot=picker(gear_bar,128)
		slot.add_theme_constant_override("icon_max_width",20)
		slot.get_popup().add_theme_constant_override("icon_max_width",24)
		slot.tooltip_text="Skill slot %d"%(i+1)
		skill_pickers.append(slot)
		slot.item_selected.connect(set_skill.bind(i))
	button(gear_bar,"Use saved skills",use_saved_skills)

func make_editor():
	categories=HBoxContainer.new()
	root.add_child(categories)
	var labels=Data.CATEGORIES+["Wave settings","Food & Drops","Level-Up Cards","Pets"]
	for i in labels.size():
		var tab=button(categories,labels[i],change_category.bind(i))
		tab.toggle_mode=true
	wave_tools=preload("res://scripts/forest/balance_lab_waves.gd").new()
	wave_tools.lab=self
	root.add_child(wave_tools)
	var split=HSplitContainer.new()
	editor_split=split
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(split)
	var browse=VBoxContainer.new();browse.custom_minimum_size.x=251;split.add_child(browse)
	search=LineEdit.new();search.placeholder_text="Search names, source IDs or fields";browse.add_child(search)
	search.text_changed.connect(func(_value):refresh_entries();remember())
	entries=ItemList.new();entries.size_flags_vertical=Control.SIZE_EXPAND_FILL;entries.auto_height=false
	entries.add_theme_constant_override("v_separation",8)
	entries.fixed_icon_size=Vector2i(22,22)
	browse.add_child(entries)
	entries.item_selected.connect(select_entry)
	var editor=VBoxContainer.new();editor.size_flags_horizontal=Control.SIZE_EXPAND_FILL;split.add_child(editor)
	var tool=HBoxContainer.new();editor.add_child(tool)
	title=add_label(tool,"",20);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	compatibility=button(tool,"Who can use it?",show_compatibility)
	pair=CheckButton.new();pair.text="Override for playtest pairing";tool.add_child(pair)
	pair.tooltip_text="Set the selected weapon's values for this fighter, or the selected skill's values for the active weapon."
	pair.toggled.connect(func(pressed):editing_pair=pressed;refresh_editor();remember())
	extension_tools=HBoxContainer.new();editor.add_child(extension_tools)
	extension_test=button(extension_tools,"Test",launch_extension_test)
	extension_preview=button(extension_tools,"Full preview",show_extension_preview)
	button(extension_tools,"Playtest log",func():Lab.show_trial_log(self,"food" if category==Data.FOOD_TAB else "cards"))
	button(extension_tools,"Reset page",reset_extension_page)
	card_ranks=HFlowContainer.new();editor.add_child(card_ranks)
	summary=add_label(editor,"",15)
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	summary.max_lines_visible=4
	summary.add_theme_color_override("font_color",Color("#aeccd0"))
	var heading=HBoxContainer.new();editor.add_child(heading)
	field_heading=heading
	for cell in ["Field","Original","Draft override","Final",""]:
		var text=column(heading,cell,COLUMNS[heading.get_child_count()],15)
		if cell=="Field":text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var scrollbar_gutter=Control.new()
	scrollbar_gutter.custom_minimum_size.x=10
	heading.add_child(scrollbar_gutter)
	wave_heading=HBoxContainer.new();editor.add_child(wave_heading)
	add_wave_cells(wave_heading,WAVE_COLUMNS,15)
	var wave_scrollbar_gutter=Control.new()
	wave_heading.add_child(wave_scrollbar_gutter)
	wave_scrollbar_gutter.hide()
	scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;editor.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	var vertical_bar=scroll.get_v_scroll_bar()
	vertical_bar.visibility_changed.connect(func():
		wave_scrollbar_gutter.visible=vertical_bar.visible
		wave_scrollbar_gutter.custom_minimum_size.x=maxf(0,vertical_bar.get_combined_minimum_size().x-wave_heading.get_theme_constant("separation")))
	rows=VBoxContainer.new();rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(rows)

func make_wave_settings():
	wave_settings_panel=VBoxContainer.new()
	wave_settings_panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	wave_settings_panel.add_theme_constant_override("separation",10)
	root.add_child(wave_settings_panel)
	wave_range=wave_setting("Wave range","Example 10-30")
	if recipe.has("wave_start"):wave_range.text="%d-%d"%[recipe.wave_start,recipe.wave_end]
	wave_range_help=add_label(wave_settings_panel,"Enter one wave or a range from 1 to %d. Leave blank to start at the Wave picker and play to the end."%catalog.encounters.size(),15)
	wave_gap=wave_setting("Time between waves (s)","Use wave balance")
	if recipe.has("wave_gap"):wave_gap.text=format_value(recipe.wave_gap)
	add_label(wave_settings_panel,"Leave blank for the wave's balance setting. Stock waits %d seconds. Enter 0 to advance immediately."%Data.Survival.INTERMISSION_SECONDS,15)
	spawn_gap=wave_setting("Time between enemy spawns (s)","Use wave balance")
	if recipe.has("spawn_gap"):spawn_gap.text=format_value(recipe.spawn_gap)
	add_label(wave_settings_panel,"One timer shared by all incoming enemies. Leave blank to use the wave's arrival pace.",15)
	add_label(wave_settings_panel,"Saved with your preset. Times also apply to normal Survival; the range is for playtests.",15)
	wave_settings_error=add_label(wave_settings_panel,"",15)
	wave_settings_error.add_theme_color_override("font_color",Color("#f3a991"))

func wave_setting(label:String,placeholder:String)->LineEdit:
	var line=HBoxContainer.new()
	wave_settings_panel.add_child(line)
	column(line,label,300,16)
	var input=LineEdit.new()
	input.custom_minimum_size.x=185
	input.placeholder_text=placeholder
	line.add_child(input)
	input.text_submitted.connect(func(_value):save_wave_settings())
	input.focus_exited.connect(func():save_wave_settings())
	button(line,"Reset",func():input.clear();save_wave_settings())
	return input

func save_wave_settings()->bool:
	var range_text=wave_range.text.strip_edges().replace("–","-")
	var gap_text=wave_gap.text.strip_edges()
	var spawn_text=spawn_gap.text.strip_edges()
	var first:=0
	var last:=0
	var maximum:int=catalog.encounters.size()
	if not range_text.is_empty():
		var bounds=range_text.split("-")
		if bounds.size()>2 or not Array(bounds).all(func(bound):return bound.strip_edges().is_valid_int()):
			wave_settings_error.text="Enter a wave or a range like 10-30."
			return false
		first=int(bounds[0].strip_edges())
		last=int(bounds[-1].strip_edges())
		if first<1 or first>last or last>maximum:
			wave_settings_error.text="Enter a wave range in order, from 1 to %d."%maximum
			return false
	if not valid_wave_delay(gap_text):
		wave_settings_error.text="Enter a time between waves from 0 to 3600 seconds."
		return false
	if not valid_wave_delay(spawn_text):
		wave_settings_error.text="Enter a time between enemy spawns from 0 to 3600 seconds."
		return false
	recipe.erase("wave_start")
	recipe.erase("wave_end")
	recipe.erase("wave_gap")
	recipe.erase("spawn_gap")
	if first>0:
		recipe.wave_start=first
		recipe.wave_end=last
	if not gap_text.is_empty():recipe.wave_gap=float(gap_text)
	if not spawn_text.is_empty():recipe.spawn_gap=float(spawn_text)
	var saved={}
	for key in ["wave_start","wave_end","wave_gap","spawn_gap"]:
		if recipe.has(key):saved[key]=recipe[key]
	if saved.is_empty():draft.erase(Lab.WAVE_SETTINGS_GROUP)
	else:draft[Lab.WAVE_SETTINGS_GROUP]=saved
	wave_settings_error.text=""
	remember()
	return true

func load_wave_settings():
	var saved:Dictionary=draft.get(Lab.WAVE_SETTINGS_GROUP,{})
	for key in ["wave_start","wave_end","wave_gap","spawn_gap"]:
		recipe.erase(key)
		if saved.has(key):recipe[key]=saved[key]
	wave_range.text="%d-%d"%[saved.wave_start,saved.wave_end] if saved.has("wave_start") else ""
	wave_gap.text=format_value(saved.wave_gap) if saved.has("wave_gap") else ""
	spawn_gap.text=format_value(saved.spawn_gap) if saved.has("spawn_gap") else ""
	wave_settings_error.text=""

func valid_wave_delay(text:String)->bool:
	var delay=float(text)
	return text.is_empty() or (text.is_valid_float() and is_finite(delay) and delay>=0 and delay<=3600)

func context_changed():
	refresh_entries()
	remember()

func refresh_wave_choices(structural_change:bool=false):
	catalog.set_waves(draft)
	recipe.wave=clampi(int(recipe.wave),1,catalog.encounters.size())
	for i in catalog.encounters.size():
		if selected=="wave/"+catalog.encounters[i].key:recipe.wave=i+1;break
	wave_picker.clear()
	for i in catalog.encounters.size():
		var spec:Dictionary=catalog.encounters[i]
		choice(wave_picker,"%d · %s"%[i+1,spec.name],i+1,i+1==int(recipe.wave))
	wave_range_help.text="Enter one wave or a range from 1 to %d. Leave blank to start at the Wave picker and play to the end."%catalog.encounters.size()
	if structural_change and int(recipe.get("wave_end",0))>catalog.encounters.size():
		wave_range.clear();recipe.erase("wave_start");recipe.erase("wave_end")
		for key in ["wave_start","wave_end"]:draft.get(Lab.WAVE_SETTINGS_GROUP,{}).erase(key)

func change_category(index:int,keep:bool=false):
	category=index
	match index:
		WAVES_TAB:search.placeholder_text="Search waves"
		Data.FOOD_TAB:search.placeholder_text="Search food settings or effects"
		Data.CARDS_TAB:search.placeholder_text="Search cards or rarity"
		_:search.placeholder_text="Search names, source IDs or fields"
	editor_split.visible=index not in [wave_settings_tab,PETS_TAB]
	pets_panel.visible=index==PETS_TAB
	wave_settings_panel.visible=index==wave_settings_tab
	for i in categories.get_child_count():categories.get_child(i).set_pressed_no_signal(i==index)
	if not keep:
		selected=""
		search.set_text("")
		if index==WAVES_TAB:selected="wave/"+catalog.encounters[int(recipe.wave)-1].key
		elif index==Data.FOOD_TAB:selected=preload("res://scripts/forest/balance_lab_food.gd").DROP_GROUP
	refresh_entries()
	remember()

func current_entry()->Dictionary:
	if category in [Data.FOOD_TAB,Data.CARDS_TAB]:
		for detail in catalog.extension_entries(category,recipe):
			if detail.key==selected:return detail
		return {}
	var detail:Dictionary=catalog.entry(selected)
	if detail.is_empty() or not editing_pair:return detail
	match category:
		2:
			if detail.item in catalog.weapons_for(recipe.character):
				return catalog.entry("character_weapon/%d/%s"%[recipe.character,detail.item])
		3:
			var item:String=catalog.active_item(recipe)
			if catalog.skill_compatible(detail.skill,item,recipe.character,not recipe.weapon.is_empty()):
				var paired:Dictionary=catalog.entry("weapon_skill/%s/%s"%[item,detail.skill])
				if not paired.is_empty():return paired
	return detail

func refresh_entries():
	wave_tools.visible=category==WAVES_TAB
	if category in [wave_settings_tab,PETS_TAB]:return
	if category==WAVES_TAB and selected=="wave/default":selected="wave/"+catalog.encounters[int(recipe.wave)-1].key
	entries.allow_reselect=category==0
	entries.clear()
	var query=Array(search.text.to_lower().strip_edges().split(" ",false))
	var is_extension=category in [Data.FOOD_TAB,Data.CARDS_TAB]
	var ordered:Array=catalog.extension_entries(category,recipe) if is_extension else catalog.entries[category].duplicate()
	if category==1 and search.text.is_empty():
		var rank=func(row:Dictionary)->int:
			if row.key==Data.Survival.ENEMY_DEFAULTS_GROUP:return -1
			return 0 if row.key.begins_with("boss/") else 1 if row.key.begins_with("enemy/") else 2
		ordered.sort_custom(func(a,b):return rank.call(a)<rank.call(b) if rank.call(a)!=rank.call(b) else a.label.naturalnocasecmp_to(b.label)<0)
	for detail in ordered:
		if category==WAVES_TAB and detail.index<0:continue
		var haystack:String=(detail.label+" "+detail.key+" "+str(detail.get("search",""))).to_lower()
		if not query.is_empty() and not query.all(func(word):return word in haystack):
			if category==1 or is_extension or category==WAVES_TAB:continue
			if not query.all(func(word):return word in haystack or catalog.fields(detail,recipe).any(func(row):return word in str(row.title).to_lower())):continue
		var symbol:Texture2D=Icons.STATS.attack_speed if detail.key==Lab.ATTACK_SPEED_GROUP else detail.get("icon")
		var i=entries.add_item(detail.label+("  •" if draft.has(detail.key) else ""),symbol)
		entries.set_item_metadata(i,detail.key)
		entries.set_item_tooltip(i,detail.label+"\n"+detail.key)
		if selected==detail.key:entries.select(i)
	if entries.item_count==0:
		selected=""
		refresh_editor()
		return
	if entries.get_selected_items().is_empty():entries.select(0);selected=entries.get_item_metadata(0)
	if category==WAVES_TAB or is_extension:entries.ensure_current_is_visible.call_deferred()
	refresh_editor()

func select_entry(index:int):
	selected=entries.get_item_metadata(index)
	if category in [Data.FOOD_TAB,Data.CARDS_TAB]:entries.ensure_current_is_visible()
	if category==0 and selected.begins_with("character/"):
		select_playtest_character(catalog.entry(selected).id)
	if category==WAVES_TAB:
		var at:int=catalog.entry(selected).index
		if at>=0:
			recipe.wave=at+1
			wave_picker.select(at)
		scroll.scroll_vertical=0
	refresh_editor()
	remember()

func select_playtest_character(id:int):
	if id==int(recipe.character):return
	recipe.character=id
	recipe.weapon=""
	for i in character_picker.item_count:
		if character_picker.get_item_metadata(i)==id:
			character_picker.select(i)
			break
	refresh_loadout()

func refresh_editor():
	if category in [wave_settings_tab,PETS_TAB]:return
	wave_tools.sync()
	var v=scroll.scroll_vertical
	for child in rows.get_children():rows.remove_child(child);child.queue_free()
	var original:Dictionary=catalog.entry(selected)
	var detail=current_entry()
	var is_extension=category in [Data.FOOD_TAB,Data.CARDS_TAB]
	extension_tools.visible=is_extension
	extension_test.text="Test this food" if category==Data.FOOD_TAB else "Test next offer"
	extension_test.tooltip_text="Start a one-wave trial at the selected wave using your draft."
	extension_test.disabled=detail.is_empty() or (category==Data.FOOD_TAB and not selected.begins_with("food/")) or (category==Data.CARDS_TAB and int(recipe.level)>=Data.Team.MAX_LEVEL)
	extension_preview.disabled=detail.is_empty()
	card_ranks.hide()
	var roster_visible=category==WAVES_TAB
	field_heading.visible=not roster_visible and not detail.is_empty()
	wave_heading.visible=roster_visible and not detail.is_empty()
	pair.visible=category in [2,3] and not detail.is_empty()
	compatibility.visible=category==3 and not detail.is_empty()
	pair.set_pressed_no_signal(editing_pair)
	title.text=detail.get("label","No matching entries")
	title.tooltip_text=title.text
	summary.tooltip_text=""
	if detail.is_empty():summary.text="";return
	if is_extension:
		for definition in catalog.extension_fields(detail,draft,recipe):add_field(detail,definition)
		if category==Data.CARDS_TAB:show_card_trial_ranks(detail)
		scroll.set_deferred("scroll_vertical",v)
		update_summary()
		return
	if roster_visible:
		show_wave_roster(detail.index)
		scroll.set_deferred("scroll_vertical",v)
		return
	if original.key==detail.key and editing_pair and category in [2,3]:title.tooltip_text+="\nThe playtest fighter or weapon has no matching pairing."
	for definition in catalog.fields(detail,recipe):add_field(detail,definition)
	scroll.set_deferred("scroll_vertical",v)
	update_summary()

func show_card_trial_ranks(detail:Dictionary):
	for child in card_ranks.get_children():card_ranks.remove_child(child);child.queue_free()
	var cards:Script=catalog.extension_script(Data.CARDS_TAB)
	var targets:Array=cards.rank_targets(detail.key,catalog.card_context(recipe))
	if targets.is_empty():return
	card_ranks.show()
	add_label(card_ranks,"Playtest starting rank",15)
	var group="card_ranks" if detail.key.begins_with("card/stat/") else "card_skill_ranks"
	for target in targets:
		var rank=number(card_ranks,target.min,target.max,1,target.rank)
		if group=="card_skill_ranks":rank.prefix=target.label+" "
		rank.value_changed.connect(func(value):
			recipe.get_or_add(group,{})[target.id]=int(value)
			update_summary()
			sync_final_values(detail)
			remember())

func show_extension_preview():
	var detail=current_entry()
	if detail.is_empty():return
	var report:String=catalog.extension_summary(detail,draft,recipe)
	if category==Data.CARDS_TAB:
		var cards:Script=catalog.extension_script(Data.CARDS_TAB)
		var ranks:Array=cards.rank_rows(detail.key,draft,catalog.card_context(recipe))
		if not ranks.is_empty():report+="\n\n"+ "\n".join(PackedStringArray(ranks))
	Lab.show_text(self,detail.label,report)

func reset_extension_page():
	for key in draft.keys():
		if (category==Data.FOOD_TAB and (key.begins_with("food/") or key.begins_with("food_drop/"))) or (category==Data.CARDS_TAB and key.begins_with("card/")):
			draft.erase(key)
	refresh_entries()
	remember()
	msg("Page restored to stock in the draft.")

func launch_extension_test():
	if category==Data.FOOD_TAB and selected.begins_with("food/"):
		play(false,{"food":selected.trim_prefix("food/")})
	elif category==Data.CARDS_TAB and int(recipe.level)<Data.Team.MAX_LEVEL:
		play(false,{"test_card_offer":true})

func show_wave_roster(at:int):
	var roster:Array=catalog.wave_roster(draft,at)
	var wave_key:String=Data.Survival.ROSTER_PREFIX+catalog.encounters[at].key
	for group in roster:
		var section=add_label(rows,group.label,15)
		section.add_theme_color_override("font_color",Color("#aeccd0"))
		for member in group.members:
			var line=HBoxContainer.new();rows.add_child(line)
			line.set_meta("member",member.key)
			add_wave_cells(line,[member.name],15)
			var index=1
			for stat in ["count","hp","damage","xp","speed","size"]:
				var edit=LineEdit.new()
				edit.custom_minimum_size.x=WAVE_WIDTHS[index]
				edit.alignment=HORIZONTAL_ALIGNMENT_RIGHT
				edit.add_theme_font_size_override("font_size",15)
				line.add_child(edit)
				if stat=="size" and not member.boss:
					edit.text="—";edit.editable=false;edit.tooltip_text="Size is editable for bosses."
					index+=1;continue
				sync_roster_cell(edit,member,stat,wave_key)
				edit.text_submitted.connect(func(_text):commit_roster_cell(edit,member.key,stat,wave_key,at))
				edit.focus_exited.connect(func():commit_roster_cell(edit,member.key,stat,wave_key,at))
				index+=1
	update_roster_summary(roster)
	wave_heading.get_child(3).tooltip_text="Base damage per attack before attack-specific effects or the target's defense."
	wave_heading.get_child(5).tooltip_text="Base approach speed before close-range charges, slows and scripted moves."
	wave_heading.get_child(6).tooltip_text="Boss size relative to its original body. 100% is original; 10–200% is allowed. Clear the field to reset."

func sync_roster_cell(edit:LineEdit,member:Dictionary,stat:String,wave_key:String):
	var value=String.num(float(member[stat]),3).trim_suffix(".0")
	edit.text=value
	edit.set_meta("shown",value)
	var overridden:bool=draft.get(wave_key,{}).get(member.key,{}).has(stat)
	if overridden:edit.add_theme_color_override("font_color",Color("#b5dbcb"))
	else:edit.remove_theme_color_override("font_color")
	var limits=Data.roster_limits(stat,member.base_speed)
	edit.set_meta("limits",limits)
	edit.tooltip_text="%s · %s\nRange %s–%s. Clear the field to reset."%[
		member.name,WAVE_COLUMNS[edit.get_index()],limits[0],limits[1]]
	if stat in ["hp","damage","xp"] and member.has("elite"):
		edit.tooltip_text+="\nElite %s"%String.num(float(member.elite[stat]),3).trim_suffix(".0")

func commit_roster_cell(edit:LineEdit,key:String,stat:String,wave_key:String,at:int):
	if not edit.is_inside_tree() or edit.is_queued_for_deletion():return
	var input=edit.text.strip_edges()
	if input==edit.get_meta("shown"):return
	var limits:Array=edit.get_meta("limits")
	var number_=float(input)
	if not input.is_empty() and (not input.is_valid_float() or not is_finite(number_) or number_<limits[0] or number_>limits[1]
		or (stat=="count" and not input.is_valid_int())):
		msg("Enter %s from %s to %s."%["a whole number" if stat=="count" else "a number",limits[0],limits[1]])
		edit.text=edit.get_meta("shown")
		return
	var wave:Dictionary=draft.get_or_add(wave_key,{})
	var member_edits:Dictionary=wave.get_or_add(key,{})
	if input.is_empty():member_edits.erase(stat)
	else:member_edits[stat]=int(input) if stat=="count" else snappedf(number_,.1) if stat=="xp" else number_
	if member_edits.is_empty():wave.erase(key)
	if wave.is_empty():draft.erase(wave_key)
	var roster:Array=catalog.wave_roster(draft,at)
	for group in roster:
		for member in group.members:
			if member.key==key:sync_roster_cell(edit,member,stat,wave_key)
	if edit.text.is_empty():refresh_editor.call_deferred()
	update_roster_summary(roster)
	remember()
	msg("Wave draft updated.")

func update_roster_summary(roster:Array):
	var total:=0
	for group in roster:
		for member in group.members:total+=int(member.count)
	summary.text="%d scheduled enemies · Clear a field to reset it."%total
	summary.tooltip_text="Counts include scheduled spawns. The shuffle bag decides which swarm arrivals are elite. Boss abilities can summon extra enemies."

func add_wave_cells(line:HBoxContainer,cells:Array,font_size:int):
	for i in cells.size():
		var cell=column(line,cells[i],WAVE_WIDTHS[i],font_size)
		if i==0:cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		else:cell.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		cell.tooltip_text=cells[i]

func show_compatibility():
	var detail=current_entry()
	if detail.is_empty():return
	var dialog=AcceptDialog.new()
	dialog.title=Skills.all()[detail.skill].name+" · Compatibility"
	var content=RichTextLabel.new()
	content.custom_minimum_size=Vector2(520,225)
	content.text=catalog.weapon_names_for(detail.skill)
	dialog.add_child(content)
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func add_field(detail:Dictionary,definition:Dictionary):
	var line=HBoxContainer.new();rows.add_child(line);line.set_meta("row",definition)
	var source:String=definition.source+"\n"+detail.key+" / "+definition.key
	var field_cell=HBoxContainer.new()
	field_cell.custom_minimum_size.x=COLUMNS[0]
	field_cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.add_child(field_cell)
	var stat:String=definition.key.trim_prefix("starting_")
	var icon_id:String=FIELD_ICONS.get(stat,stat)
	if icon_id=="defense" and detail.category==1:icon_id="reduction"
	var texture:Texture2D=Icons.STATS.get("defense" if icon_id=="magic_defense" else icon_id)
	if texture!=null:
		var symbol=TextureRect.new()
		symbol.name="StatIcon"
		symbol.texture=texture
		symbol.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		symbol.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		symbol.custom_minimum_size=Vector2(22,22)
		symbol.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		symbol.tooltip_text=source
		if icon_id=="magic_defense":symbol.self_modulate=Color("dc9aff")
		field_cell.add_child(symbol)
	var field_name=column(field_cell,definition.title,0,15)
	field_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	field_name.tooltip_text=source
	line.tooltip_text=source
	var original:Variant=definition.stock
	if category==3:original=final_skill_value(detail,definition,{})
	column(line,display_value(definition,original),COLUMNS[1],15).tooltip_text=source
	var override=LineEdit.new()
	override.custom_minimum_size.x=COLUMNS[2]
	override.placeholder_text="Inherited"
	override.tooltip_text=source
	line.add_child(override)
	var final=column(line,"",COLUMNS[3],15)
	final.add_theme_color_override("font_color",Color("#b5dbcb"))
	var reset=button(line,"Reset",func():
		set_override(detail.key,definition.key,null,true)
		if not definition.has("options"):sync_field(detail,definition,override,final))
	reset.custom_minimum_size.x=COLUMNS[4]
	reset.tooltip_text="Remove the override for this field"
	if definition.has("options"):
		line.remove_child(override);override.queue_free()
		var options=OptionButton.new();options.custom_minimum_size.x=116
		line.add_child(options);line.move_child(options,2)
		choice(options,"Inherited","",false)
		for option in definition.options:
			choice(options,option[0],option[1],draft.get(detail.key,{}).get(definition.key)==option[1])
		options.item_selected.connect(func(index):
			var value=options.get_item_metadata(index)
			set_override(detail.key,definition.key,null if value=="" else value)
			sync_final(detail,definition,final))
		reset.pressed.connect(func():options.select(0);sync_final(detail,definition,final))
		sync_final(detail,definition,final)
		return
	sync_field(detail,definition,override,final)
	override.text_submitted.connect(func(value):
		commit_field(detail,definition,override,final,value)
		override.release_focus())
	override.focus_exited.connect(func():
		if override.is_inside_tree():commit_field(detail,definition,override,final,override.text))

func commit_field(detail:Dictionary,definition:Dictionary,edit:LineEdit,final:Label,value:String):
	if edit.is_queued_for_deletion():return
	value=value.strip_edges()
	if definition.get("unit","")=="%" and value.ends_with("%"):value=value.trim_suffix("%").strip_edges()
	var display_scale:float=definition.get("display_scale",1.0)
	var amount=float(value)/display_scale
	if value.is_empty():set_override(detail.key,definition.key,null)
	elif not value.is_valid_float() or not is_finite(amount) or amount<definition.min or amount>definition.max or (
		category in [Data.FOOD_TAB,Data.CARDS_TAB] and definition.step==1 and not value.is_valid_int()):
		msg("Enter a number from %s to %s for %s."%[
			display_value(definition,definition.min),display_value(definition,definition.max),definition.title])
	else:
		var accepted=roundi(amount) if definition.step==1 else amount
		set_override(detail.key,definition.key,accepted)
	sync_field(detail,definition,edit,final)

func sync_field(detail:Dictionary,definition:Dictionary,edit:LineEdit,final:Label):
	if is_instance_valid(edit) and not edit.is_queued_for_deletion():
		var value=draft.get(detail.key,{}).get(definition.key)
		edit.text="" if value==null else display_value(definition,value)
		if definition.key==Skills.BASE_ATTACK_DAMAGE_FIELD:
			var legacy:Variant=draft.get(detail.key,{}).get("damage_mult")
			edit.placeholder_text="Legacy ×"+format_value(legacy) if legacy!=null else "Inherited"
			edit.tooltip_text="Edit or reset to replace the legacy damage multiplier." if legacy!=null else definition.source
	sync_final(detail,definition,final)

func sync_final(detail:Dictionary,definition:Dictionary,final:Label):
	final.text=display_value(definition,final_value(detail,definition))
	final.tooltip_text=catalog.extension_source(detail,definition,draft,recipe) if category in [Data.FOOD_TAB,Data.CARDS_TAB] else definition.source

func set_override(group:String,field:String,value:Variant,reset:bool=false):
	if (value!=null or reset) and draft.has(group):
		var profile:Dictionary=draft[group]
		if field==Skills.BASE_ATTACK_DAMAGE_FIELD:profile.erase("damage_mult")
		if group==Data.Team.XP_BALANCE_GROUP and field==Data.Team.XP_BALANCE_FLAT_FIELD:
			profile.erase("xp_per_level")
			profile.erase("xp_flat")
		if group.begins_with("wave/") or group.begins_with("enemy/") or group.begins_with("boss/") or group.begins_with("phase/"):
			var stat=field.trim_prefix("enemy_")
			if stat in ["damage","xp"]:profile.erase(stat+"_scale")
	if value==null:
		if draft.has(group):
			draft[group].erase(field)
			if draft[group].is_empty():draft.erase(group)
	else:
		draft.get_or_add(group,{})[field]=value
	if category==WAVES_TAB:
		refresh_editor()
		remember()
		return
	update_summary()
	if group==preload("res://scripts/forest/balance_lab_food.gd").DROP_GROUP:
		var error=preload("res://scripts/forest/balance_lab_food.gd").validation_error(draft)
		msg("Food percentages total 100%." if error.is_empty() else error)
	sync_final_values(current_entry())
	remember()

func sync_final_values(detail:Dictionary):
	for line in rows.get_children():
		if line.get_child_count()!=5:continue
		var key:Variant=line.get_meta("row",null)
		if key!=null:sync_final(detail,key,line.get_child(3))

func final_value(detail:Dictionary,definition:Dictionary)->Variant:
	if category in [Data.FOOD_TAB,Data.CARDS_TAB]:
		return catalog.extension_final(detail,definition,draft,recipe)
	var key:String=definition.key
	var group:String=detail.key
	var original=definition.stock
	match category:
		0:
			if group==Data.Team.XP_BALANCE_GROUP:
				var level_:int=int(key) if key.is_valid_int() else mini(int(recipe.level),Data.Team.MAX_LEVEL-1)
				var xp:Dictionary=draft.get(group,{})
				if key==Data.Team.XP_BALANCE_FLAT_FIELD:
					xp=xp.duplicate()
					xp.erase(str(level_))
				return Data.Team.xp_threshold(level_,xp)
			if key==Skills.BASE_ATTACK_DAMAGE_FIELD:
				var legacy:Variant=draft.get(group,{}).get("damage_mult")
				if legacy!=null:return float(original)*float(legacy)
		1:
			if group==Data.Survival.ENEMY_DEFAULTS_GROUP:
				return enemy_default_preview(draft,int(recipe.wave)-1,key)
			var result:Dictionary=catalog.enemy_result(draft,detail,int(recipe.wave)-1)
			if key in ["hp","damage","level"]:return result[key]
			if key=="xp":return result.xp_reward_tenths/10.0
			return result.tune.get(key,original)
		2:
			if detail.has("character"):return Lab.weapon_value(draft,detail.character,detail.item,key,original)
		3:return final_skill_value(detail,definition,draft)
		4:
			if key in ["enemy_damage","enemy_xp","enemy_"+Data.Survival.ENEMY_SPEED_FIELD]:
				return enemy_default_preview(draft,detail.index if detail.index>=0 else int(recipe.wave)-1,key.trim_prefix("enemy_"))
			if detail.index>=0:return Data.Survival.wave_values(draft,catalog.encounters[detail.index],detail.index).get(key,original)
	return Lab.get_value(draft,group,key,original)

func enemy_default_preview(values:Dictionary,at:int,key:String)->float:
	if key==Data.Survival.ENEMY_SPEED_FIELD:
		var wave=Data.Survival.wave_values(values,catalog.encounters[at],at)
		return Data.Survival.enemy_defaults(values,wave).get(key,100.0)
	var boss:Dictionary=catalog.opening_boss_stats(values,at)
	return boss.damage if key=="damage" else boss.xp_reward_tenths/10.0

func final_skill_value(detail:Dictionary,definition:Dictionary,values:Dictionary)->float:
	var key:String=definition.key
	var item:String=detail.get("item","")
	var id:String=detail.skill
	var level_:int=recipe.skill_level
	var original:float=definition.stock
	var held_item:String=catalog.active_item(recipe)
	if id==Spells.BARRAGE_SHADOWS and held_item=="weapon:BW033":
		var free:float=Lab.weapon_value(values,recipe.character,held_item,"barrage_shadows_max",1.0)
		if free>0:
			level_=Skills.Levels.MAX_LEVEL
			if key=="cooldown":original=0.0
	var rules=Skills.Levels.stats(id,level_)
	if key=="count":
		var count=Lab.skill_value(values,item,id,key,-1.0)
		if count<0.0:count=original+float(rules.get("count",Skills.baseline(id,key)))-Skills.baseline(id,key)
		return clampi(roundi(count),1,128)
	var base=Lab.skill_value(values,item,id,key,original)
	if key in ["size","hit_area"]:return base*float(rules.get(key,1.0))
	return base

func skill_damage_preview(id:String,item:String,rules:Dictionary)->String:
	var family=Skills.Levels.family(id)
	var reference:float=0.0
	var coefficient:=1.0
	if family in Skills.Levels.ELEMENTS:
		reference=rules.base_damage
		coefficient=Lab.skill_value(draft,item,id,"rule_base_damage",1.0)
	elif family=="spirit":
		reference=Data.Qi.SPIRIT_DAMAGE
	elif family=="blade-dance":
		reference=Skills.skill_reference_damage(false)
	elif rules.has("damage") and family not in ["mirror-image","barrage-shadows"]:
		var native:Dictionary=Data.Roster.crossgate_profile(int(recipe.character))
		var staff:bool=Data.Gear.ITEMS.get(item,{}).get("weapon","")=="staff" or native.get("strike","")=="staff"
		reference=Skills.BASIC_ATTACK_DAMAGE if family=="guard-break" else Skills.skill_reference_damage(staff)
		coefficient=float(rules.damage)*Lab.skill_value(draft,item,id,"rule_damage",1.0)
	else:
		return ""
	var base:float=Lab.get_value(draft,"character/%d"%int(recipe.character),Skills.BASE_ATTACK_DAMAGE_FIELD,Skills.BASIC_ATTACK_DAMAGE)
	var factor=coefficient*reference/Skills.BASIC_ATTACK_DAMAGE
	return "%s × %s = %s damage before gear and combat modifiers"%[
		format_value(base).trim_suffix(".0"),format_value(factor).trim_suffix(".0"),format_value(base*factor).trim_suffix(".0")]

func update_summary():
	if category in [wave_settings_tab,PETS_TAB]:return
	if category==WAVES_TAB:return
	var detail=current_entry()
	if detail.is_empty():return
	if category in [Data.FOOD_TAB,Data.CARDS_TAB]:
		summary.text=catalog.extension_summary(detail,draft,recipe)
		summary.tooltip_text=summary.text
		return
	match category:
		0:
			var level_=int(recipe.level)
			var speed=String.num(Lab.attack_speed_percent(draft),4).trim_suffix(".0")
			if detail.key==Lab.ATTACK_SPEED_GROUP:
				summary.text="100% base speed is normal. The two combo bonuses multiply your attack speed.\nEvery Survival fighter uses the same automatic gains on each level-up."
				return
			var shared_xp:Dictionary=draft.get(Data.Team.XP_BALANCE_GROUP,{})
			if detail.key==Data.Team.XP_BALANCE_GROUP:
				summary.text="Enter one XP amount for every fighter and level. Individual level amounts take priority.\n%s"%(
					"Level %d needs %d XP to reach Lv %d."%[level_,Data.Team.xp_threshold(level_,shared_xp),level_+1]
					if level_<Data.Team.MAX_LEVEL else "Level %d is the maximum."%level_)
				return
			var id:int=detail.id
			var prog=Data.Team.new()
			prog.set_survival_balance(draft,id)
			prog.prepare_balance_start(level_)
			var weapon:String=catalog.active_item(recipe) if id==int(recipe.character) else catalog.active_item({"character":id})
			var settings:Dictionary=catalog.settings_for(id)
			var slots:Dictionary=settings.gear_loadouts.get(Data.Gear.character_key(id),{}).duplicate() if id==int(recipe.character) and recipe.saved_gear else {}
			slots["1"]=weapon;slots.active_weapon="1"
			var loadouts={Data.Gear.character_key(id):slots}
			settings.chest_swords=settings.chest_swords.duplicate()
			if weapon in Data.Gear.CHEST_WEAPONS and weapon not in settings.chest_swords:settings.chest_swords.append(weapon)
			var gear=Data.Gear.bonuses(loadouts,Data.Gear.character_key(id),settings,"",draft)
			var base_hp:float=game.CharacterBalance.value(game.tuning,game.character_tuning,id,"max_hp")
			var hp:float=Lab.get_value(draft,"character/%d"%id,"max_hp",base_hp)+prog.stat_health_bonus()+float(gear.get("health",0.0))
			var mp:float=Lab.get_value(draft,"character/%d"%id,"base_mana",Data.HeroScript.BASE_MANA)+float(gear.get("mana",0.0))
			summary.text="Level %d  •  %s HP on entry / %s max  •  %s MP on entry / %s max  •  %s XP to next level\nBase attack speed %s%%  •  ATK growth ×%s  •  Magic growth ×%s  •  DEF %s  •  M.DEF %s  •  %d unspent points"%[
				level_,format_value(maxf(1.0,hp*prog.balance("starting_hp_fraction"))),format_value(hp),
				format_value(mp*prog.balance("starting_mana_fraction")),format_value(mp),format_value(prog.kills_required()),
				speed,format_value(prog.stat_damage_multiplier()),format_value(prog.stat_magic_multiplier()),
				format_value(prog.stat_defense()),format_value(prog.stat_magic_defense()),prog.stat_points]
		1:
			if detail.key==Data.Survival.ENEMY_DEFAULTS_GROUP:
				var at:=int(recipe.wave)-1
				summary.text="Set defaults for all Survival enemies. Per-wave, type, boss and phase values can override them.\nOriginal and Final show an opening boss on Wave %d · %s."%[at+1,catalog.encounters[at].name]
				return
			var context:Dictionary=catalog.enemy_context(detail,int(recipe.wave)-1)
			var tuned:Dictionary=catalog.enemy_result(draft,detail,int(recipe.wave)-1)
			var original:Dictionary=catalog.enemy_result({},detail,int(recipe.wave)-1)
			summary.text="%s · Wave %d   /   %s\nOriginal → final per %s:  %s → %s HP  •  %s → %s damage  •  %s → %s XP  •  Lv %d → %d"%[
				context.spec.name,context.at+1,"Phase %d"%(context.phase+1) if context.phase>=0 else "Member profile",
				"boss copy" if context.row.boss else "enemy",format_value(original.hp),format_value(tuned.hp),
				format_value(original.damage),format_value(tuned.damage),format_value(original.xp_reward_tenths/10.0),
				format_value(tuned.xp_reward_tenths/10.0),original.level,tuned.level]
		2:
			var combat_id:int=detail.get("character",recipe.character)
			var weapon:String=detail.item
			var effect:float=Data.Gear.ITEMS[weapon].effects.get("attack",0.0)
			var atk=Lab.weapon_value(draft,combat_id,weapon,"attack",effect)
			var rank:int=game.settings.sword_upgrades.get(weapon,0) if weapon in Data.Gear.CHEST_WEAPONS else 0
			if rank>0:atk=roundf(atk*(1.0+.1*rank))
			var base_damage:float=Lab.get_value(draft,"character/%d"%combat_id,Skills.BASE_ATTACK_DAMAGE_FIELD,Skills.BASIC_ATTACK_DAMAGE)
			var raw=maxf(0.0,(base_damage+atk)*Lab.weapon_value(draft,combat_id,weapon,"damage_scale",1.0))
			summary.text="%s · %s ATK at rank %d · %s raw normal hit before character effects\nContact marks follow the equipped animation."%[Data.Roster.name_for(combat_id),format_value(atk),rank,format_value(raw)]
		3:
			var id:String=detail.skill
			var level_:int=recipe.skill_level
			var item:String=detail.get("item",catalog.active_item(recipe))
			var rule_values=Skills.Levels.stats(id,level_)
			var readout=PackedStringArray()
			var damage_preview=skill_damage_preview(id,item,rule_values)
			if not damage_preview.is_empty():readout.append(damage_preview)
			for name in Skills.RULE_SCALES:
				if not damage_preview.is_empty() and name in ["damage","base_damage"]:continue
				if rule_values.has(name):
					var tune:float=Lab.skill_value(draft,item,id,"rule_"+name,1.0)
					var value:float=rule_values[name]*tune
					if name in ["healing","chance","defense_penalty","defense_bonus"]:value=clampf(value,0,1)
					if id==Spells.MEDITATION and name=="healing":
						var flat=Lab.skill_value(draft,item,id,"flat_heal",0.0)
						readout.append("Heal %s HP + %s%% of missing HP (up to max HP)"%[
								format_value(flat).trim_suffix(".0"),format_value(value*100.0).trim_suffix(".0")])
					elif Skills.Levels.family(id)=="assassination" and name=="chance":
						readout.append("%d%% trigger chance · 0 MP"%Skills.Levels.assassination_percent(value))
					else:readout.append("%s %s"%[name.replace("_"," ").capitalize(),format_value(value)])
			summary.text="Skill Lv %d · %s\n%s"%[level_," · ".join(readout) if not readout.is_empty() else "Base controls below",catalog.weapon_names_for(id)]
			summary.tooltip_text=summary.text

func refresh_loadout():
	weapon_picker.clear()
	choice(weapon_picker,"Native / saved weapon","",recipe.weapon=="")
	for item in catalog.weapons_for(recipe.character):
		choice(weapon_picker,Data.Gear.ITEMS[item].name,item,item==recipe.weapon)
	refresh_skill_slots()

func refresh_skill_slots():
	var item:String=catalog.active_item(recipe)
	var list:Array=catalog.skill_ids.filter(func(id):return catalog.skill_compatible(id,item,recipe.character,not recipe.weapon.is_empty()))
	for i in skill_pickers.size():
		var slot=skill_pickers[i]
		slot.clear()
		var key:String=Spells.SLOTS.keys()[i]
		var selected_skill:String=recipe.skills.get(key,"")
		selected_skill=Spells.canonical_id(selected_skill)
		if not selected_skill.is_empty():recipe.skills[key]=selected_skill
		if selected_skill not in list:recipe.skills.erase(key);selected_skill=""
		choice(slot,"%d · Empty"%(i+1),"",selected_skill.is_empty())
		for id in list:
			choice(slot,"%d · %s"%[i+1,Skills.all()[id].name.split(" · ")[0]],id,selected_skill==id)
			if id==Spells.ASSASSINATION:slot.set_item_icon(slot.item_count-1,Spells.KAZI_ICONS[id])
		slot.tooltip_text="Slot %d · %s"%[i+1,Skills.all()[selected_skill].name if not selected_skill.is_empty() else "Empty"]

func set_skill(index:int,slot_index:int):
	var key:String=Spells.SLOTS.keys()[slot_index]
	var id:String=skill_pickers[slot_index].get_item_metadata(index)
	if id.is_empty():recipe.skills.erase(key)
	else:recipe.skills[key]=id
	skill_pickers[slot_index].tooltip_text="Slot %d · %s"%[slot_index+1,Skills.all()[id].name if not id.is_empty() else "Empty"]
	if category==Data.CARDS_TAB:refresh_editor()
	remember()

func use_saved_skills():
	var settings:Dictionary=catalog.settings_for(recipe.character)
	var key:String=Data.Roster.loadout_key(recipe.character,settings)
	recipe.skills=settings.spell_loadouts.get(key,settings.spell_loadouts.get(str(recipe.character),{})).duplicate()
	refresh_skill_slots()
	if category==Data.CARDS_TAB:refresh_editor()
	remember()

func play(stock:bool,action:Dictionary={}):
	var wave_error=Data.CustomWaves.validation_error(draft)
	if not wave_error.is_empty():msg(wave_error);return
	if not stock and not validate_food_mix(draft):return
	if not save_wave_settings():
		change_category(wave_settings_tab)
		return
	var setup=recipe.duplicate(true)
	setup.merge(action,true)
	if not action.is_empty():
		setup.wave_start=int(recipe.wave)
		setup.wave_end=int(recipe.wave)
	setup.draft=catalog.sanitize(draft)
	setup.stock=stock
	setup.values=Data.CustomWaves.stock_values(setup.draft) if stock else setup.draft
	game.launch_balance_trial(setup)

func refresh_presets(name_:String):
	presets.clear()
	choice(presets,"Open preset…","",name_.is_empty())
	var names=storage.presets.keys();names.sort()
	for id in names:choice(presets,id,id,id==name_)
	preset_name.text=name_

func load_named():
	var id:String=presets.get_selected_metadata()
	if id.is_empty():return
	draft=catalog.sanitize(storage.presets[id])
	preset_name.text=id
	refresh_wave_choices()
	load_wave_settings()
	load_preset_loadout(storage.get("preset_loadouts",{}).get(id,{}))
	refresh_entries();remember()
	msg("Opened %s in the draft."%id)

func save_named():
	if not save_wave_settings():change_category(wave_settings_tab);return
	if not validate_food_mix(draft):return
	var id=preset_name.text.strip_edges()
	if id.is_empty():msg("Enter a name for this preset.");return
	var next=storage.duplicate(true)
	next.presets[id]=catalog.sanitize(draft)
	next.get_or_add("preset_loadouts",{})[id]=preset_loadout()
	if commit_storage(next):
		refresh_presets(id);remember()
		msg("Saved %s."%id)

func restore_stock():
	draft={}
	preset_name.clear()
	presets.select(0)
	refresh_wave_choices(true)
	load_wave_settings()
	refresh_entries();remember()
	msg("Stock values restored in the draft. Use Apply to Survival to activate them.")

func apply_preset():
	if not save_wave_settings():change_category(wave_settings_tab);return
	if not validate_food_mix(draft):return
	var next=storage.duplicate(true)
	next.active=catalog.sanitize(draft)
	var id=preset_name.text.strip_edges()
	next.active_name="Stock" if draft.is_empty() else ("Untitled draft" if id.is_empty() else id)
	if commit_storage(next):msg("Active Survival preset  •  "+str(storage.active_name))

func commit_storage(next:Dictionary)->bool:
	var error=Lab.write(game.balance_lab_path,next)
	if error!=OK:msg("Could not save Balance Lab presets (%s)."%error_string(error));return false
	storage=next
	return true

func load_preset_loadout(data:Variant):
	var loadout:Dictionary=catalog.sanitize_loadout(data)
	if loadout.is_empty():return
	recipe.merge(loadout,true)
	for i in character_picker.item_count:
		if character_picker.get_item_metadata(i)==int(recipe.character):character_picker.select(i);break
	level_picker.value=recipe.level
	skill_level_picker.value=recipe.skill_level
	use_saved.set_pressed_no_signal(recipe.saved_gear)
	refresh_loadout()

func preset_loadout()->Dictionary:
	var setup=recipe.duplicate()
	setup.weapon=catalog.active_item(recipe)
	return catalog.sanitize_loadout(setup)

func select_file(exporting:bool):
	var dialog=FileDialog.new()
	dialog.title="Export Balance Lab preset" if exporting else "Import Balance Lab preset"
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_SAVE_FILE if exporting else FileDialog.FILE_MODE_OPEN_FILE
	dialog.add_filter("*.json","Balance Lab preset")
	dialog.current_file="east-gate-preset.json" if exporting else ""
	add_child(dialog)
	dialog.canceled.connect(dialog.queue_free)
	dialog.file_selected.connect(func(path):
		if exporting:
			if not save_wave_settings():dialog.queue_free();change_category(wave_settings_tab);return
			if not validate_food_mix(draft):dialog.queue_free();return
			var error=Lab.write(path,{"name":preset_name.text,"overrides":catalog.sanitize(draft),"loadout":preset_loadout()})
			msg("Exported "+path if error==OK else "Export failed: "+error_string(error))
		else:
			var imported=Lab.read(path)
			if not imported.get("overrides") is Dictionary:msg("This file is not a Balance Lab preset.")
			elif not validate_food_mix(imported.overrides):pass
			else:
				draft=catalog.sanitize(imported.overrides)
				preset_name.text=str(imported.get("name","")).left(80)
				refresh_wave_choices()
				load_wave_settings()
				load_preset_loadout(imported.get("loadout",{}))
				refresh_entries();remember()
				msg("Imported the draft." if field_count(draft)==field_count(imported.overrides) else "Imported recognized, in-range fields.")
		dialog.queue_free())
	dialog.popup_centered_ratio(.7)

static func field_count(groups:Dictionary)->int:
	var count=0
	for group in groups.values():count+=group.size() if group is Dictionary else 1
	return count

func remember():
	get_tree().set_meta("balance_lab_session",{"draft":draft,"recipe":recipe,"category":category,"selected":selected,
		"editing_pair":editing_pair,"query":search.text,"preset":preset_name.text})

func validate_food_mix(values:Dictionary)->bool:
	var wave_error=Data.CustomWaves.validation_error(values)
	if not wave_error.is_empty():msg(wave_error);return false
	var error=preload("res://scripts/forest/balance_lab_food.gd").validation_error(values)
	if error.is_empty():return true
	msg(error)
	return false

func msg(words:String):status.text=words

static func display_value(definition:Dictionary,value:Variant)->String:
	for option in definition.get("options",[]):
		if option[1]==value:return option[0]
	if definition.get("unit","")=="%":return String.num(float(value)*definition.get("display_scale",1.0),4).trim_suffix(".0")+"%"
	return format_value(value)

static func format_value(value:Variant)->String:
	if value is float:return String.num(value,4)
	return str(value).trim_prefix("weapon:")

static func picker(parent:Control,width:int)->OptionButton:
	var node=OptionButton.new();node.custom_minimum_size.x=width
	node.fit_to_longest_item=false;node.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(node);return node

static func choice(node:OptionButton,words:String,value:Variant,select_item:bool):
	var index=node.item_count
	node.add_item(words);node.set_item_metadata(index,value)
	if select_item:node.select(index)

static func number(parent:Control,low:float,high:float,step:float,value:float)->SpinBox:
	var node=SpinBox.new();node.min_value=low;node.max_value=high;node.step=step;node.value=value
	parent.add_child(node);return node

static func column(parent:Control,words:String,width:int,font_size:int)->Label:
	var node=add_label(parent,words,font_size)
	node.custom_minimum_size.x=width;node.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return node

static func add_label(parent:Control,words:String,font_size:int)->Label:
	var node=Label.new();node.text=words;node.add_theme_font_size_override("font_size",font_size)
	parent.add_child(node);return node

static func button(parent:Control,words:String,action:Callable)->Button:
	var node=Button.new();node.text=words
	parent.add_child(node);node.pressed.connect(action);return node
