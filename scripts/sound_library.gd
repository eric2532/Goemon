class_name SoundLibrary
extends Node
const KAZ_SWORD_IMPACTS={
 "hit":preload("res://assets/audio/crossgate/kazi/cgply11a.wav"),
 "heavy_hit":preload("res://assets/audio/crossgate/kazi/cgply11b.wav")}
const KAZ_KAGEROU_DODGE=preload("res://assets/audio/crossgate/kazi/cgbtl09.wav")
const SHIN_TWO_BIRDS_IMPACT=preload("res://assets/audio/crossgate/shin/cgefc04.wav")
const QIGONG_IMPACT=preload("res://assets/audio/crossgate/kazi/cgefc04.wav")
const KUNAI_IMPACT=preload("res://assets/audio/crossgate/maze/cgply15.wav")
const CROSSGATE_BOW_SOUNDS={
 "swing":preload("res://assets/audio/crossgate/lancelot/cgply06b1.wav"),
 "throw":preload("res://assets/audio/crossgate/lancelot/cgply06b2.wav"),
 "coin_hit":preload("res://assets/audio/crossgate/lancelot/cgply16.wav")}
const CROSSGATE_AXE_SOUNDS={
 106:preload("res://assets/audio/crossgate/bog/cgply02b.wav"),
 136:preload("res://assets/audio/crossgate/bog/cgply12b.wav"),
 138:preload("res://assets/audio/crossgate/shin/cgply13b.wav")}
const CROSSGATE_FLASH=preload("res://assets/audio/crossgate/kazi/cgefc00.wav")
const CROSSGATE_MAGIC_CAST=preload("res://assets/audio/crossgate/kazi/cgefc08.wav")
const CROSSGATE_SPELL_CHARGES={
 "cg_magic_cast":"Fire · charge", "cg_ice_charge":"Ice · charge",
 "cg_wind_charge":"Wind · charge", "cg_meteor_charge":"Meteor · charge",
 "cg_spirit_charge":"Spirit Shockwave · charge"}
const CROSSGATE_FLASH_CHARGES={
 "cg_random_shot_charge":"亂射 · original shine",
 "cg_moon_charge":"Moon Slash · charge", "cg_combo_charge":"連擊 / Bee Flurry · charge",
 "cg_blade_dance_charge":"Blade Dance · charge", "cg_assassination_charge":"Assassination · charge",
 "cg_mirror_charge":"Mirror Image · charge", "cg_shin_sure_strike_charge":"乾坤 · Sure Strike · charge",
 "cg_guard_break_charge":"崩擊 · Guard Break · charge",
 "cg_shin_double_edge_charge":"諸刃 · Double Edge · charge",
 "cg_shin_counter_charge":"反擊 · Counter · charge", "cg_shin_two_birds_charge":"一石二鳥 · Two Birds · charge"}
const URU_RECOVERY_SOUNDS={
 "cg_recovery_cast":preload("res://assets/audio/crossgate/ruby/cgefc10.wav"),
 "cg_recovery_body":preload("res://assets/audio/crossgate/ruby/cgefc38.wav"),
 "cg_recovery_pulse":preload("res://assets/audio/crossgate/ruby/cgefc28.wav")}
const CROSSGATE_ELEMENT_SOUNDS={
 "cg_fire_rise":preload("res://assets/audio/crossgate/kazi/cgefc31.wav"),
 "cg_fire_hit":preload("res://assets/audio/crossgate/kazi/cgefc15.wav"),
 "cg_ice_rise":preload("res://assets/audio/crossgate/kazi/cgefc13.wav"),
 "cg_ice_a":preload("res://assets/audio/crossgate/kazi/cgply10a.wav"),
 "cg_ice_b":preload("res://assets/audio/crossgate/kazi/cgply10b.wav"),
 "cg_wind_fly":preload("res://assets/audio/crossgate/kazi/cgefc18.wav"),
 "cg_wind_hit":preload("res://assets/audio/crossgate/kazi/cgefc18.wav"),
 "cg_meteor_fall":preload("res://assets/audio/crossgate/kazi/cgefc11.wav"),
 "cg_meteor_hit":preload("res://assets/audio/crossgate/kazi/cgply10a.wav")}
