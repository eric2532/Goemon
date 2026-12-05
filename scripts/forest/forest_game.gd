extends "res://scripts/game.gd"
const ArmyEnemy=preload("res://scripts/forest/crowd/army_enemy_target.gd")
const ForestModel=preload("res://scripts/forest/forest_model.gd")
const ForestWorld=preload("res://scripts/forest/forest_world.gd")
const EnemyRoles=preload("res://scripts/forest/forest_enemy_roles.gd")
const EnemyContact=preload("res://scripts/forest/forest_enemy_contact.gd")
const MapDocument=preload("res://scripts/forest/forest_map_document.gd")
const FalanTour=preload("res://scripts/forest/forest_falan_tour.gd")
const AreaMusic=preload("res://scripts/forest/crossgate_music.gd")
const Habaru=preload("res://scripts/forest/crowd/habaru_sprites.gd")
const Falken=preload("res://scripts/forest/crowd/falken_sprites.gd")
const FalkenPortrait=preload("res://assets/ui/dialogue/falken-shadow.png")
const SkillPets=preload("res://scripts/forest/pet_catalog.gd")
const COMBAT_CAMERA_PITCH=.22
const COMBAT_CAMERA_FOCUS_RISE=2.0
const CHASE_CLICK_PADDING=.6
const CHASE_CLICK_HEADROOM=3.0
const PLAYER_RESPAWN_DELAY=3.0
const PLAYER_RESPAWN_PROTECTION=2.0
const PLAYER_SPAWN_CELL=Vector2i(0,3)
const PREPARATION_ZOOM_STEP=1.15
const PREPARATION_ZOOM_MIN=20.0
const PREPARATION_CAMERA_OFFSET=Vector3(55,150,118)
@export var launch_to_title=false
var model
var falan_crossing_position=Vector2.INF
var explorer_helpers
var explorer_npcs
const LabValues=preload("res://scripts/forest/balance_lab_values.gd")
var balance_lab_path=LabValues.PRESETS
const LAB_LAYOUT_META=["forest_custom_layout","falan_venture","falan_exit","freyja_site_return"]
var balance_lab_uses_cooldowns=false
var balance_lab_values:Dictionary={}:
	set(values):
		balance_lab_values=values
		balance_lab_uses_cooldowns=values.keys().any(func(group):
			return (group.begins_with("skill/") or group.begins_with("weapon_skill/")) and values[group].has("cooldown"))
var balance_lab_trial:Dictionary={}
var east_gate_survival
var explore_access
var explorer_clock=preload("res://scripts/forest/forest_explorer_clock.gd").new()
var army_runtime:Node
var forest_ui
var team_upgrade_picker:Control
var status_panel:Control
var pet_loadout_panel:Control
var equipment_hub:Control
var equipment_from_game=false
var equipment_return_pause=false
var dialogue:Control
var dialogue_markers:Array[Label3D]=[]
var travel_panel:Control
var habaru_dialogue_seen=false
var habaru_waiting:MultiMeshInstance3D
var habaru_talk_hint:Label3D
var falken_dialogue_seen=false
var falken_waiting:MultiMeshInstance3D
var falken_talk_hint:Label3D
const BOSS_TALK_DISTANCE=8.0
var build_kind=""
var build_rotation=0
var placement_hint="Click to place"
var _placement_cache_key:Array=[]
var _placement_cache:Dictionary={}
var _placement_cache_until=0
var pan=Vector3.ZERO
var preparation_size=120.0
var actors: Dictionary={}
var enemy_objectives:Array=[]
var enemy_objective_targets:Array=[]
var training_dummy: Ninja
var web_coop:Node
var last_phase=""
var model_tick_serial=0
var world_step_elapsed=0.0
var wall_start=Vector2i(-999,-999)
var ordinary_pause=false
var notice=""
var roster_return_pause=false
var roster_from_equipment=false
var settings_open=false
var settings_from_pause=false
var tower_arrows
var camera_focused=true
var painterly_preview=false
var combat_warmup:Node
var respawn_left=0.0
var ryo_visuals:Node3D
var exploration_loot:Node3D
var ryo_feedback_left=0.0
var wall_audio:Node3D
var placement_audio:Node
var chase_click_shape:=BoxShape3D.new()
var battle_music_left=0.0
var boss_music_left=0.0
var battle_music_probe=0.0
var music_resume_stream:AudioStream
var music_resume_position=0.0

func player_auto_runs()->bool:
	var area:String=model.falan_area
	var regions=FalanTour.Regions
	if area in ["city","castle"] or regions.Sites.VILLAGES.has(area):return false
	var at=Vector2(player.position.x,player.position.z)/model.falan_scale
	if regions.village_contains(area,at):return false
	if area=="interior":
		var source:int=FalanTour.Indoor.Original.source_id(model.falan_floor)
		# Original town districts include their homes, shops and day/night variants.
		return not (source>=1000 and source<5000 or source==59520)
	return true

func _ready():
	if OS.has_feature("web"):
		preload("res://scripts/forest/preparation_skin.gd").install_web_font_fallback()
	preload("res://scripts/recovered_ed_beam_native_state.gd").world_clock(self)
	process_mode=Node.PROCESS_MODE_ALWAYS
	character_control_hints=false
	descent_mode=false;rogue_battle_mode=false;rogue_roster_mode=true;tower_defense_mode=false
	smoke_test="--test" in OS.get_cmdline_user_args() or "--visual" in OS.get_cmdline_user_args()
	setup_inputs()
	InputMap.action_erase_events("surge")
	if not InputMap.has_action("rally_workers"):
		InputMap.add_action("rally_workers");var key=InputEventKey.new();key.physical_keycode=KEY_V;InputMap.action_add_event("rally_workers",key)
	balance_lab_trial=get_tree().get_meta("balance_lab_trial",{}).duplicate(true) if not launch_to_title else {}
	if not balance_lab_trial.is_empty():settings_path=balance_lab_trial.get("settings_path",settings_path)
	load_settings()
	if not launch_to_title and get_tree().get_meta("east_gate_survival_retry",false):
		balance_lab_values=active_survival_balance() if balance_lab_trial.is_empty() else balance_lab_trial.values
	if not balance_lab_trial.is_empty():configure_lab_loadout()
	setup_audio()
	sound_library=SoundLibrary.new();sound_library.game=self;add_child(sound_library)
	ComboEnergy.warmup();SkySmoke.warmup();EdoFireExplosion.warmup()
	model=ForestModel.new()
	run_seed=int(balance_lab_trial.get("seed",90824)) if not balance_lab_trial.is_empty() else (90824 if smoke_test else int(Time.get_ticks_usec())%2147483647)
	if not balance_lab_trial.is_empty():begin_balance_trial_log()
	model.reset(run_seed,core_balance,active_forest_map(),false)
	model.team_progression.cards_enabled=settings.forest_level_up_cards
	painterly_preview=bool(get_tree().get_meta("forest_painterly_preview",OS.has_feature("painterly_preview") or "--painterly-preview" in OS.get_cmdline_user_args()))
	world=ForestWorld.new();world.model=model;world.painterly_preview_enabled=painterly_preview;world.defer_map=launch_to_title;world.process_mode=Node.PROCESS_MODE_PAUSABLE;add_child(world)
	tower_arrows=preload("res://scripts/forest/forest_tower_arrows.gd").new();tower_arrows.game=self;add_child(tower_arrows)
	player=Hero.new();player.warm_legacy_roster=false;player.game=self;player.room_ladder=world.habaru_ladder;player.position=FalanTour.spawn(model,PLAYER_SPAWN_CELL);player.process_mode=Node.PROCESS_MODE_PAUSABLE;add_child(player)
	world.apply_player_scenery_passage()
	var default_fighter:int=player.RogueRoster.KAZI_ID
	selected_rogue_id=int(get_tree().get_meta("forest_fighter",default_fighter)) if balance_lab_trial.is_empty() else int(balance_lab_trial.character)
	if selected_rogue_id==player.RogueRoster.MAZE_ID:settings.kaz_skin=KazSkins.MAZE
	if player.RogueRoster.gallery_id(selected_rogue_id) not in player.RogueRoster.selection_ids():selected_rogue_id=default_fighter
	if balance_lab_trial.is_empty():
		selected_rogue_id=player.RogueRoster.skin_character(selected_rogue_id,settings)
		get_tree().set_meta("forest_fighter",selected_rogue_id)
	player.team_progression=model.team_progression
	player.select_character(selected_rogue_id);player.progression.reset(false);player.refresh_max_health();player.hp=player.max_hp;player.mana=player.max_mana;player.soft_target=false
	checkpoint=player.position
	camera_rig=ActionCamera.new();camera_rig.game=self;camera_rig.player=player;add_child(camera_rig)
	prepare_coin_projectiles()
	camera_rig.sens=settings.sensitivity
	camera_rig.pitch=COMBAT_CAMERA_PITCH;camera_rig.distance=settings.forest_camera_distance
	camera_rig.combat_camera_angle=deg_to_rad(settings.forest_camera_angle)
	camera_rig.character_screen_offset=settings.forest_character_screen_offset
	camera_rig.crosshair_focus_rise=COMBAT_CAMERA_FOCUS_RISE
	camera_rig.travel_follow.forward_buffer=0.0
	wall_audio=preload("res://scripts/forest/forest_wall_audio.gd").new();wall_audio.game=self;add_child(wall_audio)
	placement_audio=preload("res://scripts/forest/forest_placement_audio.gd").new();placement_audio.game=self;add_child(placement_audio)
	world.worker_hammered.connect(placement_audio.play_work)
	rogue_view=preload("res://scripts/forest/forest_view.gd").new();rogue_view.game=self;add_child(rogue_view)
	rogue_feedback=preload("res://scripts/rogue_battle_feedback.gd").new();rogue_feedback.game=self;add_child(rogue_feedback)
	crowd=preload("res://scripts/forest/forest_enemy_crowd.gd").new()
	crowd.game=self;crowd.process_mode=Node.PROCESS_MODE_PAUSABLE;add_child(crowd)
	army_runtime=preload("res://scripts/forest/crowd/army_coordinator.gd").new();add_child(army_runtime)
	if not army_runtime.setup(self):get_tree().quit(1);return
	# Build fitted collision hulls during scene loading, before combat. Their
	# first use otherwise blocks a spawn frame while generating convex meshes.
	for kind in CoreBalance.TYPES:EnemyContact.shapes(kind)
	encounters=EndlessEncounters.new();encounters.game=self;encounters.enabled=false;add_child(encounters)
	ui=CanvasLayer.new();add_child(ui)
	forest_ui=preload("res://scripts/forest/forest_ui.gd").new();forest_ui.game=self;ui.add_child(forest_ui)
	map_editor=preload("res://scripts/forest/forest_map_editor.gd").new();map_editor.game=self;ui.add_child(map_editor)
	playing=not launch_to_title;won=false;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if OS.has_feature("web"):
		web_coop=load("res://scripts/forest/forest_web_coop.gd").new()
		web_coop.game=self;add_child(web_coop)
	explorer_helpers=preload("res://scripts/forest/explorer_helpers.gd").new();explorer_helpers.name="ExplorerHelpers";explorer_helpers.game=self;add_child(explorer_helpers)
	exploration_loot=preload("res://scripts/forest/exploration_loot.gd").new();exploration_loot.game=self;add_child(exploration_loot)
	explorer_npcs=preload("res://scripts/forest/forest_explorer_npcs.gd").new();explorer_npcs.game=self;add_child(explorer_npcs)
	explore_access=preload("res://scripts/forest/forest_explore_access.gd").new();explore_access.game=self;add_child(explore_access)
	east_gate_survival=preload("res://scripts/forest/east_gate_survival.gd").new();east_gate_survival.game=self;add_child(east_gate_survival)
	if model.terrain_detail==ForestModel.EastSurvivalTerrain.ID:east_gate_survival.setup()
	if model.has_elevation():
		var frame=preparation_map_frame();pan=frame.pan;preparation_size=frame.size
	rogue_view.set_enabled(false);rogue_feedback.set_enabled(false);set_phase_view()
	if launch_to_title:
		show_title()
		if LabValues.enabled() and get_tree().has_meta("balance_lab_return"):
			get_tree().remove_meta("balance_lab_return")
			show_balance_lab()
	combat_warmup=preload("res://scripts/forest/forest_combat_warmup.gd").new();add_child(combat_warmup)
	if get_tree().get_meta("east_gate_survival_retry",false):
		get_tree().remove_meta("east_gate_survival_retry")
		player.position=model.world_point(Vector2.ZERO,.15);checkpoint=player.position
		start_wave.call_deferred()
func toggle_painterly_preview():
	painterly_preview=not painterly_preview
	get_tree().set_meta("forest_painterly_preview",painterly_preview)
	world.set_painterly_preview(painterly_preview)
# Combat capabilities are independent of Fire Siege's old construction director.
func camera_combat()->bool:return true
func cave_camera_limit()->float:
	return (FalanTour.Indoor.CEILING_HEIGHT-.34)*model.falan_scale if FalanTour.Dungeons.roofed(model.falan_floor) else 0.0
func dungeon_boss_nearby()->bool:
	var boss=actors.get(model.waves.dungeon_boss_id)
	return is_instance_valid(boss) and not boss.dead and boss.hp>0 and boss.global_position.distance_squared_to(player.global_position)<32.0*32.0
func crosshair_aim_enabled()->bool:return true
func enemy_near_crosshair(max_distance:float,padding:float=CHASE_CLICK_PADDING,native_only:bool=false,screen_padding:float=0.0)->Ninja:
	var camera:Camera3D=camera_rig.camera
	var center=crosshair_screen_position()
	var direction=camera.project_ray_normal(center)
	var origin=crosshair_ray_start(camera.project_ray_origin(center),direction)
	# Convert the small screen allowance at each target's depth, not a fixed world radius.
	var pixel_width=camera.project_position(center+Vector2.RIGHT,1.0).distance_to(camera.project_position(center,1.0))
	var screen_width=screen_padding*get_viewport().get_visible_rect().size.y/800.0*pixel_width
	var perspective=camera.projection==Camera3D.PROJECTION_PERSPECTIVE
	var far_depth=-camera.to_local(origin+direction*max_distance).z
	var query_padding=padding+screen_width*(maxf(camera.near,far_depth) if perspective else 1.0)
	chase_click_shape.size=Vector3(2.0*query_padding,2.0*query_padding+CHASE_CLICK_HEADROOM,max_distance)
	var basis=Basis.looking_at(direction,camera.global_basis.y)
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=chase_click_shape
	query.collision_mask=4
	# Extend above the enemy on screen without widening selection between neighbors.
	query.transform=Transform3D(basis,origin+direction*max_distance*.5-basis.y*CHASE_CLICK_HEADROOM*.5)
	var best:Ninja
	var best_score=INF
	var best_depth=INF
	for result in get_world_3d().direct_space_state.intersect_shape(query):
		var enemy=result.collider as Ninja
		if enemy==null or enemy.dead or enemy.hp<=0 or not forest_enemy_visible(enemy):continue
		if native_only and (not enemy is ArmyEnemy or enemy.runtime!=army_runtime):continue
		var anchor:Vector3=AttackChain.effect_anchor(enemy).position
		var depth=(anchor-origin).dot(direction)
		var point=AttackChain.contact_point(enemy,origin+direction*depth,anchor)
		depth=(point-origin).dot(direction)
		if depth<=0.0 or depth>max_distance:continue
		if screen_padding>0.0:
			var target_padding=padding+screen_width*(maxf(camera.near,-camera.to_local(point).z) if perspective else 1.0)
			var miss=basis.transposed()*(point-origin-direction*depth)
			if absf(miss.x)>target_padding or miss.y>target_padding or miss.y< -target_padding-CHASE_CLICK_HEADROOM:continue
		var score=camera.unproject_position(anchor).distance_squared_to(center)
		var worse_match=depth>=best_depth if is_equal_approx(score,best_score) else score>=best_score
		if worse_match or not AttackChain.clear_line(self,origin,point):continue
		best=enemy
		best_score=score
		best_depth=depth
	return best

