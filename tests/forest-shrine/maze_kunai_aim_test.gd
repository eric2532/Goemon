extends "res://tests/forest-shrine/crossgate_blast_coverage_test.gd"

const Gear=preload("res://scripts/forest/equipment.gd")
const Pool=preload("res://scripts/character_projectile_pool.gd")
const Evidence="res://build/Other Files/Asset Toolkit/Default Weapon Balance/"
const WaterEvidence="res://build/Other Files/Asset Toolkit/Water Dagger Contact/"
var shots:Array=[]

func equip(weapon:String):
 var p=game.player
 check(game.save_equipment_loadouts({Gear.character_key(p.character_id):{"1":"weapon:"+weapon}},{},{}),"Equip "+weapon)

func verify_stats():
 var p=game.player
 equip("unarmed")
 var baseline_magic:float=p.base_magic_damage()
 var baseline_mp:float=p.max_mana
 var baseline_dodge:float=p.effective_dodge_chance()
 var baseline_crit:float=p.combat_tuning("critical_chance")
 var baseline_counter:float=p.combat_tuning("counter_chance")
 var baseline_accuracy:float=p.combat_tuning("accuracy")
 var normal:float=Skills.basic_damage({},p)
 for row in [["sword",50,.15],["axe",70,0],["polearm",40,0],["staff",0,0],["bow",80,.10],["kunai",80,0],["boomerang",60,0]]:
  equip(row[0])
  check(is_equal_approx(Skills.basic_damage({},p)-normal,float(row[1])),"Exact attack bonus for "+row[0])
  var with_bonus:float=p.base_attack_speed_multiplier()
  var saved:Dictionary=p.accessory_bonuses
  p.accessory_bonuses=saved.duplicate();p.accessory_bonuses.erase("attack_speed")
  check(is_equal_approx(with_bonus/p.base_attack_speed_multiplier(),1.0+float(row[2])),"Exact attack-speed bonus for "+row[0])
  p.accessory_bonuses=saved
  if row[0] in ["axe","kunai"]:check(is_equal_approx(p.combat_tuning("critical_chance"),baseline_crit+30),"Critical chance gains 30 points")
  if row[0]=="axe":
   check(is_equal_approx(p.effective_dodge_chance(),baseline_dodge-10),"Axe loses 10 dodge points")
   check(is_equal_approx(p.combat_tuning("accuracy"),baseline_accuracy-10),"Axe loses 10 accuracy once")
  if row[0]=="polearm":check(is_equal_approx(p.combat_tuning("counter_chance"),baseline_counter+30),"Spear gains 30 counter points")
  if row[0]=="staff":
   check(is_equal_approx(p.base_magic_damage(),baseline_magic+100) and p.max_mana==baseline_mp+300,"Staff increases actual spell power and maximum mana")
   p.mana=p.max_mana
  if row[0]=="bow":check(p.max_mana==baseline_mp and p.mana==baseline_mp,"Changing from Staff clamps current MP to the new maximum")
 check(game.save_equipment_loadouts({},{},{}),"Return to native stances")
 p.active_ability.set_weapon(p.RogueRoster.MazeWeapon.KUNAI)
 check(is_equal_approx(Skills.basic_damage({},p)-normal,80),"Native Dagger receives the same bonus without a saved item")

func release(actor:Hero,target:Ninja=null):
 var kit=actor.active_ability
 kit.cancel(true);actor.attack_chain.reset()
 var count_=shots.size()
 kit.start_basic_attack(Vector3.FORWARD,target)
 var mark:float=kit.throw_release if kit.clip=="7" else actor.model.normal_attack_pattern().contacts[0]
 var rate:float=kit.primary_attack_tempo()
 kit.tick((mark-.001)/rate)
 check(shots.size()==count_,"Waits for the recovered release marker")
 kit.tick(.002/rate)
 check(shots.size()==count_+1,"Releases one dagger")
 if actor==game.player and DisplayServer.get_name()!="headless":actor.model.show_pose(int(kit.clip),kit.elapsed,false)
 if shots.size()==count_+1:check(not shots.back().dagger_followup,"Fresh leases start on the first flight")

func advance_shots():
 for shot in shots:
  if shot.pool_live:shot._physics_process(DT)

func finish_shots():
 for i in 120:advance_shots()
 check(shots.all(func(shot):return not shot.pool_live and shot.target==null),"Retired leases clear their target")
 shots.clear()

func picture(name_:String,directory:String=Evidence):
 if DisplayServer.get_name()=="headless":return
 game.army_runtime.flush_presentation()
 game.crowd.present_army(game.army_runtime.render_snapshot(),[])
 game.crowd.army.presentation.draw_effects()
 await process_frame;await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(directory+name_+".png")==OK,"Rendered "+name_)

