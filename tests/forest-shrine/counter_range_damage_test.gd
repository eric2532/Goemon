extends "res://tests/forest-shrine/dodge_counter_stats_test.gd"

const REVIEW="res://build/Other Files/Asset Toolkit/Counter Range Damage/"
const Patrols=preload("res://scripts/forest/crowd/falan_frontier_sprites.gd")
var driver

func spawn(offset:Vector3)->Dictionary:
 var at=home+offset;at.y=game.model.world_height(at.x,at.z)
 var row=game.model.waves.spawn_enemy(0,at);row.hp=10000000;row.max_hp=row.hp
 game.army_runtime.import_arrivals();game.army_runtime.sync_targets()
 return {"id":row.id,"target":game.army_runtime.enemy_target(row.id)}

func finish_reply():
 for i in 240:game.player.active_ability.tick_shin_counter(DT)

func melee_case(character:int,weapon:String,model_scale:float):
 var p=game.player
 p.select_character(character)
 check(game.save_equipment_loadouts({Gear.character_key(character):{"1":"weapon:"+weapon}}, {}, {}),"Equip %d %s"%[character,weapon])
 game.update_character_tuning(character,"model_scale",model_scale)
 game.update_character_tuning(character,"critical_chance",0)
 game.update_character_tuning(character,"accuracy",100)
 game.army_runtime.clear();game.model.enemies.clear();game.army_runtime.refresh_kits()
 planted();chance(0,100)
 var kit=p.active_ability
 var pattern:Dictionary=p.model.normal_attack_pattern(Vector3.FORWARD)
 var scale_:Vector3=p.model.basis.get_scale()
 # The same body must connect at the ordinary attack's tip and miss well beyond it.
 var length_:float=kit.primary_melee_length()*scale_.x*p.melee_range_multiplier()
 for distance in [length_,length_+maxf(2.5,scale_.x*3.0)]:
  var row=spawn(Vector3.FORWARD*distance);var enemy=row.target
  var before:float=enemy.hp
  kit.start_basic_attack(Vector3.FORWARD)
  var damage:float=kit.ticket.normal_attack_damage
  kit.strike(Vector3.UP,Vector3(0,1,-kit.primary_melee_length()),kit.CUT_RADIUS*scale_.x,1.0,-1.0,Vector3.INF,0)
  var ordinary:float=before-enemy.hp
  kit.cancel(true);p.attack_chain.reset()
  before=enemy.hp
  check(kit.counter_after_hit(Vector3.BACK,row.id,true),"Counter starts %d %s scale %.2f"%[character,weapon,model_scale])
  finish_reply()
  var reply:float=before-enemy.hp
  print("COUNTER_MEASURE ",JSON.stringify({"character":character,"weapon":weapon,"scale":model_scale,"distance":distance,"normal":ordinary,"counter":reply,"damage":damage,"normal_contacts":pattern.contacts.size()}))
  check(is_equal_approx(ordinary,damage) if distance==length_ else ordinary==0,"Ordinary contact calibrates the range boundary")
  check(is_equal_approx(reply,ordinary),"Counter matches ordinary contact range and per-hit damage %d %s scale %.2f distance %.2f"%[character,weapon,model_scale,distance])
  kit.clear_shin_counter()
  game.army_runtime.clear();game.model.enemies.clear();game.army_runtime.refresh_kits()

