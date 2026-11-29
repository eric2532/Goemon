extends SceneTree

const Tour=preload("res://scripts/forest/forest_falan_tour.gd")
const Prayer=preload("res://scripts/forest/forest_black_prayer.gd")
const REVIEW="res://build/Other Files/Asset Toolkit/Explore Patrol Refills/"
const AREAS=["freyja","east_gate","south_gate","north_coast","west_lakes","south_lakes"]
const SOKIA_AREAS=["sokia_coast","sokia_desert","ghana_road","ghana_north_road"]
const FLOORS=[11003,13001,15005,30102,51101,11006]
var game
var checks=0
var failures=0
var cfg="/tmp/cross-gate-outdoor-patrols-%d.cfg"%OS.get_process_id()

func _initialize():
	create_timer(250).timeout.connect(func():printerr("EXPLORE_PATROLS_TIMEOUT");quit(1))
	run.call_deferred()

func check(ok:bool,description:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("OUTDOOR_PATROLS_FAIL ",description)

func run():
	var doc=load("res://scripts/forest/forest_map_document.gd").new()
	doc.load_wind_meadow()
	set_meta("forest_custom_layout",doc.data)
	set_meta("forest_fighter",preload("res://scripts/rogue_roster.gd").KAZI_ID)
	game=load("res://scenes/forest_shrine.tscn").instantiate()
	game.settings_path=cfg;root.add_child(game);current_scene=game
	for frame in 4:await process_frame
	game.settings.forest_level_up_cards=false
	game.tuning.invincible=true
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	var args=OS.get_cmdline_user_args()
	var maps=FLOORS if "--caves" in args else SOKIA_AREAS if "--sokia" in args else AREAS
	for id in maps:
		var cave=id is int
		var label=str(id)
		var layout=Tour.Indoor.layout(id) if cave else Tour.Regions.layout(id)
		var entry=Tour.Indoor.safe_point(id,Tour.Indoor.floor_info(id,game.run_seed)[1]+Vector2(12,12),game.run_seed) if cave else Tour.Regions.entry_point(id)
		if cave and id==11003:entry=Vector2(-48,36)
		if cave and id in Prayer.FLOORS:entry=Prayer.point(Prayer.stairs(id,game.run_seed)[0]+Vector2i.UP)
		var start=Time.get_ticks_usec()
		Tour.travel(game,layout,{"arrival":entry,"yaw":0.0,"velocity":Vector3.ZERO})
		var elapsed=Time.get_ticks_usec()-start
		var model=game.model
		var waves=model.waves
		var army=game.army_runtime
		var initial=model.enemies.size()
		var next_id=model.next_id
		var minimum=60 if label=="11003" else 12 if cave else 30
		check(waves.explore_populated and initial>=minimum and initial<=waves.patrol_cap,label+" has a substantial opening population")
		army.import_arrivals()
		var localities={}
		var names={}
		for enemy:Dictionary in model.enemies.values():
			var pos:Vector3=enemy.pos/model.falan_scale
			var at=Vector2(pos.x,pos.z)
			check(army.handles.has(enemy.id) and enemy.patrol_radius>0.,label+" starts with a native patrol")
			if not cave:
				check(waves.outdoor_station_clear(at,game.player.position/model.falan_scale,model.get_meta("falan_links",[])),label+" keeps the entry, links and villages clear")
			localities[Vector2i((at/(15. if cave else 60.)).floor())]=true
			names[enemy.enemy_name]=true
		check(localities.size()>=4 and names.size()>=(1 if cave else 2),label+" spreads patrols across the map")
		print("EXPLORE_PATROLS ",label," total=",initial," stations=",waves.patrol_stations.size()," sectors=",localities.size()," species=",names.size()," travel_ms=",elapsed/1000.)
		for i in 15:
			waves.tick(1.,game.player.position+Vector3(i*2,0,i))
		check(model.next_id==next_id and model.enemies.size()==initial,label+" movement adds no nearby arrivals")
		check_replacement(model,army,label)
		if label=="east_gate" and DisplayServer.get_name()!="headless" and not model.enemies.is_empty():
			await capture(model,army)
		if label=="11003" and DisplayServer.get_name()!="headless":
			await capture_cave(model,army)
	if "--caves" in args:
		check_guardian()
		var slain:Dictionary=get_meta(game.Habaru.SLIME_SLAIN,{})
		Tour.travel(game,Tour.Indoor.layout(11003),{"arrival":Vector2(-48,36),"yaw":0.0,"velocity":Vector3.ZERO})
		check(game.model.enemies.size()>=60 and not slain.is_empty(),"Returning to Habaru starts with the larger population")
		check(game.model.enemies.values().all(func(row):return not slain.has(row.get("habaru_slime_slot",-1))),"Re-entry preserves the existing defeat ledger")
	game.sound_library.cancel();game.music.stop()
	game.queue_free();current_scene=null
	for frame in 3:await process_frame
	if FileAccess.file_exists(cfg):DirAccess.remove_absolute(cfg)
	print("OUTDOOR_PATROLS_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func check_replacement(model,army,label:String):
	var waves=model.waves
	var victims=model.enemies.values().filter(func(row):return row.get("explore_patrol",false))
	check(not victims.is_empty(),label+" has ordinary enemies that can refill")
	if victims.is_empty():return
	var victim:Dictionary=victims[0]
	var next_id:int=model.next_id
	var stations:Array[Dictionary]=waves.patrol_stations.duplicate()
	var near=stations.filter(func(station):return station.owner==victim.id)
	check(near.size()==1,label+" has a pre-validated patrol station")
	if near.is_empty():return
	var hero:Vector3=near[0].point
	army.damage_enemy(victim.id,1000000)
	army.dispatch_events()
	army.sync_compatibility()
	check(not model.enemies.has(victim.id) and waves.patrol_refills==1,label+" schedules just one replacement after a native death")
	waves.patrol_stations.assign(near)
	waves.patrol_station_cursor=0
	waves.tick(1.0,hero)
	check(model.next_id==next_id and waves.patrol_refills==1,label+" defers when only a nearby station is vacant")
	waves.patrol_stations.assign(stations)
	for i in 24:waves.tick(1.0,hero)
	if model.next_id==next_id:
		# A compact passage may only have distant stations from the entrance.
		hero=game.player.position
		for i in 24:waves.tick(1.0,hero)
	check(model.next_id==next_id+1 and waves.patrol_refills==0,label+" refills exactly one distant vacancy")
	if not model.enemies.has(next_id):return
	var row:Dictionary=model.enemies[next_id]
	check(Vector2(row.pos.x-hero.x,row.pos.z-hero.z).length()>=waves.PATROL_REFILL_DISTANCE,label+" replacement keeps away from the player")
	army.import_arrivals()
	check(army.handles.has(next_id) and row.explore_patrol,label+" replacement uses the native owner and can refill again")

func check_guardian():
	var id=51025
	var entry=Tour.Indoor.safe_point(id,Tour.Indoor.floor_info(id,game.run_seed)[1]+Vector2(12,12),game.run_seed)
	Tour.travel(game,Tour.Indoor.layout(id),{"arrival":entry,"yaw":0.0,"velocity":Vector3.ZERO})
	var model=game.model
	var army=game.army_runtime
	model.waves.tick(1.0,game.player.position)
	army.import_arrivals()
	var guards=model.enemies.values().filter(func(row):return row.has("frostpass_slot") and not row.get("boss",false))
	check(not guards.is_empty() and model.waves.patrol_stations.is_empty(),"The Cursed Maze guardian room contains its original formation")
	if guards.is_empty():return
	var next_id=model.next_id
	army.damage_enemy(guards[0].id,1000000)
	army.dispatch_events()
	army.sync_compatibility()
	model.waves.tick(3.0,game.player.position)
	check(model.next_id==next_id and model.waves.patrol_refills==0,"Defeating a required guardian escort creates no ambient replacement")

func capture_cave(model,army):
	var nearby=model.enemies.values().filter(func(row):return row.pos.distance_to(game.player.position)>10.)
	if nearby.is_empty():return
	nearby.sort_custom(func(a,b):return a.pos.distance_squared_to(game.player.position)<b.pos.distance_squared_to(game.player.position))
	var focus:Vector3=nearby[0].pos
	var old_position:Vector3=game.player.position
	game.player.position=focus+(old_position-focus).slide(Vector3.UP).normalized()*5.
	game.player.position.y=model.world_height(game.player.position.x,game.player.position.z)+.15
	game.player.reset_physics_interpolation()
	model.update_vision(game.player.position)
	game.camera_rig.reset_follow()
	game.camera_rig.update_camera(1.,true)
	army.latest=army.render_snapshot();army.presentation_dirty=true;army.flush_presentation()
	for frame in 4:await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVIEW))
	check(root.get_texture().get_image().save_png(REVIEW+"habaru-patrols.png")==OK,"Captured native Habaru patrols")

