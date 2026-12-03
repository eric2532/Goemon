extends Control
const PreparationSkin=preload("res://scripts/forest/preparation_skin.gd")
const Icons=preload("res://scripts/forest/forest_hud_icons.gd")
const Skills=preload("res://scripts/spells/skill_balance.gd")
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const RARITY_COLORS=[Color("dce8fa"),Color("ffd875"),Color("91f1ff")]
var game
var panel:VBoxContainer
var heading:Label
var subtitle:Label
var buttons:Array[Button]=[]
var offered_level=0
var ready_at=0

func text_label(parent:Node,text_:String,font_size:int)->Label:
	var label=Label.new();label.text=text_;label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size);parent.add_child(label);return label

func _ready():
	name="TeamUpgradePicker";process_mode=Node.PROCESS_MODE_ALWAYS;theme=PreparationSkin.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade=ColorRect.new();shade.color=Color(.035,.055,.065,.64);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=VBoxContainer.new();panel.add_theme_constant_override("separation",16);add_child(panel)
	heading=text_label(panel,"",32);subtitle=text_label(panel,"",17)
	var row=HBoxContainer.new();row.alignment=BoxContainer.ALIGNMENT_CENTER;row.add_theme_constant_override("separation",18);panel.add_child(row)
	var frame=PreparationSkin.panel()
	var highlighted_frame=PreparationSkin.panel()
	highlighted_frame.modulate_color=Color(1.25,1.12,.82)
	var focus=StyleBoxEmpty.new()
	for i in 3:
		var button=Button.new();button.name="TeamCard%d"%(i+1);button.custom_minimum_size=Vector2(284,320)
		button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		button.add_theme_stylebox_override("normal",frame)
		button.add_theme_stylebox_override("focus",focus)
		for state in ["hover","pressed","hover_pressed"]:button.add_theme_stylebox_override(state,highlighted_frame)
		button.focus_entered.connect(func():button.add_theme_stylebox_override("normal",highlighted_frame))
		button.focus_exited.connect(func():button.add_theme_stylebox_override("normal",frame))
		row.add_child(button);buttons.append(button);button.pressed.connect(select.bind(i))
		var contents=VBoxContainer.new();contents.mouse_filter=Control.MOUSE_FILTER_IGNORE
		button.add_child(contents);contents.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		contents.offset_left=20;contents.offset_right=-38;contents.offset_top=54;contents.offset_bottom=-22
		contents.add_theme_constant_override("separation",14)
		var category=text_label(contents,"",16);category.name="Category"
		category.add_theme_stylebox_override("normal",PreparationSkin.button_style("normal"));category.add_theme_color_override("font_color",PreparationSkin.INK)
		var icon=TextureRect.new();icon.name="Icon";icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		icon.custom_minimum_size=Vector2(65,65);icon.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		contents.add_child(icon)
		text_label(contents,"",22).name="Title"
		var reward=text_label(contents,"",20);reward.name="Level"
		reward.custom_minimum_size.y=46
	text_label(panel,"Upgrades last for this run",16)
	resized.connect(layout);refresh();layout.call_deferred()
	panel.modulate.a=0
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(panel,"modulate:a",1.0,.18)

func layout():
	var panel_size=Vector2(900,460)
	var factor=minf(1.0,minf((size.x-40)/panel_size.x,(size.y-40)/panel_size.y))
	panel.size=panel_size;panel.scale=Vector2.ONE*factor;panel.position=(size-panel_size*factor)*.5

func refresh():
	ready_at=Time.get_ticks_msec()+250
	var progression=game.model.team_progression;offered_level=progression.choice_level()
	heading.text="LEVEL %d"%offered_level
	subtitle.text="Choose an upgrade" if progression.pending()==1 else "%d upgrades waiting · Choose one at a time"%progression.pending()
	for i in buttons.size():
		var button=buttons[i]
		button.visible=i<progression.offer.size()
		if not button.visible:continue
		var target:String=progression.offer[i]
		var category=button.find_child("Category",true,false)
		var title=button.find_child("Title",true,false)
		var level=button.find_child("Level",true,false)
		var icon=button.find_child("Icon",true,false)
		icon.self_modulate=Color.WHITE
		if target.begins_with("stat/"):
			var stat=target.trim_prefix("stat/")
			var card:Dictionary=progression.stat_card(stat)
			category.text="%d · Stat"%[i+1]
			title.text=card.title
			var next_rank:int=int(progression.stat_card_ranks.get(stat,0))+1
			var gain:float=progression.stat_card_rank_gain(progression.balance_cards,stat,next_rank)
			level.text="+%s%s"%[String.num(gain,3).trim_suffix(".0"),card.get("unit","")]
			if not game.balance_lab_trial.is_empty() or progression.balance_cards.has(progression.STAT_CARD_PREFIX+stat):
				var before:float=game.card_stat_runtime_value(stat)
				if stat.ends_with("_chance") and before+gain>100.0:
					level.text+="\n%s%% → 100%%"%String.num(before,3)
				elif stat=="attack_speed" and before*(1.0+.01*gain/progression.stat_attack_multiplier())>game.player.ATTACK_SPEED_CAP:
					level.text+="\n%s× → %s×"%[String.num(before,3),game.player.ATTACK_SPEED_CAP]
			level.add_theme_color_override("font_color",PreparationSkin.PAPER)
			button.accessibility_name="%s, %s"%[title.text,level.text]
			icon.texture=Icons.STATS[card.get("icon","defense" if stat=="magic_defense" else stat)]
			if stat=="magic_defense":icon.self_modulate=Color("dc9aff")
			continue
		var kind:String=progression.skill_upgrade_type(target)
		var skill:String=progression.skill_upgrade_id(target)
		var pet_key:String=game.skill_card_pet(target)
		var spec:Dictionary=Skills.all()[skill]
		var wearer="" if pet_key.is_empty() else Pets.display_name(Pets.skin(pet_key),game.settings.forest_pet_names)
		var rarity:int=progression.offer_rarities[i]
		var level_text:String
		if kind=="level":
			var before:int=game.skill_card_level(target)
			var after=mini(progression.skill_card_max(target,Skills.Levels.MAX_LEVEL),before+progression.skill_card_gain(progression.balance_cards,target,rarity))
			level_text="Lv %d → %d"%[before,after]
			category.text=str(i+1) if wearer.is_empty() else "%d · %s"%[i+1,wearer]
		else:
			level_text=game.skill_upgrade_display(target,rarity)
			category.text="%d · %s"%[i+1,{"mana":"Mana cost","cooldown":"Cooldown","explosion":"Explosion"}[kind]]
		title.text=spec.name
		level.text=level_text
		level.add_theme_color_override("font_color",RARITY_COLORS[rarity])
		button.accessibility_name="%s, %s"%[spec.name,level_text] if wearer.is_empty() else "%s, %s, %s"%[wearer,spec.name,level_text]
		icon.texture=Skills.Catalog.KAZI_ICONS.get(skill)
		if skill==Skills.Catalog.KAGEROU:icon.texture=Skills.Catalog.KAGEROU_ICON
		elif icon.texture==null:icon.texture=Skills.Catalog.Roster.portrait(spec.source)
	buttons[0].grab_focus()

func select(index:int):
	var offer:Array[String]=game.model.team_progression.offer
	if Time.get_ticks_msec()>=ready_at and index>=0 and index<offer.size():game.choose_team_upgrade(offer[index],offered_level)
