extends RefCounted

const PRESETS="user://east_gate_balance_lab.json"
const FORMAT=1
const ATTACK_SPEED_GROUP="progression/attack_speed"
const ATTACK_SPEED_FIELD="attack_speed_percent"
const ATTACK_SPEED_DEFAULT=100.0
const HIT_COMBO_SPEED_FIELD="hit_combo_speed_percent"
const ATTACK_CHAIN_SPEED_FIELD="attack_chain_speed_percent"
const TRIAL_LOG="balance_lab_trial_log"
const PREVIOUS_TRIAL_LOG="balance_lab_previous_trial_log"
const WAVE_SETTINGS_GROUP="wave_settings"

static func wave_settings(values:Dictionary,maximum:int)->Dictionary:
	var source=values.get(WAVE_SETTINGS_GROUP,{})
	if not source is Dictionary:return {}
	var result={}
	for key in ["wave_gap","spawn_gap"]:
		var value=source.get(key)
		if (value is float or value is int) and is_finite(float(value)) and value>=0 and value<=3600:result[key]=float(value)
	var first=source.get("wave_start")
	var last=source.get("wave_end")
	if (first is int or first is float) and (last is int or last is float) and is_finite(float(first)) and is_finite(float(last)):
		if first==roundf(first) and last==roundf(last) and first>=1 and last>=first and last<=maximum:
			result.wave_start=int(first);result.wave_end=int(last)
	return result

static func show_text(parent:Node,title:String,words:String):
	var dialog=AcceptDialog.new()
	dialog.title=title
	dialog.process_mode=Node.PROCESS_MODE_ALWAYS
	var report=RichTextLabel.new()
	report.custom_minimum_size=Vector2(minf(820.0,parent.get_viewport().get_visible_rect().size.x-100.0),380)
	report.selection_enabled=true
	report.text=words
	dialog.add_child(report)
	parent.add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

static func show_trial_log(parent:Node,channel:String=""):
	var tree=parent.get_tree()
	var text=PackedStringArray()
	var prefix="Food & Drops" if channel=="food" else "Level-Up Cards"
	for key in [TRIAL_LOG,PREVIOUS_TRIAL_LOG]:
		var report:Dictionary=tree.get_meta(key,{})
		if report.is_empty():continue
		var lines=PackedStringArray()
		for row in report.get("events",[]):
			if channel.is_empty() or channel==row.channel:lines.append(row.message)
		text.append("%s · %s\n%s"%[
			"Latest" if key==TRIAL_LOG else "Previous",report.heading,
			"\n".join(lines) if not lines.is_empty() else "No matching events."])
	show_text(parent,"Playtest log" if channel.is_empty() else prefix+" playtest log",
		"\n\n".join(text) if not text.is_empty() else "Play a trial to record food and level-up events.")

static func enabled()->bool:
	return not OS.has_feature("web") and (OS.has_feature("editor") or "--balance-lab" in OS.get_cmdline_user_args())

static func get_value(values:Dictionary,group:String,key:String,original:Variant)->Variant:
	return values.get(group,{}).get(key,original)

static func values_for(game)->Dictionary:
	if not is_instance_valid(game):return {}
	var values:Variant=game.get("balance_lab_values")
	return values if values is Dictionary else {}

static func character(game,id:int,key:String,original:float)->float:
	return get_value(values_for(game),"character/%d"%id,key,original)

static func attack_speed_percent(values:Dictionary)->float:
	return get_value(values,ATTACK_SPEED_GROUP,ATTACK_SPEED_FIELD,ATTACK_SPEED_DEFAULT)

static func attack_speed_step(game,key:String,original:float)->float:
	var percent:Variant=get_value(values_for(game),ATTACK_SPEED_GROUP,key,null)
	return original if percent==null else float(percent)/100.0

static func weapon_value(values:Dictionary,id:int,item:String,key:String,original:float)->float:
	var base:float=get_value(values,"weapon/"+item,key,original)
	return get_value(values,"character_weapon/%d/%s"%[id,item],key,base)

static func item_for(hero)->String:
	if not is_instance_valid(hero.model) or not hero.model.has_method("current_weapon"):return ""
	var id:String=hero.accessory_bonuses.get("balance_lab_weapon","")
	return id if not id.is_empty() else "weapon:"+hero.model.current_weapon()

static func weapon(hero,key:String,original:float)->float:
	var values=values_for(hero.game)
	if values.is_empty():return original
	return weapon_value(values,hero.character_id,item_for(hero),key,original)

static func canonical_skill(id:String)->String:
	return preload("res://scripts/spells/spell_catalog.gd").canonical_id(id)

static func skill_value(values:Dictionary,item:String,id:String,key:String,original:float)->float:
	var canonical=canonical_skill(id)
	var base:float=get_value(values,"skill/"+canonical,key,original)
	return get_value(values,"weapon_skill/%s/%s"%[item,canonical],key,base)

static func skill(hero,id:String,key:String,original:float)->float:
	var values=values_for(hero.game)
	if values.is_empty() or id.is_empty():return original
	return skill_value(values,item_for(hero),id,key,original)

static func shared_skill_keys(data:Dictionary)->Dictionary:
	var result={}
	var keys=data.keys().filter(func(key):return key is String)
	keys.sort()
	# Merge alias-only fields first; an explicit shared value wins conflicts.
	for canonical_pass in [false,true]:
		for key in keys:
			if not data[key] is Dictionary:continue
			var parts=key.split("/")
			var start=1 if parts[0]=="skill" else 2 if parts[0]=="weapon_skill" or key.begins_with("card/skill/") else -1
			var shared=key
			if start>=0 and parts.size()==start+2:
				shared="/".join(parts.slice(0,start))+"/"+canonical_skill(parts[start]+"/"+parts[start+1])
			if (shared==key)!=canonical_pass:continue
			result.get_or_add(shared,{}).merge(data[key],canonical_pass)
	return result

static func read(path:String)->Dictionary:
	if not FileAccess.file_exists(path):return {}
	var file=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>8*1024*1024:return {}
	var data=JSON.parse_string(file.get_as_text())
	if not data is Dictionary or data.get("version")!=FORMAT:return {}
	for name in ["active","draft"]:
		if data.get(name) is Dictionary:data[name]=shared_skill_keys(data[name])
	return data

static func write(path:String,data:Dictionary)->Error:
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null:return FileAccess.get_open_error()
	var payload=data.duplicate()
	payload.version=FORMAT
	file.store_string(JSON.stringify(payload,"\t")+"\n")
	file.flush()
	var error=file.get_error()
	file.close()
	if error!=OK:return error
	return DirAccess.rename_absolute(path+".tmp",path)

static func active(path:String=PRESETS)->Dictionary:
	var value=read(path).get("active",{})
	return value if value is Dictionary else {}