signal changed
const SLOTS={"orb_ice":"Orb · ice burst", "orb_fire":"Orb · fire burst", "orb_magnet":"Orb · magnet", "enemy_reaction":"Enemy · reaction", "environment_hit":"Environment · impact", "swing":"Pipe · light swing", "heavy_swing":"Pipe · heavy swing", "hit":"Enemy · light impact", "heavy_hit":"Enemy · heavy impact", "throw":"Coin · throw", "coin_hit":"Coin · impact", "coin_heavy_hit":"Coin · heavy impact", "hurt":"Player · hurt", "jump":"Jump", "land":"Landing", "dash":"Evade", "step":"Footstep", "spark":"Pickup / energy", "goemon_dash":"Goemon · E dash", "goemon_dash_hit":"Goemon · E shove", "spin_swing":"Goemon · wind spin", "giant_toss":"Goemon · giant coin toss", "sky_leap":"Goemon · T leap", "sky_stomp":"Goemon · T impact", "chain_throw":"Chain pipe · piercing throw", "chain_sweep":"Chain pipe · fan swing", "chain_hit":"Chain pipe · impact", "chain_explosion":"Chain pipe · R explosion", "chain_fire_sweep":"Chain pipe · R fire swing", "edo_volley":"Edo · triple fireball", "edo_giant":"Edo · giant fireball", "fire_impact":"Edo · fireball impact", "edo_shield":"Edo · R shield activation", "edo_beam_start":"Edo · beam start", "edo_beam_loop":"Edo · sustained beam", "edo_meteor_cast":"Edo · T meteor summon", "edo_meteor_strike":"Edo · T ground strike", "edo_meteor_impact":"Edo · meteor explosion", "edo_dodge":"Edo · fire dodge", "edo_dodge_impact":"Edo · dodge explosion"}
const Roster=preload("res://scripts/rogue_roster.gd")
const COMMON_SLOTS=["jump","land","dash","step","hurt","hit","heavy_hit","enemy_reaction","environment_hit","spark","orb_ice","orb_fire","orb_magnet"]
const GOEMON_FOOTSTEP_IDS=[1,2,3,4,5,6,7,8,9,10,11,12,14,15,16,17,31,32,33,34,35,36,37,38,Roster.SAIZO_ID]
const GOEMON_FOOTSTEP=preload("res://assets/audio/recovered_yae/event_217.wav")
const HUMANOID_LANDING_IDS=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,20,21,22,23,25,26,28,31,32,33,34,35,36,37,38,Roster.SAIZO_ID]
# Goemon and Yae share ROM event 21E; reuse the existing prepared sample.
const HUMANOID_LANDING=preload("res://assets/audio/recovered_yae/event_21e.wav")
const LANDING_FILE="res://assets/characters/recovered_skullpion/audio/ground_impact.wav"
# Reuse recovered effects for playable cues that had prototype beeps.
const SKULLPION_FILES={"jump":"tail_sweep","spark":"core_recover"}
static var landing_sound:AudioStream=preload("res://scripts/character_audio_bank.gd").sample(LANDING_FILE) if ResourceLoader.exists(LANDING_FILE) else null
const BLADE_IMPACTS={"hit":preload("res://assets/audio/recovered_musashi/sword_hit.wav"),"heavy_hit":preload("res://assets/audio/recovered_musashi/fusion_finisher_hit.wav")}
const COMBAT_DEFAULTS={"hit":BLADE_IMPACTS.hit,"heavy_hit":BLADE_IMPACTS.heavy_hit,"coin_hit":BLADE_IMPACTS.hit,"coin_heavy_hit":BLADE_IMPACTS.heavy_hit,"chain_hit":BLADE_IMPACTS.heavy_hit,"goemon_dash_hit":BLADE_IMPACTS.hit,"environment_hit":preload("res://assets/audio/recovered_musashi/sword_environment_hit.wav")}
const NATIVE_SLOTS={"native_blade":"Weapon · swing", "native_shot":"Flintlock · shot", "native_bow":"Bow · release", "native_shuriken":"Shuriken · throw", "native_cast":"Magic · cast / empower", "native_thrust":"Lance · thrust", "native_slam":"Weapon · ground slam", "native_shield":"Guard · counter", "native_drink":"Skill · activation", "native_fire":"Fire · burst / impact", "native_pierce":"Projectile · piercing impact", "native_claymore-sweep":"Claymore · swing", "native_claymore-wave":"Claymore · energy wave"}
const CLASS_EVENTS={
	3:["blade","shot","drink"], 4:["blade","bow","cast","pierce"],
	5:["blade","shuriken","drink"], 6:["cast","slam","drink"],
	7:["blade","shield","drink"], 8:["thrust","slam","drink","pierce","claymore-sweep"],
	9:["claymore-sweep","claymore-wave","cast","drink"], 10:["bow","cast","drink","pierce"],
	11:["blade","drink"], 12:["blade","shield"]
}
const LIMIT=8.0
const LOOP_SLOTS=["finale_wind_loop","finale_fire_loop","finale_core_loop"]
var folder="user://recorded_sounds"
var config_path="user://sound_studio.cfg"
# The studio selection is independent of the active gameplay character.
var character_id=1
var _custom_profiles: Dictionary={}
var _gain_profiles: Dictionary={}
var _mute_profiles: Dictionary={}
var _restored_profiles: Dictionary={}
var _loop_profiles: Dictionary={}
var custom: Dictionary={}
var gains: Dictionary={}
var mutes: Dictionary={}
var device="Default"
var recording=false
var elapsed=0.0
var level=0.0
var status="Choose a sound, then Record. Your microphone is off until you press Record."
var take: AudioStreamWAV
var frames=PackedVector2Array()
var capture: AudioEffectCapture
var mic: AudioStreamPlayer
var preview: AudioStreamPlayer
var preview_voice: AudioStreamPlayer
var bus_name="SoundStudioInput"
var game: Node
var music_was_paused=false
var sfx_was_muted=false
var take_slot=""
var active_slot=""
var discarded_before=0

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	var config=ConfigFile.new()
	if config.load(config_path)==OK:device=str(config.get_value("input","device","Default"))
	_load_profile(character_id)
	custom=_custom_profiles[character_id];gains=_gain_profiles[character_id];mutes=_mute_profiles[character_id]
	preview=AudioStreamPlayer.new();preview.bus=&"SFX";add_child(preview)
	preview_voice=AudioStreamPlayer.new();preview_voice.bus=&"SFX";add_child(preview_voice)

static func character_key(id: int)->String:
	return "goemon" if id==1 else ("edo" if id==2 else Roster.class_id(id))

static func character_name(id: int)->String:
	return "Goemon" if id==1 else ("Edo" if id==2 else Roster.name_for(id))

