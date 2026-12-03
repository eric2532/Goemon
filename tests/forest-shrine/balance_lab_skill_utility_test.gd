extends SceneTree

const Title=preload("res://scenes/forest_title.tscn")
const Cards=preload("res://scripts/forest/balance_lab_cards.gd")
const Team=Cards.Team
const QI="kazi/qigong"
const MANA="mana:"+QI
const COOLDOWN="cooldown:"+QI
const EVIDENCE="res://build/Other Files/Asset Toolkit/Balance Lab/"
var checks=0
var failures=0
var preferences="/tmp/east-gate-utility-cards-%d.cfg"%OS.get_process_id()

func _initialize():
	create_timer(180,true,false,true).timeout.connect(func():printerr("BALANCE_LAB_UTILITY_TIMEOUT");quit(1))
	run.call_deferred()

func check(ok:bool,description:String):
	checks+=1
	if ok:print("PASS ",description)
	else:failures+=1;printerr("FAIL ",description)

func pick(game,id:String)->bool:
	var index:int=game.model.team_progression.offer.find(id)
	if index<0 or not is_instance_valid(game.team_upgrade_picker):return false
	game.team_upgrade_picker.ready_at=0
	game.team_upgrade_picker.select(index)
	return not is_instance_valid(game.team_upgrade_picker)

func cast(game)->Vector2:
	var hero=game.player
	var before:float=hero.mana
	hero.spell_loadout.number_input(1,true)
	hero.spell_loadout.number_input(1,false)
	var cooldown:float=hero.spell_loadout.cooldown_for("equip")
	hero.spell_loadout.cancel()
	return Vector2(before-hero.mana,cooldown)

func run():
	root.size=Vector2i(1280,800)
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	var draft={Cards.BAG:{"silver_copies":0,"gold_copies":0,"diamond_copies":1,"level_upgrade_copies":0},
		Cards.SKILL+QI:{"mana_upgrade_gain":.6,"cooldown_upgrade_gain":.4,"mana_upgrade_max_rank":1,"cooldown_upgrade_max_rank":1}}
	for stat in Team.STAT_CARDS:draft[Cards.STAT+stat]={"enabled":0}
	check(Cards.sanitize(draft)==draft,"Utility upgrade tokens, reductions and per-skill caps survive preset validation")
	check(Cards.sanitize({Cards.BAG:{"mana_upgrade_copies":.5},Cards.SKILL+QI:{"cooldown_upgrade_gain":-1.0}}).is_empty(),"Reject invalid utility tokens and negative reductions")
	var deck=Team.new()
	deck.rng.seed=10
	var counts={}
	for i in Team.SKILL_UPGRADE_TYPES.values().reduce(func(total,count):return total+count,0):
		var kind=deck.draw_skill_upgrade_kind(Team.SKILL_UPGRADE_TYPES.keys())
		counts[kind]=counts.get(kind,0)+1
	check(counts==Team.SKILL_UPGRADE_TYPES and deck.skill_upgrade_bag.is_empty(),"Stock upgrade types draw their configured tokens without replacement")
	var setup={"character":Cards.Spells.Roster.KAZI_ID,"weapon":"weapon:sword","item":"weapon:sword","wave":1,"level":1,"skill_level":30,
		"saved_gear":false,"skills":{"equip":QI},"test_card_offer":true,"stock":false,"values":draft,"draft":draft}
	var preview=Cards.preview_pool(draft,setup)
	check(preview.skills.is_empty() and preview.upgrades==[MANA,COOLDOWN],"The Lab derives eligible cost and cooldown options even for a capped skill")
	var settings=ConfigFile.new()
	settings.set_value("settings","forest_pet_loadout",[])
	settings.set_value("settings","forest_level_up_cards",true)
	check(settings.save(preferences)==OK,"Prepare a separate save fixture")
	var fingerprint=FileAccess.get_sha256(preferences)
	var title=Title.instantiate()
	title.settings_path=preferences
	root.add_child(title);current_scene=title
	for i in 5:await process_frame
	var title_id=title.get_instance_id()
	title.launch_balance_trial(setup)
	var game
	for i in 2400:
		await process_frame
		if current_scene!=null and current_scene.get_instance_id()!=title_id and is_instance_valid(current_scene.team_upgrade_picker):
			game=current_scene
			break
	check(game!=null,"Start a real Survival run with a level-up offer")
	if game==null:quit(1);return
	var progress=game.model.team_progression
	var mana_idx:int=progress.offer.find(MANA)
	var cooldown_idx:int=progress.offer.find(COOLDOWN)
	check(mana_idx>=0 and cooldown_idx>=0 and progress.offer_rarities[mana_idx]==2,"The live picker offers both actual Diamond utility upgrades")
	if mana_idx>=0:
		check(game.team_upgrade_picker.buttons[mana_idx].find_child("Level",true,false).text=="8 → 5 MP","Mana card displays the actual before and after cost")
	if DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(EVIDENCE)
		await create_timer(.25).timeout
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(EVIDENCE+"Skill cost and cooldown cards.png")==OK,"Rendered the live mana and cooldown choices")
	check(pick(game,MANA),"Choose the Mana Cost upgrade from the real picker")
	check(cast(game).is_equal_approx(Vector2(5,5)),"Qigong spends five MP and keeps the full cooldown before that upgrade")
	game.player.spell_loadout.clear_cooldowns()
	game.award_team_kill(progress.kills_required()*10)
	game.show_team_upgrade()
	check(not MANA in progress.offer and COOLDOWN in progress.offer,"The mana pick cap excludes the card while cooldown remains eligible")
	check(pick(game,COOLDOWN),"Choose the Cooldown upgrade from the real picker")
	check(cast(game).is_equal_approx(Vector2(5,3)),"The next real Qigong spends five MP and starts a three-second cooldown")
	check(not MANA in game.skill_upgrade_targets() and not COOLDOWN in game.skill_upgrade_targets(),"Both capped utility cards leave the eligible pool")
	for stat in ["max_mana","mana_regen","health_regen"]:
		var before:float=game.card_stat_runtime_value(stat)
		progress.stat_card_bag.assign([stat])
		game.award_team_kill(progress.kills_required()*10)
		game.show_team_upgrade()
		var picked=pick(game,"stat/"+stat)
		check(picked and is_equal_approx(game.card_stat_runtime_value(stat),before+Team.stat_card(stat).gain),
			"The live "+stat+" card adds its resource bonus")
	check(FileAccess.get_sha256(preferences)==fingerprint,"All earned utility and resource bonuses stay out of the save")
	progress.reset()
	check(progress.skill_upgrade_bonuses.is_empty() and not progress.stat_card_available("max_mana"),"Reset clears utility upgrades and returns to the original non-Survival stat pool")
	DirAccess.remove_absolute(preferences)
	print("BALANCE_LAB_UTILITY_RESULT checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