func bat_case(elite:bool):
 var p=game.player;var army=game.army_runtime
 p.select_character(34)
 game.save_equipment_loadouts({Gear.character_key(34):{"1":"weapon:sword"}}, {}, {})
 game.update_character_tuning(34,"model_scale",1.0)
 game.update_character_tuning(34,"accuracy",100)
 planted();chance(0,100)
 army.clear();game.model.enemies.clear()
 game.model.set_meta("survival_combat",{"bank":Patrols,"floor":0});army.refresh_kits()
 var at=home+Vector3.FORWARD*2.4;at.y=game.model.world_height(at.x,at.z)
 var row=game.model.waves.spawn_enemy(Roles.SLIME,at,-1,Patrols.BAT)
 row.hp=10000000;row.max_hp=row.hp
 if elite:row.elite=true;row.body_scale=2.0
 army.import_arrivals();army.sync_targets()
 var enemy=army.enemy_target(row.id);var kit=p.active_ability
 var before:float=enemy.hp
 kit.start_selected_primary(Vector3.FORWARD,enemy)
 for i in 180:kit.advance_attack(DT)
 var ordinary:float=before-enemy.hp
 kit.cancel(true);p.attack_chain.reset()
 before=enemy.hp
 check(kit.counter_after_hit(Vector3.BACK,row.id,true),"Automatic counter starts against the airborne bat")
 finish_reply()
 var reply:float=before-enemy.hp
 print("BAT_CONTACT_MEASURE ",JSON.stringify({"elite":elite,"body":str(enemy.local_combat_box()),"normal":ordinary,"counter":reply}))
 check(ordinary>0,"Selected ordinary attack connects with the airborne bat (elite %s)"%elite)
 check(is_equal_approx(reply,Skills.basic_damage(p.model.normal_attack_pattern(),p)*p.damage_multiplier()),"Automatic counter reaches the same airborne body (elite %s)"%elite)
 army.clear();game.model.enemies.clear();game.model.remove_meta("survival_combat");army.refresh_kits()

func moving_bat_case(character:int,weapon:String):
 var p=game.player;var army=game.army_runtime
 if character in [34,36]:game.settings.kaz_skin=preload("res://scripts/kaz_skins.gd").MAZE if character==36 else preload("res://scripts/kaz_skins.gd").DEFAULT
 p.select_character(character)
 check(game.save_equipment_loadouts({Gear.character_key(character):{"1":"weapon:"+weapon}}, {}, {}),"Moving bat weapon %d %s"%[character,weapon])
 game.update_character_tuning(character,"model_scale",1.0)
 game.update_character_tuning(character,"critical_chance",0)
 game.update_character_tuning(character,"accuracy",100)
 planted();chance(0,0)
 game.tuning.invincible=true
 army.clear();game.model.enemies.clear()
 game.model.set_meta("survival_combat",{"bank":Patrols,"floor":0});army.refresh_kits()
 await driver.advance(1,func(_dt):
  for i in 60:p._physics_process(DT))
 var at=p.global_position+Vector3.FORWARD*18;at.y=game.model.world_height(at.x,at.z)
 var row=game.model.waves.spawn_enemy(Roles.SLIME,at,-1,Patrols.BAT)
 row.hp=10000000;row.max_hp=row.hp;row.elite=true;row.body_scale=2.0
 army.import_arrivals();army.sync_targets()
 var enemy=army.enemy_target(row.id);var kit=p.active_ability
 game.camera_rig.camera.global_position=p.global_position+Vector3(0,4,12)
 game.camera_rig.camera.look_at(enemy.combat_bounds().get_center());game.camera_rig.camera.make_current()
 await physics_frame
 var click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true
 click.position=game.crosshair_screen_position();click.global_position=click.position
 root.push_input(click,true);click=click.duplicate();click.pressed=false;root.push_input(click,true)
 check(kit.selected_primary_enemy()==enemy,"Physical click selects the elite bat %d %s"%[character,weapon])
 var before:float=enemy.hp;var began:Vector3=enemy.global_position
 await driver.advance(1,func(_dt):
  for i in 240:
   p._physics_process(DT);army.integration_tick(DT);game.crowd.army.presentation.tick(DT)
   if enemy.hp<before:break)
 check(enemy.hp<before,"Actual moving elite bat takes ordinary attack damage %d %s"%[character,weapon])
 check(enemy.global_position.distance_to(began)>.1,"The elite moves during the attack check")
 print("MOVING_BAT_MEASURE ",JSON.stringify({"character":character,"weapon":weapon,"damage":before-enemy.hp,"bat_travel":enemy.global_position.distance_to(began),"player":str(p.global_position),"bat":str(enemy.global_position),"attack_mode":kit.mode}))
 if character==34 and DisplayServer.get_name()!="headless":
  army.flush_presentation();game.crowd.present_army(army.render_snapshot(),[])
  await frames(3);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(REVIEW+"elite-bat-normal-contact.png")==OK,"Captured actual elite bat melee contact")
 kit.cancel(true);p.attack_chain.reset();p.invuln=0;p.dodge_time=0;p.impact_pause=0
 game.tuning.invincible=false
 p.hp=p.max_hp;chance(0,100)
 # Force a real incoming contact while leaving the native bat's original body intact.
 var near=p.global_position+Vector3.FORWARD*2.4;near.y=game.model.world_height(near.x,near.z)
 army.set_pose(enemy.handle,near,0);army.sync_targets()
 before=enemy.hp
 p.take_hit_from(1,Vector3.BACK,false,row.id)
 check(not kit.shin_counter.is_empty(),"Taking damage starts the real automatic shadow counter")
 if character==34 and DisplayServer.get_name()!="headless":
  var reply:Dictionary=kit.shin_counter
  kit.tick_shin_counter(float(reply.contact)/p.attack_speed_multiplier()+.001)
  army.flush_presentation();game.crowd.present_army(army.render_snapshot(),[])
  await frames(3);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(REVIEW+"elite-bat-counter-contact.png")==OK,"Captured actual automatic counter contact")
 finish_reply()
 check(enemy.hp<before,"Automatic counter after damage hits the elite bat %d %s"%[character,weapon])
 var nodes=get_node_count();var resources=Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
 before=enemy.hp;p.attack_chain.reset()
 var expected:float=Skills.basic_damage(p.model.normal_attack_pattern(),p)*p.damage_multiplier()
 for repeat_ in 10:
  p.attack_chain.reset()
  kit.counter_after_hit(Vector3.BACK,row.id,true,false,Vector3.INF,true);finish_reply()
 check(is_equal_approx(before-enemy.hp,10*expected),"Ten repeated counters keep normal per-hit damage")
 check(get_node_count()==nodes and Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)<=resources,"Repeated counters reuse their prepared presentation")
 kit.clear_shin_counter();army.clear();game.model.enemies.clear();game.model.remove_meta("survival_combat");army.refresh_kits()