static func slots_for(id: int)->Dictionary:
	if id==29:return preload("res://scripts/forest/dark_lumina_kit.gd").slot_labels()
	var result={}
	if id==1:
		for key in SLOTS:
			if not key.begins_with("edo_") and key!="fire_impact":result[key]=SLOTS[key]
		result.goemon_transform="Goemon · original golden transformation"
		result.goemon_coin_charge="Coin · original charge"
		result.goemon_coin_charge_a="Coin · original charge sustain A"
		result.goemon_coin_charge_b="Coin · original charge sustain B"
		result.goemon_coin_charged_burst="Coin · original charged contact"
	elif id==2:
		for key in SLOTS:
			if key.begins_with("edo_") or key=="fire_impact":result[key]=SLOTS[key]
	elif CLASS_EVENTS.has(id):
		for event in CLASS_EVENTS[id]+["fire"]:result["native_"+event]=NATIVE_SLOTS["native_"+event]
	for key in COMMON_SLOTS:result[key]=SLOTS[key]
	var crossgate=Roster.crossgate_profile(id)
	if Roster.is_crossgate_fighter(id):
		result.shin_target_select="Basic attack · target selected"
		result.cg_dodge_warning="Space dodge · 護衛 warning"
		result.cg_staff_teleport="Staff · Space teleport"
	var uru=crossgate.get("magic","")=="ruby"
	if crossgate_spell_profile(id)==id:
		result.qigong_charge="Qi Blast · charge"
		result.cg_moon_charge=CROSSGATE_FLASH_CHARGES.cg_moon_charge
		result.cg_moon_hit="Moon Slash · impact"
		result.merge(CROSSGATE_SPELL_CHARGES)
	if Roster.uses_crossgate_spells(id):
		result.swing="Original staff swing" if uru else "Original sword swing"
		result.hit="Original staff contact" if uru else "Original sword cut impact"
		if not uru:
			result.heavy_hit="Kaz · sword blast impact"
			result.cg_moon_release="追月 · release"
		result.qigong_launch="氣功蛋 · release";result.coin_hit="氣功蛋 · impact"
		for cue in CROSSGATE_ELEMENT_SOUNDS:result[cue]="Cross Gate · "+cue.trim_prefix("cg_").replace("_"," ")
		if uru:
			result.cg_recovery_cast="恢復魔法 · opening cast"
			result.cg_recovery_body="恢復魔法 · body effect"
			result.cg_recovery_pulse="恢復魔法 · heal pulse"
			result.cg_spirit_hit="精神衝擊波 · impact"
	if crossgate.get("strike","")=="timed":result.swing="Original attack swing";result.hit="Original attack contact"
	if Roster.is_crossgate_archer(id):
		result.swing="Bow · original draw";result.throw="Bow · original release";result.coin_hit="Arrow · original impact"
		result.cg_random_shot_charge=CROSSGATE_FLASH_CHARGES.cg_random_shot_charge
	if not crossgate.is_empty():
		result.cg_combo_charge=CROSSGATE_FLASH_CHARGES.cg_combo_charge
		result.cg_guard_break_charge=CROSSGATE_FLASH_CHARGES.cg_guard_break_charge
		result.cg_shin_meditation="明鏡止水 · original cast"
		result.cg_shin_meditation_heal="明鏡止水 · health restored"
	if crossgate.get("weapon_skills",false):
		result.qigong_charge=CROSSGATE_FLASH_CHARGES.cg_shin_sure_strike_charge
		if crossgate.get("weapon","")!="axe":
			for cue in ["cg_shin_double_edge_charge","cg_shin_counter_charge","cg_shin_two_birds_charge"]:
				result[cue]=CROSSGATE_FLASH_CHARGES[cue]
			result.cg_shin_counter="反擊 · counter release"
		result.cg_kagerou_dodge="連擊 · blink"
	if Roster.has_crossgate_throws(id):
		var name=Roster.name_for(id)+" · "
		result.swing=name+"katana swing";result.hit=name+"katana cut impact"
		result.heavy_hit=name+"katana blast impact";result.coin_hit=name+"dagger impact"
		result.cg_dagger_throw=name+"original dagger release"
		result.qigong_launch=name+"Qi Blast release"
		for cue in ["cg_blade_dance_charge","cg_assassination_charge","cg_mirror_charge"]:
			result[cue]=CROSSGATE_FLASH_CHARGES[cue]
		result.qigong_hit="Qi Blast · impact"
		result.maze_assassination_vanish="暗殺 · vanish"
		result.maze_assassination_arrive="暗殺 · lunge"
		result.maze_assassination_strike="暗殺 · strike"
	if not crossgate.is_empty():
		result.cg_kagerou_dodge="陽炎 · dodge / 連擊 · blink"
		result.maze_assassination_vanish="暗殺 · teleport / Bee Blink Flurry"
	if id==13:
		result.swing="Fusion · swing";result.heavy_swing="Lumina · swing"
		result.hit="Swords · normal enemy hit";result.heavy_hit="Lumina · enemy hit"
		result.fusion_finisher_hit="Fusion · combo finisher hit"
		result.musashi_rotation="Lumina Rotation · original release"
		result.fusion_fourth_hit="Fusion · fourth attack contact"
		result.musashi_dkick_hit="D-Kick · original contact"
		for entry in [["musashi_fence","Fence · crescent launch"],["musashi_fence_hit","Fence · crescent impact"],["musashi_homing","Homing · rocket launch"],["musashi_homing_hit","Homing · rocket impact"],["musashi_grenade","Grenade · throw"],["musashi_grenade_hit","Grenade · explosion"],["musashi_three_way","3-Way · gunfire"]]:result[entry[0]]=entry[1]
	if id==7:result.knight_finisher_hit="Fourth swing · Musashi aerial finisher impact"
	if id==8:result.dragoon_hunt="Hunting dragon · ground attack"
	if id in [14,15]:
		for key in ["heavy_swing","throw","edo_beam_start","fire_impact"]:result[key]=SLOTS[key]
	if id==14:
		result.ed_beam_charge="Ed · beam startup";result.ed_beam_bed="Ed · beam charge sustain"
	if id==14:
		result.ed_assault_leap="Ed · smoke assault leap";result.ed_assault_burst="Ed · smoke assault explosion"
		result.ed_assault_bounce="Ed · original ball bounce"
	if id==15:
		result.ben_axe_voice="Ben · axe throw voice"
		result.ben_propeller="Ben · original propeller flight";result.ben_projectile_throw="Ben · shuriken fan throw"
		result.ben_bomb_explosion="Ben · bomb detonation";result.ben_bomb_end="Ben · bomb termination"
		result.ben_polearm_strike_voice="Ben · polearm follow-through voice";result.ben_polearm_dash="Ben · polearm dash";result.ben_polearm_finish="Ben · polearm finish"
	if id==16:result.merge(preload("res://scripts/recovered_sasuke_audio.gd").slot_labels(),true)
	if id==17:result.merge(preload("res://scripts/recovered_yae_audio.gd").slot_labels(),true)
	if id in [31,32,33]:result.merge(preload("res://scripts/warcraft_audio.gd").slot_labels(id),true)
	if id==28:result.merge(preload("res://scripts/kojiro_audio.gd").slot_labels(),true)
	if id==30:result.merge(preload("res://scripts/forest/dark_lumina_3_kit.gd").slot_labels(),true)
	if id==19:result.merge(preload("res://scripts/sonic_audio.gd").slot_labels(),true)
	if id==Roster.MASTER_CHIEF_ID:
		result.chief_rifle="Assault Rifle · shot"
		for slot in [1,2,3,5]:
			var spec=preload("res://scripts/master_chief_weapons.gd").data(slot)
			result["chief_"+spec.key]=spec.label.capitalize()+(" · swing" if slot==5 else " · shot")
	for move in moves_for(id).values():
		result[move.weapon]=move.label+" · Weapon"
		result[move.voice]=move.label+" · Voice"
	return result

static func studio_slots_for(id:int)->Dictionary:
	var result=slots_for(id)
	# Keep old profile keys readable, but expose each current move only once.
	for move in moves_for(id).values():result.erase(move.legacy)
	for key in ["enemy_reaction","orb_ice","orb_fire","orb_magnet","goemon_transform","ben_bomb_end","kojiro_unused_a83","kojiro_unused_a84"]:result.erase(key)
	# Ed holds one beam; Ben's native polearm has two cuts.
	for index in ([2,3] if id==14 else [3] if id==15 else []):
		result.erase("move_primary_%d_weapon"%index);result.erase("move_primary_%d_voice"%index)
	return result

static func _move(key: String,label: String,legacy: String,options: Dictionary={})->Dictionary:
	return {"label":label,"weapon":"move_"+key+"_weapon","voice":"move_"+key+"_voice","legacy":legacy,"options":options}