func aimed_enemy_shows_attack_pointer(hit:Dictionary)->bool:
	var ability=player.active_ability
	if Hero.RogueRoster.is_crossgate_fighter(player.character_id) and ability.uses_primary_targeting():
		var offset:Vector3=ability.primary_target_offset(hit.get("collider") as Ninja)
		return offset.is_finite() and offset.length()<=ability.PRIMARY_SELECTION_DISTANCE
	return aimed_enemy_in_melee_range(hit)

func aimed_enemy_in_melee_range(hit:Dictionary)->bool:
	if enemies.is_empty():return false
	var reach:float=world.attack_range.radius(player)
	if reach<=0.0:return false
	var enemy=hit.get("collider") as Ninja
	if enemy==null or enemy.dead or enemy.hp<=0:return false
	var height=1.1*player.growth_multiplier()
	var origin=player.global_position+Vector3.UP*height
	var point=AttackChain.contact_point(enemy,origin,hit.position)
	var offset=point-origin
	return absf(offset.y)<=height and Vector2(offset.x,offset.z).length_squared()<=reach*reach and AttackChain.clear_line(player,origin,point)

func attack_aim_point()->Vector3:
	var point=crosshair_target()
	if player.auto_aim_target()!=null:return point
	var forward=Vector3.FORWARD.rotated(Vector3.UP,camera_rig.yaw)
	# Near-floor/overlapping camera hits should not turn a close melee stroke
	# sideways or backward. Ranged trajectories still use the exact 3D ray hit.
	if (point-player.global_position).dot(forward)<.75*player.growth_multiplier():
		var height=point.y;point=player.global_position+forward*8*player.growth_multiplier();point.y=height
	return point
func attack_direction()->Vector3:
	var direction=attack_aim_point()-player.global_position;direction.y=0
	return direction.normalized() if direction.length_squared()>.0001 else Vector3.FORWARD.rotated(Vector3.UP,camera_rig.yaw)
func _sync_camera_mouse(capture_from_click:bool=false)->bool:
	if not is_inside_tree():return false
	var live=model!=null and playing and model.phase=="wave" and not paused and not get_tree().paused and not ordinary_pause and not settings_open and not transitioning and not rogue_roster_open and is_instance_valid(player) and player.hp>0 and camera_focused
	if not live and is_instance_valid(player) and player.active_ability!=null:
		if player.RogueRoster.is_crossgate_fighter(player.character_id):player.active_ability.clear_primary_hold()
		elif player.character_id==player.RogueRoster.MASTER_CHIEF_ID:player.active_ability.cancel()
		player.auto_lock_refresh=0.0
	if is_instance_valid(camera_rig) and camera_rig.has_method("sync_character_view"):camera_rig.sync_character_view()
	# Browsers only allow pointer lock during a user gesture.
	if live and OS.has_feature("web") and not capture_from_click:return false
	var mode=Input.MOUSE_MODE_CAPTURED if live else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode!=mode:Input.mouse_mode=mode
	return live
func pet_attack_move_point()->Vector3:
	var hit=crosshair_ray_hit()
	var point:Vector3=hit.position
	if not hit.has("collider"):
		var direction=camera_rig.camera.project_ray_normal(crosshair_screen_position());direction.y=0
		if direction.length_squared()<.0001:direction=Vector3.FORWARD.rotated(Vector3.UP,camera_rig.yaw)
		point=player.global_position+direction.normalized()*40
	var offset=point-player.global_position;offset.y=0
	point=player.global_position+offset.limit_length(120)
	var cell=model.cell_of(point/model.falan_scale)
	cell=cell.clamp(model.navigation_region.position,model.navigation_region.end-Vector2i.ONE)
	cell=model.nearest_open(cell)
	return model.point(cell)*model.falan_scale if model.navigation_region.has_point(cell) else player.global_position
func issue_hound_order(order:int):
	if is_instance_valid(army_runtime) and army_runtime.combined_committed:return
	if model==null or not playing or model.phase!="wave" or paused or get_tree().paused or ordinary_pause or settings_open or transitioning or rogue_roster_open or is_instance_valid(team_upgrade_picker) or not is_instance_valid(player) or player.hp<=0 or not is_instance_valid(army_runtime):return
	var focus=0
	if order==army_runtime.HoundOrder.ATTACK:
		army_runtime.finish_integration()
		var kit=player.active_ability
		var enemy=crosshair_ray_hit(kit.PRIMARY_SELECTION_DISTANCE).get("collider") as Ninja
		if not enemy is ArmyEnemy or enemy.runtime!=army_runtime or enemy.dead or enemy.hp<=0:enemy=enemy_near_crosshair(kit.PRIMARY_SELECTION_DISTANCE,1.0,true)
		if enemy is ArmyEnemy and enemy.runtime==army_runtime and not enemy.dead and enemy.hp>0:focus=enemy.handle
	var destination=pet_attack_move_point() if order==army_runtime.HoundOrder.ATTACK and focus==0 else Vector3(INF,0,0)
	if army_runtime.order_hounds(order,focus,destination):
		if focus!=0:player.play_sound("shin_target_select",.65)
		toast("Pets · Focus marked enemy" if focus!=0 else {army_runtime.HoundOrder.ATTACK:"Pets · Attack move",army_runtime.HoundOrder.RETURN:"Pets · Return and defend",army_runtime.HoundOrder.HOLD:"Pets · Defending this position · No need to hold F",army_runtime.HoundOrder.COMBINED:"Power combos · Click to chain · Move after impact to break",army_runtime.HoundOrder.DEFEND:"Pets · Independent defense"}[order])
	else:toast("Press P to summon your selected pets")
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		camera_focused=false;_sync_camera_mouse()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		camera_focused=true;_sync_camera_mouse()
func combined_power_pending_phase()->bool:
	return model!=null and model.phase in ["preparing","victory"] and is_instance_valid(army_runtime) and army_runtime.combined_committed and is_instance_valid(player) and player.hp>0
func set_phase_view():
	if combined_power_pending_phase():return
	if model.phase!="wave":
		if is_instance_valid(army_runtime):army_runtime.recall_beast_pets()
		battle_music_left=0.0;boss_music_left=0.0;battle_music_probe=0.0
		sync_area_music()
	if not model.construction_completed.is_connected(_clear_construction_occupants):model.construction_completed.connect(_clear_construction_occupants)
	if not model.wave_started.is_connected(_sync_wave_balance):model.wave_started.connect(_sync_wave_balance)
	if model.phase=="preparing" and is_instance_valid(player):
		var hero_cell:Vector2i=model.cell_of(player.position/model.falan_scale)
		if not model.navigation_region.has_point(hero_cell) or model.occupancy.has(hero_cell) or model.allied_grid.is_point_solid(hero_cell):
			var safe_spawn=_player_respawn_point()
			if safe_spawn.is_finite():ForestModel.ConstructionClearance.move_body(player,safe_spawn);checkpoint=safe_spawn
		model.hero_position=player.position
	if model.phase!="wave" and is_instance_valid(wall_audio):wall_audio.reset()
	world_step_elapsed=0.0
	if respawn_left>0:
		if model.phase=="preparing":_respawn_player()
		elif model.phase!="wave":respawn_left=0.0
	if is_instance_valid(explorer_helpers):
		if model.phase=="preparing":explorer_helpers.rest()
		elif model.phase=="wave":explorer_helpers.begin_wave()
		elif model.phase!="wave":explorer_helpers.clear()
	if is_instance_valid(explorer_helpers):explorer_helpers.sync_targets()
	if model.phase!="wave" and is_instance_valid(tower_arrows):tower_arrows.clear()
	last_phase=model.phase;build_kind="";wall_start=Vector2i(-999,-999);ordinary_pause=false
	world.preview.hide();model.workforce.cancel_rally();player.rogue_controls.reset();player.velocity=Vector3.ZERO
	paused=model.phase!="wave";get_tree().paused=paused
	_sync_camera_mouse()
	player.reset_auto_attack()
	player.combat_aim_left=0
	if is_instance_valid(native_ink_feedback):native_ink_feedback.clear()
	if model.phase=="preparing":
		sync_area_music();apply_music_setting()
		player.cancel_charge();player.attack_left=0;player.queued=false;player.attack_chain.reset()
		for group in ["projectiles","boss_waves","sky_smoke","edo_explosions","combo_energy"]:
			for effect in get_tree().get_nodes_in_group(group):
				if is_ancestor_of(effect):effect.queue_free()
		for actor in actors.values():
			if is_instance_valid(actor):actor.queue_free()
		actors.clear();enemies.clear();crowd.clear()
		var frame=preparation_map_frame();pan=frame.pan;pan.y=0
		if frame.overview:preparation_size=frame.size
		# The separate preview opens close enough to judge the art. Combat framing
		# and all controls remain shared with the regular game.
		if not frame.overview and painterly_preview and world.painterly_pilot!=null and not world.painterly_pilot.selected_ids.is_empty():
			pan=Vector3.ZERO
			for id in world.painterly_pilot.selected_ids:pan+=model.center(model.buildings[id])*model.falan_scale
			pan/=world.painterly_pilot.selected_ids.size();preparation_size=90
		rogue_view.clear();update_preparation_camera()
		if playing and model.terrain_source=="wind_meadow" and model.falan_area.is_empty() and model.terrain_detail in ["",ForestModel.Arena.ID]:
			army_runtime.prepare_navigation.call_deferred()
	elif model.phase=="wave":
		sync_area_music();apply_music_setting()
		camera_rig.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
		camera_rig.distance=settings.forest_camera_distance
		camera_rig.reset_follow();camera_rig.current_distance=camera_rig.combat_distance();camera_rig._process(0)
	elif is_instance_valid(east_gate_survival) and east_gate_survival.enabled() and model.phase in ["victory","defeat"]:
		won=model.phase=="victory"
		var first:int=east_gate_survival.first_wave_index()+1
		var last:int=east_gate_survival.last_wave_index()+1
		var detail:String="Wave %d / %d · %s · %d enemies defeated"%[model.wave,last,east_gate_survival.encounters[east_gate_survival.index].name,kills]
		if won:
			if first==1 and last==east_gate_survival.encounters.size():detail="All %d boss waves cleared"%last
			elif first==last:detail="Wave %d cleared"%first
			else:detail="Waves %d–%d cleared"%[first,last]
			detail+=" · Final weapon collected."
		forest_ui.show_overlay("EAST GATE SURVIVED" if won else "EAST GATE · RUN OVER",detail,false)
	elif model.phase=="victory":
		for target in enemy_objectives:
			if not target.castle_ruins.is_empty():target.castle_ruins.collapse.process_mode=Node.PROCESS_MODE_ALWAYS
		var survived=model.waves.released_waves==model.balance.waves.size() and model.waves.pending==0 and model.enemies.is_empty()
		var detail=("All enemy Skullpion statues destroyed." if model.has_enemy_castles() else "All four enemy farms destroyed.") if model.terrain_source=="wind_meadow" else "All camps and the enemy statue destroyed."
		if survived:detail="%d waves survived. The forest is yours."%model.balance.waves.size()
		won=true;forest_ui.show_overlay("VALLEY LIBERATED" if model.terrain_source=="wind_meadow" else "ENEMY CASTLE FALLEN" if model.enemy_camps_prototype else "THE SHRINE ENDURES",detail,false)
	elif model.survival_run:
		forest_ui.show_overlay("RUN OVER","Wave %d reached · %d enemies defeated."%[model.wave,kills],false)
	else:forest_ui.show_overlay("THE SHRINE HAS FALLEN","Wave %d · Gather your strength and try again."%model.wave,false)
	sync_training_dummy()
	for target in enemy_objective_targets:
		if not target.dead and not enemies.has(target):enemies.append(target)
	world.update_fog();forest_ui.sync()
func sync_training_dummy():
	if not is_instance_valid(training_dummy):return
	if not enemies.has(training_dummy):enemies.append(training_dummy)
	training_dummy.visible=playing and model.phase in ["preparing","wave"] and model.visible_at(training_dummy.position)
	if model.phase=="preparing":training_dummy.reset_pose()
func preparation_map_frame()->Dictionary:
	if model.terrain_detail==ForestModel.Arena.ID:return {"pan":Vector3.ZERO,"size":(model.terrain.floor_radius()+70)*2.4,"overview":true}
	if model.falan_area=="city":return {"pan":player.position,"size":240.0*model.falan_scale,"overview":true}
	if model.terrain_source=="wind_meadow":return {"pan":Vector3.ZERO,"size":535.0*model.terrain_scale*model.map_expansion*model.falan_scale,"overview":true}
	if model.enemy_camps_prototype:return {"pan":Vector3(0,0,96),"size":380.0,"overview":true}
	if model.terrain_source in ["kai_highway","blood_gulch"]:return {"pan":Vector3.ZERO,"size":600.0*model.terrain_scale,"overview":true}
	if not model.has_elevation():return {"pan":player.position if is_instance_valid(player) else Vector3.ZERO,"size":120.0,"overview":false}
	if model.portals.size()<=2:return {"pan":Vector3(0,0,100),"size":340.0,"overview":false}
	var low=Vector2(INF,INF);var high=Vector2(-INF,-INF)
	for portal in model.portals:
		var point=Vector2(portal.x,portal.z)*6;low=low.min(point);high=high.max(point)
	var center=(low+high)*.5;var extent=high-low
	return {"pan":Vector3(center.x,0,center.y),"size":maxf(340,ceil(maxf(extent.x,extent.y)*1.35/20)*20),"overview":true}
func update_preparation_camera():
	var cam=camera_rig.camera;cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=preparation_size
	cam.far=maxf(1400,preparation_size*3)
	cam.global_position=pan+PREPARATION_CAMERA_OFFSET*maxf(1.0,preparation_size/535.0);cam.look_at(pan,Vector3.UP)
func preparation_pan_direction(move_:Vector2)->Vector3:
	return Vector3(move_.x,0,move_.y).rotated(Vector3.UP,atan2(PREPARATION_CAMERA_OFFSET.x,PREPARATION_CAMERA_OFFSET.z))
func preparation_zoom_limits()->Vector2:
	return Vector2(PREPARATION_ZOOM_MIN,maxf(PREPARATION_ZOOM_MIN,600.0*model.terrain_scale*model.map_expansion*model.falan_scale if model!=null else 600.0))