func run():
 cfg="/tmp/crossgate-counter-range-%d.cfg"%OS.get_process_id()
 create_timer(180).timeout.connect(func():printerr("COUNTER_RANGE_DAMAGE_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(REVIEW);root.size=Vector2i(960,640)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path=cfg;root.add_child(game);current_scene=game;await frames(3)
 game.set_process(false);game.set_physics_process(false);game.player.set_physics_process(false);game.camera_rig.set_process(false)
 game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.settings.gear_loadouts={};game.begin_arena();game.choose_rogue_character(34);await frames(3);game.equipment_hub.enter_map();await frames(3)
 game.clear_menu();game.forest_ui.hide();game.playing=true;game.paused=false;paused=false
 game.music.stop();game.settings.forest_pet_loadout=[];game.model.waves.crossgate_pet_test=true;game.model.waves.patrol_posts.clear()
 home=Vector3(-120,0,125);home.y=game.model.world_height(home.x,home.z)+.05;game.model.update_vision(home)
 if is_instance_valid(game.training_dummy):game.training_dummy.position=home+Vector3.DOWN*1000
 driver=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(driver)
 game.camera_rig.camera.global_position=home+Vector3(3,3,9);game.camera_rig.camera.look_at(home+Vector3(0,1,-.5));game.camera_rig.camera.make_current()
 for character in [34,37]:
  for scale_ in [.5,2.0]:await melee_case(character,"sword" if character==34 else "polearm",scale_)
 for elite in [false,true]:bat_case(elite)
 for character in game.player.RogueRoster.CROSSGATE:
  await moving_bat_case(character,"sword" if Gear.allowed(character,game.settings).has("sword") else "unarmed")
 print("COUNTER_RANGE_DAMAGE_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
 game.queue_free();current_scene=null;await frames(3)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg));quit(1 if failures else 0)
