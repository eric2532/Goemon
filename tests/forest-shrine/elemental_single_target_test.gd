extends "res://tests/forest-shrine/skill_levels_gameplay_test.gd"

const Cards=preload("res://scripts/forest/balance_lab_cards.gd")
const RESULTS="res://build/Other Files/Asset Toolkit/Elemental Single Target/"
var timing:Array[int]=[]

func cast_at(cast,enemy:Ninja):
 cast.cancel(true);cast.clear_cooldowns();game.player.attack_chain.reset();launched.clear()
 game.player.mana=game.player.max_mana
 cast.start_cast();cast.ticket.aim_target=weakref(enemy)
 cast.ticket.critical_chance=0.0;cast.ticket.accuracy=100.0
 for tick in 360:
  cast.tick(DT)
  if not cast.is_attacking():break

func resolve_shots():
 for tick in 600:
  var started=Time.get_ticks_usec()
  for shot in launched:
   if shot.pool_live:shot._physics_process(DT)
  timing.append(Time.get_ticks_usec()-started)

func resolve_moving_shots(targets:Array,preview:String=""):
 var origins=targets.map(func(enemy):return enemy.global_position)
 game.crowd.army.presentation.effects.clear()
 for tick in 240:
  var elapsed=(tick+1)*DT
  for i in targets.size():
   var at:Vector3=origins[i]+Vector3(14*sin(elapsed*1.7),.75*sin(elapsed*2),4*sin(elapsed*.9))
   game.army_runtime.set_pose(targets[i].handle,at,0)
   targets[i].sync(game.army_runtime.unit_state(targets[i].handle))
  for shot in launched:
   if shot.pool_live:shot._physics_process(DT)
  game.crowd.army.presentation.tick(DT)
  if not preview.is_empty() and tick in [8,20,32]:await picture(preview+"-moving-%02d"%tick)
  if launched.all(func(shot):return not shot.pool_live):break
 for i in targets.size():
  game.army_runtime.set_pose(targets[i].handle,origins[i],0)
  targets[i].sync(game.army_runtime.unit_state(targets[i].handle))

func picture(label_:String):
 if DisplayServer.get_name()=="headless":return
 if paused:await create_timer(.25,true,false,true).timeout
 game.army_runtime.flush_presentation();game.crowd.army.presentation.draw_effects();game.forest_ui.sync()
 game.crowd.present_army(game.army_runtime.render_snapshot(),[])
 await process_frame;await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(RESULTS+label_+".png")==OK,"Captured "+label_)