static func moves_for(id: int)->Dictionary:
	var result={}
	if id==19:
		result.homing=_move("homing","Homing Attack","sonic_homing")
		result.spin_dash=_move("spin_dash","Spin Dash","sonic_dash")
		result.jump=_move("jump","Spin Jump","jump")
	elif id==Roster.MASTER_CHIEF_ID:
		result.rifle=_move("rifle","Assault Rifle","chief_rifle")
		for slot in [1,2,3,5]:
			var spec=preload("res://scripts/master_chief_weapons.gd").data(slot)
			result[spec.key]=_move(spec.key,spec.label.capitalize(),"chief_"+spec.key)
	elif id==1:
		var entries={"primary_1":["Pipe · first cut","swing"],"primary_2":["Pipe · second cut","swing"],"primary_3":["Pipe · finisher","heavy_swing"],"heavy":["Heavy pipe","heavy_swing"],"wide":["Wide pipe sweep","heavy_swing"],"spin":["Wind spin","spin_swing"],"coin":["Coin volley","throw"],"coin_heavy":["Heavy coin volley","throw"],"giant_toss":["Giant coin toss","giant_toss"],"dash":["E · dash","goemon_dash"],"chain_throw":["Chain pipe · throw","chain_throw"],"chain_sweep":["Chain pipe · sweep","chain_sweep"],"chain_fire":["Chain pipe · fire sweep","chain_fire_sweep"],"sky_strike":["T · sky strike","sky_leap"],"evade":["Evade","dash"]}
		for key in entries:result[key]=_move(key,entries[key][0],entries[key][1])
		result.surge=_move("surge","R · Golden Surge","spark")
		result.coin_charged=_move("coin_charged","Super coin · charged release","throw")
		for index in 3:result["primary_%d"%(index+1)].options={"preview_event":"blade","style":"magic-swordsman","combo":index}
	elif id==2:
		var entries={"volley":["Triple fireball","edo_volley"],"giant":["Giant fireball","edo_giant"],"shield":["R · fire shield","edo_shield"],"beam":["Sustained beam","edo_beam_start"],"meteor":["T · meteor summon","edo_meteor_cast"],"dodge":["Fire dodge","edo_dodge"]}
		for key in entries:result[key]=_move(key,entries[key][0],entries[key][1])
	elif id>=3 and id<=12:
		var abilities: Dictionary=Roster.data(id).abilities
		var primary="native_thrust" if id==8 else ("native_claymore-sweep" if id==9 else ("native_bow" if id==10 else ("native_cast" if id==6 else "native_blade")))
		for index in range(1 if id==6 else preload("res://assets/rogue/scripts/class_actions.gd").primary_count(Roster.class_id(id))):
			var key="primary_%d"%(index+1)
			result[key]=_move(key,str(abilities.cutlass.name)+" · "+str(index+1),primary,{"combo":index,"ranger":id==10,"style":"power" if id==10 and index==2 else Roster.class_id(id)})
		var secondary={3:"native_shot",4:"native_bow",5:"native_blade",6:"native_cast",7:"native_shield",8:"native_slam",9:"native_claymore-wave",10:"native_bow",11:"native_blade",12:"native_shield"}
		var utility="native_bow" if id==4 else ("native_shuriken" if id==5 else "dash")
		var skill="native_cast" if id==4 else ("native_fire" if id==12 else "native_drink")
		for entry in [["secondary","flintlock",secondary[id]],["utility","roll",utility],["skill","drink",skill]]:
			var options={"ranger":id==10,"style":"power" if id==4 and entry[0] in ["secondary","utility"] else Roster.class_id(id),"special":entry[0]=="secondary"}
			result[entry[0]]=_move(entry[0],str(abilities[entry[1]].name),entry[2],options)
		result.evade=_move("evade","Evade","dash")
		if id==8:
			result.secondary.label="Dragon Leap (airborne)"
			result.sweep=_move("sweep","Azure Lance Sweep","native_claymore-sweep",{"combo":2,"style":"dragoon"})
		if id==9:result.dive=_move("dive","Aerial ground strike","native_claymore-sweep",{"pitch":.75})
	elif id==13:
		for index in 3:result["primary_%d"%(index+1)]=_move("primary_%d"%(index+1),"Fusion · cut %d"%(index+1),"swing")
		result.primary_4=_move("primary_4","Fusion · aerial finisher","fusion_air_swing")
		result.heavy=_move("heavy","Lumina · strike","heavy_swing")
		result.rotation=_move("rotation","E · Lumina Rotation","musashi_rotation")
	elif id in [14,15]:
		for index in 3:result["primary_%d"%(index+1)]=_move("primary_%d"%(index+1),"Held piercing beam" if id==14 else "Guandao · %d"%(index+1),"edo_beam_start" if id==14 else "heavy_swing")
		result.secondary=_move("secondary","Bouncing fireballs" if id==14 else "Hold RMB · Blue bomb barrage","throw")
		result.utility=_move("utility","E · Smoke assault" if id==14 else "E · Three-shuriken fan","ed_assault_reposition" if id==14 else "ben_projectile_throw")
		result.evade=_move("evade","Evade","dash")
	elif id==16:
		for index in 3:result["primary_%d"%(index+1)]=_move("primary_%d"%(index+1),"Gold kunai · strike %d"%(index+1),"sasuke_kunai_%d"%(index+1))
		for entry in [["secondary","Firecracker bomb","sasuke_bomb"],["utility","Ice kunai","sasuke_ice"],["ice_charged","Kunai Intense Hail Beam","sasuke_hail"],["hair_up","Hair attack · upward","sasuke_hair_up"],["hair_forward","Hair attack · forward","sasuke_hair_forward"],["skill","Flying / Super Jump","sasuke_super_jump"],["evade","Evade","dash"]]:result[entry[0]]=_move(entry[0],entry[1],entry[2])
	elif id==17:
		for index in 3:result["primary_%d"%(index+1)]=_move("primary_%d"%(index+1),"Gold katana · cut %d"%(index+1),"yae_katana_%d"%(index+1))
		for entry in [["secondary","Bazooka","yae_bazooka"],["charged","Charged lock-on bazooka","yae_lock_on"],["utility","Sword Shield","yae_shield"],["evade","Evade","dash"]]:result[entry[0]]=_move(entry[0],entry[1],entry[2])
	return result

static func move_for_slot(id: int,slot: String)->Dictionary:
	for move in moves_for(id).values():
		if slot==move.weapon or slot==move.voice:return move
	return {}

static func native_slot(id: int,event: String,options: Dictionary={})->String:
	if id==7 and event=="heavy" and options.get("finisher",false):return "knight_finisher_hit"
	if event in ["hit","heavy"]:return "heavy_hit" if event=="heavy" else "hit"
	if event=="claymore-impact":return "heavy_hit" if options.get("heavy",false) else "hit"
	if event=="roll":return "dash"
	if id==1 and event=="blade":return "heavy_swing" if int(options.get("combo",0))==2 else "swing"
	return "native_"+event

func _profile_folder(id: int)->String:
	return folder+"/"+character_key(id)

