extends Node3D
signal impact_confirmed(victim, strength, duration)

const SURVIVAL_MODE=true
var descent_mode=not "--legacy-survival" in OS.get_cmdline_user_args()
var tower_defense_mode=false
var _siege_interact_held=false
var rogue_battle_mode=false
var rogue_roster_mode=false
var character_control_hints=true
var roster_start_mode="defense"
var selected_rogue_id=1
var rogue_original_character=1
var rogue_roster_open=false
var rogue_pick_start=false
var rogue_defense_settings: Dictionary={}
var rogue_view
var rogue_feedback
var native_ink_feedback: Node
var defense_beta=not ("--standard-defense" in OS.get_cmdline_user_args() or "--tower-defense-test" in OS.get_cmdline_user_args() or "--tower-defense-visual" in OS.get_cmdline_user_args())
var defense_hard="--hard-defense" in OS.get_cmdline_user_args()
var defense_tactics=not Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--defense-fire-") or arg.begins_with("--tower-defense-beta-"))
const AREA_NAMES=["TIDEFALL SANCTUARY", "JADE GROTTO", "SAKURA HIGHLANDS", "SUNFORGE CITADEL"]
const BOSS_NAMES=["Lord Arashi", "Lady Hisui", "Master Hanami", "Daimyo Akagane"]
var area_index=0
var run_seed=90824
var area_cleared: Dictionary={}
var area_states: Dictionary={}
var gates: Array[AreaGate]=[]
var portal_hint=""
var transitioning=false
var world: Sanctuary
var player: Hero
var camera_rig: ActionCamera
var enemies: Array[Ninja]=[]
# Snapshot per run: changing the Lab limit never deletes living combatants.
var active_enemy_limit=200
var crowd
var pursuit: EnemyPursuit
var adventure: IslandAdventure
var encounters: EndlessEncounters
var kennel
var barracks
var boss_enemy: Ninja
var ui: CanvasLayer
var hud: GameHUD
var menu: Control
var playing=false
var paused=false
var boss_active=false
var won=false
var checkpoint=Vector3(0,2.5,41)
var kills=0
var sparks=0
var chain=0
var chain_timer=0.0
var hit_stop=0.0
var music: AudioStreamPlayer
var sounds: Dictionary={}
var sound_library: SoundLibrary
var move_audio=preload("res://scripts/move_audio.gd").new()
var orb_system
var voices: Array[AudioStreamPlayer]=[]
var voice_idx=0
var last_sound_voice: AudioStreamPlayer
# Attack voices are reserved: crowd impacts can never replace a swing or cast.
const ATTACK_SOUNDS=["orb_ice","orb_fire","swing","heavy_swing","throw","fire_cast","spin_swing","giant_toss","sky_leap","sky_stomp","chain_throw","chain_sweep","chain_fire_sweep","edo_volley","edo_giant","edo_shield","edo_beam_start","edo_beam_loop","edo_meteor_cast","edo_meteor_strike","edo_dodge","goemon_dash","qigong_charge"]
const IMPACT_SOUNDS=["goemon_coin_charged_burst","hit","heavy_hit","enemy_reaction","environment_hit","coin_hit","coin_heavy_hit","fire_impact","chain_hit","chain_explosion","edo_meteor_impact","edo_dodge_impact","goemon_dash_hit","qigong_launch","qigong_hit","cg_dagger_hit","cg_moon_hit"]
const ViewPreferences=preload("res://scripts/forest/forest_view_preferences.gd")
const KazSkins=preload("res://scripts/kaz_skins.gd")
const DEFAULT_SETTINGS={"accessory_drops":{},"chest_nutrition":{},"sword_upgrades":{},"chest_swords":[],"explorer_quests":{},"explorer_hour":9.0,"disable_character_cooldowns":false,"jump_styles":{},"spell_loadouts":{},"skin_equipment":{},"gear_loadouts":{},"weapon_slot_unlocks":{},"skill_item_loadouts":{},"cosmetic_loadouts":{},"skill_balance":{},"volume":0.65,"music_enabled":false,"sensitivity":1.0,"fullscreen":false,"quality":1,"goemon_skin":HeroSkins.DEFAULT_ID,"kaz_skin":KazSkins.DEFAULT,"shin_skin":Hero.RogueRoster.ShinSkins.DEFAULT,"shin_special_skin":Hero.RogueRoster.ShinSkins.SPECIAL_DEFAULT,"saizo_skin":Hero.RogueRoster.SaizoSkins.DEFAULT,"bog_skin":Hero.RogueRoster.BOG.skin_default,"emilia_skin":Hero.RogueRoster.EMILIA.skin_default,"lancelot_skin":Hero.RogueRoster.LANCELOT.skin_default,"pete_skin":Hero.RogueRoster.PETE.skin_default,"grace_skin":Hero.RogueRoster.GRACE.skin_default,"rei_skin":Hero.RogueRoster.REI.skin_default,"ruby_skin":0,"cedi_skin":Hero.RogueRoster.CEDI.skin_default,"bei_skin":Hero.RogueRoster.BEI.skin_default,"moe_skin":Hero.RogueRoster.MOE.skin_default,"ami_skin":Hero.RogueRoster.AMI.skin_default,"kumago_skin":Hero.RogueRoster.KUMAGO.skin_default,"bau_skin":Hero.RogueRoster.BAU.skin_default,"el_skin":Hero.RogueRoster.EL.skin_default,"gen_skin":Hero.RogueRoster.GEN.skin_default,"sarah_skin":Hero.RogueRoster.SARAH.skin_default,"maze_primary_kunai":false,"saizo_primary_kunai":false,"forest_camera_distance":ViewPreferences.CAMERA_DEFAULT,"forest_camera_angle":ViewPreferences.CAMERA_ANGLE_DEFAULT,"forest_hud_scale":ViewPreferences.HUD_DEFAULT,"forest_character_screen_offset":ViewPreferences.CHARACTER_OFFSET_DEFAULT,"forest_show_crosshair":true,"forest_level_up_cards":true,"forest_pet_loadout":preload("res://scripts/forest/pet_catalog.gd").DEFAULT,"forest_pet_skills":{},"forest_pet_names":{},"forest_pet_balance":{}}
var settings=DEFAULT_SETTINGS.duplicate()
var settings_path="user://settings.cfg"
const SkillBalance=preload("res://scripts/spells/skill_balance.gd")
const CharacterBalance=preload("res://scripts/character_balance.gd")
const CoreBalance=preload("res://scripts/forest/core_balance.gd")
var core_balance=CoreBalance.defaults()
var character_tuning: Dictionary={}
var damage_number_frame=-1
var damage_numbers_this_frame=0
var damage_numbers_live=0
var impact_feedback_frame=-1
var impacts_this_frame=0
var impacts_live=0
var burst_feedback_frame=-1
var burst_sparks_this_frame=0
var burst_sparks_live=0
var zone_seen: Dictionary={}
var map_editor
var map_editor_draft
var custom_map_data: Dictionary={}
var launching_custom_map=false
var smoke_test=false
var tuning=PrototypeTuning.DEFAULTS.duplicate()
var lab_spawn_id=0

func _ready():
	preload("res://scripts/recovered_ed_beam_native_state.gd").world_clock(self)
	if OS.get_cmdline_user_args().is_empty() or "--forest-title" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred("res://scenes/forest_title.tscn")
		return
	if "--forest-shrine" in OS.get_cmdline_user_args() or "--painterly-preview" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred("res://scenes/forest_shrine.tscn")
		return
	process_mode=Node.PROCESS_MODE_ALWAYS
	setup_inputs()
	load_settings()
	setup_audio()
	ComboEnergy.warmup()
	SkySmoke.warmup()
	EdoFireExplosion.warmup()
	sound_library=SoundLibrary.new();sound_library.game=self;add_child(sound_library)
	world=Sanctuary.new()
	world.descent_mode=descent_mode
	world.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	player=Hero.new()
	player.game=self
	player.position=checkpoint
	player.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	camera_rig=ActionCamera.new()
	camera_rig.game=self
	camera_rig.player=player
	camera_rig.sens=settings.sensitivity
	add_child(camera_rig)
	prepare_coin_projectiles()
	rogue_view=preload("res://scripts/rogue_battle_view.gd").new();rogue_view.game=self;add_child(rogue_view)
	rogue_feedback=preload("res://scripts/rogue_battle_feedback.gd").new();rogue_feedback.game=self;add_child(rogue_feedback)
	ui=CanvasLayer.new()
	add_child(ui)
	hud=GameHUD.new()
	hud.game=self
	ui.add_child(hud)
	crowd=EnemyCrowd.new();crowd.game=self;add_child(crowd)
	pursuit=EnemyPursuit.new();pursuit.game=self;add_child(pursuit)
	encounters=preload("res://scripts/sky_descent.gd").new() if descent_mode else SwarmSurvival.new();encounters.game=self;add_child(encounters)
	adventure=IslandAdventure.new();adventure.game=self;add_child(adventure)
	orb_system=preload("res://scripts/orb_mechanics.gd").new();orb_system.game=self;add_child(orb_system)
	kennel=load("res://scripts/defense_kennel.gd").new();kennel.game=self;kennel.process_mode=Node.PROCESS_MODE_PAUSABLE;add_child(kennel)
	barracks=load("res://scripts/defense_barracks.gd").new();barracks.game=self;barracks.process_mode=Node.PROCESS_MODE_PAUSABLE;add_child(barracks)
	spawn_enemies()
	spawn_gates()
	pursuit.configure()
	show_main_menu()
	if "--edo-redesign-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/edo_redesign_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--edo-gait-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/edo_gait_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--edo-redesign-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/edo_redesign_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--auto-build-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/auto_build_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--auto-build-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/auto_build_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--auto-attack-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/auto_attack_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--shrine-gate-unit-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/shrine_gate_unit_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--shrine-gate-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/shrine_gate_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--roster-ink-brush-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/roster_ink_brush_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--samurai-ink-brush-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/samurai_ink_brush_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--crimson-combat-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/crimson_combat_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--magic-ink-brush-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/magic_ink_brush_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--magic-swordsman-wave-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/magic_swordsman_wave_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--auto-lock-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/auto_lock_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--auto-attack-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/auto_attack_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--map-builder-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/map_builder_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--map-builder-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/map_builder_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--ranger-air-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/ranger_air_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--ranger-air-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/ranger_air_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--ranger-precision-tour" in OS.get_cmdline_user_args() or "--ranger-storm-tour" in OS.get_cmdline_user_args() or "--ranger-flight-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/ranger_storm_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--ranger-precision-test" in OS.get_cmdline_user_args() or "--ranger-storm-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/ranger_storm_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--ranger-flight-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/ranger_flight_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--ranger-redesign-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/ranger_redesign_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-mask-refinement-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_mask_refinement_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-equipment-combat-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_equipment_combat_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-equipment-upgrade-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_equipment_upgrade_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--native-primary-range-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/native_primary_range_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-roster-v235-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_roster_v235_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-roster-upgrade-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_roster_upgrade_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-design-gameplay-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_design_gameplay_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-upgrade-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_upgrade_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-combat-upgrade-test" in OS.get_cmdline_user_args() or "--rogue-combat-upgrade-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_combat_upgrade_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--movement-camera-test" in OS.get_cmdline_user_args() or "--movement-camera-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/movement_camera_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-mvp-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_mvp_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-campaign-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_campaign_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-mvp-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_mvp_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-weight-test" in OS.get_cmdline_user_args() or "--fire-siege-weight-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_weight_tour.gd" if "--fire-siege-weight-tour" in OS.get_cmdline_user_args() else "res://scripts/fire_siege_weight_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-lean-audio-tour" in OS.get_cmdline_user_args() or "--fire-siege-sound-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_lean_audio_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-lean-audio-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_lean_audio_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-motion-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_motion_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-motion-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_motion_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-art-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_art_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-turn-test" in OS.get_cmdline_user_args() or "--fire-siege-turn-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_turn_tour.gd" if "--fire-siege-turn-tour" in OS.get_cmdline_user_args() else "res://scripts/fire_siege_turn_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-compact-test" in OS.get_cmdline_user_args() or "--fire-siege-compact-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_compact_tour.gd" if "--fire-siege-compact-tour" in OS.get_cmdline_user_args() else "res://scripts/fire_siege_compact_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-controls-tour" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_controls_tour.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--fire-siege-controls-test" in OS.get_cmdline_user_args() or "--fire-siege-controls-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/fire_siege_controls_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-siege-tests" in OS.get_cmdline_user_args() or "--rogue-siege-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_siege_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-siege" in OS.get_cmdline_user_args():
		start_mode.call_deferred("defense")
	elif "--rogue-battle-test" in OS.get_cmdline_user_args() or "--rogue-battle-tests" in OS.get_cmdline_user_args() or "--rogue-battle-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/rogue_battle_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--rogue-battle" in OS.get_cmdline_user_args():
		start_mode.call_deferred("defense")
	if Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--defense-hero-")):
		smoke_test=true
		var suite=load("res://scripts/defense_hero_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--defense-dog-")):
		smoke_test=true
		var suite=load("res://scripts/defense_dog_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--defense-tactics-")):
		smoke_test=true
		var suite=load("res://scripts/defense_tactics_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--defense-fire-test" in OS.get_cmdline_user_args() or "--defense-fire-visual" in OS.get_cmdline_user_args() or "--defense-fire-benchmark" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/defense_fire_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--tower-defense-beta-test" in OS.get_cmdline_user_args() or "--tower-defense-beta-visual" in OS.get_cmdline_user_args() or "--tower-defense-beta-benchmark" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/defense_fire_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--tower-defense-test" in OS.get_cmdline_user_args() or "--tower-defense-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/tower_defense_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	elif "--tower-defense" in OS.get_cmdline_user_args():
		start_mode.call_deferred("defense")
	if "--elemental-orbs-test" in OS.get_cmdline_user_args() or "--elemental-orbs-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/elemental_orb_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--skins-test" in OS.get_cmdline_user_args() or "--skins-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/skin_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--music-settings-test" in OS.get_cmdline_user_args() or "--music-settings-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/music_settings_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--test-ren-skin" in OS.get_cmdline_user_args():player.character_models[1].apply_skin("ren")
	if "--direct-attacks-test" in OS.get_cmdline_user_args() or "--direct-attacks-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/direct_attack_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--robe-coins-test" in OS.get_cmdline_user_args() or "--robe-coins-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/robe_coin_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--attack-chain-test" in OS.get_cmdline_user_args() or "--attack-chain-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/attack_chain_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--coin-scaling-test" in OS.get_cmdline_user_args() or "--coin-scaling-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/coin_scaling_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--sky-combat-test" in OS.get_cmdline_user_args() or "--sky-combat-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/sky_combat_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--adventure-test" in OS.get_cmdline_user_args() or "--adventure-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/adventure_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--building-contact-test" in OS.get_cmdline_user_args() or "--building-contact-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/building_contact_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--destruction-test" in OS.get_cmdline_user_args() or "--destruction-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/destruction_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--map-shuffle-test" in OS.get_cmdline_user_args() or "--map-shuffle-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/map_shuffle_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--world-performance-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/world_performance_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--flight-test" in OS.get_cmdline_user_args() or "--flight-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/flight_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--district-test" in OS.get_cmdline_user_args() or "--district-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/district_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--descent-test" in OS.get_cmdline_user_args() or "--descent-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/sky_descent_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--leveling-test" in OS.get_cmdline_user_args() or "--leveling-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/leveling_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--wall-jump-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/wall_jump_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--ronin-jumps-test" in OS.get_cmdline_user_args() or "--ronin-jumps-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/ronin_jump_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--cloak-motion" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/cloak_motion_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--scarf-test" in OS.get_cmdline_user_args() or "--scarf-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/scarf_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--priority-dash-test" in OS.get_cmdline_user_args() or "--priority-dash-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/priority_dash_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--expansion-v2-test" in OS.get_cmdline_user_args() or "--expansion-v2-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/combat_expansion_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--chain-test" in OS.get_cmdline_user_args() or "--chain-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/chain_pipe_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--meteor-test" in OS.get_cmdline_user_args() or "--meteor-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/meteor_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--firecaster-test" in OS.get_cmdline_user_args() or "--firecaster-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/firecaster_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--power-combat-test" in OS.get_cmdline_user_args() or "--power-combat-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/power_combat_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--survival-test" in OS.get_cmdline_user_args() or "--survival-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/survival_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--performance-audit" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/performance_audit.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--aoe-edo-test" in OS.get_cmdline_user_args() or "--aoe-edo-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/aoe_pursuit_edo_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--sky-world-test" in OS.get_cmdline_user_args() or "--sky-world-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/sky_world_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--sound-studio-test" in OS.get_cmdline_user_args():
		var suite=load("res://scripts/sound_studio_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--smoke-test" in OS.get_cmdline_user_args():
		smoke_test=true
		run_smoke_test.call_deferred()
	if "--visual-test" in OS.get_cmdline_user_args(): visual_test.call_deferred()
	if "--expansion-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/expansion_tests.gd").new()
		suite.game=self
		add_child(suite)
		suite.call_deferred("run")
	if "--edo-test" in OS.get_cmdline_user_args() or "--edo-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/edo_features_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--controls-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/controls_density_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--musashi-test" in OS.get_cmdline_user_args() or "--musashi-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/musashi_tests.gd").new();suite.game=self;add_child(suite);suite.call_deferred("run")
	if "--combat-test" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/combat_tests.gd").new()
		suite.game=self
		add_child(suite)
		suite.call_deferred("run")
	if "--locomotion-test" in OS.get_cmdline_user_args() or "--locomotion-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/locomotion_tests.gd").new()
		suite.game=self
		add_child(suite)
		suite.call_deferred("run")
	if "--feel-test" in OS.get_cmdline_user_args() or "--feel-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/game_feel_tests.gd").new()
		suite.game=self
		add_child(suite)
		suite.call_deferred("run")
	if "--combo-test" in OS.get_cmdline_user_args() or "--combo-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/pipe_combo_tests.gd").new()
		suite.game=self
		add_child(suite)
		suite.call_deferred("run")
	if "--charge-test" in OS.get_cmdline_user_args() or "--charge-visual" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/charge_pose_tests.gd").new()
		suite.game=self
		add_child(suite)
		suite.call_deferred("run")
	if "--attack-soak" in OS.get_cmdline_user_args():
		smoke_test=true
		var suite=load("res://scripts/attack_soak_tests.gd").new()
		suite.game=self
		add_child(suite)
		suite.call_deferred("run")
	if "--asset-visual" in OS.get_cmdline_user_args():
		var suite=load("res://scripts/asset_validation.gd").new()
		suite.game=self
		add_child(suite)
		suite.call_deferred("run")
	if "--combat-visual" in OS.get_cmdline_user_args(): combat_visual.call_deferred()
	if "--area-visual-test" in OS.get_cmdline_user_args(): area_visual_test.call_deferred()

	if OS.has_feature("fire_siege") and not smoke_test:show_defense_setup.call_deferred()

