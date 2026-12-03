extends SceneTree

const Title=preload("res://scenes/forest_title.tscn")
const Cards=preload("res://scripts/forest/balance_lab_cards.gd")
const Team=Cards.Team
const Lab=Cards.Lab
const Skills=Cards.Skills
const OUTPUT="res://build/Other Files/Asset Toolkit/Balance Lab/"
const QI="kazi/qigong"
var checks=0
var failures=0
var preferences="/tmp/east-gate-lab-cards-%d.cfg"%OS.get_process_id()

func _initialize():
	create_timer(180,true,false,true).timeout.connect(func():printerr("BALANCE_LAB_CARDS_TIMEOUT");quit(1))
	run.call_deferred()

func check(ok:bool,message:String):
	checks+=1
	if ok:print("PASS ",message)
	else:failures+=1;printerr("FAIL ",message)

func next_offer(previous_id:int):
	for i in 2400:
		await process_frame
		if current_scene!=null and current_scene.get_instance_id()!=previous_id and is_instance_valid(current_scene.team_upgrade_picker):
			return current_scene
	return null

func screenshot(filename:String):
	if DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT+filename)==OK,"Rendered "+filename)

func unit_bags():
	var values={Cards.BAG:{"silver_copies":2,"gold_copies":0,"diamond_copies":1},
		Cards.STAT+"attack":{"copies":2},Cards.STAT+"defense":{"copies":2},Cards.STAT+"accuracy":{"enabled":0}}
	var clean=Cards.sanitize(values)
	check(clean==values,"Valid integer bag counts and disabled cards survive preset validation")
	check(Cards.sanitize({Cards.STAT+"attack":{"copies":-4,"max_rank":100,"gain":-1,"enabled":2,"gain_per_rank":INF},
		Cards.BAG:{"silver_copies":1.5,"diamond_copies":1000},Cards.SKILL+"retired/skill":{"enabled":1}}).is_empty(),"Invalid card ranges, fractional tokens and retired cards are rejected")
	var stock=Team.new()
	stock.rng.seed=90824
	var counts=[0,0,0]
	for i in 20:counts[stock.draw_rarity()]+=1
	check(counts==[7,9,4] and stock.rarity_bag.is_empty(),"One stock refill contains exactly the original seven Silver, nine Gold and four Diamond")
	var draft=Team.new()
	draft.rng.seed=90824
	draft.balance_cards=clean
	var twin=Team.new()
	twin.rng.seed=90824
	twin.balance_cards=clean
	var same=true
	for refill in 2:
		counts=[0,0,0]
		for i in 3:
			var drawn=draft.draw_rarity()
			counts[drawn]+=1
			same=same and twin.draw_rarity()==drawn
		check(counts==[2,0,1] and draft.rarity_bag.is_empty(),"Each edited rarity refill draws two Silver and one Diamond without replacement")
	check(same,"The same seed reproduces the edited rarity bag across refills")
	var eligible:Array[String]=[]
	for stat in Team.STAT_CARDS:
		if draft.stat_card_available(stat):eligible.append(stat)
	for refill in 2:
		var stat_counts={}
		for i in 10:
			var drawn=draft.draw_stat_card(eligible)
			stat_counts[drawn]=stat_counts.get(drawn,0)+1
		check(draft.stat_card_bag.is_empty() and stat_counts.get("attack")==2 and stat_counts.get("defense")==2 and not stat_counts.has("accuracy")
			and stat_counts.size()==8,"Each stat refill contains the configured duplicate tokens and excludes disabled cards")
	draft.stat_card_bag.assign(["attack","attack","defense"])
	draft.roll_offer([],["attack","defense","vitality"])
	check(draft.offer.size()==3 and draft.offer.count("stat/attack")==1,"Duplicate stat marbles never duplicate a card within one offer")

