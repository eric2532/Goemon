extends "res://tests/forest-shrine/balance_lab_test.gd"

const DT=1.0/60.0
const ArmyEnemy=preload("res://scripts/forest/crowd/army_enemy_target.gd")
const Kit=preload("res://scripts/forest/crowd/army_kit_data.gd")

func spawn_near(game:Node,profile:Dictionary)->ArmyEnemy:
	var survival=game.east_gate_survival
	var army=game.army_runtime
	if not survival.spawn_member({"side":0,"slot":0,"profile":profile}):return null
	var id:int=game.model.next_id-1
	army.import_arrivals()
	var enemy=army.enemy_target(id) as ArmyEnemy
	if enemy==null:return null
	var point:Vector3=game.player.global_position+Vector3.FORWARD*2.4
	point.y=game.model.surface_height(point.x,point.z)
	army.set_pose(enemy.handle,point,0)
	enemy.sync(army.unit_state(enemy.handle))
	return enemy

func measured_rate(game:Node,enemy:ArmyEnemy)->float:
	var army=game.army_runtime
	var previous:Dictionary=army.unit_state(enemy.handle)
	for i in 120:
		army.integration_tick(DT)
		var current:Dictionary=army.unit_state(enemy.handle)
		if current.action==Kit.ACTION.melee_a and current.action==previous.action and current.action_time>previous.action_time:
			return (current.action_time-previous.action_time)/DT
		previous=current
	return -1.0

func run():
	root.size=Vector2i(1280,800)
	set_meta("forest_fighter",Data.Roster.KAZI_ID)
	var title=Title.instantiate()
	title.settings_path=preferences
	title.balance_lab_path=store
	root.add_child(title);current_scene=title
	for i in 4:await process_frame
	title.find_child("ForestBalanceLab",true,false).pressed.emit()
	var editor=title.find_child("BalanceLab",true,false)
	var speed:String=Data.Survival.ENEMY_SPEED_FIELD
	var bat:Dictionary=Data.Survival.patrol_profile(Data.Patrols.BAT)
	var bat_key="enemy/"+Data.Survival.enemy_key(Data.Patrols,bat)
	editor.change_category(1)
	editor.selected=Data.Survival.ENEMY_DEFAULTS_GROUP
	editor.refresh_entries()
	enter_number(field_row(editor,speed),"150")
	editor.selected=bat_key
	editor.refresh_entries()
	expect(field_row(editor,speed).get_child(3).text=="150%","The bat inherits the shared attack speed in the Lab")
	enter_number(field_row(editor,speed),"50")
	expect(field_row(editor,speed).get_child(3).text=="50%","The bat can override the shared attack speed")
	await screenshot("Enemy attack speed.png")
	button(editor,"Play draft").pressed.emit()
	var game=await next_scene(title)
	if game==null:expect(false,"Draft opens the real Survival fight");quit(1);return
	var player=game.player
	for i in 60:
		if player.is_on_floor():break
		await physics_frame
	game.set_physics_process(false)
	game.camera_rig.set_process(false)
	game.camera_rig.set_physics_process(false)
	game.army_runtime.finish_integration()
	game.army_runtime.import_arrivals()
	for row in game.east_gate_survival.live():
		game.army_runtime.apply_hit(game.army_runtime.handles[row.id],{"amount":row.hp*2.0,"magical":true})
	var target=spawn_near(game,Data.Survival.patrol_profile(Data.Patrols.GOBLIN))
	if target==null:expect(false,"A native goblin spawns");quit(1);return
	var rate=measured_rate(game,target)
	expect(absf(rate-1.5)<.01,"The goblin's live attack clock runs at 150%%, measured %.2f"%rate)
	game.army_runtime.apply_hit(target.handle,{"amount":target.hp*2.0,"magical":true})
	target=spawn_near(game,bat)
	if target==null:expect(false,"A native mini bat spawns");quit(1);return
	rate=measured_rate(game,target)
	expect(absf(rate-.5)<.01,"The bat's live attack clock runs at 50%%, measured %.2f"%rate)
	var kit=player.active_ability
	var camera:Camera3D=game.camera_rig.camera
	camera.global_position=player.global_position+Vector3(0,4,9)
	camera.look_at(target.combat_bounds().get_center())
	await physics_frame
	expect(game.enemy_near_crosshair(kit.PRIMARY_SELECTION_DISTANCE)==target,"Crosshair targeting resolves the bat's fitted airborne body")
	var hp:float=target.hp
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true
	click.position=game.crosshair_screen_position();click.global_position=click.position
	root.push_input(click,true)
	click=click.duplicate();click.pressed=false;root.push_input(click,true)
	expect(kit.selected_primary_enemy()==target and kit.mode=="attack","Clicking the bat in melee reach starts a swing")
	for i in 90:
		if target.hp<hp:break
		await physics_frame
	expect(target.hp<hp,"The ordinary melee swing hits the bat's real native HP")
	await screenshot("Mini bat melee.png")
	print("BALANCE_LAB_ENEMY_ATTACK_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