func clamp_preparation_pan():
	var grid_bounds=model.world_bounds().grow(-model.CELL)
	var bounds=Rect2(grid_bounds.position*model.falan_scale,grid_bounds.size*model.falan_scale)
	pan.x=clampf(pan.x,bounds.position.x,bounds.end.x);pan.z=clampf(pan.z,bounds.position.y,bounds.end.y)
func _preparation_zoom_available()->bool:
	if model==null or not playing or model.phase!="preparing" or ordinary_pause or settings_open or rogue_roster_open or transitioning:return false
	if is_instance_valid(map_editor) and map_editor.active:return false
	if is_instance_valid(forest_ui) and is_instance_valid(forest_ui.overlay):return false
	return is_instance_valid(camera_rig)
func zoom_preparation(steps:float,screen:Vector2=Vector2(INF,INF))->bool:
	if not _preparation_zoom_available():return false
	return _zoom_preparation_view(steps,screen)
func _zoom_preparation_view(steps:float,screen:Vector2=Vector2(INF,INF))->bool:
	if not is_finite(steps):return false
	var limits=preparation_zoom_limits()
	var next_size=clampf(preparation_size*pow(PREPARATION_ZOOM_STEP,-clampf(steps,-100,100)),limits.x,limits.y)
	if is_equal_approx(next_size,preparation_size):return false
	if not screen.is_finite():screen=get_viewport().get_visible_rect().size*.5
	var anchor=ground_at(screen)
	preparation_size=next_size;update_preparation_camera()
	# Preserve the pointed world location, even on raised terrain. Intersect
	# the new ray with the anchor's height so buildings cannot steal the hit.
	var cam=camera_rig.camera;var origin=cam.project_ray_origin(screen);var direction=cam.project_ray_normal(screen)
	if absf(direction.y)>.001:
		var projected=origin+direction*((anchor.y-origin.y)/direction.y)
		pan+=Vector3(anchor.x-projected.x,0,anchor.z-projected.z)
		clamp_preparation_pan()
		update_preparation_camera()
	return true
func reset_preparation_zoom()->bool:
	if not _preparation_zoom_available():return false
	var frame=preparation_map_frame();pan=frame.pan;pan.y=0
	var limits=preparation_zoom_limits();preparation_size=clampf(frame.size,limits.x,limits.y)
	update_preparation_camera();return true
func _preparation_zoom_input(event:InputEvent,editor:bool=false)->bool:
	var zoom=_zoom_preparation_view if editor else zoom_preparation
	if event is InputEventKey:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return false
		var focus=get_viewport().gui_get_focus_owner()
		if focus is LineEdit or focus is TextEdit:return false
		var code=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if code not in [KEY_PLUS,KEY_EQUAL,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT]:return false
		if event.pressed and not event.echo:zoom.call(-1 if code in [KEY_MINUS,KEY_KP_SUBTRACT] else 1)
		return true
	# Controls may pass wheel events through even when they stop clicks.
	if get_viewport().gui_get_hovered_control()!=null:return false
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			var amount=absf(event.factor) if event.factor!=0 else 1.0
			zoom.call(amount if event.button_index==MOUSE_BUTTON_WHEEL_UP else -amount,event.position)
		return true
	if event is InputEventMagnifyGesture:
		if is_finite(event.factor) and event.factor>0:zoom.call(log(event.factor)/log(PREPARATION_ZOOM_STEP),event.position)
		return true
	if event is InputEventPanGesture:
		zoom.call(-event.delta.y*.25,event.position);return true
	return false
func start_wave():
	if is_instance_valid(east_gate_survival) and east_gate_survival.enabled():
		if model.phase=="preparing":
			prepare_survival_fighter()
			if east_gate_survival.begin():
				set_phase_view()
				if not balance_lab_trial.is_empty():run_balance_trial_action.call_deferred()
		return
	if not playing or ordinary_pause or rogue_roster_open or (is_instance_valid(map_editor) and map_editor.active):return
	ensure_map_visuals()
	if model.phase=="preparing":
		model.balance.waves=core_balance.waves.duplicate(true)
		for key in ["spawn_group_start","spawn_group_growth"]:model.balance[key]=core_balance[key]
		_sync_wave_balance()
		if model.waves.has_explore_population():army_runtime.prepare_navigation()
	if model.start_wave():
		model.waves.populate_explore(player.position)
		forest_ui.selected_id=-1;set_phase_view()
		prepare_habaru_dialogue()
		prepare_falken_dialogue()
		exploration_loot.prepare_world()
func prepare_habaru_dialogue():
	if model.falan_floor!=Habaru.ROOM or habaru_dialogue_seen or get_tree().get_meta("habaru_slain",{}).has(0) or is_instance_valid(habaru_waiting):return
	habaru_waiting=prepare_boss_host(Habaru.make_mesh(),"HabaruWaiting",FalanTour.Regions.Sites.HABARU_FORMATION[0],Habaru.CHAMBER_BODY,float(Habaru.motions().variants[0].standing_height),"熊弟")
	habaru_talk_hint=habaru_waiting.get_child(0)
	habaru_talk_hint.visible=can_talk_habaru()
func prepare_falken_dialogue():
	if model.falan_floor!=Falken.ROOM or falken_dialogue_seen or falken_defeated() or is_instance_valid(falken_waiting):return
	var at=Falken.Route.point(Falken.ROOM,Falken.Route.BOSS_CELL)
	falken_waiting=prepare_boss_host(Falken.make_mesh(),"FalkenWaiting",at,Falken.BODY,float(Falken.motions().variants[0].standing_height),"法爾肯")
	falken_talk_hint=falken_waiting.get_child(0)
	falken_talk_hint.visible=can_talk_falken()
func prepare_boss_host(mesh:Mesh,label:String,at:Vector2,bounds:AABB,height:float,speaker:String)->MultiMeshInstance3D:
	# Reuse the army sprite batch as a harmless host until the native encounter starts.
	var host=crowd.army.presentation.make_batch(mesh,label)
	host.position=model.world_point(at)
	host.multimesh.instance_count=1
	host.multimesh.set_instance_transform(0,Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO))
	host.multimesh.set_instance_custom_data(0,Color(0,0,0,0))
	host.custom_aabb=bounds.grow(2)
	var hint=Label3D.new()
	hint.text="F · 和%s交談"%speaker
	hint.font=preload("res://scripts/forest/preparation_skin.gd").FONT
	hint.font_size=40;hint.pixel_size=.014
	hint.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	hint.position.y=height+.6
	host.add_child(hint)
	return host
func can_talk_habaru()->bool:
	if model.falan_floor!=Habaru.ROOM or habaru_dialogue_seen or get_tree().get_meta("habaru_slain",{}).has(0):return false
	return can_talk_to_host(habaru_waiting)
func falken_defeated()->bool:
	return get_tree().get_meta(Falken.SLAIN,{}).has(Vector2i(Falken.ROOM,0))
func can_talk_falken()->bool:
	if model.falan_floor!=Falken.ROOM or falken_dialogue_seen or falken_defeated():return false
	return can_talk_to_host(falken_waiting)
func can_talk_to_host(host:MultiMeshInstance3D)->bool:
	if not is_instance_valid(host) or not playing or model.phase!="wave" or ordinary_pause or paused or transitioning or player.hp<=0:return false
	return player.position.distance_squared_to(host.position)<=pow(BOSS_TALK_DISTANCE*model.falan_scale,2) and _ryo_clear_path(player.position+Vector3.UP*2.5*model.falan_scale,host.global_position+Vector3.UP*2.5*model.falan_scale)
func tick_boss_host(host:MultiMeshInstance3D,hint:Label3D,talkable:bool,delta:float):
	hint.visible=talkable
	var pose=host.multimesh.get_instance_custom_data(0)
	pose.b+=delta
	host.multimesh.set_instance_custom_data(0,pose)
func show_habaru_dialogue():
	if not can_talk_habaru():return
	show_boss_dialogue("熊弟",[
		{"text":"想通過這裡？\n先讓我看看你的本事吧！","portrait":preload("res://assets/ui/dialogue/kumatei-confident.png")},
		{"text":"熊兄弟們，出來吧！\n一起上，讓他見識我們的厲害！","portrait":preload("res://assets/ui/dialogue/kumatei-shouting.png")},
	],habaru_talk_hint,finish_habaru_dialogue)
func show_falken_dialogue():
	if not can_talk_falken():return
	show_boss_dialogue("法爾肯",[
		{"text":"耶卡替你打開了結界？\n那你應該知道，我為何把這座塔封起來。","portrait":FalkenPortrait},
		{"text":"想拿走天書，就走上石壇。\n守衛們，聽我號令！","portrait":FalkenPortrait},
	],falken_talk_hint,finish_falken_dialogue)
func show_boss_dialogue(speaker:String,pages:Array,hint:Label3D,finished:Callable):
	if is_instance_valid(dialogue):return
	dialogue=preload("res://scripts/forest/forest_dialogue.gd").new()
	dialogue.speaker=speaker
	dialogue.pages=pages
	ordinary_pause=true;paused=true;get_tree().paused=true;Engine.time_scale=1
	player.cancel_charge(true);player.rogue_controls.reset();player.velocity=Vector3.ZERO
	hint.hide()
	for marker in world.map_features.find_children("*","Label3D",false,false):
		if not marker.visible:continue
		marker.hide()
		dialogue_markers.append(marker)
	forest_ui.hide();ui.add_child(dialogue);dialogue.finished.connect(finished)
	_sync_camera_mouse()
func finish_habaru_dialogue():
	if not is_instance_valid(dialogue):return
	habaru_dialogue_seen=true
	habaru_waiting.hide()
	close_boss_dialogue()
func finish_falken_dialogue():
	if not is_instance_valid(dialogue):return
	falken_dialogue_seen=true
	falken_waiting.hide()
	close_boss_dialogue()
func close_boss_dialogue():
	restore_dialogue_markers()
	dialogue.queue_free();dialogue=null;resume()
func restore_dialogue_markers():
	for marker in dialogue_markers:
		if is_instance_valid(marker):marker.show()
	dialogue_markers.clear()
func clear_dialogue():
	restore_dialogue_markers()
	if is_instance_valid(dialogue):dialogue.queue_free()
	dialogue=null;habaru_dialogue_seen=false
	if is_instance_valid(habaru_waiting):habaru_waiting.queue_free()
	habaru_waiting=null;habaru_talk_hint=null
	falken_dialogue_seen=false
	if is_instance_valid(falken_waiting):falken_waiting.queue_free()
	falken_waiting=null;falken_talk_hint=null
func _sync_wave_balance():
	var enemy_size:float=core_balance.enemy_size_mult*EnemyRoles.MAP_ENEMY_SCALE
	if model.balance.enemy_size_mult!=enemy_size:model.navigation_revision+=1
	model.balance.enemy_size_mult=enemy_size
	for key in ["enemy_health_mult","enemy_damage_mult","enemy_speed_mult","boss_health","boss_speed"]:model.balance[key]=core_balance[key]
	model.balance.enemy_profiles=core_balance.enemy_profiles.duplicate(true)
	model.waves.stats_cache.clear()
func select_build(kind: String):
	if not playing or ordinary_pause or model.phase!="preparing":return
	if kind=="mine":return
	if is_instance_valid(explorer_helpers):explorer_helpers.cancel_placement()
	build_kind=kind;forest_ui.selected_id=-1;wall_start=Vector2i(-999,-999)
	_placement_cache_key.clear()
func recruit_worker():
	if not playing or ordinary_pause or settings_open or rogue_roster_open or model.phase!="preparing":return
	build_kind="";world.preview.hide()
	if model.workforce.recruit():world.sync(0)
	else:toast("Need 1 food · Build a farm" if not model.can_recruit(1) else "Need 50 ryo")
func ground_at(screen: Vector2)->Vector3:
	var cam=camera_rig.camera;var from=cam.project_ray_origin(screen);var direction=cam.project_ray_normal(screen)
	if model.has_elevation():
		var query=PhysicsRayQueryParameters3D.create(from,from+direction*2000,1)
		var hit=world.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():return hit.position
	if absf(direction.y)<.001:return Vector3.ZERO
	return from+direction*(-from.y/direction.y)
func build_placement_target(cell:Vector2i,preserve_preview:bool=false)->Dictionary:
	# Cache path checks while hovering. Clicks keep the shown target and build()
	# revalidates it. Standing allies step aside only after the purchase commits.
	var key=[cell,build_kind,build_rotation,model.revision,model.gold,model.phase]
	var now=Time.get_ticks_msec()
	if key==_placement_cache_key and (preserve_preview or now<_placement_cache_until):return _placement_cache
	_placement_cache={"cell":cell,"error":model.enemy_castle_placement_error(cell,build_rotation),"adjusted":false} if build_kind=="enemy_castle" else model.resolve_placement(build_kind,cell,build_rotation,0 if build_kind=="wall" else 1)
	_placement_cache_key=key;_placement_cache_until=now+100
	return _placement_cache
func _clear_construction_occupants(added:Array):
	ForestModel.ConstructionClearance.relocate_game(self,added)
func place_cell(cell: Vector2i)->bool:
	if not playing or ordinary_pause or model.phase!="preparing" or build_kind.is_empty():return false
	var target_cell=build_placement_target(cell,true).cell
	if build_kind=="enemy_castle":
		var error=model.enemy_castle_placement_error(target_cell,build_rotation)
		if not error.is_empty():toast(error);return false
		if model.place_enemy_castle(target_cell,build_rotation).is_empty():return false
		world.refresh_castle_build_site(model.portals.size()-1)
		if is_instance_valid(placement_audio):placement_audio.play_placement("enemy_castle")
		toast("Enemy castle placed · Free · Reinforcements begin when you start")
		update_build_preview(cell);return true
	var reason=model.placement_error(build_kind,target_cell,build_rotation)
	if not reason.is_empty():toast(reason);return false
	var b=model.build(build_kind,target_cell,build_rotation)
	if b.is_empty():return false
	if b.kind=="mine":model.workforce.assign_idle(b.id)
	forest_ui.selected_id=b.id;world.sync(0)
	if is_instance_valid(placement_audio):placement_audio.play_placement(b.kind)
	# Keep the chosen building and rotation ready for another placement.
	update_build_preview(cell)
	return true
