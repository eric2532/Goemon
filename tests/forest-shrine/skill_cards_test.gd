extends "res://tests/forest-shrine/unified_equipment_test.gd"

const Progression=preload("res://scripts/forest/team_progression.gd")
const EVIDENCE="res://build/Other Files/Asset Toolkit/Skill Cards/Confirm Buttons/"

func capture(stem:String):
 if DisplayServer.get_name()=="headless":return
 await create_timer(.22).timeout
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(EVIDENCE+stem+".png")==OK,"Captured "+stem)

func run():
 DirAccess.make_dir_recursive_absolute(EVIDENCE)
 cfg=EVIDENCE+"settings-%d.cfg"%OS.get_process_id()
 var bag=Progression.new();var twin=Progression.new()
 bag.rng.seed=314;twin.rng.seed=314
 var deterministic=true
 for refill in 4:
  var counts=[0,0,0]
  for draw in 20:
   var rarity=bag.draw_rarity();counts[rarity]+=1
   deterministic=deterministic and rarity==twin.draw_rarity()
  check(counts==[7,9,4] and bag.rarity_bag.is_empty(),"Each full bag draws exactly seven Silver, nine Gold and four Diamond")
 check(deterministic,"A run seed reproduces the shuffled bags")
 bag.draw_rarity();bag.reset()
 check(bag.rarity_bag.is_empty(),"Run reset starts a new bag")
 var stats:Array[String]=[];stats.assign(Progression.STAT_CARDS.keys())
 for refill in 2:
  var dealt={}
  for draft in 3:
   bag.roll_offer([],stats)
   for id in bag.offer:dealt[id]=true
  check(dealt.size()==stats.size() and bag.stat_card_bag.is_empty(),"Every stat appears once per full bag")
 check(bag.rarity_bag.is_empty(),"Stat offers do not use skill rarity draws")
 bag.stat_card_bag.assign(["attack"]);bag.roll_offer([],stats)
 check(bag.offer.count("stat/attack")==1,"A draft crossing the bag refill has no duplicate stats")
 var repeated:Array[String]=["shin/sure-strike","shin/sure-strike|pet/0","kazi/sure-strike|pet/21"]
 var unique=true;var filled=true;var owners={}
 for seed_ in 64:
  bag.rng.seed=seed_
  bag.rarity_bag.assign([0,1,2])
  bag.roll_offer(repeated,stats)
  unique=unique and bag.offer.filter(func(id):return not id.begins_with("stat/")).size()==1
  filled=filled and bag.offer.size()==3 and bag.offer_rarities.slice(1)==[-1,-1] and bag.rarity_bag.size()==2
  bag.roll_offer(repeated.slice(1))
  unique=unique and bag.offer.size()==1
  owners[bag.offer[0]]=true
 check(unique,"The same skill and its aliases appear once across the hero and pets, even without stat fillers")
 check(filled,"Duplicate skill slots become stat choices without consuming extra rarity draws")
 check(owners.size()==2,"Either companion can receive the skill card in later drafts")
 bag.survival_card_upgrades=true
 repeated.append_array(["mana:shin/sure-strike","cooldown:shin/sure-strike","explosion:shin/sure-strike"])
 unique=true
 for seed_ in 64:
  bag.rng.seed=seed_
  bag.roll_offer(repeated,stats)
  unique=unique and bag.offer.size()==3 and bag.offer.filter(func(id):return not id.begins_with("stat/")).size()==1
 check(unique,"Different upgrade kinds cannot repeat the same skill in Survival")
 bag.reset()
 bag.roll_offer(["shin/sure-strike","shin/sure-strike|pet/0","kazi/fire","shin/combo"])
 var families=bag.offer.map(func(id):return Skills.Levels.family(Progression.skill_upgrade_id(id)))
 check(bag.offer.size()==3 and families.all(func(family):return families.count(family)==1),"Three different eligible skills still fill a draft without stats")

 root.size=Vector2i(1280,800)
 root.set_flag(Window.FLAG_NO_FOCUS,true)
 var config=ConfigFile.new()
 config.set_value("settings","forest_level_up_cards",false)
 config.set_value("settings","volume",.37)
 var saved_config=config.save(cfg)
 check(saved_config==OK,"Create a writable settings fixture")
 if saved_config!=OK:quit(1);return
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path=cfg
 root.add_child(game);current_scene=game;await frames()
 game.set_process(false);game.set_physics_process(false);game.player.set_physics_process(false)
 game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 check(game.settings.forest_level_up_cards and is_equal_approx(game.settings.volume,.37),"Skill cards are on for existing profiles and preserve other preferences")
 game.settings.forest_pet_loadout=[]
 game.begin_arena();game.choose_rogue_character(34);await frames()
 game.equipment_hub.enter_map();await frames()
 var p=game.player;var progression=game.model.team_progression
 check(Skills.active_slots(p).all(func(id):return id.is_empty()),"Fixture enters with an empty hotbar")
 progression.stat_card_bag.assign(["critical_chance","attack_speed","attack"])
 game.award_team_kill(160);game._process(0);await frames()
 var picker=game.team_upgrade_picker
 check(game.skill_card_targets().is_empty() and paused and progression.offer==["stat/attack","stat/attack_speed","stat/critical_chance"],"An empty loadout offers three stats instead of unequipped skills")
 if not is_instance_valid(picker):quit(1);return
 var base_attack=Skills.basic_damage({},p)
 var saved=FileAccess.get_sha256(cfg)
 await capture("stat-cards-1280x800")
 var waiting=progression.offer.duplicate()
 picker.ready_at=0
 for surface in [picker.cards[0],picker.cards[0].find_child("Icon",true,false),picker.cards[0].find_child("Title",true,false),picker.cards[1],picker.heading]:
  await click(surface)
 check(paused and progression.pending()==1 and progression.offer==waiting and Skills.basic_damage({},p)==base_attack,"Clicking card bodies, icons, text and the surrounding overlay cannot choose an upgrade")
 var press=InputEventMouseButton.new();press.device=104;press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true
 press.position=picker.cards[0].find_child("Icon",true,false).get_global_rect().get_center();root.push_input(press,true)
 var release=press.duplicate();release.pressed=false;release.position=picker.buttons[0].get_global_rect().get_center();root.push_input(release,true);await frames()
 check(progression.offer==waiting,"A click started outside the check cannot confirm on release over it")
 picker.ready_at=Time.get_ticks_msec()+10000;await click(picker.buttons[0])
 check(progression.offer==waiting,"The opening click guard also protects the small confirmation button")
 picker.ready_at=0;await click(picker.buttons[0])
 check(Skills.basic_damage({},p)==base_attack+30 and not paused,"Choosing Attack Damage adds flat weapon damage and resumes combat")
 p.active_ability.start_basic_attack(Vector3.FORWARD)
 check(p.active_ability.ticket.normal_attack_damage==base_attack+30,"The actual normal attack snapshots the card's damage")
 p.active_ability.cancel(true)
 check(progression.level==2 and progression.pending()==0 and progression.stat_points==1,"The stat card retains the earned level and stat point")
 check(saved==FileAccess.get_sha256(cfg),"The stat reward stays in the current run")
 key(KEY_Q);await frames();var hub=game.equipment_hub
 hub.show_page("skills");hub.selected_slot="equip";hub.assign_skill("kazi/qigong")
 key(KEY_ESCAPE);await frames()
 check(game.skill_card_targets()==["kazi/qigong"],"Only the equipped player skill can appear")
 game.award_team_kill(320);game._process(0);await frames()
 picker=game.team_upgrade_picker
 check(is_instance_valid(picker) and paused and progression.pending()==1 and progression.offer[0]=="kazi/qigong" and progression.offer.slice(1).all(func(target):return target.begins_with("stat/")),"One equipped skill opens alongside two stat choices")
 var id:String=progression.offer[0]
 var gain:int=Progression.CARD_LEVELS[progression.offer_rarities[0]]
 saved=FileAccess.get_sha256(cfg)
 check(picker.cards[0].find_child("Category",true,false).text=="1" and picker.cards[0].find_child("Description",true,false)==null and picker.cards[0].find_child("Rarity",true,false)==null,"Player cards omit the name, rarity text and description")
 picker.ready_at=0;await click(picker.buttons[0])
 check(Skills.level_for(p,id)==1+gain and progression.stat_points==2 and not paused,"A real card click raises the skill and resumes without spending stat points")
 check(saved==FileAccess.get_sha256(cfg),"Skill rewards do not rewrite saved settings or loadouts")

 var ember=Pets.key(0);var green=Pets.key(21)
 check(game.save_pet_loadout([ember,green]),"Select two test companions")
 key(KEY_Q);await frames();hub=game.equipment_hub
 hub.show_page("skills");hub.selected_slot="equip";hub.assign_skill("kazi/qigong")
 for i in [1,2]:
  hub.select_owner(i);hub.show_page("skills");hub.selected_slot="equip";hub.assign_skill("kazi/fire")
 key(KEY_ESCAPE);await frames()
 Skills.set_level(p,"kazi/qigong",25)
 check(game.skill_card_targets().size()==3 and game.skill_card_targets().has("kazi/qigong") and game.skill_card_targets().has("kazi/fire|"+ember) and game.skill_card_targets().has("kazi/fire|"+green),"The draft contains only the equipped player skill and each selected pet's equipped spell")
 progression.rarity_bag.assign([1,0,2])
 progression.stat_card_bag.assign(["critical_chance"])
 game.award_team_kill((48+64)*10);game._process(0);await frames()
 picker=game.team_upgrade_picker
 var label_:Label=picker.cards[0].find_child("Level",true,false)
 check(progression.offer[0]=="kazi/qigong" and label_.text=="Lv 25 → 30" and progression.offer_rarities==[2,0,-1],"Mixed draft shows the exact Diamond skill level alongside a pet and a stat card")
 check(progression.offer[1].contains("|") and progression.offer[2].begins_with("stat/"),"The draft reserves one choice for stats when both hero and pet skills are eligible")
 check(is_same(picker.cards[0].get_theme_stylebox("panel").texture,picker.PreparationSkin.PANEL),"Skill cards use the Cross Gate ivory frame")
 check(picker.cards[0].mouse_filter==Control.MOUSE_FILTER_IGNORE and is_same(picker.buttons[0].get_theme_stylebox("normal").texture,picker.PreparationSkin.BUTTON),"Only the small check button is interactive and uses the existing Cross Gate button art")
 for dimensions in [Vector2i(1280,800),Vector2i(960,640)]:
  root.size=dimensions;await frames(8)
  check(root.get_visible_rect().encloses(picker.panel.get_global_rect()),"Cards fit at %s"%str(dimensions))
  var category_y:float=picker.cards[0].find_child("Category",true,false).get_global_rect().position.y
  check(picker.cards.all(func(card):return is_equal_approx(card.find_child("Category",true,false).get_global_rect().position.y,category_y)),"Skill and stat card badges align")
  check(picker.buttons.all(func(button):return button.get_global_rect().size.x<=48 and button.get_global_rect().size.y<=44 and picker.cards[picker.buttons.find(button)].get_global_rect().encloses(button.get_global_rect())),"Confirmation buttons stay small and inside their cards at %s"%str(dimensions))
  await capture("mixed-cards-%dx%d"%[dimensions.x,dimensions.y])
 var wave_time:float=game.model.waves.wave_clock;var level_:int=progression.choice_level()
 game._physics_process(1.0)
 check(game.model.waves.wave_clock==wave_time,"Wave time stays paused while choosing")
 picker.ready_at=0;key(KEY_1);await frames()
 check(Skills.level_for(p,"kazi/qigong")==30 and progression.stat_points==4 and paused and progression.pending()==1,"Diamond honors the cap and the queued next level keeps the game paused")
 await click(picker.buttons[0])
 check(progression.pending()==1,"An immediate second click cannot consume the queued next upgrade")
 check(not game.choose_team_upgrade("kazi/qigong",level_) and not progression.offer.has("kazi/qigong"),"A capped skill leaves the draft and a stale selection cannot apply again")
 id=progression.offer[0]
 var chosen_pet=id.get_slice("|",1);var other_pet=green if chosen_pet==ember else ember
 gain=Progression.CARD_LEVELS[progression.offer_rarities[0]]
 check(progression.offer.slice(1).all(func(target):return target.begins_with("stat/")),"Companions sharing a spell offer it once alongside two different stat choices")
 await capture("shared-pet-skill-once")
 picker.ready_at=0;picker.select(3)
 check(progression.pending()==1,"An unused keyboard slot cannot consume a queued choice")
 await click(picker.buttons[0])
 check(Skills.pet_level_for(progression,chosen_pet,"kazi/fire")==1+gain and Skills.pet_level_for(progression,other_pet,"kazi/fire")==1,"A companion card changes only the chosen pet's learned level")
 check(not paused and progression.pending()==0 and progression.stat_points==4 and Skills.level_for(p,"kazi/fire")==1,"The last card resumes combat, preserves stat points and leaves the unequipped player spell unchanged")
 var caster=game.army_runtime.pet_skills.casters[chosen_pet]
 check(Skills.level_for(caster,"kazi/fire")==1+gain,"The existing native pet caster uses the new level")
 p.position=Vector3(75,-8,75);p.velocity=Vector3.ZERO
 p._physics_process(1.0/60);p._physics_process(1.0/60)
 check(Vector2(p.position.x,p.position.z).distance_to(Vector2(75,75))<1 and p.position.y>=0,"Finishing the draft restores local fall recovery")

 for pet in [ember,green]:game.set_pet_skill_level(pet,"kazi/fire",30)
 check(game.skill_card_targets().is_empty(),"Fully leveled equipped skills never fall back to the unequipped catalog")
 progression.stat_card_bag.assign(["defense","vitality","dodge_chance"])
 game.award_team_kill(progression.kills_required()*10);game._process(0);await frames()
 picker=game.team_upgrade_picker
 check(paused and progression.offer==["stat/dodge_chance","stat/vitality","stat/defense"] and progression.stat_points==5,"Capped skills still leave three stat choices and grant a stat point")
 var dodge:float=p.effective_dodge_chance()
 picker.ready_at=0;key(KEY_1);await frames()
 check(is_equal_approx(p.effective_dodge_chance(),minf(100.0,dodge+30.0)) and not paused,"A dodge card adds 30 percentage points through the shared dodge calculation")
 p.accessory_bonuses.dodge_chance=90.0
 progression.stat_card_bag.assign(["critical_chance","vitality","attack_speed","dodge_chance"])
 game.award_team_kill(progression.kills_required()*10);game._process(0);await frames()
 picker=game.team_upgrade_picker
 check(progression.offer==["stat/attack_speed","stat/vitality","stat/critical_chance"],"A capped dodge chance is excluded from the offer")
 var base_speed:float=p.base_attack_speed_multiplier()
 var stat_speed:float=progression.stat_attack_multiplier()
 picker.ready_at=0;key(KEY_1);await frames()
 check(is_equal_approx(p.base_attack_speed_multiplier(),base_speed*(stat_speed+.30)/stat_speed),"Attack Speed adds 30% of baseline and uses the shared attack clock")

 for stat in ["vitality","critical_chance","counter_chance","accuracy","defense","magic_defense"]:
  progression.stat_card_bag.assign([stat])
  game.award_team_kill(progression.kills_required()*10);game._process(0);await frames()
  var hp:float=p.max_hp
  var before:float=p.combat_tuning(stat) if stat in ["critical_chance","counter_chance","accuracy"] else 0.0
  var defense:float=progression.stat_defense() if stat=="defense" else progression.stat_magic_defense()
  game.team_upgrade_picker.ready_at=0;key(KEY_1);await frames()
  check(progression.stat_card_bonus(stat)==Progression.STAT_CARDS[stat].gain,"The chosen stat receives its listed reward: "+stat)
  if stat=="vitality":check(p.max_hp==hp+100,"Max HP grows immediately")
  elif stat=="defense":check(progression.stat_defense()==defense+30,"Physical defense applies to incoming hits")
  elif stat=="magic_defense":check(progression.stat_magic_defense()==defense+30,"Magic defense applies to incoming spells")
  else:check(is_equal_approx(p.combat_tuning(stat),before+30),"The shared combat calculation uses the bonus: "+stat)

 game.settings.forest_level_up_cards=false;game.save_settings();game.load_settings()
 check(not progression.cards_enabled,"The new skill-card preference survives reloading")
 var points:int=progression.stat_points
 game.award_team_kill(progression.kills_required()*10);game._process(0)
 check(not paused and progression.pending()==0 and progression.stat_points==points+1,"Turning off level-up cards retains ordinary XP and stat points")
 progression.reset()
 check(progression.stat_card_bonuses.is_empty() and progression.stat_card_bag.is_empty() and p.level_attack_bonus()==0,"A new run starts without earned stat bonuses")
 game.sound_library.cancel();game.music.stop();game.queue_free();paused=false;await frames(5)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("SKILL_CARDS_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