func setup_inputs():
	for action in ["special_4","special_5","special_6"]:
		if not InputMap.has_action(action):InputMap.add_action(action)
	var keys={"walk_modifier":KEY_CTRL,"move_forward":KEY_W,"move_back":KEY_S,"move_left":KEY_A,"move_right":KEY_D,"timed_dodge":KEY_SPACE,"jump":KEY_SPACE,"sprint":KEY_SHIFT,"dodge":KEY_C,"defend":KEY_X,"equip":KEY_E,"assist":KEY_TAB,"pause":KEY_ESCAPE,"character_toggle":KEY_Q,"weapon_pipe":KEY_1,"weapon_coin":KEY_2,"weapon_chain":KEY_3,"weapon_slot_4":KEY_4,"weapon_slot_5":KEY_5,"interact":KEY_F,"surge":KEY_R,"sky_strike":KEY_T,"prototype_lab":KEY_F1,"shuffle_map":KEY_Y,"summon_dogs":KEY_G,"summon_heroes":KEY_H,"siege_build":KEY_B,"siege_start":KEY_Y,"siege_revive":KEY_V,"auto_attack_toggle":KEY_QUOTELEFT}
	for action in keys:
		if not InputMap.has_action(action): InputMap.add_action(action)
		var event=InputEventKey.new()
		event.physical_keycode=keys[action]
		event.shift_pressed=action=="jump"
		InputMap.action_add_event(action,event)
	for pair in [["light_attack",MOUSE_BUTTON_LEFT],["heavy_attack",MOUSE_BUTTON_RIGHT]]:
		if not InputMap.has_action(pair[0]):InputMap.add_action(pair[0])
		var event=InputEventMouseButton.new()
		event.button_index=pair[1]
		InputMap.action_add_event(pair[0],event)

func setup_audio():
	move_audio.prepare(self)
	for kind in ["fire_cast","fire_impact"]:sounds[kind]=preload("res://scripts/character_audio_bank.gd").sample("res://assets/characters/musashi/audio/"+kind+".wav")
	for name in ["swing","heavy_swing","dash","hurt","spark","sky_leap","sky_stomp"]:
		sounds[name]=preload("res://scripts/character_audio_bank.gd").sample("res://audio/"+name+".wav")
	sounds["step"]=SoundLibrary.GOEMON_FOOTSTEP
	sounds.merge(SoundLibrary.COMBAT_DEFAULTS,true)
	sounds["jump"]=SoundLibrary.shared_default_for(0,"jump")
	sounds["land"]=SoundLibrary.shared_default_for(0,"land")
	# Native enemies own their ROM reactions/deaths; do not layer the old hurt beep.
	sounds["enemy_reaction"]=null
	sounds["throw"]=sounds["spark"]
	sounds["fire_loop"]=preload("res://scripts/character_audio_bank.gd").sample("res://assets/characters/musashi/audio/fire_loop.wav")
	sounds["spin_swing"]=sounds["heavy_swing"]
	sounds["giant_toss"]=sounds["throw"]
	sounds["chain_throw"]=sounds["throw"]
	sounds["chain_sweep"]=sounds["heavy_swing"]
	sounds["chain_explosion"]=sounds["fire_impact"]
	sounds["chain_fire_sweep"]=sounds["fire_cast"]
	sounds["edo_volley"]=sounds["fire_cast"]
	sounds["edo_giant"]=sounds["fire_cast"]
	sounds["edo_shield"]=sounds["fire_cast"]
	sounds["edo_beam_start"]=sounds["fire_cast"]
	sounds["edo_beam_loop"]=sounds["fire_loop"]
	sounds["edo_meteor_cast"]=sounds["fire_cast"]
	sounds["edo_meteor_strike"]=sounds["sky_stomp"]
	sounds["edo_meteor_impact"]=sounds["fire_impact"]
	sounds["edo_dodge"]=sounds["dash"]
	sounds["edo_dodge_impact"]=sounds["fire_impact"]
	sounds["goemon_dash"]=sounds["dash"]
	sounds["orb_ice"]=sounds["spark"]
	sounds["orb_fire"]=sounds["fire_impact"]
	sounds["orb_magnet"]=sounds["spark"]
	for i in range(28):
		var a=AudioStreamPlayer.new()
		a.bus=&"SFX"
		add_child(a)
		voices.append(a)
	music=AudioStreamPlayer.new()
	music.stream=preload("res://assets/audio/crossgate/music/cgbgm_m1.mp3")
	music.stream.loop=true
	music.volume_db=-9
	add_child(music)
	apply_music_setting()

func apply_music_setting():
	if not is_instance_valid(music):return
	if settings.music_enabled:
		if not music.playing:music.play()
		music.stream_paused=is_instance_valid(sound_library) and sound_library.recording
	else:music.stop()

func sound_character_id()->int:
	return player.character_id if is_instance_valid(player) else selected_rogue_id

func sound_preview(id: int,slot: String)->AudioStream:
	var playback=sound_library.playback_for(id,slot,sound_default(id,slot))
	if not playback.recorded and is_instance_valid(player) and is_instance_valid(player.model) and player.character_id==id and Hero.RogueRoster.is_crossgate_fighter(id) and slot in ["swing","hit","heavy_hit","throw"]:
		var sample:AudioStream=player.model.attack_sound(slot!="swing")
		if sample!=null:return sample
	if id==34 and playback.original and SoundLibrary.KAZ_SWORD_IMPACTS.has(slot):return SoundLibrary.KAZ_SWORD_IMPACTS[slot]
	return playback.stream

func sound_default(id: int,slot: String)->AudioStream:
	if SoundLibrary.source_slot_is_silent(id,slot):return null
	var move: Dictionary=SoundLibrary.move_for_slot(id,slot)
	if not move.is_empty():
		if slot==move.voice:return sound_library.original_for(id,slot)
		var legacy: String=move.legacy
		var original=sound_library.original_for(id,slot)
		if original:return original
		if move.options.has("preview_event") and (id!=1 or rogue_battle_mode):
			return load("res://assets/rogue/audio/"+preload("res://assets/rogue/scripts/audio.gd").event_file(move.options.preview_event,move.options)+".wav")
		if legacy.begins_with("native_"):
			var event=legacy.trim_prefix("native_")
			var path="res://assets/rogue/audio/"+preload("res://assets/rogue/scripts/audio.gd").event_file(event,move.options)+".wav"
			if ResourceLoader.exists(path):return load(path)
		return sound_default(id,legacy)
	var original=sound_library.original_for(id,slot)
	if original:return original
	var shared=SoundLibrary.shared_default_for(id,slot)
	if shared:return shared
	var event=slot.trim_prefix("native_")
	if id>=3:
		if slot=="dash":event="roll"
		elif slot in ["hit","heavy_hit"]:event="claymore-impact" if id==9 else ("heavy" if slot=="heavy_hit" else "hit")
	if slot.begins_with("native_") or (id>=3 and slot in ["dash","hit","heavy_hit"]):
		var audio=preload("res://assets/rogue/scripts/audio.gd")
		var style="power" if id==4 and event=="bow" else SoundLibrary.character_key(id)
		var file=audio.event_file(event,{"style":style,"heavy":slot=="heavy_hit"})
		var path="res://assets/rogue/audio/"+file+".wav"
		if ResourceLoader.exists(path):return load(path)
	return sounds.get(slot)

func sound(kind: String,volume: float=1.0,enemy_source: bool=false,ticket: Dictionary={},source_id: int=0,original_override: AudioStream=null):
	if sound_library.recording:return
	var id=source_id if source_id>0 else sound_character_id()
	var fallback: AudioStream=sounds.get(kind)
	if fallback==null and not enemy_source:fallback=sound_library.original_for(id,kind)
	if kind in ["hit","heavy_hit","coin_hit","coin_heavy_hit","cg_dagger_hit"]:
		volume*=preload("res://scripts/spells/skill_balance.gd").impact_gain(ticket)
	if ticket.is_empty() and is_instance_valid(player):ticket=player.attack_chain.active_ticket
	var playback: Dictionary=move_audio.weapon(self,id,kind,fallback,ticket,not enemy_source)
	if original_override!=null and not playback.recorded:playback.stream=original_override;playback.original=true
	if playback.muted or playback.stream==null:return
	var impact=kind in IMPACT_SOUNDS or kind in ["fusion_finisher_hit","fusion_fourth_hit","cg_wind_hit","cg_fire_hit","cg_meteor_hit","cg_ice_a","cg_wind_fly","cg_spirit_hit"] or enemy_source
	var attack=(kind in ATTACK_SOUNDS or (kind.begins_with("cg_") and not impact) or kind.begins_with("finale_") or (kind.begins_with("dark_lumina_2_") and kind!="dark_lumina_2_step")) and not enemy_source
	var first=0 if attack else (16 if impact else 24)
	var limit=16 if attack else (24 if impact else 28)
	var a: AudioStreamPlayer
	var oldest: AudioStreamPlayer
	var matching: Array[AudioStreamPlayer]=[]
	for i in range(first,limit):
		var candidate=voices[i]
		if not candidate.playing and a==null:a=candidate
		if oldest==null or candidate.get_meta("order",-1)<oldest.get_meta("order",-1):oldest=candidate
		if impact and candidate.playing and candidate.get_meta("kind","")==kind:matching.append(candidate)
	# Limit each impact to two overlapping voices even when a whole swarm is hit.
	if matching.size()>=2:
		a=matching[0]
		for candidate in matching:
			if candidate.get_meta("order",-1)<a.get_meta("order",-1):a=candidate
	if a==null:a=oldest
	voice_idx+=1
	last_sound_voice=a
	a.set_meta("order",voice_idx);a.set_meta("kind",kind)
	a.set_meta("audio_ticket",ticket)
	a.stream=playback.stream
	a.volume_db=linear_to_db(volume*0.55*playback.gain*(0.45 if impact else 1.0))
	a.pitch_scale=1.0 if playback.recorded or playback.get("original",false) else randf_range(0.92,1.08)
	a.play()

func active_enemy_count()->int:
	var count=0
	for i in range(enemies.size()-1,-1,-1):
		var enemy=enemies[i]
		if not is_instance_valid(enemy):enemies.remove_at(i)
		elif not enemy.dead and not enemy.is_queued_for_deletion():count+=1
	return count

func enemy_spawn_capacity()->int:
	return maxi(0,active_enemy_limit-active_enemy_count())

func spawn_enemies():
	active_enemy_limit=int(PrototypeTuning.sanitized(tuning).max_active_enemies)
	for e in enemies:
		if is_instance_valid(e):
			remove_child(e)
			e.queue_free()
	enemies.clear()
	boss_enemy=null
	if SURVIVAL_MODE:
		encounters.reset()
		return
	var spots=[Vector2(-1,21),Vector2(4,17),Vector2(-7,0),Vector2(-2,-5),Vector2(-15,-17),Vector2(-25,-10),Vector2(-44,-9),Vector2(-18,-29),Vector2(1,-31),Vector2(35,-14),Vector2(42,-22),Vector2(51,-24),Vector2(-76,-49),Vector2(-71,-54),Vector2(76,-49),Vector2(71,-54),Vector2(-37,-80),Vector2(36,-80)]
	if world is ExpeditionArea: spots=world.enemy_spawns
	spots=expanded_enemy_spots(spots)
	spots.append_array(WorldExpansion.enemy_spots(world,spots.size()))
	var saved=area_states.get(area_index,{}).get("enemies",{})
	for i in range(spots.size()+1):
		var is_boss=i==spots.size()
		var id="boss" if is_boss else str(i)
		if saved.get(id,{}).get("dead",false): continue
		if is_boss and area_cleared.get(area_index,false): continue
		# Reserve the last slot for the guardian in the dormant expedition path.
		if enemy_spawn_capacity()<=(0 if is_boss else 1):continue
		var e=Ninja.new()
		e.game=self
		e.encounter_id=id
		e.variant=0 if is_boss else i%4
		e.boss=is_boss
		e.boss_style=area_index if is_boss else 0
		var p=Vector2(45,-42) if is_boss else spots[i]
		if is_boss and world is ExpeditionArea: p=Vector2(world.boss_position.x,world.boss_position.z)
		e.position=Vector3(p.x,world.height_at(p.x,p.y)+0.15,p.y)
		if saved.has(id): e.position=saved[id].position
		e.process_mode=Node.PROCESS_MODE_PAUSABLE
		add_child(e)
		if saved.has(id):
			e.hp=saved[id].hp
			e.alerted=e.hp<e.max_hp
			e.bar.scale.x=maxf(0.01,e.hp/e.max_hp)
		enemies.append(e)
		if is_boss: boss_enemy=e
	if is_instance_valid(encounters):encounters.configure(spots)