func _input(event):
	if is_instance_valid(dialogue):dialogue.handle_input(event);return
	if is_instance_valid(travel_panel):travel_panel.handle_input(event);return
	if model==null:return
	if is_instance_valid(pet_loadout_panel):
		if event.is_action_pressed("pause") and event.is_pressed() and not event.is_echo():close_pet_loadout()
		if event is InputEventKey and event.physical_keycode not in [KEY_TAB,KEY_ENTER,KEY_SPACE,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:get_viewport().set_input_as_handled()
		return
	if is_instance_valid(equipment_hub):
		if event is InputEventKey and equipment_hub.pet_name_field.has_focus() and not event.is_action("pause"):return
		if (event.is_action_pressed("pause") or event.is_action_pressed("character_toggle")) and not event.is_echo():back_from_equipment()
		if event is InputEventKey and event.physical_keycode not in [KEY_TAB,KEY_ENTER,KEY_SPACE,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:get_viewport().set_input_as_handled()
		return
	if is_instance_valid(status_panel):
		if event.is_action_pressed("pause") and event.is_pressed() and not event.is_echo():close_status_panel()
		if event is InputEventKey and event.physical_keycode not in [KEY_TAB,KEY_ENTER,KEY_SPACE,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:get_viewport().set_input_as_handled()
		return
	if is_instance_valid(team_upgrade_picker):
		if event is InputEventKey:
			var code=event.physical_keycode if event.physical_keycode!=0 else event.keycode
			if event.pressed and not event.echo and code>=KEY_1 and code<=KEY_3:team_upgrade_picker.select(code-KEY_1)
			if code not in [KEY_TAB,KEY_ENTER,KEY_SPACE,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:get_viewport().set_input_as_handled()
		return
	if OS.has_feature("web") and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		if _sync_camera_mouse(true):
			get_viewport().set_input_as_handled();return
	if playing and not paused and not transitioning and not settings_open and not rogue_roster_open and is_instance_valid(forest_ui) and is_instance_valid(forest_ui.enemy_minimap) and forest_ui.enemy_minimap.handle_map_input(event):
		get_viewport().set_input_as_handled();return
	if is_instance_valid(forest_ui) and forest_ui.preparation_menu_input(event):
		get_viewport().set_input_as_handled();return
	if is_instance_valid(explorer_helpers) and explorer_helpers.handle_global_input(event):
		get_viewport().set_input_as_handled();return
	if is_instance_valid(map_editor) and map_editor.active:map_editor.global_input(event);return
	if settings_open:
		if event.is_action_pressed("pause") and not event.is_echo():
			if is_instance_valid(menu) and menu.find_child("CoreBalance",true,false)!=null and menu.find_child("CoreBalance",true,false).from_map:resume()
			elif is_instance_valid(menu) and (menu.find_child("SoundStudio",true,false)!=null or menu.find_child("SkillBalance",true,false)!=null or menu.find_child("CharacterBalance",true,false)!=null or menu.find_child("EnemyBalance",true,false)!=null or menu.find_child("CoreBalance",true,false)!=null or menu.find_child("ForestViewSettings",true,false)!=null):show_settings(settings_from_pause)
			elif settings_from_pause:show_pause()
			else:show_title()
			get_viewport().set_input_as_handled()
		return
	if not playing and not rogue_roster_open:return
	if is_instance_valid(army_runtime) and army_runtime.combined_committed and event is InputEventKey and not event.is_action("pause"):
		get_viewport().set_input_as_handled();return
	if event.is_action("character_toggle"):
		if event.is_pressed() and not event.is_echo():
			if rogue_roster_open:close_rogue_roster()
			else:show_equipment_hub(true)
		get_viewport().set_input_as_handled();return
	if rogue_roster_open:
		if event.is_action_pressed("pause") and not event.is_echo():close_rogue_roster()
		if event.is_action("pause"):get_viewport().set_input_as_handled()
		return
	if model.phase=="wave" and not paused and not transitioning and player.hp>0 and event.is_action("assist",true) and Hero.RogueRoster.is_crossgate_fighter(player.character_id) and player.active_ability.uses_primary_targeting():
		if event.is_pressed() and not event.is_echo():player.active_ability.cycle_primary_lock()
		get_viewport().set_input_as_handled();return
	if event is InputEventKey and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed and (event.physical_keycode==KEY_R or (event.physical_keycode==0 and event.keycode==KEY_R)):
		if event.pressed and not event.echo and not ordinary_pause:
			issue_hound_order(army_runtime.HoundOrder.DEFEND if army_runtime.hound_order==army_runtime.HoundOrder.COMBINED else army_runtime.HoundOrder.COMBINED)
		get_viewport().set_input_as_handled();return
	if event is InputEventKey and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed and not event.shift_pressed:
		var code=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if code==KEY_E:
			if event.pressed and not event.echo:preload("res://scripts/forest/forest_travel_stones.gd").open(self)
			get_viewport().set_input_as_handled();return
		if code==KEY_F:
			if event.pressed and not event.echo:
				var chest_index=exploration_loot.nearest()
				var chest_distance=player.position.distance_squared_to(exploration_loot.slots[chest_index].pos) if chest_index>=0 else INF
				var npc_distance=player.position.distance_squared_to(explorer_npcs.nearest.get("interaction_point",explorer_npcs.nearest.node.global_position)) if not explorer_npcs.nearest.is_empty() and is_instance_valid(explorer_npcs.nearest.get("node")) else INF
				if can_talk_habaru():npc_distance=minf(npc_distance,player.position.distance_squared_to(habaru_waiting.global_position))
				if can_talk_falken():npc_distance=minf(npc_distance,player.position.distance_squared_to(falken_waiting.global_position))
				if chest_index>=0 and exploration_loot.slots[chest_index].get("boss",false) and not explore_access.portal_at_chest(exploration_loot.slots[chest_index]) and chest_distance<explore_access.interaction_distance_squared() and chest_distance<=npc_distance:exploration_loot.open_nearest()
				elif explore_access.interact():pass
				elif can_talk_habaru():show_habaru_dialogue()
				elif can_talk_falken():show_falken_dialogue()
				elif explorer_npcs.interact():pass
				elif exploration_loot.open_nearest():pass
				else:issue_hound_order(army_runtime.HoundOrder.HOLD)
			get_viewport().set_input_as_handled();return
		if code==KEY_J:
			if event.pressed and not event.echo:preload("res://scripts/forest/forest_explorer_travel.gd").open(self)
			get_viewport().set_input_as_handled();return
		if code in [KEY_O,KEY_P]:
			if event.pressed and not event.echo and not ordinary_pause and not transitioning and model.phase in ["preparing","wave"]:
				if code==KEY_O:
					if not model.shrine().is_empty():
						model.base_invulnerable=not model.base_invulnerable
						forest_ui.sync();toast("Base invulnerability: "+("ON" if model.base_invulnerable else "OFF"))
				elif model.phase=="wave" and not paused:
					if army_runtime.recall_hounds():toast("Pets · Unsummoned")
					else:
						var queued:int=army_runtime.queue_hounds()
						toast("Pets · %d queued"%queued if queued>0 else "Choose pets in Q Equipment")
					forest_ui.sync_hound_health()
				else:toast("Start the battle first, then press P to summon your selected pets")
			get_viewport().set_input_as_handled();return
	if model.phase=="preparing" and not ordinary_pause and event is InputEventKey and event.shift_pressed and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
		var code=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if code>=KEY_1 and code<=KEY_5:
			if event.pressed and not event.echo:
				if code==KEY_5:recruit_worker()
				elif code in [KEY_2,KEY_3]:select_build("tower" if code==KEY_2 else "barracks")
			get_viewport().set_input_as_handled();return
	if event is InputEventKey and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed:
		var code=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if code==KEY_Z:
			if event.is_pressed() and not event.is_echo():issue_hound_order(army_runtime.HoundOrder.RETURN)
			get_viewport().set_input_as_handled();return
	if event.is_action("shuffle_map"):
		get_viewport().set_input_as_handled();return
	if event.is_action("rally_workers"):
		if not ordinary_pause and not event.is_echo():model.rally(event.is_pressed(),player.position)
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("pause") and not event.is_echo():
		if not build_kind.is_empty():build_kind="";world.preview.hide()
		elif ordinary_pause:resume()
		elif model.phase in ["preparing","wave"]:show_pause()
		get_viewport().set_input_as_handled()
func _unhandled_input(event):
	if model==null or not playing or ordinary_pause or settings_open or rogue_roster_open:return
	if is_instance_valid(map_editor) and map_editor.active:map_editor.handle_input(event);return
	if model.phase=="wave":
		return
	if model.phase!="preparing":return
	if _preparation_zoom_input(event):
		get_viewport().set_input_as_handled();return
	if is_instance_valid(explorer_helpers) and explorer_helpers.handle_map_input(event):
		get_viewport().set_input_as_handled();return
	if event is InputEventKey and not event.echo:
		var code=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if event.pressed and code==KEY_T and not build_kind.is_empty():
			build_rotation=(build_rotation+1)%4;wall_start=Vector2i(-999,-999)
			get_viewport().set_input_as_handled();return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
		pan+=preparation_pan_direction(-event.relative)*preparation_size/700.0;clamp_preparation_pan();update_preparation_camera()
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:build_kind="";world.preview.hide();wall_start=Vector2i(-999,-999)
		if event.button_index==MOUSE_BUTTON_LEFT:
			var cell=model.cell_of(ground_at(event.position)/model.falan_scale)
			if event.pressed:
				if build_kind=="wall":wall_start=cell
				elif not build_kind.is_empty():place_cell(cell)
				else:
					forest_ui.selected_id=model.occupancy.get(cell,-1)
					if model.buildings.get(forest_ui.selected_id,{}).get("kind","")=="cannon_tower":placement_audio.play_cannon("select")
			elif build_kind=="wall" and wall_start.x!=-999:
				var cells=wall_cells(cell)
				var result=model.build_wall_line(cells,build_rotation)
				if result.is_empty():toast("Wall line was not built. Check ryo, clear ground, and gate access.")
				else:
					world.sync(0)
					if is_instance_valid(placement_audio):placement_audio.play_placement("wall")
				wall_start=Vector2i(-999,-999)
		get_viewport().set_input_as_handled()
func _army_profile_clock()->int:return Time.get_ticks_usec() if is_instance_valid(army_runtime) and army_runtime.profile_enabled else 0
func _army_profile(label_:String,started:int)->int:return army_runtime.profile_mark(label_,started) if started>0 else 0
func update_build_preview(cell:Vector2i):
	var target=build_placement_target(cell);cell=target.cell
	var reason=target.error
	placement_hint=reason if not reason.is_empty() else ("Drag a wall line" if build_kind=="wall" else ("Nearby clear spot · Click to place" if target.adjusted else "Click to place"))
	if build_kind=="enemy_castle":
		if reason.is_empty():placement_hint="Free · Clears trees · Click to place"
		world.show_enemy_castle_preview(cell,build_rotation,reason.is_empty());return
	if build_kind=="wall" and wall_start.x!=-999:
		var cells=wall_cells(cell);var cost=cells.size()*model.COSTS.wall;var valid=model.gold>=cost
		for c in cells:
			if not model.placement_error("wall",c,build_rotation).is_empty():valid=false
		placement_hint="%d segments · %d ryo · Release to build"%[cells.size(),cost] if valid else "Blocked line or insufficient ryo · %d ryo"%cost
		world.show_wall_preview(cells,build_rotation,valid)
	else:world.show_preview(build_kind,cell,build_rotation,reason.is_empty())
func _process(delta):
	if model==null:return
	if combined_power_pending_phase():army_runtime.flush_presentation();forest_ui.sync();return
	if model.team_progression.pending()>0 and not army_runtime.combined_committed and not is_instance_valid(team_upgrade_picker) and playing and not ordinary_pause and not settings_open and not rogue_roster_open and not transitioning and model.phase in ["preparing","wave"] and not map_editor.active:show_team_upgrade()
	if is_instance_valid(team_upgrade_picker):return
	var cpu_clock=_army_profile_clock()
	_sync_camera_mouse()
	if is_instance_valid(map_editor) and map_editor.active:map_editor.tick(delta);return
	explorer_clock.tick(self,delta)
	if not paused and is_instance_valid(tower_arrows):tower_arrows.sync(delta)
	if is_instance_valid(native_ink_feedback):native_ink_feedback.tick(delta)
	if not ordinary_pause:
		if model.phase=="preparing":
			if playing and not transitioning and player.hp>0 and player.uses_mana():player.tick_mana(delta)
			model.tick(delta,player.position)
			var move_=Input.get_vector("move_left","move_right","move_forward","move_back")
			pan+=preparation_pan_direction(move_)*delta*preparation_size*.7
			clamp_preparation_pan();update_preparation_camera()
			if not build_kind.is_empty():
				update_build_preview(model.cell_of(ground_at(get_viewport().get_mouse_position())/model.falan_scale))
		else:
			hit_stop=maxf(0,hit_stop-delta);chain_timer-=delta
			if chain_timer<=0:chain=0
		cpu_clock=_army_profile("game_render_logic",cpu_clock)
		world.sync(delta)
		_army_profile("game_world_present",cpu_clock)
func world_update_interval()->float:
	if model.enemies.size()>=128:return 1.0/20
	if model.enemies.size()>=48 or explorer_helpers.living_count>=12:return 1.0/30
	return 0.0
func _advance_world(delta:float)->bool:
	world_step_elapsed+=maxf(0,delta)
	if world_step_elapsed+.000001<world_update_interval():return false
	model.tick(world_step_elapsed,player.position);world_step_elapsed=0;model_tick_serial+=1;return true
func _physics_process(delta):
	if combined_power_pending_phase():army_runtime.integration_tick(delta);return
	if is_instance_valid(dialogue):return
	if is_instance_valid(team_upgrade_picker):return
	if model!=null and model.phase!=last_phase:set_phase_view()
	if model==null:return
	if paused or model.phase!="wave":
		_tick_ryo(delta);return
	var cpu_clock=_army_profile_clock()
	_tick_player_respawn(delta)
	if FalanTour.cross_on_foot(self):return
	if AreaMusic.Regions.CONNECTED_VILLAGES.has(FalanTour.area(model)):sync_area_music()
	if is_instance_valid(habaru_waiting) and not habaru_dialogue_seen:
		tick_boss_host(habaru_waiting,habaru_talk_hint,can_talk_habaru(),delta)
	elif is_instance_valid(falken_waiting) and not falken_dialogue_seen:
		tick_boss_host(falken_waiting,falken_talk_hint,can_talk_falken(),delta)
	var army_pending=false;var army_prepare_ms=0.0
	if not army_runtime.integration_pending:
		army_pending=army_runtime.begin_integration(delta)
		if army_pending and cpu_clock>0:
			var after_prepare=_army_profile_clock();army_prepare_ms=(after_prepare-cpu_clock)/1000.0;cpu_clock=after_prepare
	explorer_helpers.sync_targets();cpu_clock=_army_profile("game_helper_targets",cpu_clock)
	_tick_ryo(delta);cpu_clock=_army_profile("game_loot",cpu_clock)
	model.hero_targetable=player.hp>0 and not player.rogue_untargetable()
	if army_pending:army_runtime.finish_integration()
	else:army_runtime.integration_tick(delta)
	_tick_battle_music(delta)
	cpu_clock=_army_profile("game_army_total",cpu_clock)
	if army_prepare_ms>0:
		army_runtime.profile_totals["game_army_prepare"]=float(army_runtime.profile_totals.get("game_army_prepare",0))+army_prepare_ms
		army_runtime.profile_totals["game_army_total"]=float(army_runtime.profile_totals.get("game_army_total",0))+army_prepare_ms
	var world_advanced=_advance_world(delta);cpu_clock=_army_profile("game_world_tick",cpu_clock)
	if not world_advanced:return
	for event in model.events:
		match event.kind:
			"wall_damage":wall_audio.impact(event)
			"hero_hit":player.take_hit(event.amount,(player.position-event.from).normalized(),event.get("projectile",false))
			"defender_hit":
				var defender=explorer_helpers.target_actor(event.id)
				if is_instance_valid(defender):defender.take_hit(event.amount,(defender.position-event.from).normalized(),event.get("projectile",false))
			"wounded":toast("A worker is wounded. They will return during preparation.")
			"arrow":
				tower_arrows.launch(event)
			"arrow_impact":tower_arrows.impact(event)
			"cannon_sound":placement_audio.play_cannon(event.event,event.point)
	model.events.clear();sync_enemies()
	if model.phase!=last_phase:set_phase_view()
	_army_profile("game_events",cpu_clock)
func _ryo_collectors()->Array:
	var collectors:Array=[]
	if is_instance_valid(player):
		collectors.append({"id":"player","pos":player.global_position,"hp":player.hp,"active":respawn_left<=0})
	for defender:Dictionary in model.defenders.values():
		collectors.append({"id":"ally_%s"%defender.id,"pos":defender.pos,"hp":defender.hp})
	for worker:Dictionary in model.workers.values():
		if worker.has("sheltered_building"):continue
		var height=world.Profile.TOWER_DECK_HEIGHT if worker.state=="garrison" else float(worker.get("deck_height",0))
		collectors.append({"id":"worker_%s"%worker.id,"pos":worker.pos+Vector3.UP*height,"hp":worker.hp,"state":worker.state})
	return collectors
func _ryo_clear_path(from:Vector3,to:Vector3)->bool:
	var query=PhysicsRayQueryParameters3D.create(from,to,1)
	query.hit_from_inside=true
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()
func _tick_ryo(delta:float):
	if model==null or model.ryo==null:return
	var stopped=not playing or ordinary_pause or settings_open or rogue_roster_open or transitioning or model.phase not in ["wave","preparing"] or (model.phase=="wave" and paused) or (is_instance_valid(map_editor) and map_editor.active)
	if stopped:return
	ryo_feedback_left=maxf(0,ryo_feedback_left-delta)
	# Bounties are already credited at death. Only coalesced HUD/audio feedback
	# runs here; there are no collector snapshots, pickup rays or coin updates.
	if model.ryo.take_bounty_total()>0:
		if ryo_feedback_left<=0:
			sound("pickup",.45);ryo_feedback_left=.12
		forest_ui.sync()
func sync_enemies():
	army_runtime.import_arrivals()
func forest_enemy_visible(enemy)->bool:
	if model==null:return false
	if model.visible_at(enemy.global_position/model.falan_scale):return true
	if enemy.variant!=2:return false
	# A giant can enter sight feet first, while its root is still in hidden ground.
	var radius=14.0
	var center=model.cell_of(enemy.global_position/model.falan_scale);var reach=ceili(radius/(model.CELL*model.falan_scale))
	for x in range(-reach,reach+1):
		for z in range(-reach,reach+1):
			var point=model.point(center+Vector2i(x,z))
			if Vector2(point.x*model.falan_scale-enemy.global_position.x,point.z*model.falan_scale-enemy.global_position.z).length()<=radius and model.visible_at(point):return true
	return false
func forest_point_visible(point: Vector3)->bool:return model!=null and model.visible_at(point/model.falan_scale)
func show_rogue_roster(starting: bool=false):
	if not playing and not starting:return
	if model.phase not in ["preparing","wave"] or player.hp<=0 or rogue_roster_open:return
	ensure_map_visuals()
	roster_return_pause=ordinary_pause
	player.cancel_charge(true);model.workforce.cancel_rally();Engine.time_scale=1
	ordinary_pause=true;paused=true;get_tree().paused=true
	_sync_camera_mouse()
	build_kind="";wall_start=Vector2i(-999,-999);world.preview.hide();forest_ui.hide()
	rogue_roster_open=true;rogue_pick_start=starting
	var root=menu_base()
	var picker=load("res://scripts/rogue_roster_picker.gd").new();picker.game=self
	picker.title_text="F O R E S T   S H R I N E   /   C H O O S E   Y O U R   F I G H T E R"
	picker.start_hint="Choose a fighter, then equip your character and companions before entering the map."
	picker.back_text="Q / Esc · Back to Equipment" if roster_from_equipment else "Q / Esc · Back to preparation" if model.phase=="preparing" else "Q / Esc · Back to battle"
	root.add_child(picker)
func choose_rogue_character(id: int):
	if not rogue_roster_open or id not in player.RogueRoster.selection_ids():return
	id=Hero.RogueRoster.skin_character(id,settings)
	selected_rogue_id=id
	if balance_lab_trial.is_empty():get_tree().set_meta("forest_fighter",id)
	player.select_character(id)
	var starting=rogue_pick_start
	rogue_roster_open=false;rogue_pick_start=false;clear_menu();forest_ui.show()
	if roster_from_equipment:
		roster_from_equipment=false;ordinary_pause=equipment_return_pause
		show_equipment_hub(equipment_from_game)
	elif starting:
		show_equipment_hub()
	elif roster_return_pause:show_pause()
	else:resume()
func close_rogue_roster():
	if not rogue_roster_open:return
	var starting=rogue_pick_start
	rogue_roster_open=false;rogue_pick_start=false;clear_menu();forest_ui.show()
	if roster_from_equipment:
		roster_from_equipment=false;ordinary_pause=equipment_return_pause
		show_equipment_hub(equipment_from_game)
	elif starting:show_main_menu()
	elif roster_return_pause:show_pause()
	else:resume()
func show_equipment_hub(from_game:bool=false):
	if is_instance_valid(army_runtime) and army_runtime.combined_committed:return
	if is_instance_valid(equipment_hub) or model.phase not in ["preparing","wave"] or player.hp<=0 or transitioning:return
	equipment_from_game=from_game;equipment_return_pause=ordinary_pause
	player.cancel_charge(true);model.workforce.cancel_rally();Engine.time_scale=1
	build_kind="";wall_start=Vector2i(-999,-999);world.preview.hide()
	ordinary_pause=true;paused=true;get_tree().paused=true;forest_ui.hide();_sync_camera_mouse()
	equipment_hub=preload("res://scripts/forest/equipment_hub.gd").new();equipment_hub.game=self;ui.add_child(equipment_hub)
func choose_character_from_equipment():
	if not is_instance_valid(equipment_hub) or rogue_roster_open or model.phase not in ["preparing","wave"] or player.hp<=0 or transitioning:return
	equipment_hub.hide();equipment_hub.queue_free();equipment_hub=null
	roster_from_equipment=true;ordinary_pause=equipment_return_pause
	show_rogue_roster(not equipment_from_game)
func back_from_equipment():
	if not is_instance_valid(equipment_hub):return
	equipment_hub.hide();equipment_hub.queue_free();equipment_hub=null
	if equipment_from_game:
		equipment_from_game=false
		if equipment_return_pause:show_pause()
		else:resume()
	else:show_rogue_roster(true)
func unlock_weapon_slot(owner:String)->bool:
	var gear=preload("res://scripts/forest/equipment.gd")
	if not gear.valid_wearer(owner) or not owner.begins_with("character:"):return false
	var count=gear.unlocked(owner,settings)
	if count>=gear.WEAPON_SLOTS.size():return false
	var previous=settings.weapon_slot_unlocks
	var unlocks=gear.sanitized_unlocks(previous);unlocks[owner]=count+1;settings.weapon_slot_unlocks=unlocks
	if save_settings()!=OK:settings.weapon_slot_unlocks=previous;return false
	if is_instance_valid(equipment_hub):equipment_hub.refresh()
	return true
func save_equipment_loadouts(value:Dictionary,skill_items:Dictionary,cosmetics:Dictionary,appearances:Dictionary={},spells:Variant=null,pet_skills:Variant=null)->bool:
	var clean=preload("res://scripts/forest/equipment.gd").sanitized(value)
	var clean_skills=preload("res://scripts/forest/equipment.gd").sanitized(skill_items,"skill")
	var clean_cosmetics=preload("res://scripts/forest/equipment.gd").sanitized_cosmetics(cosmetics)
	if clean!=value or clean_skills!=skill_items or clean_cosmetics!=cosmetics or not preload("res://scripts/forest/equipment.gd").slots_unlocked(clean,settings):return false
	if spells!=null and (not spells is Dictionary or preload("res://scripts/spells/spell_catalog.gd").valid_loadouts(spells)!=spells):return false
	if pet_skills!=null and (not pet_skills is Dictionary or preload("res://scripts/forest/pet_catalog.gd").sanitized_skills(pet_skills)!=pet_skills):return false
	for owner in clean:
		for id in clean[owner].values():
			if id in preload("res://scripts/forest/equipment.gd").CHEST_WEAPONS and not preload("res://scripts/forest/equipment.gd").test_all_weapons and id not in settings.chest_swords:return false
	var changed_characters=[]
	for setting in appearances:
		var matched=false
		for character in Hero.RogueRoster.CROSSGATE:
			if Hero.RogueRoster.skin_setting(character)!=setting or str(setting).is_empty():continue
			if not appearances[setting] is int or not Hero.RogueRoster.skin_catalog(character).has(appearances[setting]):return false
			changed_characters.append(character);matched=true;break
		if not matched:return false
	var previous=settings.duplicate()
	var proposed=settings.duplicate();proposed.merge(appearances,true)
	if spells!=null and not preload("res://scripts/forest/equipment.gd").skill_weapon_error(clean,spells,Hero.RogueRoster.skin_character(player.character_id,proposed),proposed).is_empty():return false
	settings.gear_loadouts=clean;settings.skill_item_loadouts=clean_skills;settings.cosmetic_loadouts=clean_cosmetics
	settings.merge(appearances,true)
	if spells!=null:settings.spell_loadouts=spells
	if pet_skills!=null:settings.forest_pet_skills=pet_skills
	if save_settings()!=OK:
		settings.merge(previous,true);return false
	for character in changed_characters:
		if not player.character_models.has(character):continue
		cancel_skin_loadout(character)
		var visual=player.character_models[character];var id=Hero.RogueRoster.selected_skin(character,settings)
		if character==Hero.RogueRoster.KAZI_ID:visual.set_kaz_skin(id)
		elif Hero.RogueRoster.is_shin(character):visual.set_shin_skin(id)
		else:visual.set_variant_skin(id)
		apply_skin_loadout(character)
	var selected=Hero.RogueRoster.skin_character(player.character_id,settings)
	if selected!=player.character_id:player.select_character(selected)
	if balance_lab_trial.is_empty():get_tree().set_meta("forest_fighter",player.character_id)
	preload("res://scripts/forest/equipment.gd").apply(player)
	if is_instance_valid(explorer_helpers) and explorer_helpers.legendary_heroes!=null:
		for recruit in explorer_helpers.legendary_heroes.bodies:
			if Hero.RogueRoster.is_crossgate_fighter(recruit.character_id):recruit.model.refresh_cosmetics()
	if spells!=null:
		player.active_ability.cancel(true)
		if Hero.RogueRoster.has_crossgate_throws(player.character_id):player.active_ability.disable_assassination()
		player.spell_loadout.interrupt();player.spell_loadout.prepare()
	if pet_skills!=null:army_runtime.reconcile_pet_loadout()
	return true
func enter_equipped_map():
	if not is_instance_valid(equipment_hub):return
	if equipment_from_game:
		back_from_equipment();return
	ensure_map_visuals()
	equipment_hub.hide();equipment_hub.queue_free();equipment_hub=null
	playing=true;forest_ui.show();set_phase_view()
	army_runtime.prepare_navigation()
	start_wave()
	if OS.has_feature("web"):
		toast("Click to capture the mouse · Share this page address to invite friends" if web_coop.connected else "Click the city to capture the mouse")
func show_pause():
	if is_instance_valid(team_upgrade_picker):return
	if model==null or model.phase not in ["preparing","wave"]:return
	settings_open=false;clear_menu();forest_ui.show()
	ordinary_pause=true;paused=true;get_tree().paused=true;model.workforce.cancel_rally();Engine.time_scale=1
	if not player.combined_power_busy():player.cancel_charge(true)
	_sync_camera_mouse()
	forest_ui.show_overlay("REST A MOMENT","",true)
func resume():
	if is_instance_valid(team_upgrade_picker):return
	if model.phase not in ["preparing","wave"]:return
	forest_ui.view_settings_preview=false
	settings_open=false;clear_menu();forest_ui.show()
	ordinary_pause=false;forest_ui.close_overlay();paused=model.phase!="wave";get_tree().paused=paused
	_sync_camera_mouse()
func award_team_kill(reward_tenths:int=10,source_id:int=0,enemy_id:int=0):
	if not playing or paused or transitioning or model.phase!="wave":return
	var progression=model.team_progression
	var points_before:int=progression.stat_points
	var gained=progression.award_enemy(reward_tenths)
	var pets_leveled:bool=army_runtime.award_pet_kill(source_id,reward_tenths,enemy_id)
	if gained>0:
		if player.hp>0:player.refresh_max_health(true)
		var points:int=progression.stat_points-points_before
		toast("Level %d · +%d %s · Q: Equipment / Upgrades"%[progression.level,points,"point" if points==1 else "points"])
	if gained>0 or pets_leveled:sound("team_level_up",.8)
func show_pet_loadout():
	if is_instance_valid(pet_loadout_panel) or is_instance_valid(status_panel) or ((not playing or ordinary_pause) and not is_instance_valid(equipment_hub)) or settings_open or rogue_roster_open or transitioning or is_instance_valid(team_upgrade_picker) or map_editor.active or model.phase not in ["wave","preparing"] or player.hp<=0:return
	ordinary_pause=true;paused=true;get_tree().paused=true;Engine.time_scale=1
	model.workforce.cancel_rally();player.cancel_charge(true);player.rogue_controls.reset()
	forest_ui.close_guard_shop();_sync_camera_mouse()
	pet_loadout_panel=preload("res://scripts/forest/pet_loadout_panel.gd").new();pet_loadout_panel.game=self;ui.add_child(pet_loadout_panel)
func close_pet_loadout():
	if not is_instance_valid(pet_loadout_panel):return
	pet_loadout_panel.hide();pet_loadout_panel.queue_free();pet_loadout_panel=null
	if is_instance_valid(equipment_hub):equipment_hub.refresh_party()
	else:resume()
func save_pet_loadout(selection,skills=null)->bool:
	var previous=settings.forest_pet_loadout
	var previous_skills=settings.forest_pet_skills
	settings.forest_pet_loadout=preload("res://scripts/forest/pet_catalog.gd").sanitized(selection)
	if skills!=null:settings.forest_pet_skills=preload("res://scripts/forest/pet_catalog.gd").sanitized_skills(skills)
	if save_settings()!=OK:
		settings.forest_pet_loadout=previous;settings.forest_pet_skills=previous_skills;return false
	army_runtime.reconcile_pet_loadout();army_runtime.prepare_pet_navigation();forest_ui.sync();return true
func save_pet_name(key:String,value:String)->bool:
	if SkillPets.skin(key)<0 or key not in settings.forest_pet_loadout:return false
	var previous:Dictionary=settings.forest_pet_names
	var names=previous.duplicate()
	var name_=SkillPets.clean_name(value)
	if name_.is_empty():names.erase(key)
	else:names[key]=name_
	if names==previous:return true
	settings.forest_pet_names=names
	if save_settings()==OK:return true
	settings.forest_pet_names=previous
	return false
func show_status_panel():
	if is_instance_valid(status_panel) or not playing or ordinary_pause or settings_open or rogue_roster_open or transitioning or is_instance_valid(team_upgrade_picker) or map_editor.active or model.phase not in ["wave","preparing"] or player.hp<=0:return
	ordinary_pause=true;paused=true;get_tree().paused=true;Engine.time_scale=1
	model.workforce.cancel_rally();player.cancel_charge(true);player.rogue_controls.reset()
	forest_ui.close_guard_shop();_sync_camera_mouse()
	status_panel=preload("res://scripts/forest/character_status_panel.gd").new();status_panel.game=self;ui.add_child(status_panel)
func close_status_panel():
	if not is_instance_valid(status_panel):return
	status_panel.hide();status_panel.queue_free();status_panel=null;resume()
func spend_pet_stat(_key:String,_id:String)->bool:return false
func spend_level_stat(id:String)->bool:
	if id in ["critical_chance","dodge_chance","counter_chance"] and player.combat_tuning(id)>=100:return false
	if (not is_instance_valid(status_panel) and not is_instance_valid(equipment_hub)) or (not playing and not is_instance_valid(equipment_hub)) or model.phase not in ["wave","preparing"] or player.hp<=0 or not model.team_progression.spend_stat(id):return false
	player.refresh_max_health(true);forest_ui.sync();return true
func spend_level_skill(id:String)->bool:
	if not is_instance_valid(status_panel) or not playing or model.phase not in ["wave","preparing"] or player.hp<=0:return false
	if id.is_empty() or not SkillBalance.active_slots(player).has(id) or SkillBalance.rules_for(player,id).is_empty():return false
	var progression=model.team_progression
	var level_=SkillBalance.level_for(player,id)
	if progression.stat_points<=0 or level_>=SkillBalance.Levels.MAX_LEVEL:return false
	if not SkillBalance.set_level(player,id,level_+1):return false
	progression.stat_points-=1;forest_ui.sync();return true
func spend_pet_skill(pet_key:String,id:String)->bool:
	if not is_instance_valid(status_panel) or not playing or model.phase not in ["wave","preparing"] or player.hp<=0:return false
	var pets=preload("res://scripts/forest/pet_catalog.gd")
	if pet_key not in pets.sanitized(settings.forest_pet_loadout) or id.is_empty() or id not in pets.skill_slots(pets.sanitized_skills(settings.forest_pet_skills),pet_key):return false
	if SkillBalance.Levels.stats(id,1).is_empty():return false
	var progression=model.team_progression;var level_=SkillBalance.pet_level_for(progression,pet_key,id)
	if progression.stat_points<=0 or level_>=SkillBalance.Levels.MAX_LEVEL:return false
	set_pet_skill_level(pet_key,id,level_+1)
	progression.stat_points-=1;forest_ui.sync();return true

func set_pet_skill_level(pet_key:String,id:String,level_:int):
	var levels:Dictionary=model.team_progression.pet_skill_levels.get_or_add(pet_key,{})
	levels[SkillBalance.Levels.family(id)]=level_
	if army_runtime.pet_skills==null:return
	var caster=army_runtime.pet_skills.casters.get(pet_key)
	if is_instance_valid(caster):caster.prepare_skill_count(id)

func skill_card_level(target:String)->int:
	var id=target.get_slice("|",0)
	var pet_key=skill_card_pet(target)
	return SkillBalance.level_for(player,id) if pet_key.is_empty() else SkillBalance.pet_level_for(model.team_progression,pet_key,id)

func skill_card_pet(target:String)->String:
	return target.get_slice("|",1) if target.contains("|") else ""

func skill_card_targets()->Array[String]:
	var targets:Array[String]=[]
	var families:Dictionary={}
	var progression=model.team_progression
	for id in SkillBalance.active_slots(player):
		if id.is_empty() or SkillBalance.rules_for(player,id).is_empty() or not progression.skill_card_available(id,skill_card_level(id),SkillBalance.Levels.MAX_LEVEL):continue
		var family=SkillBalance.Levels.family(id)
		if families.has(family):continue
		families[family]=true;targets.append(id)
	for pet_key in SkillPets.sanitized(settings.forest_pet_loadout):
		for id in SkillPets.skill_slots(settings.forest_pet_skills,pet_key):
			if not id.is_empty() and not SkillBalance.Levels.stats(id,1).is_empty():
				var target:String=id+"|"+pet_key
				if progression.skill_card_available(target,skill_card_level(target),SkillBalance.Levels.MAX_LEVEL):targets.append(target)
	return targets

func skill_upgrade_targets()->Array[String]:
	var progression=model.team_progression
	var targets:Array[String]=[]
	if not player.uses_mana():return targets
	for id in SkillBalance.active_slots(player):
		if id.is_empty() or not SkillBalance.can_use_equipped_skill(player,id):continue
		var skill=LabValues.canonical_skill(id)
		if not SkillBalance.all().has(skill):continue
		for kind in SkillBalance.UPGRADE_KINDS:
			var target:String=kind+":"+skill
			if not target in targets and progression.skill_upgrade_available(target,skill_upgrade_runtime_value(target)):
				targets.append(target)
	return targets

func skill_upgrade_runtime_value(target:String)->float:
	var progression=model.team_progression
	var kind:String=progression.skill_upgrade_type(target)
	var id:String=progression.skill_upgrade_id(target)
	if kind=="count":return SkillBalance.effective(player,id,"count")
	if kind=="explosion":return float(progression.skill_upgrade_bonuses.get(target,0.0))
	if kind=="mana":return player.skill_mana_cost(id)
	var base=SkillBalance.cooldown_baseline(id,player.accessory_bonuses)
	return 0.0 if base<0.0 or player.ignores_character_cooldowns() else player.lab_skill(id,"cooldown",base)

func skill_upgrade_display(target:String,rarity:int)->String:
	var progression=model.team_progression
	var before=skill_upgrade_runtime_value(target)
	if progression.skill_upgrade_type(target)=="count":
		var gain=progression.skill_upgrade_gain(progression.balance_cards,target,rarity)
		return "Attacks +%d\n%d → %d / cast"%[int(gain),int(before),mini(128,int(before+gain))]
	if progression.skill_upgrade_type(target)=="explosion":
		var gain=progression.skill_upgrade_gain(progression.balance_cards,target,rarity)
		return "Explosion +%d\n%d → %d extra targets / hit"%[int(gain),int(before),int(before+gain)]
	var after=maxf(0.0,before-progression.skill_upgrade_gain(progression.balance_cards,target,rarity))
	var unit="MP" if progression.skill_upgrade_type(target)=="mana" else "s"
	return "%s → %s %s"%[String.num(before,3).trim_suffix(".0"),String.num(after,3).trim_suffix(".0"),unit]

func roll_team_upgrade():
	var progression=model.team_progression
	var stats:Array[String]=[]
	for id in progression.stat_card_ids(progression.survival_card_upgrades):
		if id.ends_with("_chance") and player.combat_tuning(id)>=100:continue
		if id=="attack_speed" and player.attack_speed_multiplier()>=player.ATTACK_SPEED_CAP:continue
		stats.append(id)
	var targets=skill_card_targets()
	targets.append_array(skill_upgrade_targets())
	progression.roll_offer(targets,stats)
	if not balance_lab_trial.is_empty():
		var names=PackedStringArray()
		for i in progression.offer.size():
			var target:String=progression.offer[i]
			if target.begins_with("stat/"):
				var stat=target.trim_prefix("stat/")
				var card:Dictionary=progression.stat_card(stat)
				var next_rank:int=int(progression.stat_card_ranks.get(stat,0))+1
				names.append("%s +%s%s"%[card.title,String.num(progression.stat_card_rank_gain(progression.balance_cards,stat,next_rank),3),card.get("unit","")])
			else:
				var rarity:int=progression.offer_rarities[i]
				if progression.skill_upgrade_type(target)!="level":
					var skill:String=progression.skill_upgrade_id(target)
					names.append("%s %s · %s"%[progression.RARITIES[rarity],SkillBalance.all()[skill].name,skill_upgrade_display(target,rarity)])
					continue
				var next=mini(progression.skill_card_max(target,SkillBalance.Levels.MAX_LEVEL),skill_card_level(target)+progression.skill_card_gain(progression.balance_cards,target,rarity))
				var pet=skill_card_pet(target)
				var owner="" if pet.is_empty() else " · "+SkillPets.display_name(SkillPets.skin(pet),settings.forest_pet_names)
				names.append("%s %s%s Lv %d → %d"%[progression.RARITIES[rarity],SkillBalance.all()[target.get_slice("|",0)].name,owner,skill_card_level(target),next])
		record_balance_trial("cards","Level %d offers · %s"%[progression.choice_level()," | ".join(names) if not names.is_empty() else "No eligible cards. XP and stat points retained."])

func card_stat_runtime_value(stat:String)->float:
	match stat:
		"attack":return SkillBalance.basic_damage({},player)
		"attack_speed":return player.attack_speed_multiplier()
		"vitality":return player.max_hp
		"max_mana":return player.max_mana
		"mana_regen":return player.mana_regeneration()
		"health_regen":return player.health_regeneration()
		"defense":return model.team_progression.stat_defense()+player.extra_defense()
		"magic_defense":return model.team_progression.stat_magic_defense()+player.extra_defense(true)
		_:return player.combat_tuning(stat)

func show_team_upgrade():
	var progression=model.team_progression
	if progression.pending()<=0 or player.hp<=0 or is_instance_valid(team_upgrade_picker):return
	if progression.offer.is_empty():roll_team_upgrade()
	if progression.offer.is_empty():
		progression.skip_offers();return
	ordinary_pause=true;paused=true;get_tree().paused=true;Engine.time_scale=1
	model.workforce.cancel_rally();player.cancel_charge(true);player.rogue_controls.reset()
	_sync_camera_mouse()
	forest_ui.close_overlay();forest_ui.close_guard_shop()
	team_upgrade_picker=preload("res://scripts/forest/team_upgrade_picker.gd").new();team_upgrade_picker.game=self
	ui.add_child(team_upgrade_picker)
func choose_team_upgrade(id:String,offered_level:int)->bool:
	var progression=model.team_progression
	if not is_instance_valid(team_upgrade_picker) or model.phase not in ["wave","preparing"] or not progression.can_choose(id,offered_level):return false
	var stat=id.trim_prefix("stat/") if id.begins_with("stat/") else ""
	var utility:bool=progression.skill_upgrade_type(id)!="level"
	var utility_text:=""
	if utility:
		var rarity:int=progression.offer_rarities[progression.offer.find(id)]
		utility_text=skill_upgrade_display(id,rarity)
	var before:float=progression.stat_card_bonus(stat) if not stat.is_empty() else 0.0 if utility else skill_card_level(id)
	var actual_before:float=card_stat_runtime_value(stat) if not balance_lab_trial.is_empty() and not stat.is_empty() else 0.0
	if stat.is_empty() and not utility:
		var skill=id.get_slice("|",0)
		var pet_key=skill_card_pet(id)
		var gain:int=progression.skill_card_gain(progression.balance_cards,id,progression.offer_rarities[progression.offer.find(id)])
		var next=mini(progression.skill_card_max(id,SkillBalance.Levels.MAX_LEVEL),int(before)+gain)
		if pet_key.is_empty():
			if not SkillBalance.set_level(player,skill,next):return false
		else:set_pet_skill_level(pet_key,skill,next)
	progression.choose(id,offered_level)
	if progression.skill_upgrade_type(id)=="count":prepare_skill_count(progression.skill_upgrade_id(id))
	if id=="stat/vitality":player.refresh_max_health(true)
	if id=="stat/max_mana":player.refresh_max_mana(true)
	if id in ["stat/max_mana","stat/mana_regen"] or (utility and progression.skill_upgrade_id(id)==SkillBalance.Catalog.BARRAGE_SHADOWS):
		prepare_survival_shadow_pool()
	if not balance_lab_trial.is_empty():
		if utility:
			record_balance_trial("cards","Picked %s · %s"%[SkillBalance.all()[progression.skill_upgrade_id(id)].name,utility_text])
		elif stat.is_empty():
			var pet=skill_card_pet(id)
			var owner="" if pet.is_empty() else " · "+SkillPets.display_name(SkillPets.skin(pet),settings.forest_pet_names)
			record_balance_trial("cards","Picked %s%s · Lv %d → %d"%[SkillBalance.all()[id.get_slice("|",0)].name,owner,int(before),skill_card_level(id)])
		else:
			var card:Dictionary=progression.stat_card(stat)
			var unit:String="×" if stat=="attack_speed" else "%" if stat.ends_with("_chance") else " HP" if stat=="vitality" else card.get("unit","")
			record_balance_trial("cards","Picked %s · gameplay %s → %s%s · card bonus %s → %s%s"%[
				card.title,String.num(actual_before,3),String.num(card_stat_runtime_value(stat),3),unit,
				String.num(before,3),String.num(progression.stat_card_bonus(stat),3),card.get("unit","")])
	if progression.pending()>0:roll_team_upgrade()
	if not progression.offer.is_empty():team_upgrade_picker.refresh()
	else:
		progression.skip_offers()
		team_upgrade_picker.hide();team_upgrade_picker.queue_free();team_upgrade_picker=null
		ordinary_pause=false;paused=model.phase!="wave";get_tree().paused=paused;_sync_camera_mouse()
	forest_ui.sync()
	return true

func prepare_survival_shadow_pool():
	if not model.team_progression.survival_card_upgrades or not is_instance_valid(player.active_ability):return
	var mirrors=player.active_ability.get("mirrors")
	if mirrors!=null and mirrors.shadow_barrage and mirrors.has_survival_overlap_upgrade():mirrors.prepare_count()

func switch_balance_trial():
	if balance_lab_trial.is_empty():return
	var next=balance_lab_trial.duplicate(true)
	next.stock=not next.stock
	next.values=preload("res://scripts/forest/survival_custom_waves.gd").stock_values(next.draft) if next.stock else next.draft
	get_tree().set_meta("balance_lab_trial",next)
	restart_area()

func restart_area():
	if is_instance_valid(east_gate_survival) and east_gate_survival.enabled():
		get_tree().set_meta("east_gate_survival_retry",true)
	get_tree().paused=false;get_tree().change_scene_to_file.call_deferred("res://scenes/forest_shrine.tscn")
func show_main_menu():
	if not balance_lab_trial.is_empty():
		var saved_layout:Dictionary=balance_lab_trial.get("return_layout",{})
		for key in LAB_LAYOUT_META:
			if saved_layout.has(key):get_tree().set_meta(key,saved_layout[key])
			else:get_tree().remove_meta(key)
		get_tree().remove_meta("balance_lab_trial")
		get_tree().set_meta("balance_lab_return",true)
	get_tree().paused=false
	get_tree().change_scene_to_file.call_deferred("res://scenes/forest_title.tscn")
func defeat():
	if model.phase!="wave" or respawn_left>0:return
	if model.survival_run:
		if player.hp>0:return
		model.phase="defeat"
	else:respawn_left=PLAYER_RESPAWN_DELAY
	model.hero_targetable=false
	player.cancel_charge(player.character_id in [31,32,33]);player.reset_auto_attack();player.velocity=Vector3.ZERO
	if player.character_id in [16,17,30,31,32,33]:player.active_ability.die()
	hit_stop=0;Engine.time_scale=1
	_sync_camera_mouse();forest_ui.sync()
func _tick_player_respawn(delta:float):
	if respawn_left<=0:return
	if not playing or model.phase not in ["wave","preparing"]:
		respawn_left=0.0;return
	if paused or ordinary_pause or settings_open or rogue_roster_open:return
	respawn_left=maxf(0,respawn_left-delta)
	if respawn_left<=0:_respawn_player()
func _player_respawn_point()->Vector3:
	# Saved maps and player construction can cover the usual home position.
	# Check both navigation and the real body shape before restoring control.
	var body_shape:CollisionShape3D
	for child in player.get_children():
		if child is CollisionShape3D:body_shape=child;break
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=body_shape.shape;query.collision_mask=player.collision_mask
	query.exclude=[player.get_rid()]
	for radius in range(model.ALLIED_REGION.size.x):
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				if maxi(absi(x),absi(z))!=radius:continue
				var cell=PLAYER_SPAWN_CELL+Vector2i(x,z)
				if not model.ALLIED_REGION.has_point(cell) or not model.allied_grid.region.has_point(cell) or model.occupancy.has(cell) or model.allied_grid.is_point_solid(cell):continue
				var authored=model.point(cell)
				if not model.terrain.disk_clear(authored,.5*player.growth_multiplier()/model.falan_scale):continue
				var point=authored*model.falan_scale+Vector3.UP*.15
				var body_transform=player.global_transform;body_transform.origin=point
				query.transform=body_transform*body_shape.transform
				if player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return point
	return Vector3.INF
func _respawn_player():
	if model.phase not in ["wave","preparing"] or model.shrine().is_empty():respawn_left=0.0;return
	var point=_player_respawn_point()
	if point==Vector3.INF:
		respawn_left=.25;return
	reset_player_at(point)
	player.refresh_max_health();player.hp=player.max_hp;player.mana=player.max_mana;player.skullpion_poison_left=0;player.confusion_left=0;player.clear_cursed_afflictions()
	player.invuln=PLAYER_RESPAWN_PROTECTION
	player.reset_auto_attack();player.combat_aim_left=0
	respawn_left=0.0;model.hero_targetable=true
	_sync_camera_mouse()
	forest_ui.sync()
func toast(words: String):
	if is_instance_valid(forest_ui):forest_ui.notify(words)
func drop_powerup(_point: Vector3):pass
func damage_number(p: Vector3,amount: int,heavy: bool,critical: bool=false):
	if not forest_point_visible(p):return
	if critical and is_instance_valid(crowd) and is_instance_valid(crowd.army):
		crowd.army.presentation.critical_burst(p)
	super.damage_number(p,amount,heavy,critical)
func burst(p: Vector3,color: Color,count: int,scale_factor: float=1.0):
	if forest_point_visible(p):super.burst(p,color,count,scale_factor)
func confirm_impact(victim: Ninja,p: Vector3,direction: Vector3,strength: int,projectile: bool,source_character:int=0,spawn_visuals: bool=true,impact_sample:AudioStream=null,primary_feedback:bool=true,impact_cue:String="",impact_ticket:Dictionary={}):
	if not forest_point_visible(p):return
	super.confirm_impact(victim,p,direction,strength,projectile,source_character,spawn_visuals,impact_sample,primary_feedback,impact_cue,impact_ticket)
func impact_effect(p: Vector3,direction: Vector3,strength: int):
	if forest_point_visible(p):super.impact_effect(p,direction,strength)

func wall_cells(end: Vector2i)->Array:
	var change=end-wall_start;var horizontal=build_rotation%2==0
	var distance=change.x if horizontal else change.y
	var span: int=model.SIZES.wall.x
	var cells=[]
	for i in range(mini(absi(distance)/span+1,40)):
		var offset=signi(distance)*i*span
		cells.append(wall_start+(Vector2i(offset,0) if horizontal else Vector2i(0,offset)))
	return cells

func apply_music_setting():
	# The preference controls gameplay music; the title and its menus stay silent.
	if not playing or is_instance_valid(music) and music.stream==null:
		if is_instance_valid(music):music.stop()
		return
	super.apply_music_setting()

func _tick_battle_music(delta:float):
	if is_instance_valid(east_gate_survival) and east_gate_survival.enabled():
		var key=east_gate_survival.music_key()
		var changed=(battle_music_left>0)!=(key=="b0") or (boss_music_left>0)!=(key=="b1")
		battle_music_left=1. if key=="b0" else 0.;boss_music_left=1. if key=="b1" else 0.
		if changed:sync_area_music()
		return
	# Probe the native spatial index after integration, never the whole army.
	var was_battle=battle_music_left>0
	var was_boss=boss_music_left>0
	battle_music_left=maxf(0,battle_music_left-delta)
	boss_music_left=maxf(0,boss_music_left-delta)
	battle_music_probe-=delta
	if battle_music_probe<=0:
		battle_music_probe=AreaMusic.BATTLE_PROBE_INTERVAL
		if player.hp>0:
			var radius=AreaMusic.BATTLE_RADIUS*model.falan_scale
			var center=player.global_position
			var boss_radius=AreaMusic.BOSS_RADIUS*model.falan_scale
			for id in army_runtime.boss_handles:
				var boss:Dictionary=army_runtime.unit_state(army_runtime.boss_handles[id])
				if not boss.is_empty() and boss.hp>0 and center.distance_squared_to(boss.position)<=boss_radius*boss_radius:
					boss_music_left=AreaMusic.BATTLE_HOLD;break
			var bounds=AABB(center-Vector3.ONE*radius,Vector3.ONE*radius*2)
			for handle in army_runtime.query_aabb(bounds,0):
				var enemy:Dictionary=army_runtime.unit_state(handle)
				if not enemy.is_empty() and enemy.hp>0 and center.distance_squared_to(enemy.position)<=radius*radius:
					battle_music_left=AreaMusic.BATTLE_HOLD;break
	if was_boss!=(boss_music_left>0) or was_battle!=(battle_music_left>0):sync_area_music()

func sync_area_music():
	var at=Vector2(player.position.x,player.position.z)/model.falan_scale
	var survival=is_instance_valid(east_gate_survival) and east_gate_survival.enabled()
	var stream:AudioStream=AreaMusic.STREAMS.get(AreaMusic.key("east_gate" if survival else FalanTour.area(model),model.falan_floor,at))
	var encounter=model.phase=="wave" and (boss_music_left>0 or battle_music_left>0)
	if survival:
		var key=east_gate_survival.music_key()
		stream=AreaMusic.STREAMS[key];encounter=key in ["b0","b1"]
	elif encounter:stream=AreaMusic.STREAMS.b1 if boss_music_left>0 else AreaMusic.STREAMS.b0
	if music.stream==stream:return
	if encounter and music.stream!=AreaMusic.STREAMS.b0 and music.stream!=AreaMusic.STREAMS.b1:
		music_resume_stream=music.stream;music_resume_position=music.get_playback_position()
	music.stop()
	music.stream=stream
	if stream!=null:music.stream.loop=true
	apply_music_setting()
	if not encounter:
		if stream==music_resume_stream and music.playing:music.seek(music_resume_position)
		music_resume_stream=null;music_resume_position=0.0

func menu_base()->Control:
	var root=super.menu_base();root.theme=preload("res://scripts/forest/preparation_skin.gd").theme()
	root.get_child(0).color=Color(.06,.09,.11,.24 if playing else .20)
	return root
func button_at(parent:Control,words:String,p:Vector2,action:Callable,width:float=300)->Button:
	var button=super.button_at(parent,words,p,action,width)
	preload("res://scripts/forest/preparation_skin.gd").apply_button(button)
	return button
func show_title():
	if playing:save_settings()
	battle_music_left=0.0;boss_music_left=0.0;battle_music_probe=0.0;music_resume_stream=null;music_resume_position=0.0
	if is_instance_valid(equipment_hub):equipment_hub.hide();equipment_hub.queue_free();equipment_hub=null
	clear_dialogue()
	if model!=null:model.team_progression.skill_food_stacks=0
	if is_instance_valid(exploration_loot):exploration_loot.clear();exploration_loot.opened_chests.clear();exploration_loot.boss_contents.clear()
	if is_instance_valid(explore_access):explore_access.reset_run()
	if is_instance_valid(player):player.clear_food_buffs()
	respawn_left=0.0
	if is_instance_valid(explorer_helpers):explorer_helpers.clear()
	settings_open=false
	playing=false;ordinary_pause=true;paused=true;get_tree().paused=true
	apply_music_setting()
	_sync_camera_mouse()
	forest_ui.hide();update_preparation_camera();rogue_feedback.set_enabled(false)
	world.ground_material.set_shader_parameter("show_grid",false)
	var root=menu_base()
	var title_ui=preload("res://scripts/forest/forest_title_ui.gd").new();title_ui.game=self;root.add_child(title_ui)
func show_settings(from_pause: bool):
	ensure_map_visuals()
	settings_open=true;settings_from_pause=from_pause
	ordinary_pause=true;paused=true;get_tree().paused=true
	model.workforce.cancel_rally();Engine.time_scale=1
	if not player.combined_power_busy():player.cancel_charge(true)
	_sync_camera_mouse()
	forest_ui.view_settings_preview=false;forest_ui.close_overlay();forest_ui.hide()
	super.show_settings(from_pause)
	var cards=CheckButton.new()
	cards.name="ForestLevelUpCardsToggle"
	cards.text="Level-up Cards"
	cards.tooltip_text="Choose a skill or stat upgrade when your character levels up. Character XP and earned upgrades stay when cards are off."
	cards.position=Vector2(710,549);cards.size=Vector2(390,48)
	cards.add_theme_font_size_override("font_size",20)
	cards.button_pressed=settings.forest_level_up_cards
	menu.add_child(cards)
	cards.toggled.connect(func(enabled):
		settings.forest_level_up_cards=enabled
		model.team_progression.cards_enabled=enabled
		save_settings())
	var canvas=Control.new();canvas.name="SettingsCanvas";canvas.size=Vector2(1440,800);menu.add_child(canvas)
	var frame=Panel.new();frame.position=Vector2(64,112);frame.size=Vector2(1352,620)
	frame.add_theme_stylebox_override("panel",forest_ui.PreparationSkin.panel());canvas.add_child(frame)
	for child in menu.get_children():
		if child!=canvas and child!=menu.get_child(0):child.reparent(canvas,false)
	var fit=func():
		var factor=minf(1.0,minf((canvas.get_parent().size.x-24)/1440,(canvas.get_parent().size.y-24)/800))
		canvas.scale=Vector2.ONE*factor;canvas.position=(canvas.get_parent().size-canvas.size*factor)*.5
	menu.resized.connect(fit);fit.call()
func load_settings():
	super.load_settings()
	explorer_clock.load_hour(settings.explorer_hour)
	if model!=null:
		model.team_progression.cards_enabled=settings.forest_level_up_cards
	apply_forest_view_settings()
func save_settings()->Error:
	if not balance_lab_trial.is_empty():return OK
	settings.explorer_hour=explorer_clock.hour
	return super.save_settings()
func _exit_tree():
	if playing and not settings.is_empty():save_settings()
	explorer_clock.restore()
	super._exit_tree()
func apply_forest_view_settings():
	if is_instance_valid(camera_rig):
		camera_rig.distance=settings.forest_camera_distance
		camera_rig.combat_camera_angle=deg_to_rad(settings.forest_camera_angle)
		camera_rig.character_screen_offset=settings.forest_character_screen_offset
		if model!=null and playing and model.phase=="wave":
			camera_rig.current_distance=camera_rig.combat_distance();camera_rig.update_camera(0,true)
	if is_instance_valid(forest_ui):forest_ui.sync()
func set_forest_camera_distance(value):
	settings.forest_camera_distance=ViewPreferences.bounded(value,ViewPreferences.CAMERA_DEFAULT,ViewPreferences.CAMERA_MIN,ViewPreferences.CAMERA_MAX)
	apply_forest_view_settings();save_settings()
func set_forest_camera_angle(value):
	settings.forest_camera_angle=ViewPreferences.bounded(value,ViewPreferences.CAMERA_ANGLE_DEFAULT,ViewPreferences.CAMERA_ANGLE_MIN,ViewPreferences.CAMERA_ANGLE_MAX)
	apply_forest_view_settings();save_settings()
func set_forest_hud_scale(value):
	settings.forest_hud_scale=ViewPreferences.bounded(value,ViewPreferences.HUD_DEFAULT,ViewPreferences.HUD_MIN,ViewPreferences.HUD_MAX)
	if is_instance_valid(forest_ui):forest_ui.sync()
	save_settings()
func set_forest_character_screen_offset(value):
	settings.forest_character_screen_offset=ViewPreferences.bounded(value,ViewPreferences.CHARACTER_OFFSET_DEFAULT,ViewPreferences.CHARACTER_OFFSET_MIN,ViewPreferences.CHARACTER_OFFSET_MAX)
	apply_forest_view_settings();save_settings()
func set_forest_show_crosshair(value):
	settings.forest_show_crosshair=value if value is bool else true
	if is_instance_valid(forest_ui):forest_ui.reticle.queue_redraw()
	save_settings()
func show_view_settings(from_pause: bool):
	ensure_map_visuals()
	settings_open=true;settings_from_pause=from_pause;ordinary_pause=true;paused=true;get_tree().paused=true
	model.workforce.cancel_rally();Engine.time_scale=1;_sync_camera_mouse()
	if not player.combined_power_busy():player.cancel_charge(true)
	forest_ui.close_overlay();forest_ui.view_settings_preview=true;forest_ui.show();forest_ui.sync()
	var root=menu_base();root.get_child(0).color.a=.22
	var controls=preload("res://scripts/forest/forest_view_settings.gd").new();controls.game=self;controls.from_pause=from_pause;root.add_child(controls)
func show_lab():
	if not playing and LabValues.enabled():show_balance_lab()

func show_balance_lab():
	if playing or not LabValues.enabled():return
	var root=menu_base()
	var lab=preload("res://scripts/forest/balance_lab_ui.gd").new()
	lab.game=self
	root.add_child(lab)

func launch_balance_trial(recipe:Dictionary):
	if playing or not LabValues.enabled():return
	var trial=recipe.duplicate(true)
	trial.seed=90824
	trial.settings_path=settings_path
	trial.return_layout={}
	for key in LAB_LAYOUT_META:
		if get_tree().has_meta(key):
			trial.return_layout[key]=get_tree().get_meta(key)
			get_tree().remove_meta(key)
	get_tree().set_meta("balance_lab_trial",trial)
	get_tree().set_meta("east_gate_survival_retry",true)
	get_tree().paused=false
	get_tree().change_scene_to_file.call_deferred("res://scenes/forest_shrine.tscn")

func begin_balance_trial_log():
	var tree=get_tree()
	var last:Dictionary=tree.get_meta(LabValues.TRIAL_LOG,{})
	if not last.is_empty():tree.set_meta(LabValues.PREVIOUS_TRIAL_LOG,last)
	tree.set_meta(LabValues.TRIAL_LOG,{"heading":"%s · Wave %d · Seed %d"%[
		"Stock" if balance_lab_trial.get("stock",false) else "Draft",
		balance_lab_trial.get("wave_start",balance_lab_trial.get("wave",1)),run_seed],"events":[]})

func record_balance_trial(channel:String,message:String):
	if balance_lab_trial.is_empty() or not is_inside_tree():return
	var report:Dictionary=get_tree().get_meta(LabValues.TRIAL_LOG,{})
	if report.is_empty():return
	var events:Array=report.events
	if events.size()>=300:events.pop_front()
	events.append({"channel":channel,"message":message})

func run_balance_trial_action():
	if balance_lab_trial.is_empty() or model.phase!="wave":return
	var food:String=balance_lab_trial.get("food","")
	if not food.is_empty() and not exploration_loot.spawn_test_food(food):
		record_balance_trial("food","Could not spawn the requested food.")
	if balance_lab_trial.get("test_card_offer",false):
		var progress=model.team_progression
		var needed:int=roundi((progress.kills_required()-progress.experience())*10.0)
		if needed>0:
			record_balance_trial("cards","Test granted %s XP to trigger the next real level-up."%String.num(needed/10.0,1))
			award_team_kill(needed)
			show_team_upgrade()
		else:record_balance_trial("cards","The fighter is at maximum level.")

func configure_lab_loadout():
	var gear=preload("res://scripts/forest/equipment.gd")
	var roster=Hero.RogueRoster
	var id:int=balance_lab_trial.character
	var gallery:int=roster.gallery_id(id)
	if gallery==roster.KAZI_ID:
		settings.kaz_skin=KazSkins.MAZE if id==roster.MAZE_ID else (KazSkins.DEFAULT if settings.kaz_skin==KazSkins.MAZE else settings.kaz_skin)
	var owner:String=gear.character_key(id)
	var slots:Dictionary=settings.gear_loadouts.get(owner,{}).duplicate() if balance_lab_trial.get("saved_gear",false) else {}
	var item:String=balance_lab_trial.weapon
	if item in gear.CHEST_WEAPONS and item not in settings.chest_swords:settings.chest_swords.append(item)
	if not item.is_empty():
		slots["1"]=item
		slots.active_weapon="1"
	settings.gear_loadouts[owner]=slots
	var spell_key:String=roster.loadout_key(id,settings)
	var assigned:Dictionary=balance_lab_trial.skills.duplicate()
	for action in assigned.keys():
		if not gear.Spells.all().has(assigned[action]):assigned.erase(action)
	settings.spell_loadouts[spell_key]=assigned
	settings.disable_character_cooldowns=false

func balance_value(id:int,key:String)->float:
	if key=="attack_speed" and not balance_lab_values.is_empty() and Hero.RogueRoster.is_crossgate_fighter(id):
		return LabValues.attack_speed_percent(balance_lab_values)/100.0
	return LabValues.character(self,id,key,super.balance_value(id,key))

func prepare_survival_fighter():
	var progress=model.team_progression
	progress.set_survival_balance(balance_lab_values,player.character_id)
	var level_:int=balance_lab_trial.get("level",int(progress.balance_overrides.get("starting_level",1)))
	if not balance_lab_values.is_empty() or not balance_lab_trial.is_empty():
		progress.prepare_balance_start(level_)
		var model_scale:float=player.combat_tuning("model_scale")
		if not is_equal_approx(player.model.scale.x,model_scale):
			player.model.scale=Vector3.ONE*model_scale
			player._fit_character_capsule()
		if not balance_lab_trial.is_empty():
			progress.prepare_card_trial(balance_lab_trial.get("card_ranks",{}))
			if balance_lab_trial.get("test_card_offer",false):progress.cards_enabled=true
			for id in balance_lab_trial.skills.values():
				SkillBalance.set_level(player,id,int(balance_lab_trial.skill_level))
			if not balance_lab_trial.get("card_skill_ranks",{}).is_empty():
				load("res://scripts/forest/balance_lab_cards.gd").prepare_skill_trial(self,balance_lab_trial)
			exploration_loot.rng.seed=run_seed+"balance-lab-loot".hash()
		player.refresh_max_health()
		player.refresh_max_mana()
		prepare_survival_shadow_pool()
		player.hp=clampf(float(progress.balance_overrides.get("starting_hp_fraction",1.0))*player.max_hp,1.0,player.max_hp)
		player.mana=clampf(float(progress.balance_overrides.get("starting_mana_fraction",1.0))*player.max_mana,0.0,player.max_mana)

func active_survival_balance()->Dictionary:
	var values=LabValues.active(balance_lab_path)
	if values.is_empty():return values
	return preload("res://scripts/forest/balance_lab_catalog.gd").new(self).sanitize(values)

func begin_east_gate_survival():
	if playing:return
	for key in ["forest_custom_layout","falan_venture","falan_exit","freyja_site_return"]:get_tree().remove_meta(key)
	balance_lab_values=active_survival_balance()
	begin_forest(ForestModel.EastSurvivalTerrain.layout())
	east_gate_survival.setup()
	player.position=model.world_point(Vector2.ZERO,.15);player.reset_physics_interpolation();checkpoint=player.position
	camera_rig.yaw=PI/6.0

func begin_arena():
	if playing:return
	balance_lab_values={}
	# Returning from the city must not reuse its exploration layout for the arena.
	for key in ["forest_custom_layout","falan_venture","falan_exit","freyja_site_return"]:
		get_tree().remove_meta(key)
	begin_forest()
	player.position=FalanTour.spawn(model,PLAYER_SPAWN_CELL)
	player.reset_physics_interpolation()
	checkpoint=player.position

func ensure_map_visuals():
	if is_instance_valid(world.map_features):return
	world.reload_map()
	player.room_ladder=world.habaru_ladder

func begin_forest(layout:Dictionary={}):
	if playing:return
	player.timed_dodge.reset()
	# Title settings belong to the run about to start, not the preview snapshot.
	kills=0
	var start_layout=active_forest_map() if layout.is_empty() else layout
	model.reset(run_seed,core_balance,start_layout,false)
	world.reload_map(layout)
	player.room_ladder=world.habaru_ladder
	army_runtime.reset_world();forest_ui.sync()
	show_rogue_roster(true)

func begin_saved_falan(path:String):
	if playing:return
	balance_lab_values={}
	var document=MapDocument.new(false)
	# The adventure uses its validated linked layouts, never the editor's wrapper world.
	var error=document.read_file(path,false)
	if not error.is_empty() or not document.data.has("falan_areas"):
		OS.alert("Could not load the Freyja and Falan save." if error.is_empty() else error,"Freyja and Falan")
		return
	var tree=get_tree()
	run_seed=90824 if smoke_test else int(Time.get_ticks_usec())%2147483647
	if web_coop!=null and web_coop.connected:run_seed=web_coop.seed_value
	tree.set_meta("forest_custom_layout",document.data.falan_areas.city)
	tree.set_meta("falan_venture",document.data)
	tree.remove_meta("falan_exit")
	tree.remove_meta("freyja_site_return")
	tree.remove_meta("habaru_slain")
	tree.remove_meta(Habaru.SLIME_SLAIN)
	tree.remove_meta(Habaru.VENOA_SLAIN)
	tree.remove_meta("map_patrol_slain")
	tree.remove_meta("zombie_slain")
	tree.remove_meta(FalanTour.Captain.SLAIN)
	tree.remove_meta(FalanTour.Grave.SLAIN)
	tree.remove_meta(FalanTour.Ruby.SLAIN)
	tree.remove_meta(FalanTour.Winter.SLAIN)
	tree.remove_meta(FalanTour.Winter.Decree.BLADE)
	tree.remove_meta(FalanTour.Winter.Decree.COMPLETE)
	for key in [FalanTour.Winter.Decree.STRAWBERRY,FalanTour.Winter.Decree.REWARDS,"university_quest_items","university_battles","university_battle_slain","university_victory","university_drop_bags","university_shanti_rewards"]:
		tree.remove_meta(key)
	for key in ["east_ship_voyage","east_legacy_battle","east_battle_blockers","east_encounter_blockers","east_event_blockers","east_event_bags","east_event_refills","east_route_blockers"]:
		if tree.has_meta(key):tree.remove_meta(key)
	for key in ["east_event_session","east_auto_cooldown","east_auto_elapsed"]:
		if has_meta(key):remove_meta(key)
	tree.remove_meta(FalanTour.Falken.SLAIN)
	tree.remove_meta(FalanTour.Falken.SCROLL)
	tree.remove_meta(FalanTour.Prayer.SLAIN)
	tree.remove_meta(model.waves.Undersea.SLAIN)
	begin_forest(document.data.falan_areas.city)
	player.position=FalanTour.spawn(model,PLAYER_SPAWN_CELL)
	if web_coop!=null and web_coop.connected:
		player.position.z-=web_coop.spawn_slot*1.7
		player.position.y=model.world_height(player.position.x,player.position.z)+.15
	player.reset_physics_interpolation()
	camera_rig.yaw=PI/6.0
	checkpoint=player.position

func apply_core_towers():
	if model!=null:model.apply_tower_balance(core_balance)

func show_building_balance():
	if not playing or ordinary_pause or settings_open or rogue_roster_open or model.phase!="preparing":return
	settings_open=true;settings_from_pause=true;ordinary_pause=true;paused=true;get_tree().paused=true
	model.workforce.cancel_rally();player.cancel_charge(true);Engine.time_scale=1
	build_kind="";wall_start=Vector2i(-999,-999);world.preview.hide()
	_sync_camera_mouse();forest_ui.close_overlay();forest_ui.hide()
	show_core_balance(true,true)

func active_forest_map()->Dictionary:
	if get_tree().get_meta("east_gate_survival_retry",false):return ForestModel.EastSurvivalTerrain.layout()
	var layout=get_tree().get_meta("forest_custom_layout",{})
	if layout is Dictionary and not layout.is_empty() and MapDocument.validate(layout).is_empty():return layout.duplicate(true)
	var document=MapDocument.new()
	if document.read_file(MapDocument.WIND_MEADOW_PATH,false).is_empty():return document.data
	push_error("Could not load the Falan Arena preset")
	return {}
var map_resize_pending=false
func request_map_resize(direction:int):
	if map_resize_pending or not _preparation_zoom_available():return
	map_resize_pending=true;forest_ui.sync()
	# Let the size control paint its busy state before preparing terrain and collision.
	await get_tree().process_frame
	await get_tree().process_frame
	resize_preparation_map(direction)
	map_resize_pending=false;forest_ui.sync()
func resize_preparation_map(direction:int)->bool:
	if not _preparation_zoom_available() or model.terrain_source!="wind_meadow" or model.terrain_detail==ForestModel.Arena.ID or direction not in [-1,1]:return false
	var sizes=ForestModel.WindMeadowTerrain.EXPANSIONS
	var index=sizes.find(model.map_expansion)+direction
	if index<0 or index>=sizes.size():return false
	var expansion:float=sizes[index]
	var document=MapDocument.new(false);document.capture(model)
	document.data.map_expansion=expansion
	var error=MapDocument.validate(document.data)
	if not error.is_empty():toast("Cannot resize: "+error+" Your map is unchanged.");return false
	var terrain=ForestModel.create_terrain(model.terrain_source,model.terrain_scale,expansion,model.raised_castle,model.terrain_detail,model.falan_area);terrain.configure(model.ramparts)
	var protected_cells=[]
	for building in model.buildings.values():protected_cells.append_array(model.footprint(building.kind,building.cell,building.rotation,building.get("span",0)))
	for portal in model.portals:protected_cells.append_array(ForestModel.portal_cells(portal))
	for cell:Vector2i in protected_cells:
		for offset in [Vector2.ZERO,Vector2(-3,-3),Vector2(3,-3),Vector2(-3,3),Vector2(3,3)]:
			var p=Vector2(cell)*model.CELL+offset
			if absf(terrain.height(p.x,p.y)-model.surface_height(p.x,p.y))>.01:toast("Cannot resize: the cliff edge would move under a building or castle. Move that placement inward first.");return false
	var bounds=Rect2(Vector2(-234,-234)*model.terrain_scale*expansion,Vector2(468,468)*model.terrain_scale*expansion)
	var positions=[player.position]
	for group in [model.workers,model.defenders,model.enemies]:
		for actor in group.values():positions.append(actor.pos)
	positions.append_array(model.fighter_posts.values())
	for point:Vector3 in positions:
		if not bounds.has_point(Vector2(point.x,point.z)):toast("Cannot shrink while a character is outside the smaller map. Move them inward first.");return false
		if absf(terrain.height(point.x,point.z)-model.surface_height(point.x,point.z))>.01:toast("Move characters away from the outer cliff before resizing.");return false
	army_runtime.finish_integration()
	model.map_expansion=expansion
	model.terrain=terrain
	model.navigation_region=ForestModel.region_for(model.terrain_source,model.terrain_scale*expansion)
	model.rebuild_navigation();model.revision+=1
	world.reload_map()
	var frame=preparation_map_frame();pan=frame.pan;preparation_size=frame.size;update_preparation_camera()
	forest_ui.sync();toast("Map %s× wide · %.2f× area · Placements kept. Use Map Editor → Save to keep this layout."%[str(expansion),expansion*expansion])
	return true
func open_map_editor():
	if model.enemy_camps_prototype:toast("Map editing is unavailable in this test layout.");return
	if not playing or ordinary_pause or settings_open or rogue_roster_open or model.phase!="preparing":return
	build_kind="";wall_start=Vector2i(-999,-999);world.preview.hide();forest_ui.selected_id=-1
	map_editor.open()
func preview_forest_map(layout: Dictionary,preview: bool=true,reuse_world:bool=false,keep_runner:bool=false,travelling:bool=false):
	clear_dialogue()
	player.guard_reply_left=0.0
	if is_instance_valid(exploration_loot):exploration_loot.clear()
	var previous=model
	respawn_left=0.0
	var saved_pan=pan
	if is_instance_valid(explorer_helpers):explorer_helpers.clear()
	model=ForestModel.new();model.reset(run_seed,core_balance,layout,false)
	if keep_runner:
		model.team_progression=previous.team_progression
		model.gold=previous.gold
	else:kills=0
	model.team_progression.cards_enabled=settings.forest_level_up_cards
	if preview:
		for x in range(-40,40):
			for z in range(-40,40):model.explored[Vector2i(x,z)]=true;model.visible_cells[Vector2i(x,z)]=true
	elif not keep_runner:
		player.position=FalanTour.spawn(model,PLAYER_SPAWN_CELL)
		player.team_progression=model.team_progression
		player.progression.reset(false);player.refresh_max_health();player.refresh_max_mana();player.hp=player.max_hp;player.mana=player.max_mana;player.confusion_left=0;player.clear_cursed_afflictions();won=false;checkpoint=player.position
	player.team_progression=model.team_progression
	if not keep_runner:player.double_edge_left=0.0;player.double_edge_penalty=0.0
	player.spell_loadout.prepare()
	player.refresh_max_health()
	var reuse=preview and reuse_world and world.can_reuse_map(model)
	world.model=model
	if reuse:world.reload_preview(previous)
	else:world.reload_map(layout if travelling else {})
	player.room_ladder=world.habaru_ladder
	army_runtime.reset_world();set_phase_view()
	if preview:pan=saved_pan;update_preparation_camera()

func prepare_skill_count(id:String):
	super.prepare_skill_count(id)
	if is_instance_valid(army_runtime) and army_runtime.pet_skills!=null:army_runtime.pet_skills.prepare_skill_count(id)