func _load_profile(id: int):
	if _custom_profiles.has(id):return
	var recordings={};var volumes={};var restored={};var muted={}
	var config=ConfigFile.new();config.load(config_path)
	var key=character_key(id)
	for slot in slots_for(id):
		if bool(config.get_value("mute:"+key,slot,false)):muted[slot]=true
		var reset=bool(config.get_value("defaults:"+key,slot,false))
		if reset:restored[slot]=true
		# The old studio was Goemon's hub plus Edo's named spells. Never let a
		# legacy global override silently replace every new character's audio.
		var legacy_owner=2 if slot.begins_with("edo_") or slot=="fire_impact" else 1
		var fallback=id==legacy_owner and not reset
		var gain=config.get_value("gain:"+key,slot,config.get_value("gain",slot,1.0) if fallback else 1.0)
		if (gain is int or gain is float) and is_finite(float(gain)):
			volumes[slot]=clampf(float(gain),0,2)
		var path=_profile_folder(id)+"/"+slot+".wav"
		if not FileAccess.file_exists(path) and fallback:path=folder+"/"+slot+".wav"
		# Older builds ignored these stored takes; activate only explicitly saved ones.
		var enabled=id not in [1,16,17] or bool(config.get_value("recorded:"+key,slot,false))
		if enabled and not reset and FileAccess.file_exists(path):
			var audio=AudioStreamWAV.load_from_file(path)
			if audio and audio.get_length()>0:recordings[slot]=audio
	_custom_profiles[id]=recordings;_gain_profiles[id]=volumes;_restored_profiles[id]=restored;_mute_profiles[id]=muted
	_loop_profiles[id]={}
	for slot in LOOP_SLOTS:_prepare_recorded_loop(id,slot)

func _prepare_recorded_loop(id:int,slot:String):
	if slot not in LOOP_SLOTS:return
	_loop_profiles[id].erase(slot)
	var audio:AudioStreamWAV=_custom_profiles[id].get(slot)
	if audio==null:return
	var loop=audio.duplicate()
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD;loop.loop_begin=0;loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
	_loop_profiles[id][slot]=loop

func recorded_loop_for(id:int,slot:String,fallback:AudioStream)->AudioStream:
	_load_profile(id)
	return _loop_profiles[id].get(slot,fallback)

func select_character(id: int):
	if id not in Roster.PLAYABLE_IDS or recording:return
	cancel();take=null;take_slot=""
	character_id=id;_load_profile(id)
	custom=_custom_profiles[id];gains=_gain_profiles[id];mutes=_mute_profiles[id]
	status=character_name(id)+" recording hub. Choose a sound, then Record. Microphone is off."
	changed.emit()

func prepare_character(id:int):
	if id not in Roster.PLAYABLE_IDS:return
	_load_profile(id)
	for slot in slots_for(id):original_for(id,slot)

func custom_for(id: int,slot: String)->AudioStream:
	if id not in Roster.PLAYABLE_IDS:return null
	_load_profile(id)
	return _custom_profiles[id].get(slot)

func gain_for(id: int,slot: String)->float:
	if id not in Roster.PLAYABLE_IDS:return 1.0
	_load_profile(id)
	return float(_gain_profiles[id].get(slot,1.0))

func set_gain(slot: String,value: float):
	if not slots_for(character_id).has(slot) or not is_finite(value):return
	gains[slot]=clampf(value,0,2);persist();changed.emit()

func is_muted_for(id: int,slot: String)->bool:
	if id not in Roster.PLAYABLE_IDS:return false
	_load_profile(id)
	return bool(_mute_profiles[id].get(slot,false))

func set_muted(slot: String,value: bool):
	if not slots_for(character_id).has(slot):return
	if value:mutes[slot]=true
	else:mutes.erase(slot)
	persist();changed.emit()

# The installed samples are defaults; every fighter can override them locally.
func stream_for(id: int,slot: String,fallback: AudioStream)->AudioStream:
	return playback_for(id,slot,fallback).stream

static func shin_weapon_sound(weapon:String,source_id:int,contact:bool)->AudioStream:
	if weapon=="axe":return CROSSGATE_AXE_SOUNDS[136 if contact else 106]
	# Fixed special skins keep their source weapon's cues.
	if weapon=="polearm" or source_id==100055 or source_id==108313:
		if source_id==120441:
			return preload("res://assets/audio/crossgate/shin/cgply14b.wav") if contact else preload("res://assets/audio/crossgate/shin/cgply04b.wav")
		return preload("res://assets/audio/crossgate/shin/cgply13b.wav") if contact else preload("res://assets/audio/crossgate/shin/cgply03b.wav")
	if weapon=="unarmed" or source_id==118986:
		return preload("res://assets/audio/crossgate/kazi/cgply10b.wav") if contact else preload("res://assets/audio/crossgate/shin/cgply00b.wav")
	return preload("res://assets/audio/crossgate/kazi/cgply11b.wav") if contact else preload("res://assets/audio/crossgate/shin/cgply01b.wav")

static func crossgate_spell_profile(id:int)->int:
	return id if Roster.uses_crossgate_spells(id) or Roster.has_crossgate_throws(id) else Roster.KAZI_ID

