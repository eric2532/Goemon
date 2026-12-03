extends "res://tests/forest-shrine/crossgate_blast_coverage_test.gd"

const Cards=preload("res://scripts/forest/balance_lab_cards.gd")
const EVIDENCE="res://build/Other Files/Asset Toolkit/Skill Explosion Cards/"

func arena(fighter:int):
 var p=game.player
 p.cancel_charge();game.army_runtime.clear();game.model.enemies.clear()
 p.select_character(fighter);p.attack_chain.reset();p.active_ability.clear_cooldowns()
 game.model.team_progression.reset();game.model.team_progression.survival_card_upgrades=true
 game.settings.forest_pet_loadout=[]
 game.update_character_tuning(fighter,"critical_chance",0)
 game.update_character_tuning(fighter,"accuracy",100)
 p.position=home;p.velocity=Vector3.ZERO;p.facing=Vector3.FORWARD;p.mana=p.max_mana
 game.army_runtime.refresh_kits();victims.clear();game.crowd.army.presentation.effects.clear()
 await driver.advance(12,advance)

func damaged(targets:Array)->Array:
 return targets.filter(func(target):return target.hp<target.max_hp).map(func(target):return target.forest_id)

func first_combo_contact(kit):
 for i in 180:
  await driver.advance(1,advance)
  if kit.combo_contacts>0 or not kit.is_attacking():break

func picture(label_:String):
 if DisplayServer.get_name()=="headless":return
 game.army_runtime.flush_presentation();game.crowd.army.presentation.draw_effects();game.forest_ui.sync()
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(EVIDENCE+label_+".png")==OK,"Captured "+label_)

func card(skill:String):
 var progress=game.model.team_progression
 var id="explosion:"+skill
 progress.level=progress.choices+2
 progress.offer.assign([id]);progress.offer_rarities.assign([2])
 game.show_team_upgrade()
 var picker=game.team_upgrade_picker
 check(is_instance_valid(picker),"The real picker opens for "+id)
 if not is_instance_valid(picker):return
 check(picker.buttons[0].find_child("Level",true,false).text.begins_with("Explosion +1"),"Even Diamond adds exactly one extra explosion")
 await picture("card-"+Skills.Levels.family(skill))
 picker.ready_at=0;picker.select(0)
 check(not paused and int(progress.skill_upgrade_bonuses.get(id,0))>0,"Choosing "+id+" resumes play and records the run bonus")