func water_waves()->Array:
 return game.crowd.army.presentation.effects.filter(func(effect):return effect.kind=="water-boomerang-wave")

func check_water_dagger(first:Ninja,second:Ninja):
 var p=game.player;var fx=game.crowd.army.presentation
 game.army_runtime.flush_presentation()
 fx.clear()
 if DisplayServer.get_name()!="headless":await create_timer(.7).timeout
 var first_health:float=first.hp;var second_health:float=second.hp
 release(p,first)
 if shots.size()!=1:return
 var shot=shots[0]
 check(shot.kind=="water_dragon_dagger" and shot.impact_sound!=null and shot.water_contact_wave,"Water dagger carries its own art, ice audio and contact wave")
 shot.attack_ticket.accuracy=100.0
 advance_shots()
 check(first.hp==first_health and water_waves().is_empty(),"Water dagger release and flight create no wave")
 await picture("water-dagger-release",WaterEvidence)
 for i in 120:
  if first.hp<first_health:break
  advance_shots()
 var waves=water_waves()
 check(waves.size()==1 and first.combat_bounds().grow(.05).has_point(waves[0].position) and second.hp==second_health,"Only the first enemy gets a wave while the follow-up is in flight")
 await picture("water-dagger-first-hit",WaterEvidence)
 finish_shots()
 waves=water_waves()
 check(second.hp<second_health and waves.size()==2 and second.combat_bounds().grow(.05).has_point(waves[1].position),"The second dagger adds its own wave at the second enemy")
 await picture("water-dagger-second-hit",WaterEvidence)

 fx.clear();second_health=second.hp
 release(p,first)
 if shots.size()!=1:return
 shot=shots[0];shot.attack_ticket.accuracy=100.0
 for i in 120:
  if shot.dagger_followup or not shot.pool_live:break
  advance_shots()
 if shot.pool_live:shot.attack_ticket.accuracy=-100.0
 finish_shots()
 check(second.hp==second_health and water_waves().size()==1,"A dodged follow-up leaves only the first hit's wave")

 fx.clear();second_health=second.hp
 check(p.active_ability.counter_after_hit(Vector3.BACK,first.forest_id,true,false,Vector3.INF,true),"Start an equipped dagger counter")
 p.active_ability.tick_shin_counter(2.0)
 check(shots.size()==1 and shots[0].water_contact_wave and water_waves().is_empty(),"The counter releases its dagger before any wave")
 if not shots.is_empty():shots[0].attack_ticket.accuracy=100.0
 finish_shots()
 check(second.hp<second_health and water_waves().size()==2,"Both confirmed dagger counter hits play a wave")

 fx.clear()
 var copies=preload("res://scripts/warcraft_mirrors.gd").new(p,0)
 for i in 4:check(copies.reinforce(p.character_id,home+Vector3((i-1.5)*2,0,0)),"Warm a Water dagger copy")
 var pool=Pool.service(game);var prepared:int=pool.created
 for body in copies.bodies:release(body,first)
 check(shots.size()==4 and water_waves().is_empty(),"Simultaneous copies release daggers before any waves")
 for dart in shots:dart.attack_ticket.accuracy=100.0
 finish_shots()
 check(water_waves().size()==8 and pool.created==prepared,"Four Water dagger copies play both contact waves using warmed leases")
 copies.dispose()