static func original_for(id: int,slot: String)->AudioStream:
	if Roster.is_crossgate_fighter(id) and slot=="shin_target_select":return preload("res://assets/audio/crossgate/cgsys00.wav")
	if Roster.is_crossgate_fighter(id) and slot=="cg_dodge_warning":return preload("res://assets/audio/crossgate/cgefc01.wav")
	if Roster.is_crossgate_fighter(id) and slot=="cg_staff_teleport":return preload("res://assets/audio/crossgate/cgsys10a.wav")
	if slot in ["qigong_hit","cg_moon_hit"]:return QIGONG_IMPACT
	if slot=="cg_dagger_hit":return KUNAI_IMPACT
	if slot=="qigong_charge" or CROSSGATE_FLASH_CHARGES.has(slot):return CROSSGATE_FLASH
	if slot=="cg_fire_charge" or CROSSGATE_SPELL_CHARGES.has(slot):return CROSSGATE_MAGIC_CAST
	if id==Roster.SAIZO_ID and slot=="swing":return preload("res://assets/audio/crossgate/special_skins/cgply02a.wav")
	var crossgate=Roster.crossgate_profile(id)
	if not crossgate.is_empty():
		if slot=="maze_assassination_vanish":return preload("res://assets/audio/crossgate/maze/cgsys10b.wav")
		if slot=="maze_assassination_arrive":return KAZ_KAGEROU_DODGE
		if slot=="maze_assassination_strike":return preload("res://assets/audio/crossgate/maze/assassination-strike.wav")
		if slot in ["step","land"]:return shared_default_for(id,slot)
		if Roster.is_crossgate_archer(id) and CROSSGATE_BOW_SOUNDS.has(slot):return CROSSGATE_BOW_SOUNDS[slot]
		if crossgate.get("weapon","")=="axe" and slot in ["swing","hit"]:return shin_weapon_sound("axe",0,slot=="hit")
		if URU_RECOVERY_SOUNDS.has(slot):return URU_RECOVERY_SOUNDS[slot]
		if slot=="cg_kagerou_dodge":return KAZ_KAGEROU_DODGE
		if slot in ["cg_shin_meditation","cg_shin_meditation_heal"] or (crossgate.get("weapon_skills",false) and slot=="cg_shin_counter"):
			id=Roster.SHIN_ID
		elif crossgate.get("throwing",false) and slot in ["cg_dagger_throw","coin_hit"]:
			id=Roster.MAZE_ID
		else:id=int(crossgate.get("audio",id))
	if id==34 and slot=="cg_moon_release":return preload("res://assets/audio/crossgate/kazi/cgefc17.wav")
	if id==35 and slot=="cg_spirit_hit":return preload("res://assets/audio/crossgate/kazi/cgefc04.wav")
	if id in [34,35] and CROSSGATE_ELEMENT_SOUNDS.has(slot):return CROSSGATE_ELEMENT_SOUNDS[slot]
	if Roster.is_shin(id):
		if slot=="swing":return preload("res://assets/audio/crossgate/shin/cgply00b.wav") if id==Roster.SHIN_ID else preload("res://assets/audio/crossgate/shin/cgply01b.wav")
		if slot=="hit":return preload("res://assets/audio/crossgate/kazi/cgply10b.wav") if id==Roster.SHIN_ID else preload("res://assets/audio/crossgate/kazi/cgply11b.wav")
	if id in [34,36] and slot=="swing":return preload("res://assets/audio/crossgate/kazi/cgply01a.wav")
	if id==36 and slot=="maze_assassination_vanish":return preload("res://assets/audio/crossgate/maze/cgsys10b.wav")
	if id==36 and slot=="maze_assassination_arrive":return KAZ_KAGEROU_DODGE
	if id==36 and slot=="maze_assassination_strike":return preload("res://assets/audio/crossgate/maze/assassination-strike.wav")
	if id==36 and slot=="cg_dagger_throw":return preload("res://assets/audio/crossgate/ruby/cgply05a.wav")
	if id==36 and slot=="coin_hit":return KUNAI_IMPACT
	if id==36 and KAZ_SWORD_IMPACTS.has(slot):return KAZ_SWORD_IMPACTS[slot]
	if id==Roster.SHIN_ID and slot=="cg_shin_counter":return preload("res://assets/audio/crossgate/shin/cgefc02.wav")
	if id==Roster.SHIN_ID and slot=="cg_shin_meditation":return URU_RECOVERY_SOUNDS.cg_recovery_cast
	if id==Roster.SHIN_ID and slot=="cg_shin_meditation_heal":return preload("res://assets/audio/crossgate/shin/cgefc05.wav")
	if id in [34,35,36] and slot=="qigong_launch":return preload("res://assets/audio/crossgate/kazi/cgefc03.wav")
	if id==35 and slot=="swing":return preload("res://assets/audio/crossgate/ruby/cgply04a.wav")
	if id==35 and slot in ["hit","heavy_hit"]:return preload("res://assets/audio/crossgate/ruby/cgply14a.wav")
	if id in [34,35,36] and slot in ["hit","heavy_hit","coin_hit"]:return QIGONG_IMPACT
	if id==8 and slot=="move_secondary_voice":return preload("res://assets/audio/recovered_frost_dragon/roar.wav")
	if id==8 and slot=="dragoon_hunt":return preload("res://assets/audio/recovered_frost_dragon/ground_attack.wav")
	if slot=="step" and id in GOEMON_FOOTSTEP_IDS:return GOEMON_FOOTSTEP
	if id in [31,32,33]:return preload("res://scripts/warcraft_audio.gd").stream_for(id,slot)
	if slot=="land" and id in HUMANOID_LANDING_IDS:return shared_default_for(id,slot)
	if id==27 and slot=="land":return landing_sound if landing_sound!=null else preload("res://assets/characters/recovered_monsters/audio/dark_lumina_2/slam.wav")
	if id==27:return preload("res://scripts/character_audio_bank.gd").event("res://assets/characters/recovered_skullpion/audio/",SKULLPION_FILES,slot)
	if id==30:return preload("res://scripts/forest/dark_lumina_3_kit.gd").stream_for(slot)
	if id==29:return preload("res://scripts/forest/dark_lumina_kit.gd").stream_for(slot)
	if id==9:
		if slot in ["native_claymore-sweep","move_primary_1_weapon","move_primary_2_weapon","move_primary_3_weapon","move_dive_weapon"]:return preload("res://assets/audio/recovered_musashi/lumina_swing.wav")
		if slot in ["native_claymore-wave","move_secondary_weapon"]:return preload("res://assets/audio/recovered_musashi/lumina_rotation.wav")
	if id==28:return preload("res://scripts/kojiro_audio.gd").stream_for(slot)
	if id==19:return preload("res://scripts/sonic_audio.gd").stream_for(slot)
	if id==7 and slot=="knight_finisher_hit":return preload("res://assets/audio/recovered_musashi/lumina_rotation.wav")
	if id==11 and slot in ["native_blade","move_primary_1_weapon","move_primary_2_weapon","move_primary_3_weapon","move_secondary_weapon"]:return preload("res://assets/audio/recovered_musashi/fusion_swing.wav")
	# These blades have no recovered contact event; reuse Musashi's prepared samples.
	if id in [3,4,5,7,8,11,12,15] and BLADE_IMPACTS.has(slot):return BLADE_IMPACTS[slot]
	if id==8 and slot=="native_pierce":return BLADE_IMPACTS.hit
	if id==Roster.MASTER_CHIEF_ID and slot in ["chief_rifle","move_rifle_weapon"]:
		var path="res://assets/characters/master_chief/assault_rifle_shot.wav"
		return preload("res://scripts/character_audio_bank.gd").sample(path) if ResourceLoader.exists(path) else null
	if id==Roster.MASTER_CHIEF_ID:
		for number in [1,2,3,5]:
			var spec=preload("res://scripts/master_chief_weapons.gd").data(number)
			if slot in ["chief_"+spec.key,"move_"+spec.key+"_weapon"]:
				return preload("res://scripts/character_audio_bank.gd").sample(preload("res://scripts/master_chief_weapons.gd").sound_path(number))
	if id==1:return preload("res://scripts/recovered_goemon_audio.gd").stream_for(slot)
	if id==16:return preload("res://scripts/recovered_sasuke_audio.gd").stream_for(slot)
	if id==17:return preload("res://scripts/recovered_yae_audio.gd").stream_for(slot)
	if id in [14,15]:return preload("res://scripts/recovered_leader_audio.gd").stream_for(id,slot)
	return preload("res://scripts/recovered_musashi_audio.gd").stream_for(slot) if id==13 else null

static func shared_default_for(id:int,slot:String)->AudioStream:
	if slot=="step":return GOEMON_FOOTSTEP
	if slot=="team_level_up":return preload("res://assets/audio/crossgate/cgsys12.wav")
	if slot=="jump":return preload("res://assets/audio/recovered_yae/event_21d.wav")
	if slot=="spark":return preload("res://assets/characters/recovered_skullpion/audio/core_recover.wav")
	if slot=="land":return HUMANOID_LANDING
	return null if id==9 and slot in ["hit","heavy_hit"] else COMBAT_DEFAULTS.get(slot)