func run():
	unit_bags()
	var draft={Cards.BAG:{"silver_copies":0,"gold_copies":0,"diamond_copies":1,"diamond_gain":7,"mana_upgrade_copies":0,"cooldown_upgrade_copies":0},
		Cards.SKILL+QI:{"max_rank":8,"diamond_gain":3,"gain_scale":2.0},
		Cards.STAT+"attack":{"gain":75.0,"gain_per_rank":5.0,"max_rank":2,"copies":2}}
	for stat in Team.stat_card_ids(true):
		if stat!="attack":draft[Cards.STAT+stat]={"enabled":0}
	var settings=ConfigFile.new()
	settings.set_value("settings","forest_level_up_cards",false)
	settings.set_value("settings","forest_pet_loadout",[])
	check(settings.save(preferences)==OK,"Write a dedicated temporary regular-save fixture")
	var fingerprint=FileAccess.get_sha256(preferences)
	root.size=Vector2i(1280,800)
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	var title=Title.instantiate()
	title.settings_path=preferences
	root.add_child(title);current_scene=title
	for i in 5:await process_frame
	var recipe={"character":Skills.Catalog.Roster.KAZI_ID,"weapon":"weapon:sword","wave":1,"level":7,"skills":{"equip":QI},
		"skill_level":1,"saved_gear":false,"card_ranks":{"attack":1},"card_skill_ranks":{QI:7},"test_card_offer":true,
		"stock":false,"values":draft,"draft":draft}
	var preview=recipe.duplicate(true)
	preview.item=recipe.weapon
	var pool=Cards.preview_pool(draft,preview)
	check(pool.skills==[QI] and pool.stats=={"attack":2} and Cards.effective(Cards.SKILL+QI,"diamond_gain",draft,preview)==1,
		"The setup preview accounts for rarity, copies, rank cap and the selected skill")
	preview.game=title
	var capped_chance={"character/%d"%recipe.character:{"dodge_chance":95.0}}
	check(Cards.effective(Cards.STAT+"dodge_chance","gain",capped_chance,preview)==5.0,
		"The effective preview reports only the five percentage points that reach the combat cap")
	preview.erase("game")
	preview.card_ranks.attack=2
	preview.card_skill_ranks[QI]=8
	pool=Cards.preview_pool(draft,preview)
	check(pool.skills.is_empty() and pool.stats.is_empty() and "rank" in pool.stat_reasons.attack and "level" in pool.skill_reasons[QI],
		"The preview explains the capped stat and skill")
	var previous=title.get_instance_id()
	title.launch_balance_trial(recipe)
	var game=await next_offer(previous)
	check(game!=null,"The trial shortcut opens the real level-up picker during Survival")
	if game==null:quit(1);return
	var prog=game.model.team_progression
	check(game.east_gate_survival.enabled() and prog.level==8 and prog.pending()==1 and prog.offer==[QI,"stat/attack"] and prog.offer_rarities==[2,-1],
		"The real offer uses the one-token Diamond bag, the equipped skill and the eligible stat")
	check(prog.stat_card_bonus("attack")==75.0 and Skills.level_for(game.player,QI)==7,"The real trial starts with both selected existing ranks")
	var stat_button=game.team_upgrade_picker.buttons[1]
	check(stat_button.find_child("Level",true,false).text=="+80","The actual card displays its configured rank-two effect")
	await screenshot("Level-Up Cards draft offer.png")
	var before:float=game.player.level_attack_bonus()
	game.team_upgrade_picker.ready_at=0
	game.team_upgrade_picker.select(1)
	check(game.player.level_attack_bonus()==before+80.0 and prog.stat_card_ranks.attack==2 and not paused,"Picking Attack Damage changes the live fighter by exactly 80 damage")
	game.player.active_ability.start_basic_attack(Vector3.FORWARD)
	check(game.player.active_ability.ticket.normal_attack_damage==Skills.basic_damage({},game.player),"A real attack snapshots the upgraded damage")
	game.player.active_ability.cancel(true)
	game.award_team_kill(prog.kills_required()*10)
	game.show_team_upgrade()
	check(prog.offer==[QI] and prog.offer_rarities==[2],"The next offer refills the Diamond bag and omits max-rank Attack Damage")
	game.team_upgrade_picker.ready_at=0
	game.team_upgrade_picker.select(0)
	check(Skills.level_for(game.player,QI)==8 and int(Skills.effective(game.player,QI,"count"))==5,"Picking the skill boosts the gameplay volley to five projectiles at its configured cap")
	var points:int=prog.stat_points
	game.award_team_kill(prog.kills_required()*10)
	game.show_team_upgrade()
	check(prog.offer.is_empty() and prog.pending()==0 and not paused and prog.stat_points==points+1,"An empty eligible pool keeps play running and retains stat points")
	var lines:Array=get_meta(Lab.TRIAL_LOG).events
	check(lines.any(func(event):return "Diamond" in event.message) and lines.any(func(event):return "Picked Attack Damage" in event.message)
		and lines.any(func(event):return "Lv 7 → 8" in event.message) and lines.any(func(event):return "No eligible cards" in event.message),
		"The real trial log records offers, both choices, and the empty-pool outcome")
	var old_seed:int=game.run_seed
	previous=game.get_instance_id()
	game.switch_balance_trial()
	var stock=await next_offer(previous)
	check(stock!=null,"Switching to stock relaunches the same next-offer setup")
	if stock!=null:
		var stock_prog=stock.model.team_progression
		check(stock.run_seed==old_seed and stock_prog.balance_cards.is_empty() and stock_prog.stat_card_bonus("attack")==30.0
			and stock_prog.offer.size()==3 and Team.skill_upgrade_id(stock_prog.offer[0])==QI and Skills.level_for(stock.player,QI)==7,
			"Stock comparison restores its gain and pool on the same setup and seed")
	check(FileAccess.get_sha256(preferences)==fingerprint,"Neither trial alters the regular-save fixture")
	DirAccess.remove_absolute(preferences)
	print("BALANCE_LAB_CARDS_RESULT checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