func run():
 create_timer(150).timeout.connect(func():printerr("MAZE_KUNAI_AIM_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(Evidence)
 DirAccess.make_dir_recursive_absolute(WaterEvidence)
 cfg=Evidence+"fixture-%d.cfg"%OS.get_process_id()
 root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 var p=game.player;var army=game.army_runtime
 for node in [game,p,army,game.camera_rig]:node.set_process(false);node.set_physics_process(false)
 game.model.falan_floor=0;game.model.waves.patrol_posts.clear();game.model.waves.crossgate_pet_test=true
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 game.training_dummy.position=home+Vector3.DOWN*1000
 game.settings.kaz_skin=preload("res://scripts/kaz_skins.gd").MAZE
 p.select_character(p.RogueRoster.MAZE_ID);fresh();p.position=home;p.velocity=Vector3.ZERO
 game.update_character_tuning(p.character_id,"critical_chance",0)
 game.update_character_tuning(p.character_id,"counter_chance",0)
 game.update_character_tuning(p.character_id,"dodge_chance",20)
 verify_stats()
 game.model.balance.enemy_profiles[str(Roles.SLIME)]={"dodge_chance":0.0}
 army.clear();army.refresh_kits()
 game.camera_rig.camera.global_position=home+Vector3(25,20,7)
 game.camera_rig.camera.look_at(home+Vector3(0,1,-13))
 var pool=Pool.service(game)
 pool.launched.connect(func(shot):shots.append(shot);shot.set_physics_process(false);shot.attack_ticket.critical_chance=0)
 var first=spawn(Vector3(0,0,-7));var second=spawn(Vector3(0,0,-18))
 var third=spawn(Vector3(0,0,-29));var flank=spawn(Vector3(6,0,-7))
 var full=1000000.0
 var per_dagger=Skills.basic_damage({},p)*p.damage_multiplier()
 await physics_frame
 var created:int=pool.created;var misses:int=pool.misses
 release(p,first)
 advance_shots()
 await picture("dagger-first-flight")
 for i in 120:
  advance_shots()
  if first.hp<full:break
 check(is_equal_approx(full-first.hp,per_dagger) and second.hp==full,"First contact lands before the second enemy takes damage")
 check(shots.size()==1 and shots[0].dagger_followup and shots[0].target.get_ref()==second,"The dagger redirects from the impact toward the enemy behind")
 for i in 4:advance_shots()
 await picture("dagger-follow-up-flight")
 finish_shots()
 check(is_equal_approx(full-second.hp,per_dagger) and flank.hp==full and third.hp==full,"Only the first and second enemies take damage")
 check(p.attack_chain.count==1,"Both contacts share one attack-chain link")

 var wall=StaticBody3D.new();var collision=CollisionShape3D.new();var box=BoxShape3D.new()
 box.size=Vector3(8,6,1);collision.shape=box;wall.add_child(collision);game.add_child(wall)
 wall.global_position=home+Vector3(0,2,-12)
 await physics_frame;await physics_frame
 var behind_health:float=second.hp
 release(p,first)
 finish_shots()
 check(second.hp==behind_health and third.hp==full,"A wall behind the first enemy stops the follow-up")
 wall.queue_free();await physics_frame;await physics_frame

 game.model.balance.enemy_profiles[str(Roles.SLIME)]={"dodge_chance":100.0}
 army.refresh_kits()
 var first_health:float=first.hp
 release(p,first)
 shots[0].attack_ticket.accuracy=0.0
 finish_shots()
 check(first.hp==first_health and second.hp==behind_health,"A dodged hit cannot generate a follow-up")
 game.model.balance.enemy_profiles[str(Roles.SLIME)]={"dodge_chance":0.0}
 army.refresh_kits()

 for i in 12:
  release(p,first);finish_shots()
 check(pool.created==created and pool.misses==misses,"Repeated chains reuse prepared leases")
 p.active_ability.cancel(true)
 var mirrors=p.spell_loadout._instance("blademaster/mirror-image").controller.mirrors
 Skills.set_level(p,"blademaster/mirror-image",30)
 check(mirrors.cast() and mirrors.handles.size()==9,"Nine native copies prepare the Dagger route")
 for body in mirrors.bodies.slice(0,mirrors.handles.size()):
  body.position=home;body.ai_target=first
  release(body,first)
 for i in 120:
  advance_shots()
  if shots.all(func(shot):return shot.dagger_followup):break
 check(shots.size()==9 and shots.all(func(shot):return shot.dagger_followup and shot.target.get_ref()==second),"Nine native copies each redirect one dagger")
 check(pool.misses==misses,"Simultaneous copies use prepared projectile capacity")
 finish_shots();mirrors.clear()

 equip("beast-master")
 behind_health=second.hp
 release(p,first)
 check(shots[0].attack_ticket.get("base_damage_only",false),"Beast Master keeps its base-damage dagger ticket")
 finish_shots()
 check(second.hp<behind_health,"Beast Master's normal dagger also follows up")

 p.select_character(p.RogueRoster.SAIZO_ID);p.active_ability.set_weapon(p.RogueRoster.MazeWeapon.KUNAI);p.position=home
 behind_health=second.hp
 release(p,first);finish_shots()
 check(second.hp<behind_health,"Saizo's native Kunai also follow up")

 p.select_character(p.RogueRoster.SHIN_ID);game.select_shin_skin(p.character_id,900050);p.position=home
 equip("kunai")
 await check_water_dagger(first,second)

 army.clear();army.sync_compatibility()
 first=spawn(Vector3(0,0,-7))
 release(p,first)
 var lone=shots[0]
 finish_shots()
 check(first.hp<full and not lone.dagger_followup,"A lone enemy takes only the first dagger")
 army.clear();army.sync_compatibility()
 release(p)
 var missed=shots[0]
 finish_shots()
 check(not missed.dagger_followup and p.attack_chain.count==0,"A miss ends the throw with no follow-up")

 game.queue_free();paused=false;await frames()
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("MAZE_KUNAI_AIM_RESULT checks=%d failures=%d"%[checks,failures])
 quit(1 if failures else 0)