static func source_slot_is_silent(id:int,slot:String)->bool:
	if slot=="team_level_up":return false
	if slot=="land" and id in HUMANOID_LANDING_IDS:return false
	if id==30 and slot in ["jump","double_jump","dash","step"]:return true
	if id==29:return not preload("res://scripts/forest/dark_lumina_kit.gd").slot_labels().has(slot)
	if id==28:return preload("res://scripts/kojiro_audio.gd").FILES.has(slot) and preload("res://scripts/kojiro_audio.gd").FILES[slot].is_empty()
	if id==19:return preload("res://scripts/sonic_audio.gd").FILES.has(slot) and preload("res://scripts/sonic_audio.gd").FILES[slot].is_empty()
	if id not in [13,16,17]:return false
	var files:Dictionary=preload("res://scripts/recovered_musashi_audio.gd").FILES if id==13 else (preload("res://scripts/recovered_yae_audio.gd").FILES if id==17 else preload("res://scripts/recovered_sasuke_audio.gd").FILES)
	return files.has(slot) and files[slot].is_empty()

func playback_for(id: int,slot: String,fallback: AudioStream,legacy_override: String="",use_original: bool=true)->Dictionary:
	# Preserve the Studio controls that previously owned each of these sounds.
	var settings_slot=slot
	if (slot=="qigong_hit" and Roster.uses_crossgate_spells(id)) or (slot=="cg_dagger_hit" and Roster.has_crossgate_throws(id)):
		settings_slot="coin_hit"
	elif slot=="cg_fire_charge":settings_slot="cg_magic_cast"
	elif slot=="cg_shin_sure_strike_charge":settings_slot="qigong_charge"
	var recorded: AudioStream=custom_for(id,settings_slot)
	var gain=gain_for(id,settings_slot)
	var muted=is_muted_for(id,settings_slot)
	var restored=_restored_profiles.has(id) and _restored_profiles[id].has(slot)
	if not restored and id==7 and slot=="knight_finisher_hit":
		gain*=gain_for(id,"heavy_hit");muted=muted or is_muted_for(id,"heavy_hit")
		if recorded==null:recorded=custom_for(id,"heavy_hit")
	if not restored and id==17 and slot in ["yae_katana_3_follow","yae_shield_block"]:
		# Secondary native phases retain their own samples while sharing the
		# owning move's controls, including the legacy weapon control.
		var parent="move_primary_3_weapon" if slot=="yae_katana_3_follow" else "move_utility_weapon"
		var legacy="yae_katana_3" if slot=="yae_katana_3_follow" else "yae_shield"
		gain*=gain_for(id,parent)*gain_for(id,legacy)
		muted=muted or is_muted_for(id,parent) or is_muted_for(id,legacy)
	if not restored and recorded==null and slot.begins_with("move_") and slot.ends_with("_weapon"):
		var move: Dictionary=move_for_slot(id,slot)
		if not move.is_empty():
			var legacy: String=move.legacy if legacy_override.is_empty() else legacy_override
			recorded=custom_for(id,legacy)
			gain*=gain_for(id,legacy)
			muted=muted or is_muted_for(id,legacy)
	if not restored and id==15 and slot in ["ben_bomb_explosion","ben_bomb_end","ben_polearm_strike_voice","ben_polearm_dash","ben_polearm_finish"]:
		# Existing recordings own the complete event. A legacy take plays once
		# at detonation/startup; later native phases must not add another take.
		var polearm_weapon=slot in ["ben_polearm_dash","ben_polearm_finish"]
		var legacy="move_primary_1_weapon" if polearm_weapon else ("move_primary_1_voice" if slot=="ben_polearm_strike_voice" else "fire_impact")
		gain*=gain_for(id,legacy)
		muted=muted or is_muted_for(id,legacy)
		if recorded==null:
			var inherited=custom_for(id,legacy)
			if polearm_weapon:
				gain*=gain_for(id,"heavy_swing")
				muted=muted or is_muted_for(id,"heavy_swing")
				if inherited==null:inherited=custom_for(id,"heavy_swing")
			if slot=="ben_bomb_explosion":
				recorded=inherited
				if recorded==null:
					# The former terminal boom is now the sole detonation layer.
					# Preserve its existing take/gain/mute when no complete take owns it.
					recorded=custom_for(id,"ben_bomb_end")
					gain*=gain_for(id,"ben_bomb_end")
					muted=muted or is_muted_for(id,"ben_bomb_end")
			elif inherited!=null:muted=true
	var original=original_for(id,slot) if use_original else null
	if original==null and use_original:original=shared_default_for(id,slot)
	# Shared ROM fallbacks retain their prepared pitch, including enemy-owned hits.
	if original==null and fallback!=null and fallback==COMBAT_DEFAULTS.get(slot):original=fallback
	if source_slot_is_silent(id,slot) and recorded==null:original=null;fallback=null;muted=true
	if id==8 and slot in ["native_slam","move_secondary_weapon","move_secondary_voice"]:gain*=.8
	return {"stream":recorded if recorded else (original if original else fallback),"recorded":recorded!=null,"original":original!=null and recorded==null,"gain":gain,"muted":muted}

func devices()->PackedStringArray:
	return AudioServer.get_input_device_list()

func configure_capture():
	if mic:return
	bus_name="SoundStudioInput_%s" % get_instance_id()
	AudioServer.add_bus()
	var index=AudioServer.bus_count-1
	AudioServer.set_bus_name(index,bus_name)
	capture=AudioEffectCapture.new();capture.buffer_length=2.0
	AudioServer.add_bus_effect(index,capture)
	# Effects receive the samples, but microphone audio is never sent to speakers.
	AudioServer.set_bus_mute(index,true)
	mic=AudioStreamPlayer.new();mic.bus=bus_name;mic.stream=AudioStreamMicrophone.new();add_child(mic)

func begin(slot: String)->bool:
	if recording or not slots_for(character_id).has(slot):return false
	cancel()
	if devices().is_empty():status="No microphone found. Connect one and press Refresh.";changed.emit();return false
	if not device in devices():device="Default"
	AudioServer.input_device=device
	configure_capture()
	capture.clear_buffer();discarded_before=capture.get_discarded_frames();frames.clear();take=null;take_slot="";active_slot=slot
	elapsed=0;level=0;recording=true
	if is_instance_valid(game):
		music_was_paused=game.music.stream_paused;game.music.stream_paused=true
		game.move_audio.stop()
		for voice in game.voices:voice.stop()
		var native=game.get_node_or_null("RogueSharedClassAudio")
		if native:
			for voice in native.voices:voice.stop()
		for beam in get_tree().get_nodes_in_group("edo_beams"):
			if game.is_ancestor_of(beam) and is_instance_valid(beam.loop):beam.loop.stop()
	sfx_was_muted=AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX"))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"),true)
	mic.play()
	status="Recording… allow microphone access if macOS asks. Stops after 8 seconds."
	changed.emit();return true