# Preserve each original encounter, adding two spaced companions per regular enemy.
# Boss counts and stable original encounter IDs remain unchanged.
const ENCOUNTER_COPIES=3
func expanded_enemy_spots(base: Array)->Array:
	var result=base.duplicate()
	var probe=PhysicsShapeQueryParameters3D.new()
	var capsule=CapsuleShape3D.new();capsule.radius=.7;capsule.height=1.85
	probe.shape=capsule;probe.collision_mask=1
	for i in range(base.size()):
		var origin: Vector2=base[i]
		var height=world.height_at(origin.x,origin.y)
		for companion in range(1,ENCOUNTER_COPIES):
			var placed=false
			for attempt in range(256):
				var angle=attempt*2.399963+float(i+companion)*.73
				var p=origin+Vector2(cos(angle),sin(angle))*(2.1+floorf(attempt/24.0)*1.2)
				if not world.playable_bounds.grow(-3).has_point(p):continue
				var y=world.height_at(p.x,p.y)
				if y<0 or absf(y-height)>1.2:continue
				var separated=true
				for other in result:
					if p.distance_to(other)<1.55:separated=false;break
				if not separated:continue
				probe.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,y+1.2,p.y))
				if not get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty():continue
				result.append(p);placed=true;break
			if not placed:push_error("No safe companion spawn for encounter "+str(i))
	return result

func clear_menu():
	if is_instance_valid(kennel):kennel.menu_open=false
	if is_instance_valid(barracks):barracks.menu_open=false
	if is_instance_valid(sound_library): sound_library.cancel()
	if is_instance_valid(menu):
		menu.queue_free()
		menu=null

func label_at(parent: Control,words: String,p: Vector2,font_size: int,color: Color=Color("f5efdb"))->Label:
	var l=Label.new()
	l.text=words
	l.position=p
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func button_at(parent: Control,words: String,p: Vector2,action: Callable,width: float=300)->Button:
	var b=Button.new()
	b.text=words
	b.position=p
	b.size=Vector2(width,52)
	b.add_theme_font_size_override("font_size",19)
	var normal=StyleBoxFlat.new()
	normal.bg_color=Color(0.04,0.14,0.18,0.90)
	normal.border_color=Color("8d9e8d")
	normal.border_width_left=2
	normal.content_margin_left=20
	var hover=normal.duplicate()
	hover.bg_color=Color("c5974e")
	hover.border_color=Color("ffe0a2")
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",hover)
	b.add_theme_stylebox_override("focus",hover)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func menu_base()->Control:
	if is_fire_siege():encounters.interrupt_inputs()
	clear_menu()
	menu=Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu)
	var bg=ColorRect.new()
	bg.color=Color(0.015,0.06,0.10,0.65 if playing else 0.38)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	menu.add_child(bg)
	return menu

func show_main_menu():
	if is_instance_valid(native_ink_feedback):native_ink_feedback.clear()
	player.reset_auto_attack()
	custom_map_data.clear()
	rogue_roster_open=false;rogue_pick_start=false
	var restore_hero=rogue_roster_mode or player.is_rogue_character()
	rogue_roster_mode=false
	if restore_hero:player.select_character(rogue_original_character)
	restore_defense_settings()
	rogue_battle_mode=false
	if is_instance_valid(rogue_view):rogue_view.set_enabled(false)
	if is_instance_valid(rogue_feedback):rogue_feedback.set_enabled(false)
	if is_instance_valid(kennel):kennel.reset()
	if is_instance_valid(barracks):barracks.reset()
	if is_instance_valid(adventure):adventure.reset()
	player.cancel_charge()
	player.end_surge()
	player.clear_powerups()
	if is_instance_valid(orb_system):orb_system.reset()
	if transitioning: return
	if area_index!=0: rebuild_area(0)
	get_tree().paused=false
	paused=false
	playing=false
	won=false
	encounters.reset()
	crowd.clear()
	for enemy in enemies:
		if is_instance_valid(enemy):enemy.hide()
	Engine.time_scale=1
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	player.visible=true
	player.model.visible=true
	player.position=Vector3(1,world.height_at(1,38),38)
	player.buildings_broken=0
	player.scale=Vector3.ONE*1.65
	player.model.rotation.y=PI+0.4
	camera_rig.camera.position=Vector3(8,5.8,47)
	camera_rig.camera.look_at(Vector3(-2,2.6,35))
	camera_rig.camera.fov=56
	if descent_mode:
		var top=world.sky_islands.islands[0]
		player.position=top+Vector3(0,.12,3.8)
		camera_rig.camera.global_position=top+Vector3(24,17,28)
		camera_rig.camera.look_at(top+Vector3(0,-5,0))
		world.sky_islands.highlight(0)
	elif tower_defense_mode:
		player.position=world.spawn_point
		camera_rig.camera.global_position=Vector3(95,145,120) if defense_beta else Vector3(225,170,120)
		camera_rig.camera.look_at(Vector3(0,0,-80))
	var root=menu_base()
	label_at(root,"S K Y   A B O V E .   S T A N D   Y O U R   G R O U N D .",Vector2(74,108),15,Color("f4d38b"))
	label_at(root,"Cross Gate",Vector2(68,150),76)
	label_at(root,"C H O O S E   Y O U R   A D V E N T U R E",Vector2(76,345),20,Color("f4d38b"))
	label_at(root,"Your heroes. Your world. Choose how you battle.",Vector2(76,393),20)
	var primary_mode="survival" if "--legacy-survival" in OS.get_cmdline_user_args() else "descent"
	button_at(root,"PLAY  /  Sky Descent" if primary_mode=="descent" else "PLAY  /  Swarm Survival",Vector2(76,456),start_mode.bind(primary_mode),460).grab_focus()
	label_at(root,"784 islands · Explore, fly, and descend to Tidefall" if primary_mode=="descent" else "Ten minutes · Growing enemy swarms",Vector2(88,519),16,Color("d8e6df"))
	var defense_button=button_at(root,"TOWER DEFENSE  /  Fire Siege" if defense_beta else "TOWER DEFENSE  /  Three Gates",Vector2(76,572),show_defense_setup if defense_beta else start_mode.bind("defense"),460)
	defense_button.name="TowerDefenseButton"
	label_at(root,"10 waves · Upgrade cards · Dogs and character summons" if defense_beta else "Three lanes · Earn gold · Build cannons · Hold the shrine",Vector2(88,635),16,Color("d8e6df"))
	label_at(root,"FIRE SIEGE · 12 PLAYABLE HEROES",Vector2(650,480),24,Color("f1d390"))
	label_at(root,"Original camera · Shared controls · Native hero skills",Vector2(650,529),17)
	var builder_button=button_at(root,"BUILD YOUR OWN MAP",Vector2(650,583),open_map_editor,390)
	builder_button.name="MapBuilderButton"
	label_at(root,"Place pieces · Draw routes · Save & play",Vector2(662,646),17,Color("d8e6df"))
	button_at(root,"Settings",Vector2(76,706),func(): show_settings(false),220)
	button_at(root,"Quit",Vector2(312,706),quit_clean,224)
	label_at(root,"PROCEDURAL WORLD  /  ORIGINAL CHARACTER  /  GODOT 4",Vector2(76,822),12,Color("c4d6d2"))
	label_at(root,"SKY DESCENT   /   FIRE SIEGE" if defense_beta else "SKY DESCENT   /   THREE GATES",Vector2(1030,825),14,Color("efd297"))

func show_defense_setup(rogue: bool=false):
	var root=menu_base()
	label_at(root,"ROGUE SIEGE" if rogue else "FIRE SIEGE",Vector2(92,150),58)
	label_at(root,"Choose your defense challenge",Vector2(96,230),25,Color("f1d390"))
	label_at(root,"Pick one of three cards before every wave. Your build lasts the run." if rogue else "Build your defense. Fight beside it. Survive ten waves.",Vector2(96,282),21)
	label_at(root,"Ice shells · Fire paths · Armored enemies · Bosses on waves 5 and 10" if rogue else "Stand nearby to build · Hold Y for 3 seconds to start each wave",Vector2(96,321),18,Color("b9d7da"))
	button_at(root,"BETA  /  Full battery" if rogue else "BETA  /  Build & defend",Vector2(96,398),start_rogue_defense.bind(false) if rogue else choose_defense_hero.bind(false),500).grab_focus()
	label_at(root,"2 walls · 8 defenses · 12,000 gold · 100 shrine integrity" if rogue else "12 empty sites · 10 gold · 100 integrity · Revive Now available",Vector2(108,461),18,Color("cddad6"))
	button_at(root,"HARD  /  Build your defense",Vector2(96,524),start_rogue_defense.bind(true) if rogue else choose_defense_hero.bind(true),500)
	label_at(root,"4 defenses · 650 gold · 50 shrine integrity" if rogue else "12 empty sites · 10 gold · 50 integrity · 5-second revival",Vector2(108,587),18,Color("cddad6"))
	label_at(root,"G · Summon dogs   /   H · Summon characters from the castle" if rogue else "Arrow tower 5 gold · Mine 10 gold · Unlimited preparation",Vector2(108,640),18,Color("a1e2d7"))
	if rogue:
		label_at(root,"ROGUE COMBAT",Vector2(720,405),26,Color("f1d390"))
		label_at(root,"Play Goemon or any of the ten Rogue fighters.",Vector2(720,456),19)
		label_at(root,"Mouse aim · LMB / RMB attacks",Vector2(720,499),18)
		label_at(root,"C / E utility · R skill · Q change fighter",Vector2(720,533),18)
		label_at(root,"Same siege, defenses, cards, and allied squads.",Vector2(720,585),18,Color("a1e2d7"))
	button_at(root,"Back",Vector2(96,710),show_main_menu,240)

func start_defense(hard: bool=false):
	defense_hard=hard
	start_mode("defense")

func choose_defense_hero(hard: bool=false):
	defense_hard=hard
	roster_start_mode="defense"
	show_rogue_roster(true)

func start_rogue_defense(hard: bool=false):
	roster_start_mode="rogue_defense"
	defense_hard=hard
	show_rogue_roster(true)

func show_rogue_roster(starting: bool=false):
	if not starting and (not rogue_roster_mode or not playing or won or player.hp<=0 or transitioning):return
	if not starting:
		player.cancel_charge(true);Engine.time_scale=1
		paused=true;get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var root=menu_base()
	rogue_roster_open=true;rogue_pick_start=starting
	var picker=load("res://scripts/rogue_roster_picker.gd").new()
	picker.game=self;root.add_child(picker)

func choose_rogue_character(id: int):
	if not rogue_roster_open or id not in player.RogueRoster.selection_ids():return
	id=Hero.RogueRoster.skin_character(id,settings)
	selected_rogue_id=id
	var starting=rogue_pick_start
	rogue_roster_open=false;rogue_pick_start=false
	if starting:start_mode(roster_start_mode)
	else:
		player.select_character(id)
		resume()

func select_kaz_skin(id:int):
	id=KazSkins.valid_id(id)
	if settings.kaz_skin==id:return
	cancel_skin_loadout(Hero.RogueRoster.KAZI_ID)
	if player.character_models.has(34) and player.character_models[34].kaz_skin!=id:
		player.character_models[34].set_kaz_skin(id)
	settings.kaz_skin=id
	apply_skin_loadout(Hero.RogueRoster.KAZI_ID)
	if Hero.RogueRoster.gallery_id(player.character_id)==Hero.RogueRoster.KAZI_ID:
		player.select_character(Hero.RogueRoster.skin_character(player.character_id,settings))
		if has_method("begin_forest"):get_tree().set_meta("forest_fighter",player.character_id)
	save_settings()

func select_shin_skin(character:int,id:int):
	var weapon=character==Hero.RogueRoster.SHIN_SPECIAL_ID
	var skins=Hero.RogueRoster.ShinSkins
	id=skins.valid_id(weapon,id)
	var setting=skins.setting(weapon)
	if settings[setting]==id:return
	cancel_skin_loadout(character)
	settings[setting]=id
	if player.character_models.has(character):
		player.character_models[character].set_shin_skin(id)
	apply_skin_loadout(character)
	save_settings()

func select_saizo_skin(id:int):
	select_crossgate_skin(Hero.RogueRoster.SAIZO_ID,id)

func select_crossgate_skin(character:int,id:int):
	var roster=Hero.RogueRoster
	if not roster.has_variant_skins(character):return
	id=roster.valid_skin(character,id)
	var setting:String=roster.CROSSGATE[character].skin_setting
	if settings[setting]==id:return
	cancel_skin_loadout(character)
	settings[setting]=id
	if player.character_models.has(character):
		player.character_models[character].set_variant_skin(id)
	apply_skin_loadout(character)
	save_settings()

func skin_equipment(character:int)->Dictionary:
	var saved:Variant=settings.get("skin_equipment",{})
	if not saved is Dictionary:return {}
	var entry:Variant=saved.get(Hero.RogueRoster.loadout_key(character,settings),{})
	return entry if entry is Dictionary else {}

func skin_primary_kunai(character:int)->bool:
	var setting:String=Hero.RogueRoster.crossgate_profile(character).get("primary_setting","")
	var value:Variant=skin_equipment(character).get("primary_kunai",settings.get(setting,false))
	return value is bool and value

func skin_weapon(character:int,fallback:int,maximum:int)->int:
	var value:Variant=skin_equipment(character).get("weapon",fallback)
	return int(value) if value is int and value>=0 and value<=maximum else fallback

func save_skin_equipment(character:int,values:Dictionary):
	var saved:Variant=settings.get("skin_equipment",{})
	var entries:Dictionary=saved.duplicate() if saved is Dictionary else {}
	var equipment=skin_equipment(character).duplicate()
	equipment.merge(values,true)
	entries[Hero.RogueRoster.loadout_key(character,settings)]=equipment
	settings.skin_equipment=entries
	save_settings()

func cancel_skin_loadout(character:int):
	if player.character_id!=character:return
	player.interrupt_attack_for_movement()
	player.spell_loadout.cancel()
	if player.active_ability!=null:player.active_ability.cancel()

func apply_skin_loadout(character:int):
	if not player.character_models.has(character):return
	var visual=player.character_models[character]
	visual.restore_gear_weapon()
	if Hero.RogueRoster.has_crossgate_throws(character):
		visual.set_maze_weapon(skin_weapon(character,int(skin_primary_kunai(character)),Hero.RogueRoster.MazeWeapon.FIST))
	elif Hero.RogueRoster.is_shin(character):
		visual.set_stance(skin_weapon(character,int(visual.fighter.get("start_weapon",0)),visual.appearance.get("weapons",[]).size()))
	preload("res://scripts/forest/equipment.gd").apply_model(visual)
	if player.character_id==character:
		preload("res://scripts/forest/equipment.gd").refresh_bonuses(player)
		player.active_ability.prepare_projectiles();player.spell_loadout.prepare()

func skin_weapon_choices(character:int)->Array:
	if not Hero.RogueRoster.is_crossgate_fighter(character):return []
	player.ensure_character(character)
	if Hero.RogueRoster.has_crossgate_throws(character):return ["Katana","Dagger","Boxing Gloves"]
	var visual=player.character_models[character]
	var names=[str(visual.appearance.get("weapon",visual.fighter.get("strike","Original weapon"))).capitalize()]
	for weapon in visual.appearance.get("weapons",[]):names.append(str(weapon.weapon).capitalize())
	if names[0]=="Fixed":names[0]="Original weapon"
	if names[0]=="Cuts":names[0]="Sword"
	return names

func select_skin_weapon(character:int,weapon:int):
	var available=skin_weapon_choices(character)
	if weapon<0 or weapon>=available.size():return
	cancel_skin_loadout(character)
	save_skin_equipment(character,{"weapon":weapon})
	apply_skin_loadout(character)

func select_maze_primary(kunai:bool,character:int=Hero.RogueRoster.MAZE_ID):
	var setting:String=Hero.RogueRoster.crossgate_profile(character).get("primary_setting","")
	if setting.is_empty():return
	cancel_skin_loadout(character)
	save_skin_equipment(character,{"primary_kunai":kunai,"weapon":int(kunai)})
	apply_skin_loadout(character)

func close_rogue_roster():
	var starting=rogue_pick_start
	rogue_roster_open=false;rogue_pick_start=false
	if starting:show_defense_setup(roster_start_mode=="rogue_defense")
	else:resume()

func defense_drafting()->bool:
	return tower_defense_mode and playing and is_instance_valid(encounters) and encounters.get("phase")=="draft"