func run():
 create_timer(300,true,false,true).timeout.connect(func():printerr("EXPLOSION_CARDS_TIMEOUT");quit(1))
 cfg="/tmp/crossgate-explosion-cards-%d.cfg"%OS.get_process_id()
 DirAccess.make_dir_recursive_absolute(EVIDENCE)
 root.size=Vector2i(1280,800)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 game.set_process(false);game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.model.waves.patrol_posts.clear();game.model.waves.crossgate_pet_test=true
 game.training_dummy.position=home+Vector3.DOWN*1000
 home.y=game.model.surface_height(home.x,home.z)+.05;game.model.update_vision(home)
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 game.camera_rig.camera.global_position=home+Vector3(9,10,15);game.camera_rig.camera.look_at(home+Vector3(0,1,-2))
 game.impact_confirmed.connect(func(enemy,_strength,_time):victims.append(enemy.forest_id))
 var p=game.player
 var progress=game.model.team_progression
 # The same native geometry at the same landing must produce the same cleave.
 for fighter in [p.RogueRoster.KAZI_ID,p.RogueRoster.SHIN_ID,p.RogueRoster.RUBY_ID]:
  await arena(fighter)
  if fighter==p.RogueRoster.SHIN_ID:p.model.select_stance(1)
  game.update_character_tuning(fighter,"combo_splash_radius",30)
  var primary=spawn(Vector3(0,0,-3));var beside=spawn(Vector3(.35,0,-3));var outside=spawn(Vector3(12,0,.3))
  var targets=[primary,beside,outside]
  var kit=p.active_ability
  var hop=kit.next_combo_hop({},32,primary)
  check(not hop.is_empty(),"Fighter %d has a clear normal-attack landing"%fighter)
  if hop.is_empty():continue
  p.position=hop.position;p.facing=hop.direction
  kit.start_basic_attack(hop.direction,primary)
  for i in 100:
   await driver.advance(1,advance)
   if not damaged(targets).is_empty():break
  var normal=damaged(targets)
  print("COMBO_NORMAL_GEOMETRY fighter=",fighter," victims=",normal," ids=",targets.map(func(target):return target.forest_id)," hp=",targets.map(func(target):return [target.hp,target.max_hp])," origin=",p.position," landing=",hop.position)
  check(normal.has(primary.forest_id) and normal.has(beside.forest_id) and not normal.has(outside.forest_id),"Fighter %d normal hit cleaves the touching pair without hitting the outside enemy"%fighter)
  kit.cancel(true)
  await arena(fighter)
  if fighter==p.RogueRoster.SHIN_ID:p.model.select_stance(1)
  primary=spawn(Vector3(0,0,-3));beside=spawn(Vector3(.35,0,-3));outside=spawn(Vector3(12,0,.3));targets=[primary,beside,outside]
  p.spell_loadout.equip(fighter,"special_4",Skills.Catalog.COMBO)
  p.spell_loadout._cast(Skills.Catalog.COMBO,"special_4")
  kit=p.spell_loadout.current.controller if p.spell_loadout.current!=null else p.active_ability
  await first_combo_contact(kit)
  print("COMBO_SKILL_GEOMETRY fighter=",fighter," victims=",damaged(targets)," ids=",targets.map(func(target):return target.forest_id)," contacts=",kit.combo_contacts," origin=",p.position," target=",kit.combo_target.forest_id if is_instance_valid(kit.combo_target) else 0)
  check(damaged(targets)==[primary.forest_id,beside.forest_id],"Fighter %d base combo repeats the normal cleave with no extra splash"%fighter)
  await picture("base-combo-%d"%fighter)
  kit.cancel(true);p.spell_loadout.cancel()
 var pool=preload("res://scripts/character_projectile_pool.gd").service(game)
 var shots:Array=[]
 var launched=func(shot):
  if shot.attack_ticket.get("action","")=="kazi_combo":shots.append(shot)
 pool.launched.connect(launched)
 for fighter in [p.RogueRoster.LANCELOT_ID,p.RogueRoster.MAZE_ID]:
  await arena(fighter)
  if fighter==p.RogueRoster.MAZE_ID:p.active_ability.set_weapon(p.RogueRoster.MazeWeapon.KUNAI)
  var target=spawn(Vector3(0,0,-10));shots.clear()
  p.spell_loadout.equip(fighter,"special_4",Skills.Catalog.COMBO)
  p.spell_loadout._cast(Skills.Catalog.COMBO,"special_4")
  for i in 240:
   await driver.advance(1,advance)
   if target.hp<target.max_hp:break
  check(not shots.is_empty() and target.hp<target.max_hp,"Fighter %d combo repeats its real ranged normal attack"%fighter)
  p.spell_loadout.cancel();p.active_ability.cancel(true)
 pool.launched.disconnect(launched)
 # Each family gets a separate earned card and the same non-recursive hit hook.
 for skill in [Skills.Catalog.COMBO,Skills.Catalog.SURE_STRIKE,Skills.Catalog.DOUBLE_EDGE]:
  await arena(p.RogueRoster.SHIN_ID)
  p.model.select_stance(2 if skill==Skills.Catalog.DOUBLE_EDGE else 1)
  check(p.spell_loadout.equip(p.character_id,"special_4",skill),"Equip "+skill)
  check("explosion:"+skill in game.skill_upgrade_targets(),"Only an equipped supported skill offers its explosion upgrade")
  await card(skill)
  var primary=spawn(Vector3(0,0,-3))
  var others=[spawn(Vector3(3.1,0,.3)),spawn(Vector3(-3.1,0,.3)),spawn(Vector3(0,0,1.8))]
  var far=spawn(Vector3(0,0,20))
  var ticket=p.attack_chain.begin("kazi_combo" if skill==Skills.Catalog.COMBO else "shin_sure_strike")
  # Select the skill explicitly so sword and polearm aliases use their own family.
  Skills.decorate(p,ticket,skill)
  if skill==Skills.Catalog.COMBO:ticket.combo_hit_size=4.0;ticket.combo_hit_shin=false
  else:ticket.sure_strike_size=Skills.BASE_DIAMETER;ticket.sure_strike_polearm=skill==Skills.Catalog.DOUBLE_EDGE
  var before:float=primary.hp
  primary.take_hit(100,Vector3.FORWARD,false,ticket)
  check(damaged(others).size()==1 and far.hp==far.max_hp,"One card explodes on exactly one nearby random enemy without chaining: "+skill)
  check(is_equal_approx(before-primary.hp,100),"An extra explosion does not hit the primary victim again")
  var first=damaged(others)
  for other in others:
   if other.forest_id in first:check(is_equal_approx(other.max_hp-other.hp,100),"Explosion damage applies once without another chain multiplier")
  for repeat in 2:primary.take_hit(100,Vector3.FORWARD,false,ticket)
  check(others.all(func(other):return is_equal_approx(other.max_hp-other.hp,100)),"Three +1 hits exhaust the nearby-target bag without repeating a target")
  await picture("explosion-"+Skills.Levels.family(skill))
  await card(skill)
  check(progress.skill_upgrade_bonuses["explosion:"+skill]==2,"The second card stacks +1 separately for "+skill)
  Skills.decorate(p,ticket,skill)
  var hp_before=others.map(func(other):return other.hp)
  primary.take_hit(100,Vector3.FORWARD,false,ticket)
  var changed=0
  for i in others.size():
   if others[i].hp<hp_before[i]:changed+=1
  check(changed==2,"Two explosions choose two distinct nearby enemies: "+skill)
  check(int(ticket.skill_explosions)==2,"The cast snapshots its explosion count")
  progress.skill_upgrade_bonuses["explosion:"+skill]=3
  check(int(ticket.skill_explosions)==2,"Later cards cannot change a released ticket")
  progress.skill_upgrade_bonuses["explosion:"+skill]=2
  await card(skill)
  check(not "explosion:"+skill in game.skill_upgrade_targets(),"The third pick reaches the default per-skill cap")
  check(not Cards.supports_upgrade(Skills.Catalog.ASSASSINATION,"explosion"),"Assassination has no explosion card")
  var army=game.army_runtime
  p.active_ability.cancel(true);p.active_ability.clear_cooldowns();p.attack_chain.reset()
  army.clear();game.model.enemies.clear();army.refresh_kits();victims.clear()
  p.position=home;p.velocity=Vector3.ZERO;p.mana=p.max_mana
  progress.skill_upgrade_bonuses["explosion:"+skill]=1
  var actual_target=spawn(Vector3(0,0,-3));spawn(Vector3(.35,0,-3));spawn(Vector3(-.35,0,-3))
  p.facing=Vector3.FORWARD;p.active_ability.primary_tab_target=weakref(actual_target)
  army.record_events=true;army.event_log.clear()
  p.spell_loadout._cast(skill,"special_4")
  for frame in 180:
   await driver.advance(1,advance)
   if army.event_log.any(func(event):return event.kind=="damage"):break
  var damage_events=army.event_log.filter(func(event):return event.kind=="damage")
  print("EXPLOSION_ACTUAL skill=",skill," direct=",victims," native_damage_events=",damage_events.size()," mode=",p.active_ability.mode)
  check(not victims.is_empty() and damage_events.size()==2*victims.size(),"A real "+skill+" contact adds one non-recursive explosion per normal hit")
  await picture("actual-cast-"+Skills.Levels.family(skill))
  p.active_ability.cancel(true)
  p.spell_loadout.cancel();army.record_events=false
 progress.reset()
 check(progress.skill_upgrade_bonuses.is_empty() and progress.explosion_target_bag.is_empty(),"A new run clears the explosion upgrades and target bag")
 check(progress.skill_upgrade_available("explosion:"+Skills.Catalog.COMBO,0)
  and not progress.skill_upgrade_available("mana:"+Skills.Catalog.COMBO,18),"Explosion cards also work outside Survival without enabling its cost upgrades")
 var clean=Cards.sanitize({Cards.SKILL+Skills.Catalog.COMBO:{"explosion_upgrade_gain":1,"explosion_upgrade_max_rank":3}})
 check(clean.size()==1 and Cards.sanitize({Cards.SKILL+Skills.Catalog.COMBO:{"explosion_upgrade_gain":1.5}}).is_empty(),"The Lab keeps whole explosion counts and rejects fractional targets")
 game.queue_free();paused=false;await frames(4)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(cfg)
 print("EXPLOSION_CARDS_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