func _process(delta):
	if is_instance_valid(game):
		game.move_audio.stop_distant(game,game.voices)
		game.move_audio.stop_distant(game,game.move_audio.voices)
	if not recording:return
	elapsed+=delta
	if capture.get_frames_available()>0:
		var chunk=capture.get_buffer(capture.get_frames_available())
		level=0
		for sample in chunk:level=maxf(level,maxf(absf(sample.x),absf(sample.y)))
		frames.append_array(chunk)
	else:level=move_toward(level,0,delta*2)
	if elapsed>=LIMIT:finish()

func stop_input():
	if mic:mic.stop()
	if recording:
		AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"),sfx_was_muted)
		if is_instance_valid(game):game.music.stream_paused=music_was_paused
	recording=false;level=0

func finish():
	if not recording:return
	if capture.get_frames_available()>0:frames.append_array(capture.get_buffer(capture.get_frames_available()))
	stop_input()
	if capture.get_discarded_frames()>discarded_before:
		frames.clear();take=null;status="Recording was interrupted. Please try another take.";changed.emit();return
	take=make_take(frames,int(AudioServer.get_mix_rate()))
	frames.clear();take_slot=active_slot if take else ""
	status="Take ready · %.2f seconds. Listen, then Save to use it in the game."%take.get_length() if take else "No usable sound captured. Check your selected input and macOS Settings → Privacy & Security → Microphone."
	changed.emit()

func make_take(samples: PackedVector2Array,rate: int)->AudioStreamWAV:
	if rate<=0 or samples.size()<int(rate*0.04):return null
	var first=-1;var last=-1;var peak=0.0
	for i in range(mini(samples.size(),int(rate*LIMIT))):
		var amplitude=absf((samples[i].x+samples[i].y)*0.5)
		peak=maxf(peak,amplitude)
		if amplitude>0.006:
			if first<0:first=i
			last=i
	if first<0 or peak<0.008:return null
	first=maxi(0,first-int(rate*0.015));last=mini(mini(samples.size(),int(rate*LIMIT))-1,last+int(rate*0.04))
	var bytes=PackedByteArray();bytes.resize((last-first+1)*2)
	var gain=minf(8.0,0.85/peak)
	var fade=maxi(1,int(rate*0.003))
	for i in range(first,last+1):
		var edge=minf(1.0,minf(float(i-first)/fade,float(last-i)/fade))
		var value=clampf((samples[i].x+samples[i].y)*0.5*gain*edge,-1,1)
		bytes.encode_s16((i-first)*2,int(value*32767))
	var wav=AudioStreamWAV.new();wav.format=AudioStreamWAV.FORMAT_16_BITS;wav.mix_rate=rate;wav.stereo=false;wav.data=bytes
	return wav

func cancel():
	stop_input()
	if preview:preview.stop()
	if preview_voice:preview_voice.stop()
	if capture:capture.clear_buffer()
	frames.clear()

func discard():
	cancel();take=null;take_slot="";status="Take discarded. Saved sounds are unchanged.";changed.emit()

func save_take()->bool:
	if recording or not take or not slots_for(character_id).has(take_slot):return false
	var destination=_profile_folder(character_id)
	DirAccess.make_dir_recursive_absolute(destination)
	var temporary=destination+"/"+take_slot+".pending.wav"
	var result=take.save_to_wav(temporary)
	if result==OK:result=DirAccess.rename_absolute(temporary,destination+"/"+take_slot+".wav")
	if result!=OK:status="Could not save recording (error %s). Your previous sound is unchanged."%result;changed.emit();return false
	custom[take_slot]=take;_restored_profiles[character_id].erase(take_slot)
	_prepare_recorded_loop(character_id,take_slot)
	if not persist():changed.emit();return false
	status="Saved for "+character_name(character_id)+" · "+slots_for(character_id)[take_slot]+". This recording is now used in gameplay."
	take=null;take_slot="";changed.emit();return true

func reset_slot(slot: String):
	if not slots_for(character_id).has(slot) or recording:return
	cancel();take=null;take_slot=""
	var path=_profile_folder(character_id)+"/"+slot+".wav"
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK:
		status="Could not remove the recording.";changed.emit();return
	custom.erase(slot);gains.erase(slot);mutes.erase(slot);_restored_profiles[character_id][slot]=true
	_loop_profiles[character_id].erase(slot)
	if persist():status="Restored "+character_name(character_id)+"'s built-in sound and volume."
	changed.emit()

func persist()->bool:
	var config=ConfigFile.new();config.load(config_path)
	config.set_value("input","device",device)
	for id in _gain_profiles:
		var key=character_key(id)
		if config.has_section("gain:"+key):config.erase_section("gain:"+key)
		for slot in _gain_profiles[id]:config.set_value("gain:"+key,slot,_gain_profiles[id][slot])
		if config.has_section("mute:"+key):config.erase_section("mute:"+key)
		for slot in _mute_profiles[id]:config.set_value("mute:"+key,slot,true)
		if config.has_section("defaults:"+key):config.erase_section("defaults:"+key)
		for slot in _restored_profiles[id]:config.set_value("defaults:"+key,slot,true)
		for slot in _custom_profiles[id]:config.set_value("recorded:"+key,slot,true)
	var result=config.save(config_path)
	if result!=OK:status="Could not save sound settings (error %s)." % result;return false
	return true

func listen(stream: AudioStream,slot: String):
	if recording:return
	preview.stop();preview_voice.stop()
	var playback=playback_for(character_id,slot,stream)
	if stream==take and take_slot==slot:
		playback.gain=gain_for(character_id,slot);playback.muted=is_muted_for(character_id,slot)
	if not stream or playback.muted:return
	preview.stream=stream;preview.pitch_scale=1;preview.volume_db=linear_to_db(0.55*playback.gain);preview.play()

func listen_pair(id: int,move_key: String):
	if recording or not is_instance_valid(game):return
	var move: Dictionary=moves_for(id).get(move_key,{})
	if move.is_empty():return
	preview.stop();preview_voice.stop()
	for pair in [[preview,move.weapon],[preview_voice,move.voice]]:
		var slot: String=pair[1]
		var stream: AudioStream=game.sound_preview(id,slot)
		var playback=playback_for(id,slot,stream)
		if playback.stream==null or playback.muted:continue
		pair[0].stream=playback.stream;pair[0].pitch_scale=1;pair[0].volume_db=linear_to_db(.55*playback.gain);pair[0].play()

func _exit_tree():
	cancel()
	if capture:
		var index=AudioServer.get_bus_index(bus_name)
		if index>=0:AudioServer.remove_bus(index)