func capture(model,army):
	var samples=[]
	for tick in 120:
		var start=Time.get_ticks_usec()
		army.integration_tick(1./60.)
		samples.append(Time.get_ticks_usec()-start)
		await process_frame
	samples.sort()
	print("OUTDOOR_PATROLS_NATIVE_TICK count=",model.enemies.size()," p95_ms=",samples[114]/1000.," max_ms=",samples[-1]/1000.)
	var focus=Vector3.ZERO
	var best=0
	for enemy:Dictionary in model.enemies.values():
		var distance:float=enemy.pos.distance_to(game.player.position)
		if distance<90.0 or distance>360.0:continue
		if not model.waves.navigation.move_clear(enemy.pos/model.falan_scale,6.0):continue
		var neighbors=0
		for other:Dictionary in model.enemies.values():
			if other.pos.distance_squared_to(enemy.pos)<24.*24.:neighbors+=1
		if neighbors>best:
			best=neighbors;focus=enemy.pos
	check(best>=3,"East Gate has a visible patrol cluster away from the city walls")
	if best<3:return
	var walk_start=focus+Vector3(0,0,12)
	walk_start.y=model.world_height(walk_start.x,walk_start.z)+.15
	game.player.position=walk_start
	game.player.reset_physics_interpolation()
	model.update_vision(walk_start)
	game.camera_rig.set_process(false)
	game.camera_rig.yaw=0.
	game.camera_rig.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	game.camera_rig.camera.fov=55
	game.camera_rig.camera.global_position=focus+Vector3(11,26,23)
	game.camera_rig.camera.look_at(focus+Vector3.UP)
	army.latest=army.render_snapshot();army.presentation_dirty=true;army.flush_presentation()
	for frame in 3:await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVIEW))
	root.get_texture().get_image().save_png(REVIEW+"east-gate.png")
	var next_id=model.next_id
	game.player.set_physics_process(true)
	game.set_physics_process(true)
	Input.action_press("move_forward")
	for frame in 45:await physics_frame
	Input.action_release("move_forward")
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	check(game.player.position.distance_to(walk_start)>1.0,"Normal movement input crosses the field")
	check(model.next_id==next_id,"Walking toward the visible patrol creates no enemies")