func run():
 create_timer(240,true,false,true).timeout.connect(func():printerr("ELEMENTAL_SINGLE_TARGET_TIMEOUT");quit(1))
 cfg="/tmp/crossgate-elemental-%d.cfg"%OS.get_process_id()
 DirAccess.make_dir_recursive_absolute(RESULTS);root.size=Vector2i(1280,800)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 var p=game.player;var army=game.army_runtime;var progress=game.model.team_progression
 game.set_process(false);army.set_process(false);army.set_physics_process(false)
 game.camera_rig.set_process(false);game.camera_rig.set_physics_process(false)
 for node in [game,p,game.camera_rig,game.forest_ui]:node.set_process_input(false);node.set_process_unhandled_input(false)
 root.gui_disable_input=true;game.settings.forest_pet_loadout=[]
 game.settings.skill_balance={};game.balance_lab_values={};game.balance_lab_trial={}
 game.model.falan_floor=0;game.model.waves.patrol_posts.clear();game.model.waves.crossgate_pet_test=true
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 game.training_dummy.position=home+Vector3.DOWN*1000
 game.camera_rig.camera.global_position=home+Vector3(10,12,20);game.camera_rig.camera.look_at(home+Vector3(0,2,-9))
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 var pool=ProjectilePool.service(game)
 pool.launched.connect(func(shot):
  if shot.hero==p:launched.append(shot);shot.set_physics_process(false))
 for fighter in p.RogueRoster.CROSSGATE:
  p.select_character(fighter);fresh();progress.reset();p.position=home;p.velocity=Vector3.ZERO
  game.update_character_tuning(fighter,"critical_chance",0);game.update_character_tuning(fighter,"accuracy",100)
  await driver.advance(12,advance)
  army.clear();game.model.enemies.clear();army.refresh_kits()
  await frames(2);game.enemies=game.enemies.filter(is_instance_valid)
  var primary=spawn(Vector3(0,0,-9));var neighbour=spawn(Vector3(1,0,-9))
  for kind in Skills.Levels.ELEMENTS:
   var id="kazi/"+kind;var cast=p.spell_loadout._instance(id).controller
   for level_ in [1,9,10,19,20,29,30]:
    Skills.set_level(p,id,level_)
    var hp=primary.hp;var beside=neighbour.hp
    cast_at(cast,primary)
    check(not launched.is_empty() and launched.all(func(shot):return shot.primary_target_id==primary.get_instance_id()),"%d %s Lv%d keeps one primary target"%[fighter,kind,level_])
    check(Skills.effective(p,id,"count")==1,"Levels do not add elemental attacks")
    if fighter==34 and kind=="fire" and level_==1 and DisplayServer.get_name()!="headless":
     for tick in 30:
      for shot in launched:
       if shot.pool_live:shot._physics_process(DT)
     await picture("fire-level1-one-target")
    resolve_shots()
    var budget=p.magic_spell_damage(100.0*level_)
    check(is_equal_approx(hp-primary.hp,budget),"%d %s Lv%d keeps its exact primary damage budget"%[fighter,kind,level_])
    check(is_equal_approx(beside-neighbour.hp,budget if level_>=10 else 0.0),"%d %s Lv%d only splashes after level 10"%[fighter,kind,level_])
    retire_shots()
    if level_ in [1,30]:
     hp=primary.hp;beside=neighbour.hp
     cast_at(cast,primary)
     await resolve_moving_shots([primary,neighbour],kind if fighter==34 and level_==1 else "")
     check(is_equal_approx(hp-primary.hp,budget),"%d %s Lv%d follows a moving primary through every hit"%[fighter,kind,level_])
     check(is_equal_approx(beside-neighbour.hp,budget if level_>=10 else 0.0),"Moving %s retains its splash unlock and shared damage budget"%kind)
     retire_shots()
 p.select_character(34);fresh();progress.reset();p.position=home;p.velocity=Vector3.ZERO
 game.update_character_tuning(34,"critical_chance",0);await driver.advance(12,advance)
 army.clear();game.model.enemies.clear();army.refresh_kits()
 await frames(2);game.enemies=game.enemies.filter(is_instance_valid)
 var crowd=[]
 for x in [0.0,1.0,12.0,24.0,36.0]:crowd.append(spawn(Vector3(x,0,-9)))
 for kind in Skills.Levels.ELEMENTS:
  var id="kazi/"+kind;var cast=p.spell_loadout._instance(id).controller
  check(p.spell_loadout.equip(34,"equip",id),"Equip "+id+" for its real upgrade card")
  for level_ in [9,10,19,20,29,30]:
   Skills.set_level(p,id,level_)
   var before=crowd.map(func(enemy):return enemy.hp)
   cast_at(cast,crowd[0]);resolve_shots()
   var radius=float(Skills.Levels.stats(id,level_).splash_radius)
   for i in crowd.size():
    var expected=p.magic_spell_damage(100.0*level_) if i==0 or (i==1 and radius>0) else 0.0
    check(is_equal_approx(before[i]-crowd[i].hp,expected),"%s Lv%d splash radius reaches only nearby victim %d"%[kind,level_,i])
   retire_shots()
  Skills.set_level(p,id,1)
  check("count:"+id in game.skill_upgrade_targets(),"Extra attack card is eligible for equipped "+id)
  check(not "count:kazi/qigong" in game.skill_upgrade_targets(),"Extra attack card is elemental only")
  for rarity in 3:
   var target="count:"+id
   progress.level=progress.choices+2;progress.offer.assign([target]);progress.offer_rarities.assign([rarity])
   game.show_team_upgrade()
   check(is_instance_valid(game.team_upgrade_picker),"Open the real attack-count picker")
   if not is_instance_valid(game.team_upgrade_picker):continue
   var picker=game.team_upgrade_picker
   check(picker.cards[0].find_child("Level",true,false).text.begins_with("Attacks +1"),"Every rarity grants exactly one attack")
   if kind=="fire" and rarity==0:await picture("extra-attack-card")
   picker.ready_at=0;picker.select(0)
   check(not paused and Skills.effective(p,id,"count")==rarity+2,"Picking a card adds one attack and resumes play")
   cast_at(cast,crowd[0])
   check(launched[0].attack_ticket.element_target_ids.size()==rarity+2,"Extra attacks prefer distinct targets even with an aimed target")
   var before=crowd.map(func(enemy):return enemy.hp)
   var budget=p.magic_spell_damage(100.0)
   resolve_shots()
   for i in crowd.size():check(is_equal_approx(before[i]-crowd[i].hp,budget if i<=rarity+1 else 0.0),"%s card %d victim %d: %.3f damage vs %.3f"%[kind,rarity,i,before[i]-crowd[i].hp,budget if i<=rarity+1 else 0.0])
   retire_shots()
   before=crowd.map(func(enemy):return enemy.hp)
   cast_at(cast,crowd[0]);await resolve_moving_shots(crowd)
   for i in crowd.size():check(is_equal_approx(before[i]-crowd[i].hp,budget if i<=rarity+1 else 0.0),"Extra %s attacks retain their moving target %d"%[kind,i])
   retire_shots()
  check(not "count:"+id in game.skill_upgrade_targets(),"Three picks reach the existing default card cap")
  Skills.set_level(p,id,30)
  var before=crowd.map(func(enemy):return enemy.hp)
  cast_at(cast,crowd[0])
  var snapshot=launched[0].attack_ticket.duplicate(true)
  var budget=p.magic_spell_damage(3000.0)
  Skills.set_level(p,id,1);progress.skill_upgrade_bonuses["count:"+id]=0
  check(launched[0].attack_ticket==snapshot,"Later level/card changes preserve the released attack snapshot")
  for tick in 600:
   for shot in launched:
    if shot.pool_live:shot._physics_process(DT)
   if tick==30:await picture(kind+"-level30-four-attacks")
  for i in crowd.size():check(is_equal_approx(before[i]-crowd[i].hp,budget if i<4 else 0.0),"Overlapping %s victim %d: %.3f damage vs %.3f"%[kind,i,before[i]-crowd[i].hp,budget if i<4 else 0.0])
  retire_shots()
  var nodes=get_node_count();var resources=Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT);var misses=pool.misses
  for repeat in 4:cast_at(cast,crowd[0]);resolve_shots();retire_shots()
  check(pool.misses==misses and get_node_count()==nodes and Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)<=resources,"Repeated "+kind+" reuse adds no nodes/resources or pool misses")
  var retired=spawn(Vector3(-30,0,-9))
  cast_at(cast,retired);army.despawn(retired.handle)
  before=crowd.map(func(enemy):return enemy.hp)
  resolve_shots()
  check(crowd.map(func(enemy):return enemy.hp)==before,"A dead "+kind+" target cannot transfer its lock to another enemy")
  retired.queue_free();await frames(2)
  check(launched.all(func(shot):return not shot.pool_live and shot.target==null),"Retired "+kind+" effects release their target references")
  retire_shots()
  retired=spawn(Vector3(-30,0,-9))
  cast_at(cast,retired);army.despawn(retired.handle);retired.queue_free();await frames(2)
  resolve_shots()
  check(launched.all(func(shot):return not shot.pool_live and shot.target==null),"A freed "+kind+" target safely finishes pooled effects")
  retire_shots()
 var clean=Cards.sanitize({Cards.SKILL+"kazi/fire":{"count_upgrade_gain":1,"count_upgrade_max_rank":3}})
 check(clean.size()==1 and Cards.sanitize({Cards.SKILL+"kazi/fire":{"count_upgrade_gain":1.5}}).is_empty(),"Balance Lab retains whole attack counts and rejects fractions")
 var context={"game":game,"character":34,"level":1,"skills":{"equip":"kazi/fire"},"pets":[]}
 check("count:kazi/fire" in Cards.preview_pool({},context).upgrades,"Balance Lab previews the real extra attack card")
 check(Cards.upgrade_summary("kazi/fire","count",{},context,Cards.preview_pool({},context)).begins_with("Attacks +1"),"Balance Lab explains the added attack")
 check(Skills.level_preview("kazi/fire",1).contains("Single target") and Skills.level_preview("kazi/fire",30).contains("7 m splash"),"Skill descriptions expose the new progression")
 progress.reset()
 check(progress.skill_upgrade_bonuses.is_empty() and Skills.effective(p,"kazi/fire","count")==1,"A fresh run returns to one attack")
 for refill in 3:
  var draws={"level":0,"count":0}
  for pick in 3:draws[progress.draw_skill_upgrade_kind(["level","count"])]+=1
  check(draws=={"level":2,"count":1},"Eligible upgrade kinds draw without replacement at the intended two-to-one distribution")
 timing.sort();print("ELEMENTAL_STEP_US p95=",timing[floori(timing.size()*.95)]," max=",timing.back())
 game.queue_free();paused=false;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("ELEMENTAL_SINGLE_TARGET_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