func show_defense_cards():
	if not defense_drafting():return
	player.cancel_charge(true);Engine.time_scale=1
	paused=true;get_tree().paused=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var root=menu_base()
	var picker=load("res://scripts/defense_card_picker.gd").new()
	picker.game=self;picker.director=encounters;root.add_child(picker)

func show_dog_roster():
	if not tower_defense_mode or not defense_beta or not playing or won or transitioning:return
	if paused and not (kennel.menu_open or barracks.menu_open):return
	if player.hp<=0 or encounters.base_hp<=0 or defense_drafting():return
	player.cancel_charge(true);Engine.time_scale=1
	paused=true;get_tree().paused=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var root=menu_base()
	kennel.menu_open=true
	var picker=load("res://scripts/defense_dog_picker.gd").new()
	picker.game=self;root.add_child(picker)

func close_dog_roster():
	if not is_instance_valid(kennel) or not kennel.menu_open:return
	kennel.menu_open=false
	resume()

func summon_defense_dog(id: String):
	if not is_instance_valid(kennel) or not kennel.menu_open:return
	if not kennel.summon(id):return
	var dog=DefenseDogCatalog.get_dog(id)
	kennel.menu_open=false
	resume()
	toast("%s summoned · Leaving the castle" % dog.name)

func show_hero_roster():
	if not tower_defense_mode or not defense_beta or not playing or won or transitioning:return
	if paused and not (kennel.menu_open or barracks.menu_open):return
	if player.hp<=0 or encounters.base_hp<=0 or defense_drafting():return
	player.cancel_charge(true);Engine.time_scale=1
	paused=true;get_tree().paused=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var root=menu_base()
	barracks.menu_open=true
	var picker=load("res://scripts/defense_hero_picker.gd").new()
	picker.game=self;root.add_child(picker)

func close_hero_roster():
	if not is_instance_valid(barracks) or not barracks.menu_open:return
	barracks.menu_open=false
	resume()

func summon_defense_hero(id: String):
	if not is_instance_valid(barracks) or not barracks.menu_open:return
	if not barracks.summon(id):return
	var hero=DefenseHeroCatalog.get_hero(id)
	barracks.menu_open=false
	resume()
	toast("%s summoned · Leaving the castle" % hero.name)

func start_mode(mode: String):
	if is_instance_valid(native_ink_feedback):native_ink_feedback.clear()
	if not launching_custom_map:custom_map_data.clear()
	if transitioning or mode not in ["descent","defense","survival","rogue","rogue_defense"]:return
	var was_rogue_roster=rogue_roster_mode
	if mode!="rogue_defense":restore_defense_settings()
	rogue_view.set_enabled(false)
	rogue_feedback.set_enabled(false)
	rogue_roster_open=false;rogue_pick_start=false
	rogue_roster_mode=mode=="rogue_defense" or (mode=="defense" and defense_beta)
	rogue_battle_mode=mode in ["rogue","rogue_defense"]
	# Stop the outgoing director before replacing its world and collision bodies.
	playing=false
	if is_instance_valid(kennel):kennel.reset()
	if is_instance_valid(barracks):barracks.reset()
	encounters.reset()
	encounters.set_physics_process(false)
	remove_child(encounters)
	encounters.queue_free()
	tower_defense_mode=mode in ["defense","rogue_defense"]
	descent_mode=mode in ["descent","rogue"]
	if rogue_roster_mode:
		if rogue_defense_settings.is_empty():rogue_defense_settings={"beta":defense_beta,"tactics":defense_tactics,"soft_target":player.soft_target}
		if not was_rogue_roster and player.ROSTER.has(player.character_id):rogue_original_character=player.character_id
		if mode=="rogue_defense":defense_beta=true;defense_tactics=true
		player.select_character(selected_rogue_id)
	elif was_rogue_roster or player.is_rogue_character():player.select_character(rogue_original_character)
	encounters=load("res://scripts/fire_siege.gd" if mode=="defense" and defense_beta else "res://scripts/tower_defense.gd").new() if tower_defense_mode else (preload("res://scripts/sky_descent.gd").new() if descent_mode else SwarmSurvival.new())
	if tower_defense_mode:
		encounters.beta_mode=defense_beta;encounters.tactics_enabled=defense_tactics;encounters.hard_mode=defense_hard
	encounters.game=self
	add_child(encounters)
	camera_rig.camera.far=3200 if descent_mode else 1400
	start_game()

func restore_defense_settings():
	if rogue_defense_settings.is_empty():return
	defense_beta=rogue_defense_settings.beta;defense_tactics=rogue_defense_settings.tactics
	player.soft_target=rogue_defense_settings.get("soft_target",true)
	rogue_defense_settings.clear()

func start_game(seed_override: int=-1):
	if transitioning:return
	player.reset_auto_attack()
	rogue_feedback.clear()
	adventure.reset()
	player.run_upgrades={"damage":0,"vitality":0,"tempo":0}
	player.attack_chain.reset()
	player.buildings_broken=0
	player.scale=Vector3.ONE
	player.cancel_charge()
	player.end_surge()
	player.clear_powerups()
	run_seed=seed_override if seed_override>=0 else (90824 if smoke_test else int(Time.get_ticks_usec())%2147483647)
	area_states.clear()
	area_cleared.clear()
	rebuild_area(0)
	clear_menu()
	get_tree().paused=false
	paused=false
	playing=true
	won=false
	boss_active=false
	kills=0
	player.progression.reset(descent_mode)
	chain=0
	sparks=0
	for mote in world.motes:
		if is_instance_valid(mote): mote.show()
	zone_seen.clear()
	checkpoint=Vector3(0,world.height_at(0,41)+0.3,41)
	player.scale=Vector3.ONE
	player.position=checkpoint
	player.velocity=Vector3.ZERO
	player.model.charge_requested=false
	player.model.charge_release=-1.0
	player.model.charge_pose_weight=0
	player.model.locomotion.reset()
	player.refresh_max_health()
	player.hp=player.max_hp
	player.invuln=0
	player.dodge_time=0
	player.dodge_cooldown=0
	player.impact_pause=0
	player.jump_windup=0
	player.heavy_buffer=0
	player.jump_buffer=0
	player.reset_wall_jump()
	player.coyote=0
	player.combo_window=0
	player.combo=0
	player.jumps_used=0
	player.air_turn=0
	player.weapon_slot=1
	player.character_models[1].chain_selected=false
	player.character_models[1].chain_pipe.hide()
	if is_instance_valid(player.musashi):
		player.musashi.shield_cooldown=0
		player.musashi.ranged_mode=true
	player.model.coin.visible=false
	hit_stop=0
	Engine.time_scale=1
	player.attack_left=0
	player.queued=false
	player.model.visible=true
	player.model.equipped=true
	player.facing=Vector3.FORWARD
	player.model.rotation=Vector3.ZERO
	for id in player.character_abilities:
		if player.RogueRoster.is_rogue(id):player.character_abilities[id].reset_run()
	camera_rig.yaw=0
	camera_rig.pitch=ActionCamera.CROSSHAIR_DEFAULT_PITCH if crosshair_aim_enabled() else .36
	camera_rig.distance=ActionCamera.CROSSHAIR_DEFAULT_DISTANCE if crosshair_aim_enabled() else 14.0
	camera_rig.reset_follow()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if rogue_battle_mode else Input.MOUSE_MODE_CAPTURED
	encounters.begin()
	kennel.begin()
	barracks.begin()
	orb_system.begin()
	rogue_view.set_enabled(rogue_battle_mode)
	if rogue_battle_mode:rogue_view.reset()
	rogue_feedback.set_enabled(rogue_battle_mode)
	if camera_combat():
		player.soft_target=false
		toast("FIRE SIEGE · Stand nearby to build · Hold Y to start · Q Heroes · G / H Allies" if is_fire_siege() else "FIRE SIEGE · Camera-facing combat · Q Heroes · C Evade · E Utility · F Towers · G / H Allies")
		return
	if rogue_roster_mode:
		toast("ROGUE SIEGE · Q Fighters · C Evade / E Dash · R Surge · F Upgrade · G / H Allies" if player.character_id==1 else "ROGUE SIEGE · Q Fighters · C / E Utility · R Skill · F Upgrade · G / H Allies")
		return
	if rogue_battle_mode:
		toast("ROGUE BATTLE · Mouse aim · Hold LMB combo · RMB heavy · C evade")
		return
	toast(("Choose a card · F build / upgrade · G dogs · H characters" if defense_beta else "F at a wall mount · Buy cannons · Defend all three lanes") if tower_defense_mode else ("Choose any island · Stand on clouds · Drop freely · Y new map" if descent_mode else "Survive 10 minutes · Waves grow by 10 enemies each minute · C Evade"))

func shuffle_map():
	if transitioning:return
	# Defer reconstruction out of input/physics callbacks and ignore key repeat.
	transitioning=true
	var root=menu_base()
	label_at(root,"GENERATING A NEW MAP…",Vector2(92,260),36)
	label_at(root,"Fresh islands, towns and encounters",Vector2(96,323),20,Color("dfc384"))
	call_deferred("finish_map_shuffle")

func finish_map_shuffle():
	# Allow the loading message to render before rebuilding scene geometry.
	await get_tree().process_frame
	await get_tree().process_frame
	var next_seed=(run_seed+104729+int(Time.get_ticks_usec())%1000000)%2147483647
	transitioning=false
	start_game(next_seed)
	toast("NEW MAP · Fresh descent · Y shuffle / Esc restart this map")

func _unhandled_input(event):
	if event.is_action_released("interact"):_siege_interact_held=false
	if is_instance_valid(map_editor):return
	if transitioning: return
	if is_fire_siege() and playing and not paused and event.is_action_pressed("siege_revive") and not event.is_echo():
		encounters.revive_now();get_viewport().set_input_as_handled();return
	if rogue_roster_mode and playing and event.is_action_pressed("character_toggle") and not event.is_echo():
		if rogue_roster_open:close_rogue_roster()
		else:show_rogue_roster()
		get_viewport().set_input_as_handled();return
	if event.is_action_pressed("summon_dogs") and not event.is_echo() and tower_defense_mode and defense_beta and playing:
		if not paused:show_dog_roster()
		get_viewport().set_input_as_handled();return
	if event.is_action_pressed("summon_heroes") and not event.is_echo() and tower_defense_mode and defense_beta and playing:
		if not paused:show_hero_roster()
		get_viewport().set_input_as_handled();return
	if tower_defense_mode and playing and encounters.base_hp<=0:return
	if defense_drafting() and event.is_action_pressed("prototype_lab"):
		get_viewport().set_input_as_handled();return
	if defense_drafting() and event.is_action_pressed("pause"):
		if is_instance_valid(menu) and menu.find_child("DefenseCard_0",true,false)!=null:show_pause()
		else:show_defense_cards()
		get_viewport().set_input_as_handled();return
	if event.is_action_pressed("shuffle_map") and descent_mode and playing:
		shuffle_map();get_viewport().set_input_as_handled();return
	if event.is_action_pressed("prototype_lab") and playing and player.hp>0 and not won:
		if paused: resume()
		else: show_lab()
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("interact") and playing and not paused:
		if is_fire_siege():
			if event.is_echo() or _siege_interact_held:return
			_siege_interact_held=true
		if tower_defense_mode:
			encounters.try_purchase();get_viewport().set_input_as_handled()
		elif not adventure.pending_rewards.is_empty():adventure.show_choices()
		else:use_nearby_gate()
	if event.is_action_pressed("pause") and playing and (player.hp>0 or is_fire_siege()) and not won:
		if paused: resume()
		else: show_pause()
		get_viewport().set_input_as_handled()

func show_pause():
	if is_instance_valid(native_ink_feedback):native_ink_feedback.clear()
	player.cancel_charge(true)
	player.model.visible=true
	paused=true
	get_tree().paused=true
	Engine.time_scale=1
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var root=menu_base()
	label_at(root,"TAKE A BREATH",Vector2(92,160),43)
	label_at(root,"Waves, construction, income and revival are paused." if is_fire_siege() else "Waves, cannons, and the shrine are paused." if tower_defense_mode else ("Your descent and island encounters are paused." if descent_mode else "Countdown and enemy waves are paused."),Vector2(94,220),19,Color("dfc384"))
	if not defense_drafting():button_at(root,"F1 · Prototype Lab",Vector2(470,304),show_lab,340)
	if rogue_roster_mode:button_at(root,"Q · Choose hero",Vector2(470,367),show_rogue_roster,380)
	if descent_mode:
		button_at(root,"Y · Shuffle map + new run",Vector2(470,367),shuffle_map,380)
		label_at(root,"Map seed: %d" % run_seed,Vector2(474,437),16,Color("dfc384"))
	button_at(root,"Resume",Vector2(96,304),resume).grab_focus()
	button_at(root,"Settings",Vector2(96,367),func(): show_settings(true))
	button_at(root,"Restart Rogue Siege" if rogue_roster_mode and rogue_battle_mode else ("Restart Rogue Battle" if rogue_battle_mode else ("Restart defense" if tower_defense_mode else ("Restart descent" if descent_mode else "Restart survival"))),Vector2(96,430),restart_area)
	if not custom_map_data.is_empty():
		var edit_button=button_at(root,"Return to map builder",Vector2(470,430),open_map_editor,380)
		edit_button.name="ReturnToMapBuilder"
	button_at(root,"Main menu",Vector2(96,493),show_main_menu)
	button_at(root,"Quit",Vector2(96,556),quit_clean)

func resume():
	if won or (player.hp<=0 and not is_fire_siege()):return
	if tower_defense_mode and encounters.base_hp<=0:return
	rogue_roster_open=false;rogue_pick_start=false
	if defense_drafting():show_defense_cards();return
	adventure.choosing=false
	clear_menu()
	paused=false
	get_tree().paused=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if rogue_battle_mode or (is_fire_siege() and player.hp<=0) else Input.MOUSE_MODE_CAPTURED

func show_settings(from_pause: bool):
	var root=menu_base()
	label_at(root,"SETTINGS",Vector2(92,145),43)
	label_at(root,"Volume",Vector2(96,244),20)
	var volume=HSlider.new()
	volume.position=Vector2(340,249)
	volume.size=Vector2(290,30)
	volume.min_value=0
	volume.max_value=1
	volume.step=0.01
	volume.value=settings.volume
	root.add_child(volume)
	volume.value_changed.connect(func(v): settings.volume=v; AudioServer.set_bus_volume_db(0,linear_to_db(v)); save_settings())
	var background_music=CheckButton.new()
	background_music.name="BackgroundMusicToggle"
	background_music.text="Background Music"
	background_music.position=Vector2(96,316);background_music.size=Vector2(534,48)
	background_music.button_pressed=settings.music_enabled
	background_music.add_theme_font_size_override("font_size",20)
	root.add_child(background_music)
	background_music.toggled.connect(func(enabled):settings.music_enabled=enabled;apply_music_setting();save_settings())
	label_at(root,"Mouse Sensitivity",Vector2(96,400),20)
	var sensitivity=HSlider.new()
	sensitivity.position=Vector2(340,405)
	sensitivity.size=Vector2(290,30)
	sensitivity.min_value=0.25
	sensitivity.max_value=2.5
	sensitivity.step=0.05
	sensitivity.value=settings.sensitivity
	root.add_child(sensitivity)
	sensitivity.value_changed.connect(func(v): settings.sensitivity=v; camera_rig.sens=v; save_settings())
	var full=CheckButton.new()
	full.name="FullscreenToggle"
	full.text="Fullscreen"
	full.position=Vector2(96,472);full.size=Vector2(534,48)
	full.button_pressed=settings.fullscreen
	full.add_theme_font_size_override("font_size",20)
	root.add_child(full)
	full.toggled.connect(func(v): settings.fullscreen=v; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED); save_settings())
	label_at(root,"Graphics",Vector2(96,556),20)
	var options=OptionButton.new()
	options.alignment=HORIZONTAL_ALIGNMENT_CENTER
	options.position=Vector2(340,549)
	options.size=Vector2(290,44)
	options.add_item("Performance")
	options.add_item("High")
	options.add_item("Ultra")
	options.selected=settings.quality
	root.add_child(options)
	options.item_selected.connect(func(v): settings.quality=v; apply_quality(); save_settings())
	if not has_method("show_balance_lab"):
		button_at(root,"Character Balance",Vector2(710,238),func():show_character_balance(from_pause),320).name="CharacterBalanceButton"
		button_at(root,"Enemy Balance",Vector2(1060,238),func():show_enemy_balance(from_pause),320).name="EnemyBalanceButton"
		button_at(root,"Skill Balance",Vector2(1060,316),func():show_skill_balance(from_pause),320).name="SkillBalanceButton"
	button_at(root,"Sound Studio",Vector2(710,316),func(): show_sound_studio(from_pause),320).name="SoundStudioButton"
	if has_method("show_view_settings"):
		button_at(root,"Camera & HUD",Vector2(710,394),func():call("show_view_settings",from_pause),320).name="CameraHUDSettingsButton"
	var no_cooldowns=CheckButton.new()
	no_cooldowns.name="DisableCharacterCooldownsToggle"
	no_cooldowns.text="No Character Cooldowns"
	no_cooldowns.tooltip_text="Remove cooldown waits for your character, equipped skills and dodge. Active moves still finish normally."
	no_cooldowns.position=Vector2(710,472);no_cooldowns.size=Vector2(390,48)
	no_cooldowns.add_theme_font_size_override("font_size",20)
	no_cooldowns.button_pressed=settings.disable_character_cooldowns
	root.add_child(no_cooldowns)
	no_cooldowns.toggled.connect(func(enabled):settings.disable_character_cooldowns=enabled;player.clear_character_cooldowns();save_settings())
	button_at(root,"Back",Vector2(96,650),show_pause if from_pause else show_main_menu,140)

func show_skin_picker(from_pause: bool):
	var root=menu_base()
	var picker=preload("res://scripts/skin_picker.gd").new()
	picker.name="SkinPicker";picker.game=self;picker.from_pause=from_pause;root.add_child(picker)

func select_goemon_skin(id: String):
	settings.goemon_skin=HeroSkins.valid_id(id)
	player.character_models[1].apply_skin(settings.goemon_skin)
	save_settings()

func show_sound_studio(from_pause: bool):
	var root=menu_base()
	sound_library.select_character(sound_character_id())
	var studio=SoundStudio.new();studio.name="SoundStudio";studio.game=self;studio.from_pause=from_pause;root.add_child(studio)

func show_character_balance(from_pause: bool,id: int=-1):
	var root=menu_base()
	var editor=preload("res://scripts/character_balance_ui.gd").new()
	editor.name="CharacterBalance";editor.game=self;editor.from_pause=from_pause
	editor.character_id=player.character_id if id not in player.RogueRoster.PLAYABLE_IDS else id
	root.add_child(editor)

func show_skill_balance(from_pause:bool,id:String=""):
	var root=menu_base()
	var editor=preload("res://scripts/spells/skill_balance_ui.gd").new()
	editor.name="SkillBalance";editor.game=self;editor.from_pause=from_pause;editor.skill_id=id;root.add_child(editor)

func update_skill_balance(id:String,key:String,value):
	id=SkillBalance.Catalog.canonical_id(id)
	if not SkillBalance.all().has(id):return
	var profiles=settings.skill_balance.duplicate(true)
	if not profiles.has(id):profiles[id]={}
	profiles[id][key]=value
	settings.skill_balance=SkillBalance.sanitized(profiles);save_settings()
	if key=="count":prepare_skill_count(id)

func reset_skill_balance(id:String):
	id=SkillBalance.Catalog.canonical_id(id)
	settings.skill_balance.erase(id);save_settings()
	if SkillBalance.supports(id,"count"):prepare_skill_count(id)

func prepare_skill_count(id:String):
	var pool=get_node_or_null("CharacterProjectiles")
	if pool==null:return
	for owner_ref in pool.owners.values():
		var caster=owner_ref.get_ref()
		if not is_instance_valid(caster):continue
		if caster.has_method("prepare_skill_count"):caster.prepare_skill_count(id)
		elif caster.spell_loadout!=null:caster.spell_loadout.prepare_skill_count(id)

func show_enemy_balance(from_pause: bool,type: int=0):
	var root=menu_base()
	var editor=preload("res://scripts/forest/enemy_balance_ui.gd").new()
	editor.name="EnemyBalance";editor.game=self;editor.from_pause=from_pause;editor.enemy_type=type;root.add_child(editor)

func update_enemy_tuning(type: int,key: String,value):
	var accepted=CoreBalance.EnemyBalance.sanitized({str(type):{key:value}},CoreBalance.profile_types())
	if accepted.is_empty():return
	if not core_balance.enemy_profiles.has(str(type)):core_balance.enemy_profiles[str(type)]={}
	core_balance.enemy_profiles[str(type)].merge(accepted[str(type)],true)
	save_settings()

func reset_enemy_tuning(type: int):
	core_balance.enemy_profiles.erase(str(type));save_settings()

func show_core_balance(from_pause: bool,from_map: bool=false):
	var root=menu_base()
	var editor=preload("res://scripts/forest/core_balance_ui.gd").new()
	editor.name="CoreBalance";editor.game=self;editor.from_pause=from_pause;editor.from_map=from_map;root.add_child(editor)

func update_core_balance(key: String,value):
	if key=="waves" or not core_balance.has(key):return
	var edited=core_balance.duplicate(true);edited[key]=value
	core_balance=CoreBalance.sanitized(edited);apply_core_towers();save_settings()

func resize_core_waves(count: int):
	count=clampi(count,1,CoreBalance.MAX_WAVES)
	while core_balance.waves.size()<count:core_balance.waves.append(CoreBalance.default_wave(core_balance.waves.size()))
	core_balance.waves.resize(count);save_settings()

func update_core_wave(index: int,type: int,count: int):
	if index<0 or index>=core_balance.waves.size() or type<0 or type>=CoreBalance.TYPES.size():return
	core_balance.waves[index][type]=clampi(count,0,CoreBalance.MAX_ENEMIES);save_settings()

func reset_core_balance():
	core_balance=CoreBalance.defaults();apply_core_towers();save_settings()

func apply_core_towers():pass

func balance_value(id: int,key: String)->float:
	return CharacterBalance.value(tuning,character_tuning,id,key)

func hero_tuning(key: String)->float:
	return balance_value(player.character_id if is_instance_valid(player) else 1,key)

func update_character_tuning(id: int,key: String,value):
	var accepted=CharacterBalance.sanitized({key:value},id)
	if accepted.is_empty():return
	var profile=CharacterBalance.key_for(id)
	if profile.is_empty():return
	if not character_tuning.has(profile):character_tuning[profile]={}
	character_tuning[profile].merge(accepted,true)
	if is_instance_valid(player) and player.character_id==id:
		player.refresh_max_health()
		player.model.scale=Vector3.ONE*balance_value(id,"model_scale")
	save_settings()

func reset_character_tuning(id: int):
	character_tuning.erase(CharacterBalance.key_for(id))
	if is_instance_valid(player) and player.character_id==id:
		player.refresh_max_health()
		player.model.scale=Vector3.ONE*balance_value(id,"model_scale")
	save_settings()

func load_settings():
	if is_instance_valid(player) and Hero.RogueRoster.is_crossgate_fighter(player.character_id):cancel_skin_loadout(player.character_id)
	var c=ConfigFile.new()
	settings=DEFAULT_SETTINGS.duplicate()
	character_tuning={}
	core_balance=CoreBalance.defaults()
	if c.load(settings_path)==OK:
		for k in settings:
			var stored_key="forest_skill_level_up_cards" if k=="forest_level_up_cards" else k
			settings[k]=c.get_value("settings",stored_key,DEFAULT_SETTINGS[k])
		for k in tuning: tuning[k]=c.get_value("prototype",k,tuning[k])
		tuning=PrototypeTuning.sanitized(tuning)
		var profiles=c.get_value("character_balance","profiles",{})
		if profiles is Dictionary:character_tuning=CharacterBalance.load_profiles(profiles)
		core_balance=CoreBalance.from_saved(c.get_value("core_balance","values",{}))
	# Debug freeze belongs to this session, never the next playable launch.
	tuning.freeze_ai=false
	settings.skill_balance=SkillBalance.sanitized(settings.skill_balance)
	settings.chest_nutrition=preload("res://scripts/forest/chest_food.gd").sanitized(settings.chest_nutrition)
	settings.chest_swords=preload("res://scripts/forest/equipment.gd").sanitized_swords(settings.chest_swords)
	settings.accessory_drops=preload("res://scripts/forest/equipment.gd").sanitized_accessory_drops(settings.accessory_drops)
	settings.sword_upgrades=preload("res://scripts/forest/equipment.gd").sanitized_sword_upgrades(settings.sword_upgrades,settings.chest_swords)
	settings.cosmetic_loadouts=preload("res://scripts/forest/equipment.gd").migrated_cosmetics(settings.cosmetic_loadouts,settings.gear_loadouts)
	settings.weapon_slot_unlocks=preload("res://scripts/forest/equipment.gd").sanitized_unlocks(settings.weapon_slot_unlocks)
	settings.gear_loadouts=preload("res://scripts/forest/equipment.gd").migrated_gear(settings.gear_loadouts,settings)
	settings.skill_item_loadouts=preload("res://scripts/forest/equipment.gd").sanitized(settings.skill_item_loadouts,"skill")
	settings.goemon_skin=HeroSkins.valid_id(settings.goemon_skin)
	settings.kaz_skin=KazSkins.valid_id(settings.kaz_skin)
	var roster=Hero.RogueRoster
	# Keep the two reassigned Gen skins' saved choices without replacing newer edits.
	for setting in ["skin_equipment","spell_loadouts"]:
		if not settings[setting] is Dictionary:continue
		var entries:Dictionary=settings[setting].duplicate(true)
		for skin in roster.FourCastSkins.BAU_HIDDEN:
			var old_key="52:%d"%skin;var new_key="54:%d"%skin
			if not entries.has(new_key) and entries.get(old_key) is Dictionary:
				entries[new_key]=entries[old_key].duplicate(true)
		settings[setting]=entries
	var equipment={}
	if settings.skin_equipment is Dictionary:
		for key in settings.skin_equipment:
			var entry:Variant=settings.skin_equipment[key]
			if not roster.valid_loadout_key(key) or not entry is Dictionary:continue
			var clean={}
			if entry.get("weapon") is int and entry.weapon>=0 and entry.weapon<=2:clean.weapon=entry.weapon
			if entry.get("primary_kunai") is bool:clean.primary_kunai=entry.primary_kunai
			if not clean.is_empty():equipment[str(key)]=clean
	settings.skin_equipment=equipment
	for character in roster.CROSSGATE:
		if not roster.has_variant_skins(character):continue
		var setting:String=roster.CROSSGATE[character].skin_setting
		settings[setting]=roster.valid_skin(character,settings.get(setting))
		if is_instance_valid(player) and player.character_models.has(character):
			player.character_models[character].set_variant_skin(settings[setting])
	for weapon in [false,true]:
		var skins=Hero.RogueRoster.ShinSkins
		var setting=skins.setting(weapon)
		settings[setting]=skins.valid_id(weapon,settings[setting])
		var character=Hero.RogueRoster.SHIN_SPECIAL_ID if weapon else Hero.RogueRoster.SHIN_ID
		if is_instance_valid(player) and player.character_models.has(character):player.character_models[character].set_shin_skin(settings[setting])
	for character in [roster.MAZE_ID,roster.SAIZO_ID]:
		var setting:String=roster.CROSSGATE[character].primary_setting
		settings[setting]=settings[setting] is bool and settings[setting]
	settings.forest_camera_distance=ViewPreferences.bounded(settings.forest_camera_distance,ViewPreferences.CAMERA_DEFAULT,ViewPreferences.CAMERA_MIN,ViewPreferences.CAMERA_MAX)
	settings.forest_camera_angle=ViewPreferences.bounded(settings.forest_camera_angle,ViewPreferences.CAMERA_ANGLE_DEFAULT,ViewPreferences.CAMERA_ANGLE_MIN,ViewPreferences.CAMERA_ANGLE_MAX)
	settings.forest_hud_scale=ViewPreferences.bounded(settings.forest_hud_scale,ViewPreferences.HUD_DEFAULT,ViewPreferences.HUD_MIN,ViewPreferences.HUD_MAX)
	settings.forest_character_screen_offset=ViewPreferences.bounded(settings.forest_character_screen_offset,ViewPreferences.CHARACTER_OFFSET_DEFAULT,ViewPreferences.CHARACTER_OFFSET_MIN,ViewPreferences.CHARACTER_OFFSET_MAX)
	settings.forest_show_crosshair=settings.forest_show_crosshair if settings.forest_show_crosshair is bool else true
	settings.forest_level_up_cards=settings.forest_level_up_cards if settings.forest_level_up_cards is bool else true
	settings.forest_pet_loadout=preload("res://scripts/forest/pet_catalog.gd").sanitized(settings.forest_pet_loadout)
	if settings.forest_pet_skills is Dictionary:
		for key in settings.forest_pet_skills:
			var slots=settings.forest_pet_skills[key]
			if slots is Array and slots.any(func(id):return id is String and id.begins_with("pet/")):
				if not settings.explorer_quests is Dictionary:settings.explorer_quests={}
				else:settings.explorer_quests=settings.explorer_quests.duplicate(true)
				var retired=settings.explorer_quests.get("retired_pet_skills",{})
				if not retired is Dictionary:retired={}
				retired[key]=slots.duplicate();settings.explorer_quests["retired_pet_skills"]=retired
	settings.forest_pet_skills=preload("res://scripts/forest/pet_catalog.gd").sanitized_skills(settings.forest_pet_skills)
	settings.forest_pet_balance=preload("res://scripts/forest/pet_balance.gd").sanitize(settings.forest_pet_balance)
	settings.forest_pet_names=preload("res://scripts/forest/pet_catalog.gd").sanitized_names(settings.forest_pet_names)
	settings.disable_character_cooldowns=settings.disable_character_cooldowns if settings.disable_character_cooldowns is bool else false
	if is_instance_valid(player):player.character_models[1].apply_skin(settings.goemon_skin)
	if is_instance_valid(player) and player.character_models.has(34):player.character_models[34].set_kaz_skin(settings.kaz_skin)
	if is_instance_valid(player):
		for character in roster.CROSSGATE:apply_skin_loadout(character)
		var selected=roster.skin_character(player.character_id,settings)
		if selected!=player.character_id:
			player.select_character(selected)
			if has_method("begin_forest"):get_tree().set_meta("forest_fighter",selected)
	AudioServer.set_bus_volume_db(0,linear_to_db(settings.volume))
	apply_music_setting()
	if settings.fullscreen: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	apply_quality.call_deferred()

func save_settings()->Error:
	var c=ConfigFile.new()
	if FileAccess.file_exists(settings_path):
		var loaded=c.load(settings_path)
		if loaded!=OK:return loaded
	for k in settings:
		var stored_key="forest_skill_level_up_cards" if k=="forest_level_up_cards" else k
		c.set_value("settings",stored_key,settings[k])
	for k in tuning: c.set_value("prototype",k,false if k=="freeze_ai" else tuning[k])
	c.set_value("character_balance","profiles",character_tuning)
	c.set_value("core_balance","values",core_balance)
	var temporary=settings_path+".tmp"
	var result=c.save(temporary)
	if result!=OK:return result
	result=DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),ProjectSettings.globalize_path(settings_path))
	if result!=OK:DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
	return result

func apply_quality():
	var combat_fx=get_node_or_null("RogueSharedClassEffects")
	if combat_fx:combat_fx.apply_quality(settings.quality)
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if settings.quality==0 else (Viewport.MSAA_2X if settings.quality==1 else Viewport.MSAA_4X)
	if is_instance_valid(world):
		for n in world.get_children():
			if n is DirectionalLight3D: n.shadow_enabled=settings.quality>0
			if n is WorldEnvironment:
				n.environment.ssao_enabled=settings.quality>0
				n.environment.glow_enabled=settings.quality>0
		var spirit=world.get_node_or_null("SpiritFortressEffects")
		if spirit:spirit.apply_quality(settings.quality)

func toast(words: String):
	hud.toast_text=words
	hud.toast_time=3.8

func boss_intro():
	boss_active=true
	hud.banner=BOSS_NAMES[area_index].to_upper()+" · AREA GUARDIAN"
	hud.banner_time=3.5
	toast(["Evade the red tell, then counter.","Hisui throws crystal fans. Close in or use gold coins.","Hanami sends ground waves. Double jump over them.","Akagane mixes dash slashes, crystal fans and ground waves."][area_index])

func victory():
	if SURVIVAL_MODE:return
	area_cleared[area_index]=true
	won=area_cleared.size()==AREA_NAMES.size()
	boss_active=false
	hud.banner="ALL FOUR SEALS RESTORED" if won else BOSS_NAMES[area_index].to_upper()+" DEFEATED"
	hud.banner_time=6
	toast("Expedition complete · Return through any door to explore" if won else ("Guardian defeated · Doors remain open; F to travel" if area_index<3 else "Return through the entrance to finish remaining guardians"))
	player.refresh_max_health()
	player.hp=player.max_hp
	for gate in gates: gate.refresh()
	sound("spark")

func survival_victory():
	if won or player.hp<=0:return
	won=true
	encounters.active=false
	player.cancel_charge()
	player.end_surge()
	paused=true
	get_tree().paused=true
	Engine.time_scale=1
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var root=menu_base()
	label_at(root,"SANCTUARY SURVIVED",Vector2(92,230),42)
	label_at(root,"10:00 survived · %d waves · %d enemies defeated" % [encounters.wave,kills],Vector2(96,296),20,Color("e6cf97"))
	button_at(root,"Play again",Vector2(96,380),start_game).grab_focus()
	button_at(root,"Main menu",Vector2(96,449),show_main_menu)
	sound("spark")

func defense_victory():
	if won or (player.hp<=0 and not is_fire_siege()) or encounters.base_hp<=0:return
	if is_instance_valid(kennel):kennel.reset()
	if is_instance_valid(barracks):barracks.reset()
	won=true;encounters.active=false
	if is_fire_siege():
		encounters.runtime.revive_left=0;clear_siege_projectiles()
	player.cancel_charge();player.end_surge()
	paused=true;get_tree().paused=true;Engine.time_scale=1
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var root=menu_base()
	label_at(root,"ALL TEN WAVES DEFEATED",Vector2(92,230),42)
	label_at(root,"%d defeated · %d breached · Shrine %d / %d" % [encounters.run_kills,encounters.run_breaches,encounters.base_hp,encounters.base_max_hp],Vector2(96,296),20,Color("e6cf97"))
	label_at(root,("%s cleared · %.2f gold · Final wave reward +100 paid" % ["Hard" if encounters.hard_mode else "Beta",encounters.money]) if is_fire_siege() else ("%s cleared · %d upgrade cards chosen" % ["Hard mode" if encounters.hard_mode else "Beta",encounters.card_history.size()]) if encounters.tactics_enabled else "Fire Siege complete. Try another defense setup.",Vector2(96,336),18)
	button_at(root,"Restart Fire Siege",Vector2(96,400),restart_area,350).grab_focus()
	button_at(root,"Main menu",Vector2(96,469),show_main_menu,350)
	sound("spark")

func defeat():
	if is_fire_siege() and encounters.base_hp>0 and playing and not won:
		encounters.hero_died()
		return
	if is_fire_siege():
		encounters.phase="defeat";encounters.runtime.revive_left=0
		encounters.interrupt_inputs();encounters.retire_wave_effects()
		clear_siege_projectiles()
	if is_instance_valid(kennel):kennel.reset()
	if is_instance_valid(barracks):barracks.reset()
	player.quick_attacks.stop_coins()
	player.attack_chain.reset()
	encounters.active=false
	player.cancel_charge()
	paused=true
	get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var root=menu_base()
	label_at(root,"THE SHRINE HAS FALLEN" if tower_defense_mode and encounters.base_hp<=0 else "A SPARK NEVER FADES",Vector2(92,230),42)
	var result="Wave %d · %d defeated · %d gold remaining" % [encounters.wave,kills,encounters.money] if tower_defense_mode else ("Island %d / %d · Level %d · %d defeated" % [encounters.current_island+1,world.sky_islands.COUNT,player.progression.level,kills] if descent_mode else "Survived %s · Wave %d · %d defeated" % [encounters.clock_text(encounters.elapsed),encounters.wave,kills])
	label_at(root,result,Vector2(96,296),20,Color("e6cf97"))
	button_at(root,"Try again",Vector2(96,380),restart_area).grab_focus()
	button_at(root,"Main menu",Vector2(96,449),show_main_menu)

func _process(delta):
	if is_instance_valid(native_ink_feedback):native_ink_feedback.tick(delta)
	if transitioning: return
	if not playing:
		if is_instance_valid(player.model): player.model.animate(delta,0,true,0,0,false,0,false)
		return
	if paused: return
	portal_hint=""
	if tower_defense_mode:portal_hint=encounters.interaction_prompt()
	for gate in gates:
		if player.position.distance_to(gate.position)<AreaGate.INTERACTION_RADIUS: portal_hint=gate.prompt()
	hit_stop=maxf(0,hit_stop-delta) # Compatibility/debug meter; no global time dilation.
	chain_timer-=delta
	if chain_timer<=0: chain=0
	for key in world.landmarks:
		var p=world.landmarks[key]
		if absf(player.position.y-world.height_at(p.x,p.z))<8 and Vector2(player.position.x-p.x,player.position.z-p.z).length()<12 and not zone_seen.has(key):
			zone_seen[key]=true
			hud.banner=key
			hud.banner_time=3.5
			if key=="TIDEFALL TEMPLE":
				checkpoint=Vector3(-10,world.height_at(-10,-23)+0.5,-23)
				player.hp=minf(player.max_hp,player.hp+30)
				toast("Temple sanctuary reached · Vitality restored")
	for mote in world.motes:
		if is_instance_valid(mote) and mote.visible and player.position.distance_to(mote.position)<1.8:
			burst(mote.position,Color("ffe59c"),6)
			mote.hide()
			sparks+=1
			player.hp=minf(player.max_hp,player.hp+2)
			sound("spark",0.65)

func burst(p: Vector3,color: Color,count: int,scale_factor: float=1.0):
	var frame=Engine.get_physics_frames()
	if burst_feedback_frame!=frame:
		burst_feedback_frame=frame;burst_sparks_this_frame=0
	var quality=clampi(int(settings.quality),0,2)
	var admitted=mini(count,mini([12,24,36][quality]-burst_sparks_this_frame,[48,96,144][quality]-burst_sparks_live))
	if admitted<=0:return
	burst_sparks_this_frame+=admitted
	for i in range(admitted):
		var n=Geo.sphere(self,p+Vector3(randf_range(-0.2,0.2),0.15,randf_range(-0.2,0.2)),Vector3.ONE*randf_range(0.07,0.15)*scale_factor,Geo.mat(color.to_html(),0,0.2))
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		burst_sparks_live+=1
		n.tree_exited.connect(func():burst_sparks_live-=1,CONNECT_ONE_SHOT)
		var tween=create_tween().set_parallel(true)
		tween.tween_property(n,"position",p+Vector3(randf_range(-1.5,1.5),randf_range(0.3,1.8),randf_range(-1.5,1.5))*scale_factor,0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(n,"scale",Vector3.ONE*0.005,0.42)
		tween.chain().tween_callback(n.queue_free)

func wind(p: Vector3,dir: Vector3):
	var n=Geo.beam(self,p-dir*0.5,p+dir*1.8,0.018,Geo.mat("d2f1e6",0,0.3))
	var t=create_tween().set_parallel(true)
	t.tween_property(n,"scale",Vector3.ONE*0.01,0.24)
	t.chain().tween_callback(n.queue_free)

func slash(p: Vector3,dir: Vector3,heavy: bool,combo: int,color: Color=Color("ffdf83"),size_multiplier: float=1.0,plane: float=9.0):
	if camera_combat():
		_native_feedback().slash(p,dir,heavy,combo,color,size_multiplier,plane)
		return
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radius=(3.1 if heavy else 2.3)*size_multiplier
	for i in range(20):
		var a=-1.55+i*3.1/20
		var b=-1.55+(i+1)*3.1/20
		for v in [Vector3(sin(a)*radius,0,-cos(a)*radius),Vector3(sin(a)*(radius-0.22),0,-cos(a)*(radius-0.22)),Vector3(sin(b)*radius,0,-cos(b)*radius),Vector3(sin(b)*radius,0,-cos(b)*radius),Vector3(sin(a)*(radius-0.22),0,-cos(a)*(radius-0.22)),Vector3(sin(b)*(radius-0.22),0,-cos(b)*(radius-0.22))]: st.add_vertex(v)
	st.generate_normals()
	var m=Geo.mat(color.to_html(),0,0.7)
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var n=Geo.mesh(self,st.commit(),p,m)
	n.rotation.y=atan2(-dir.x,-dir.z)
	n.rotation.z=(0.25 if combo%2 else -0.25) if plane==9.0 else plane
	var t=create_tween().set_parallel(true)
	t.tween_property(n,"scale",Vector3.ONE*1.17,0.17)
	t.tween_property(n,"rotation:y",n.rotation.y+(0.8 if combo%2 else -0.8),0.17)
	t.chain().tween_callback(n.queue_free)

func damage_number(p: Vector3,amount: int,heavy: bool,critical: bool=false):
	# Crowd damage remains per target. Only the expensive text/tween feedback
	# is sampled, with both a contact-frame and a live-label budget.
	var frame=Engine.get_physics_frames()
	if damage_number_frame!=frame:
		damage_number_frame=frame;damage_numbers_this_frame=0
	var quality=clampi(int(settings.quality),0,2)
	if damage_numbers_this_frame>=[3,8,12][quality] or damage_numbers_live>=[16,32,48][quality]:return
	damage_numbers_this_frame+=1;damage_numbers_live+=1
	var label=Label3D.new()
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.tree_exited.connect(func():damage_numbers_live-=1,CONNECT_ONE_SHOT)
	label.font=preload("res://assets/characters/crossgate/hit_feedback/damage.fnt")
	label.outline_size=0
	label.text=str(amount)
	label.font_size=52 if critical else (48 if heavy else 36)
	label.pixel_size=0.013
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test=true
	label.position=p
	add_child(label)
	var t=create_tween().set_parallel(true)
	t.tween_property(label,"position",p+Vector3(randf_range(-0.3,0.3),1.4,0),0.65)
	t.tween_property(label,"modulate:a",0.0,0.65)
	t.chain().tween_callback(label.queue_free)

func visual_test():
	await get_tree().create_timer(3).timeout
	get_viewport().get_texture().get_image().save_png("res://tests/menu.png")
	start_game()
	await get_tree().create_timer(3).timeout
	get_viewport().get_texture().get_image().save_png("res://tests/gameplay.png")
	print("VISUAL_CAPTURE_COMPLETE FPS=",Engine.get_frames_per_second()," draw_calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if "--capture-only" in OS.get_cmdline_user_args(): get_tree().quit()

func run_smoke_test():
	tuning=PrototypeTuning.DEFAULTS.duplicate()
	await get_tree().process_frame
	start_game()
	player.smoke_mode=true
	await get_tree().create_timer(0.7).timeout
	var start=player.position
	player.smoke_move=Vector2(0,-1)
	await get_tree().create_timer(1).timeout
	player.smoke_move=Vector2.ZERO
	print("MOVEMENT ",start," -> ",player.position," velocity ",player.velocity," floor ",player.is_on_floor())
	assert(player.position.distance_to(start)>6,"Movement failed")
	send_action("jump")
	var y=player.position.y
	await get_tree().create_timer(0.25).timeout
	assert(player.position.y>y+1,"Jump failed")
	await get_tree().create_timer(1).timeout
	var target=enemies[0]
	player.position=target.position+Vector3(0,0,2.0)
	player.facing=Vector3.FORWARD
	player.invuln=10
	target.hp=500
	target.max_hp=500
	send_action("light_attack")
	await get_tree().create_timer(1.6).timeout
	assert(target.hp<target.max_hp,"Light attack failed")
	player.position=target.position+Vector3(0,0,2.0)
	var hp_before_heavy=target.hp
	send_action("heavy_attack")
	await get_tree().create_timer(1).timeout
	assert(target.hp==hp_before_heavy-48,"Heavy attack failed")
	target.take_hit(500,Vector3.FORWARD,true)
	send_action("pause")
	await get_tree().process_frame
	assert(get_tree().paused,"Pause failed")
	send_action("pause")
	await get_tree().process_frame
	assert(not get_tree().paused,"Resume failed")
	player.position=Vector3(-44,world.height_at(-44,-5)+0.2,-5)
	camera_rig.reset_follow()
	await get_tree().create_timer(0.5).timeout
	assert(camera_rig.current_distance<camera_rig.distance,"Camera cave collision failed")
	player.invuln=100
	player.position=Vector3(10,world.height_at(10,-8)+0.2,-8)
	player.velocity=Vector3.ZERO
	player.model.charge_requested=false
	player.model.charge_release=-1.0
	player.model.charge_pose_weight=0
	player.model.locomotion.reset()
	player.smoke_move=Vector2(1,0)
	await get_tree().create_timer(3.2).timeout
	player.smoke_move=Vector2.ZERO
	print("BRIDGE END ",player.position)
	assert(player.position.x>38,"Bridge traversal failed")
	player.position=Vector3(-8,world.height_at(-8,-21)+0.2,-21)
	player.velocity=Vector3.ZERO
	player.model.charge_requested=false
	player.model.charge_release=-1.0
	player.model.charge_pose_weight=0
	player.model.locomotion.reset()
	player.smoke_move=Vector2(0,-1)
	await get_tree().create_timer(2.0).timeout
	player.smoke_move=Vector2.ZERO
	print("TEMPLE END ",player.position)
	assert(player.position.z<-34,"Temple entry failed")
	var before=player.model.equipped
	send_action("equip")
	await get_tree().process_frame
	assert(player.model.equipped==before,"E must retain the equipped weapon")
	boss_enemy.take_hit(600,Vector3.FORWARD,true)
	assert(area_cleared.get(0,false),"Boss victory failed")
	player.dodge_time=0.25
	start_game()
	assert(player.dodge_time==0 and player.hp==100 and kills==0,"Restart reset failed")
	show_main_menu()
	assert(not playing and not get_tree().paused,"Main menu failed")
	print("SMOKE_TEST_PASS: movement, jump, light attack, heavy knockback, pause, resume, cave camera collision, boss victory, main menu, bridge crossing, temple entry, E retains weapon, actual input events, complete restart reset")
	quit_clean()

func _exit_tree():
	if is_instance_valid(music):
		music.stop()
		music.stream=null
	for voice in voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream=null
	sounds.clear()
	Geo.mats.clear()
	SkySmoke.meshes.clear()
	ChainPipeVisual.meshes.clear()
	EdoFireExplosion.fire_meshes.clear()
	GameAssets.scenes.clear()

func quit_clean():
	sound_library.cancel()
	music.stop()
	for voice in voices: voice.stop()
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()

func send_action(action: String):
	var ev=InputEventAction.new()
	ev.action=action
	ev.pressed=true
	Input.parse_input_event(ev)
	var release=InputEventAction.new()
	release.action=action
	release.pressed=false
	Input.parse_input_event(release)

func is_fire_siege()->bool:
	return tower_defense_mode and is_instance_valid(encounters) and encounters.get("redesign_mode")==true

func siege_building()->bool:
	return is_fire_siege() and encounters.build_candidate()>=0

func clear_siege_projectiles():
	player.reset_auto_attack()
	player.cancel_charge()
	player.quick_attacks.stop_coins()
	player.end_surge()
	player.sky_strike.cancel()
	player.forward_dash.cancel()
	for group in ["projectiles","boss_waves","edo_explosions","combo_energy"]:
		for projectile in get_tree().get_nodes_in_group(group):
			projectile.set_process(false);projectile.set_physics_process(false);projectile.queue_free()

func camera_combat()->bool:
	return tower_defense_mode and rogue_roster_mode and not rogue_battle_mode

func attack_direction()->Vector3:
	var locked=player.auto_aim_target()
	if locked:
		var offset=locked.global_position-player.global_position;offset.y=0
		if offset.length_squared()>.01:return offset.normalized()
	if rogue_battle_mode and is_instance_valid(rogue_view):
		rogue_view.update_aim()
		return rogue_view.aim_direction()
	return Vector3.FORWARD.rotated(Vector3.UP,camera_rig.yaw)

func crosshair_aim_enabled()->bool:
	return camera_combat() and (OS.has_feature("crosshair_aim") or bool(ProjectSettings.get_setting("goemon/experimental_crosshair",false)))

func crosshair_screen_position()->Vector2:
	return get_viewport().get_visible_rect().size*.5

func crosshair_target(max_distance: float=120.0)->Vector3:
	var locked=player.auto_aim_target()
	if locked:return AttackChain.aim_point(locked)
	return crosshair_ray_hit(max_distance).position

func crosshair_ray_hit(max_distance: float=120.0)->Dictionary:
	var camera: Camera3D=camera_rig.camera
	var center: Vector2=crosshair_screen_position()
	var direction: Vector3=camera.project_ray_normal(center)
	var origin=crosshair_ray_start(camera.project_ray_origin(center),direction)
	var query=PhysicsRayQueryParameters3D.create(origin,origin+direction*max_distance,1|4)
	var excluded: Array[RID]=[player.get_rid()]
	query.exclude=excluded
	var space=camera.get_world_3d().direct_space_state
	var hit: Dictionary=space.intersect_ray(query)
	if has_method("forest_enemy_visible"):
		# Only hidden bodies intersecting this ray can change its result.
		# Recast from the same origin so cover and exact hit positions are retained.
		while not hit.is_empty() and hit.collider is Ninja and enemies.has(hit.collider) and not call("forest_enemy_visible",hit.collider):
			excluded.append(hit.rid);query.exclude=excluded
			hit=space.intersect_ray(query)
	if hit.is_empty():hit.position=origin+direction*max_distance
	return hit

func crosshair_ray_start(origin:Vector3,direction:Vector3)->Vector3:
	if not has_method("forest_enemy_visible"):return origin
	# A pillar behind the hero must never reverse a forward attack.
	var focus=player.global_position+Vector3.UP*1.1*player.growth_multiplier()
	return origin+direction*maxf(0,(focus-origin).dot(direction))

func projectile_direction(origin: Vector3)->Vector3:
	var locked=player.auto_aim_target(origin)
	if locked:return (AttackChain.aim_point(locked)-origin).normalized()
	if crosshair_aim_enabled():
		var offset: Vector3=crosshair_target()-origin
		var forward: Vector3=-camera_rig.camera.global_basis.z
		return offset.normalized() if offset.length_squared()>.01 and offset.dot(forward)>0 else forward
	if rogue_battle_mode and is_instance_valid(rogue_view):
		var offset: Vector3=rogue_view.aim+Vector3.UP*1.1-origin
		if offset.length_squared()>.01:return offset.normalized()
	return attack_direction()

func throw_coin(heavy: bool,charged: bool=false,power: float=1.0,ticket: Dictionary={},automatic: bool=false,caster:Hero=null):
	var actor=player if caster==null else caster
	# Background volleys own separate casts without replacing a melee ticket.
	if automatic:
		if ticket.is_empty():ticket=actor.attack_chain.make_ticket("coin")
		if not ticket.has("move_audio"):ticket["move_audio"]=move_audio.begin(actor,"coin","giant_toss" if charged else ("coin_heavy" if heavy else "coin"))
	if ticket.is_empty():ticket=actor.attack_ticket if not actor.attack_ticket.is_empty() else actor.attack_chain.active_ticket
	var from=actor.global_position+Vector3.UP*1.25*actor.growth_multiplier()
	var direction=actor.combat_attack_direction() if actor.ai_controlled else projectile_direction(from)
	var primary_range = actor.BASIC_ATTACK_RANGE_MULTIPLIER if not heavy and not charged else 1.0
	# Key 2 always selects the closest unobstructed enemy actually in the camera.
	var target=null if actor.ai_controlled else actor.auto_aim_target(from) if actor.auto_attack_enabled else (AttackChain.screen_target(actor,from,actor.combat_tuning("coin_speed")*2.0*primary_range*actor.growth_multiplier()-.5) if automatic or actor.soft_target or actor.growth_multiplier()>1.01 or (actor.quick_attacks.active and actor.quick_attacks.action==2) else null)
	if target and (automatic or (not rogue_battle_mode and not camera_combat())):direction=(AttackChain.aim_point(target)-from).normalized()
	if not automatic:
		actor.facing=Vector3(direction.x,0,direction.z).normalized()
		actor.hold_combat_aim()
	if automatic:
		var coin=spawn_gold_coin(from+direction*.48,direction,heavy,charged,power,false,0,ticket,false,actor.progression.coin_count(),actor)
		coin.lifetime*=primary_range
		if actor.scarf_equipped:spawn_gold_coin(from,direction.rotated(Vector3.UP,.12),false,false,1,false,0,ticket,false,1,actor)
	else:
		var count=1 if charged else int(actor.combat_tuning("split_count") if heavy else actor.combat_tuning("coin_count"))
		for i in range(count):
			var angle=(i-(count-1)*.5)*(.16 if heavy else .07)
			var coin=spawn_gold_coin(from+direction*.48,direction.rotated(Vector3.UP,angle),heavy,charged,power,false,0,ticket,false,1,actor)
			coin.lifetime*=primary_range
	# Coins still confirm combo hits, but only melee may create a red bonus slash.
	if ticket.get("original_goemon_coin_entry",false) and int(ticket.get("move_audio",{}).get("character_id",0))==1:
		if charged and ticket.get("move_audio",{}).get("move_key","")=="coin_charged":sound("move_coin_charged_weapon",.7,false,ticket,1)
		move_audio.release(self,ticket)
	else:sound("giant_toss" if charged else "throw",0.4,false,ticket)

func prepare_coin_projectiles(caster:Hero=null):
	var actor=player if caster==null else caster
	var pool=preload("res://scripts/character_projectile_pool.gd").service(self)
	for volley in [false,true]:
		for original in [false,true]:
			var profile="coin/%s/false/false/%s/false"%[volley,original]
			pool.warm(actor,preload("res://scripts/coin_volley.gd") if volley else preload("res://scripts/gold_coin.gd"),profile,{"coin_count":99 if volley else 1,"metadata":{"original_goemon_coin":original}},8)
	pool.warm(actor,preload("res://scripts/gold_coin.gd"),"coin/false/false/false/true/true",{"metadata":{"original_goemon_coin":true,"original_goemon_charged_coin":true}},8)

func spawn_gold_coin(origin: Vector3,direction: Vector3,heavy: bool=false,charged: bool=false,power: float=1.0,energy: bool=false,tilt: float=0.0,ticket: Dictionary={},cross: bool=false,count: int=1,caster:Hero=null)->GoldCoin:
	var actor=player if caster==null else caster
	var script=preload("res://scripts/coin_volley.gd") if count>1 else preload("res://scripts/gold_coin.gd")
	var coin={"metadata":{}}
	coin.coin_count=count
	coin.game=self;coin.combo_energy=energy;coin.slash_tilt=tilt
	coin.attack_ticket=actor.attack_chain.active_ticket if ticket.is_empty() else ticket
	coin.metadata.original_goemon_coin=not energy and int(coin.attack_ticket.get("move_audio",{}).get("character_id",actor.character_id))==1
	coin.cross_slash=cross
	coin.heavy=heavy or charged
	coin.piercing=charged
	coin.damage=(actor.combat_tuning("charged_damage")*power if charged else actor.combat_tuning("coin_damage")*(1.2 if heavy else 1.0))*actor.damage_multiplier()
	var size_bonus=HeroModel.WeaponProportions.SCALE*(actor.combat_tuning("surge_coin_size") if actor.surge_left>0 else 1.0)
	coin.hit_radius=(actor.combat_tuning("charged_radius")*(0.6+power*0.4) if charged else 0.3)*size_bonus*actor.pickup_multiplier("range")*actor.growth_multiplier()
	coin.visual_size=(coin.hit_radius/0.45 if charged else (1.3 if heavy else 1.0)*size_bonus)
	if charged and coin.metadata.original_goemon_coin and coin.attack_ticket.get("move_audio",{}).get("move_key","")=="coin_charged":
		coin.metadata.original_goemon_charged_coin=true
		coin.piercing=false
		coin.hit_radius=.3*HeroModel.WeaponProportions.SCALE*actor.pickup_multiplier("range")*actor.growth_multiplier()
		coin.visual_size=HeroModel.WeaponProportions.SCALE
		coin.original_impact_scale=actor.model.source_scale*coin.visual_size*actor.growth_multiplier()
	coin.position=origin
	coin.velocity=direction*actor.combat_tuning("coin_speed")*(actor.combat_tuning("surge_coin_speed") if actor.surge_left>0 else 1.0)*actor.attack_speed_multiplier()
	coin.lifetime=2.0*actor.growth_multiplier()/actor.attack_speed_multiplier()
	var profile="coin/%s/%s/%s/%s/%s"%[count>1,energy,cross,coin.metadata.original_goemon_coin,coin.metadata.get("original_goemon_charged_coin",false)]
	return preload("res://scripts/character_projectile_pool.gd").service(self).launch(actor,script,profile,coin) as GoldCoin

func throw_robe_coins(heading: Vector3,radial: bool=false,spread: bool=false,caster:Hero=null):
	var actor=player if caster==null else caster
	var direction=Vector3(heading.x,0,heading.z).normalized()
	if direction.is_zero_approx():direction=Vector3.FORWARD
	var from=actor.global_position+Vector3.UP*1.25*actor.growth_multiplier()
	# One release per contact: every combo stage gets a coin, a spin gets a full ring.
	# Offset the extra ranged coin so it is visible alongside the normal toss.
	for i in range(16 if radial else 1):
		var ray=direction.rotated(Vector3.UP,TAU*i/16.0 if radial else (.12 if spread else 0.0))
		spawn_gold_coin(from,ray,false,false,1.0,false,0,{},false,1,actor)
	if not spread:sound("throw",.4)

func spin_slash(p: Vector3,radius: float):
	for i in range(3):
		var ring=Geo.torus(self,p+Vector3.UP*(i-1)*0.16,radius-0.12,radius,Geo.mat("ffe399",0.1,0.8))
		ring.rotation.z=(i-1)*0.1
		var tween=create_tween().set_parallel(true)
		tween.tween_property(ring,"scale",Vector3.ONE*1.08,0.22)
		tween.tween_property(ring,"position:y",p.y+0.35,0.22)
		tween.chain().tween_callback(ring.queue_free)

func spawn_gates():
	gates.clear()
	if tower_defense_mode:return
	if SURVIVAL_MODE:
		WorldExpansion.walls(world,Geo.mat("69816a"))
		return
	if area_index>0:
		add_gate(world.entrance_point,area_index-1,false)
	if area_index<AREA_NAMES.size()-1:
		var exit=Vector3(-44,world.height_at(-44,11),11) if area_index==0 else world.exit_point
		add_gate(exit,area_index+1,true)
	if area_index==0:
		WorldExpansion.walls(world,Geo.mat("69816a"))

func add_gate(p: Vector3,destination: int,forward: bool):
	if SURVIVAL_MODE:return
	var gate=AreaGate.new()
	gate.game=self
	gate.position=p
	gate.destination=destination
	gate.forward_gate=forward
	world.add_child(gate)
	gates.append(gate)

func use_nearby_gate():
	for gate in gates:
		if player.position.distance_to(gate.position)<AreaGate.INTERACTION_RADIUS:
			if gate.unlocked: travel_to(gate.destination)
			else: toast(gate.prompt())
			return

func remember_area():
	var saved=area_states.get(area_index,{"enemies":{},"collected":[]})
	for enemy in enemies:
		if is_instance_valid(enemy): saved.enemies[enemy.encounter_id]={"hp":enemy.hp,"position":enemy.position,"dead":enemy.dead}
	var collected=[]
	for i in range(world.motes.size()):
		if is_instance_valid(world.motes[i]) and not world.motes[i].visible: collected.append(i)
	saved.collected=collected
	area_states[area_index]=saved

func remember_defeat(enemy: Ninja):
	if SURVIVAL_MODE:return
	if not area_states.has(area_index): area_states[area_index]={"enemies":{},"collected":[]}
	area_states[area_index].enemies[enemy.encounter_id]={"hp":0,"position":enemy.position,"dead":true}

func rebuild_area(index: int):
	if is_instance_valid(kennel):kennel.reset()
	if is_instance_valid(barracks):barracks.reset()
	if SURVIVAL_MODE:index=0
	encounters.reset()
	for projectile in get_tree().get_nodes_in_group("projectiles"): projectile.queue_free()
	for effect in get_tree().get_nodes_in_group("boss_waves"): effect.queue_free()
	for pickup in get_tree().get_nodes_in_group("energy_pickups"):pickup.queue_free()
	for effect in get_tree().get_nodes_in_group("sky_smoke"):effect.queue_free()
	for effect in get_tree().get_nodes_in_group("edo_explosions"):effect.queue_free()
	for effect in get_tree().get_nodes_in_group("combo_energy"):effect.queue_free()
	for effect in get_tree().get_nodes_in_group("building_rubble"):effect.queue_free()
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	area_index=index
	boss_active=false
	world=load("res://scripts/map_builder_world.gd").new() if tower_defense_mode and not custom_map_data.is_empty() else (load("res://scripts/tower_defense_world.gd").new() if tower_defense_mode else (Sanctuary.new() if index==0 else ExpeditionArea.new()))
	if world.get("custom_map")==true:world.map_data=custom_map_data.duplicate(true)
	if tower_defense_mode:
		world.beta_mode=defense_beta;world.redesign_mode=is_fire_siege()
		world.expanded_mode=is_fire_siege() and world.get("custom_map")!=true
	world.descent_mode=descent_mode
	world.area_index=index
	world.generation_seed=run_seed+index*104729
	world.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	spawn_enemies()
	spawn_gates()
	pursuit.configure()
	var collected=area_states.get(index,{}).get("collected",[])
	for i in collected:
		if i<world.motes.size(): world.motes[i].hide()
	zone_seen.clear()
	apply_quality()

func reset_player_at(p: Vector3):
	player.timed_dodge.reset()
	if is_instance_valid(native_ink_feedback):native_ink_feedback.clear()
	player.attack_chain.reset()
	player.cancel_charge()
	checkpoint=p
	player.position=p
	player.velocity=Vector3.ZERO
	player.model.charge_requested=false
	player.model.charge_release=-1.0
	player.model.charge_pose_weight=0
	player.model.locomotion.reset()
	player.attack_left=0
	player.queued=false
	player.dodge_time=0
	player.dodge_cooldown=0
	player.impact_pause=0
	player.jump_windup=0
	player.heavy_buffer=0
	player.jump_buffer=0
	player.reset_wall_jump()
	player.jumps_used=0
	player.air_turn=0
	player.coyote=0
	player.invuln=1.0
	player.model.visible=true
	chain=0
	chain_timer=0
	hit_stop=0
	Engine.time_scale=1
	camera_rig.reset_follow()

func travel_to(index: int):
	if SURVIVAL_MODE:return
	if transitioning or index<0 or index>=AREA_NAMES.size(): return
	transitioning=true
	player.cancel_charge()
	Engine.time_scale=1
	var cover=ColorRect.new()
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.color=Color("0b202c")
	cover.modulate.a=0
	ui.add_child(cover)
	label_at(cover,"TRAVELLING TO "+AREA_NAMES[index],Vector2(390,390),28,Color("f1d390"))
	var fade=create_tween()
	fade.tween_property(cover,"modulate:a",1.0,0.18)
	await fade.finished
	remember_area()
	var old_index=area_index
	rebuild_area(index)
	var arrival=world.spawn_point
	if index<old_index:
		for gate in gates:
			if gate.destination==old_index:arrival=gate.position+Vector3(0,.2,7)
	reset_player_at(arrival)
	camera_rig.yaw=0 if index>old_index else PI
	player.facing=Vector3.FORWARD.rotated(Vector3.UP,camera_rig.yaw)
	player.model.rotation.y=camera_rig.yaw
	hud.banner=AREA_NAMES[index]
	hud.banner_time=4
	toast("Area %d / 4 · %s · Seed %d" % [index+1,BOSS_NAMES[index],run_seed])
	await get_tree().process_frame
	var reveal=create_tween()
	reveal.tween_property(cover,"modulate:a",0.0,0.25)
	await reveal.finished
	cover.queue_free()
	transitioning=false

func restart_area():
	if SURVIVAL_MODE:
		start_game(run_seed)
		return
	player.cancel_charge()
	player.end_surge()
	player.clear_powerups()
	if transitioning: return
	clear_menu()
	get_tree().paused=false
	paused=false
	playing=true
	won=false
	area_states.erase(area_index)
	area_cleared.erase(area_index)
	rebuild_area(area_index)
	player.refresh_max_health()
	player.hp=player.max_hp
	player.scale=Vector3.ONE
	reset_player_at(world.spawn_point if area_index>0 else Vector3(0,world.height_at(0,41)+0.3,41))
	camera_rig.yaw=0
	camera_rig.pitch=0.36
	player.facing=Vector3.FORWARD
	player.model.rotation.y=0
	kills=0
	sparks=0
	for state in area_states.values():
		for e in state.enemies.values():
			if e.dead: kills+=1
		sparks+=state.collected.size()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if rogue_battle_mode else Input.MOUSE_MODE_CAPTURED
	hud.banner=AREA_NAMES[area_index]
	hud.banner_time=3

func area_visual_test():
	start_game()
	player.smoke_mode=true
	player.invuln=0
	player.select_weapon(2)
	await get_tree().create_timer(1).timeout
	get_viewport().get_texture().get_image().save_png("res://tests/coins-hud.png")
	for index in range(1,4):
		area_cleared[index-1]=true
		await travel_to(index)
		player.invuln=0
		for enemy in enemies: enemy.set_physics_process(false)
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png("res://tests/area-%d.png" % index)
		print("AREA_VISUAL ",index," fps=",Engine.get_frames_per_second())
	quit_clean()


func show_lab():
	player.cancel_charge(true)
	paused=true
	get_tree().paused=true
	Engine.time_scale=1
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var root=menu_base()
	var lab=PrototypeLab.new()
	lab.game=self
	root.add_child(lab)

func update_tuning(key: String,value):
	tuning[key]=value
	tuning=PrototypeTuning.sanitized(tuning)
	player.refresh_max_health()
	player.hp=minf(player.hp,player.max_hp)
	save_settings()

func spawn_practice(dummy: bool)->int:
	var live=0
	for e in enemies:
		if is_instance_valid(e) and not e.dead and e.practice: live+=1
	var amount=mini(mini(int(tuning.spawn_count),80-live),enemy_spawn_capacity())
	var spawned=0
	for attempt in range(100):
		if spawned>=amount: break
		var angle=randf()*TAU
		var radius=randf_range(4,11)
		var pos=player.position+Vector3(sin(angle)*radius,0,cos(angle)*radius)
		if not world.playable_bounds.grow(-3).has_point(Vector2(pos.x,pos.z)):continue
		pos.y=world.height_at(pos.x,pos.z)+0.2
		if pos.y<0: continue
		var ray=PhysicsRayQueryParameters3D.create(player.position+Vector3.UP,pos+Vector3.UP,1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		var probe=PhysicsShapeQueryParameters3D.new()
		var shape=CapsuleShape3D.new()
		shape.radius=0.6
		shape.height=2.2
		probe.shape=shape
		probe.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*1.2)
		probe.collision_mask=7
		if not get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty(): continue
		var enemy=Ninja.new()
		enemy.game=self
		enemy.training_dummy=dummy
		enemy.practice=true
		enemy.variant=0 if dummy else lab_spawn_id%4
		enemy.encounter_id="lab_"+str(lab_spawn_id)
		lab_spawn_id+=1
		enemy.position=pos
		enemy.process_mode=Node.PROCESS_MODE_PAUSABLE
		add_child(enemy)
		enemies.append(enemy)
		spawned+=1
	return spawned

func clear_practice():
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.practice:
			enemies.erase(e)
			e.queue_free()

func combat_visual():
	start_game()
	tuning.freeze_ai=true
	player.activate_surge()
	camera_rig.distance=8
	camera_rig.yaw=PI
	await get_tree().create_timer(2).timeout
	get_viewport().get_texture().get_image().save_png("res://tests/golden-surge.png")
	show_lab()
	await get_tree().create_timer(1).timeout
	get_viewport().get_texture().get_image().save_png("res://tests/prototype-lab.png")
	quit_clean()

# Called only after confirmed damage, never on an animation timer or a miss.
func confirm_ally_impact(victim: Ninja,point: Vector3,direction: Vector3,strength: int,projectile: bool,source_character: int=0,spawn_visuals: bool=true,impact_sample: AudioStream=null,impact_cue:String="",impact_ticket:Dictionary={}):
	var skill_stop=preload("res://scripts/spells/skill_balance.gd").impact_stop(impact_ticket)
	var duration=[.035,.060,.095][clampi(strength,0,2)]
	if skill_stop>0:duration=skill_stop
	victim.impact_pause=maxf(victim.impact_pause,duration)
	impact_confirmed.emit(victim,strength,duration)
	# The held Ed beam owns its continuous source audio and native contact
	# visuals. Keep each victim's reaction without replaying a coin-hit voice.
	if impact_cue.is_empty() and source_character==14 and projectile and not spawn_visuals:return
	var kazi_melee=Hero.RogueRoster.crossgate_profile(source_character).get("strike","")=="cuts" and not projectile
	if spawn_visuals and (projectile or not _has_pooled_hit_feedback(victim)):
		if source_character==1:
			if not has_method("forest_point_visible") or call("forest_point_visible",point):
				preload("res://scripts/recovered_goemon_vfx.gd").hit(self,point,strength==2)
		elif kazi_melee and crowd!=null:crowd.army.presentation.hit_feedback(victim,point,1.0)
		else:impact_effect(point,direction,strength)
	var has_contact_sound=not impact_cue.is_empty() or (source_character not in [16,17] and not (projectile and source_character in [13,15]))
	if has_contact_sound and move_audio.ally_nearby(self,point):
		if kazi_melee:
			var slot="heavy_hit" if strength==2 else "hit"
			sound(slot,.65 if strength==2 else .55,false,impact_ticket,source_character,impact_sample if impact_sample!=null else SoundLibrary.KAZ_SWORD_IMPACTS[slot])
		else:
			var slot=impact_cue if not impact_cue.is_empty() else ("coin_hit" if projectile else "hit")
			sound(slot,.35,source_character<=0,impact_ticket,source_character,impact_sample)

# An explicit cue supplies the complete contact sound for a skill.
func confirm_impact(victim: Ninja, point: Vector3, direction: Vector3, strength: int, projectile: bool, source_character:int=0,spawn_visuals: bool=true,impact_sample: AudioStream=null,primary_feedback:bool=true,impact_cue:String="",impact_ticket:Dictionary={}):
	var skill_stop=preload("res://scripts/spells/skill_balance.gd").impact_stop(impact_ticket)
	var duration=[0.035,0.060,0.095][clampi(strength,0,2)]
	if skill_stop>0:duration=skill_stop
	impact_confirmed.emit(victim,strength,duration)
	victim.impact_pause=maxf(victim.impact_pause,duration)
	if not primary_feedback:return
	# A held beam pulses five times a second, potentially through a crowd.
	# Restarting camera kick on every victim makes sustained contact stutter;
	# its recovered audio already accompanies the unchanged damage/recoil.
	if impact_cue.is_empty() and source_character==14 and projectile and not spawn_visuals:return
	# Red pipe chains keep moving through impact; enemy recoil still sells the hit.
	if not projectile and (rogue_battle_mode or not (player.character_id==1 and player.weapon_slot==1 and player.attack_chain.energized())):
		var self_pause=duration
		# Kazi's heavier blast stays within the previous recovery pause.
		if skill_stop<=0 and Hero.RogueRoster.crossgate_profile(source_character).get("strike","")=="cuts":self_pause=minf(self_pause,.060)
		var responsive_pipe=has_method("forest_enemy_visible") and player.character_id==1 and (player.pipe_contact_phase>=0 or player.uses_original_goemon_attack())
		if responsive_pipe:self_pause=minf(duration,.045 if player.attack_heavy or player.combo==3 else .025)
		# Later victims in the same sweep must not restart the player's impact beat.
		var pipe_swing=responsive_pipe and player.attack_ticket.has("pipe_impact_paused")
		if not pipe_swing or not player.attack_ticket.get("pipe_impact_paused",false):
			player.impact_pause=maxf(player.impact_pause,self_pause*(player.attack_speed_multiplier() if skill_stop>0 else 1.0))
			if pipe_swing:player.attack_ticket.pipe_impact_paused=true
	hit_stop=maxf(hit_stop,duration)
	camera_rig.kick(direction,[0.035,0.065,0.12][clampi(strength,0,2)])
	var impact_sound=("coin_heavy_hit" if strength==2 else "coin_hit") if projectile else ("heavy_hit" if strength==2 else "hit")
	if player.character_id==13 and not projectile:
		impact_sound="heavy_hit" if player.attack_heavy else ("fusion_fourth_hit" if player.combo==4 else ("fusion_finisher_hit" if player.combo==3 else "hit"))
	if not impact_cue.is_empty():impact_sound=impact_cue
	# Goemon coins carry their launch owner; another fighter's in-flight shot
	# must not acquire his recovered defaults when the player switches to him.
	var foreign_projectile=impact_cue.is_empty() and projectile and source_character==0 and player.character_id==1
	var kazi_melee=Hero.RogueRoster.crossgate_profile(source_character).get("strike","")=="cuts" and not projectile
	var impact_volume=(1.4 if strength==2 else 1.2) if kazi_melee and impact_sample==null else .7
	if not impact_cue.is_empty() or (source_character not in [16,17] and not (projectile and source_character in [13,15])):
		var sample=impact_sample
		if sample==null and kazi_melee:sample=SoundLibrary.KAZ_SWORD_IMPACTS.get(impact_sound)
		if sample==null and source_character==player.character_id and Hero.RogueRoster.crossgate_profile(source_character).get("strike","")=="timed" and not projectile:
			sample=SoundLibrary.shin_weapon_sound(player.model.motions.weapon,int(player.model.motions.source_id),true)
		sound(impact_sound,impact_volume,foreign_projectile,impact_ticket,source_character,sample)
	if impact_cue.is_empty() and source_character not in [16,17] and not (projectile and Hero.RogueRoster.has_crossgate_throws(source_character)):
		sound("enemy_reaction",0.22 if strength<2 else 0.38,foreign_projectile,{},source_character)
	if spawn_visuals and (projectile or not _has_pooled_hit_feedback(victim)):
		if source_character==1 or (player.character_id==1 and not projectile):preload("res://scripts/recovered_goemon_vfx.gd").hit(self,point,strength==2)
		elif kazi_melee and crowd!=null:crowd.army.presentation.hit_feedback(victim,point,player.hit_effect_scale())
		elif rogue_battle_mode:rogue_feedback.impact(victim,point,direction,strength,projectile)
		else:impact_effect(point,direction,strength)

func _has_pooled_hit_feedback(victim:Ninja)->bool:
	return crowd!=null and (victim.training_dummy or victim.has_method("uses_shared_snapshot"))

func _native_feedback() -> Node:
	if not is_instance_valid(native_ink_feedback):
		native_ink_feedback=preload("res://scripts/native_ink_feedback.gd").new()
		add_child(native_ink_feedback);native_ink_feedback.configure(self)
	return native_ink_feedback

func impact_effect(point: Vector3, direction: Vector3, strength: int):
	if camera_combat():
		_native_feedback().impact(point,direction,strength,Color("ff713b") if player.character_id==2 else Color("ffc52f"),"gold-pipe" if player.character_id==1 else "native")
		return
	if rogue_battle_mode:
		rogue_feedback.impact(null,point,direction,strength,false)
		return
	# This native path serves Goemon, Edo and environmental contacts. Damage,
	# recoil, audio and hit-stop are resolved before cosmetic admission.
	var frame=Engine.get_physics_frames()
	if impact_feedback_frame!=frame:
		impact_feedback_frame=frame;impacts_this_frame=0
	var quality=clampi(int(settings.quality),0,2)
	if impacts_this_frame>=[3,8,12][quality] or impacts_live>=[12,24,36][quality]:return
	impacts_this_frame+=1;impacts_live+=1
	var effect=Node3D.new();add_child(effect)
	effect.tree_exited.connect(func():impacts_live-=1,CONNECT_ONE_SHOT)
	var lifetime=create_tween();lifetime.tween_interval(.2);lifetime.tween_callback(effect.queue_free)
	var flash=Geo.sphere(effect,point,Vector3.ONE*(0.12+strength*0.055),Geo.mat("fff4c4",0,1.8))
	flash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ft=create_tween()
	ft.tween_property(flash,"scale",Vector3.ONE*0.005,0.085)
	ft.tween_callback(flash.queue_free)
	for i in range(4+strength*2):
		var ray=(direction+Vector3(randf_range(-0.7,0.7),randf_range(-0.2,0.8),randf_range(-0.7,0.7))).normalized()
		var streak=Geo.beam(effect,point,point+ray*(0.26+strength*0.13),0.018,Geo.mat("ffd477",0,1.0))
		streak.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tween=create_tween().set_parallel(true)
		tween.tween_property(streak,"position",streak.position+ray*(0.4+strength*0.22),0.16)
		tween.tween_property(streak,"scale",Vector3.ONE*0.01,0.18)
		tween.chain().tween_callback(streak.queue_free)

func combo_slash(point: Vector3, direction: Vector3, stage: int, size: float):
	var idx=clampi(stage-1,0,2)
	slash(point,direction,false,stage,Color("fff1b0") if stage==3 else Color("ffe19a"),size*[0.82,1.04,1.26][idx],[0.88,-0.12,0.30][idx])

func drop_powerup(point: Vector3):
	if tower_defense_mode and defense_beta:return
	orb_system.drop(point)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:_siege_interact_held=false
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player) and is_instance_valid(player.musashi):
		player.musashi.release_primary()
		if rogue_battle_mode:
			player.rogue_controls.reset()
			if playing and not paused and not won and player.hp>0 and not smoke_test:show_pause()

func open_map_editor():
	if is_instance_valid(map_editor):return
	clear_siege_projectiles()
	playing=false;paused=true;get_tree().paused=true
	Engine.time_scale=1;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	clear_menu();hud.hide()
	if map_editor_draft==null:
		map_editor_draft=load("res://scripts/map_document.gd").new();map_editor_draft.reset_template()
	map_editor=load("res://scripts/map_editor.gd").new();map_editor.game=self;map_editor.document=map_editor_draft
	add_child(map_editor)

func play_custom_map(map_data: Dictionary):
	var verifier=load("res://scripts/map_document.gd").new()
	if not verifier.decode(JSON.stringify(map_data)).is_empty() or not verifier.validate().is_empty():return
	custom_map_data=verifier.data.duplicate(true)
	if is_instance_valid(map_editor):
		map_editor_draft=map_editor.document;remove_child(map_editor);map_editor.queue_free();map_editor=null
	get_tree().paused=false;paused=false;hud.show()
	launching_custom_map=true;defense_beta=true;defense_tactics=true
	start_mode("defense");launching_custom_map=false
