extends "res://tests/forest-shrine/boss_reactions_test.gd"

const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Elements=preload("res://scripts/crossgate_element_projectile.gd")
const EVIDENCE="res://build/Other Files/Asset Toolkit/Enemy Elemental Magic/"
var photographed={}

func capture_element(label_:String):
 if DisplayServer.get_name()=="headless":return
 army.flush_presentation();game.crowd.army.presentation.draw_effects();game.forest_ui.sync()
 await process_frame;await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(EVIDENCE+label_+".png")==OK,"Captured "+label_)

func exercise(caster:int,expected:Array,label_:String,ticks:int=720):
 var source=army.unit_state(caster);var origin:Vector3=source.position
 var casts={};var hits={};var max_live=0;var motion=[]
 var camera=game.camera_rig.camera
 var map_scale:float=game.model.falan_scale
 camera.global_position=origin+Vector3(0,6.4,10)*map_scale;camera.look_at(origin+Vector3(0,2.2,3)*map_scale)
 game.player.position=origin+Vector3(0,0,8);game.player.velocity=Vector3.ZERO
 game.model.update_vision(game.player.position)
 army.event_log.clear()
 for tick in ticks:
  var at=origin+Vector3(3*sin(tick*DT*1.4),0,8)
  at.y=game.model.world_height(at.x,at.z)+.05;game.player.position=at
  advance(1)
  for event in army.event_log:
   if event.source_id!=source.logical_id:continue
   if event.kind=="status" and event.action_index==786:casts[int(event.amount)]=true
   if event.kind=="external_damage" and event.action_index==788:
    check(event.get("magical",false) and event.amount<=100.0,"Enemy pulses retain the shared magic flag and level-one budget")
    hits[event.target_id]=true
  army.event_log.clear()
  var snapshot:Dictionary=army.native.render_snapshot()
  max_live=maxi(max_live,snapshot.projectile_ids.size())
  for i in snapshot.projectile_ids.size():
   if snapshot.projectile_sources[i]!=source.logical_id or not snapshot.projectile_effects[i] in [801,802,803,804]:continue
   var element=int(snapshot.projectile_effects[i])-800
   check(element in expected,"Only the enemy's configured elemental family is released")
   if element!=3:check(snapshot.projectile_positions[i].distance_to(game.player.position)<.2,"Ground spells remain on the moving player")
   if not photographed.has(label_+str(element)) and snapshot.projectile_age[i]>.32:
    photographed[label_+str(element)]=true
    await capture_element(label_+"-element-%d"%element)
  if tick in [0,30,60]:motion.append(at)
 check(expected.all(func(element):return casts.has(element)),label_+" prioritizes every configured element")
 check(not hits.is_empty(),label_+" reaches the actual moving player through native damage events")
 check(max_live>0 and max_live<32,label_+" uses the existing bounded native projectile stream")
 check(motion.size()==3 and motion[0].distance_to(motion[2])>1,"The target actually moves through the spell sequence")

func compact_check(caster:int):
 army.native.set_targets(army.external_targets())
 var cast_seen=false;var magic_seen=false
 for tick in 480:
  army.native.step(DT)
  var events:Array=army.native.take_scene_events()
  for event in events:
   if event.get("source_id",0)!=army.unit_state(caster).logical_id:continue
   if event.kind=="status" and event.get("action_index",0)==786:
    check(event.has_all(["amount","source_id","ticket_id","source_tick","position"]),"Compact enemy casts retain the presentation fields")
    var presentation=game.crowd.army.presentation
    var snapshot:Dictionary=army.native.render_snapshot()
    presentation.present([event],snapshot)
    var count_=presentation.effects.size();presentation.present([event],snapshot)
    check(presentation.effects.size()==count_,"Repeated event delivery cannot duplicate a casting effect")
    cast_seen=true
   if event.kind=="external_damage" and event.get("action_index",0)==788:
    check(event.get("magical",false),"Compact spell damage retains magical defenses and immunity")
    magic_seen=true
  if cast_seen and magic_seen:break
 check(cast_seen and magic_seen,"Normal compact delivery carries both the cast and its hit")

func spawn_spirit(skin:int,at:Vector3)->int:
 var row=game.model.waves.spawn_enemy(19,at)
 row.skin=skin;row.facing=0;row.hp=10000;row.max_hp=row.hp
 army.import_arrivals();army.sync_compatibility()
 return army.handles[row.id]

func run():
 create_timer(240).timeout.connect(func():printerr("ENEMY_ELEMENTAL_TIMEOUT");quit(1))
 cfg="/tmp/crossgate-enemy-elements-%d.cfg"%OS.get_process_id()
 DirAccess.make_dir_recursive_absolute(EVIDENCE);root.size=Vector2i(1280,800)
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 army=game.army_runtime;army.record_events=true
 game.set_process(false);army.set_process(false);army.set_physics_process(false)
 game.camera_rig.set_process(false);game.camera_rig.set_physics_process(false)
 game.settings.forest_pet_loadout=[];game.player.select_character(34);game.player.set_auto_attack(false)
 game.tuning.invincible=true;game.settings.forest_level_up_cards=false
 for node in [game,game.player,game.camera_rig,game.forest_ui]:node.set_process_input(false);node.set_process_unhandled_input(false)
 root.gui_disable_input=true
 var saved=FileAccess.get_sha256(game.settings_path)
 var timings=Elements.native_level_one_timings()
 check(timings.size()==24 and is_equal_approx(timings[1],6*.663/13) and is_equal_approx(timings[7],.17),"Native spell timing comes from the shared level-one art")
 check([325,326,327,328].map(func(skin):return Pets.enemy_elements(Pets.motions().variants,Pets.COUNT)[skin])==[1,4,2,8],"Elemental spirit identities retain their recorded affinities")
 visit(16508)
 var bosses=game.model.enemies.values().filter(func(row):return row.get("boss",false))
 check(bosses.size()==1,"The actual Ruby encounter is available")
 if bosses.is_empty():quit(1);return
 var ruby:Dictionary=bosses[0]
 check(game.model.enemies.values().filter(func(row):return row.skin==1).size()==5,"Ruby still has all five living Bloody Blades")
 for row in game.model.enemies.values():
  if row.id!=ruby.id:army.apply_hit(army.handles[row.id],{"element":"ice","status_seconds":1000.0})
 await exercise(army.handles[ruby.id],[2,4],"ruby")
 Tour.travel(game,doc.data,{"arrival":Vector2.ZERO,"yaw":0.0})
 game.set_process(false);game.set_physics_process(false);game.player.set_physics_process(false)
 army.set_process(false);army.set_physics_process(false)
 game.camera_rig.set_process(false);game.camera_rig.set_physics_process(false)
 game.playing=true;game.paused=false;game.model.phase="wave"
 army.clear();game.model.enemies.clear();game.model.waves.patrol_posts.clear()
 game.model.waves.crossgate_pet_test=true
 game.model.set_meta("east_enemy_pet_keys",[325,326,327,328].map(func(skin):return Pets.key(skin)))
 army.refresh_kits()
 var home=Vector3(-120,0,125);home.y=game.model.world_height(home.x,home.z)
 for skin in [325,326,327,328]:
  var handle=spawn_spirit(skin,home);var id:int=army.unit_state(handle).logical_id
  var element={325:1,326:3,327:2,328:4}[skin]
  await exercise(handle,[element],"spirit-%d"%skin,180)
  if skin==325:compact_check(handle)
  army.despawn(handle);game.model.enemies.erase(id)
 army.clear();game.model.enemies.clear();army.refresh_kits()
 var stepper=load("res://tests/forest-shrine/physics_step_driver.gd").new();root.add_child(stepper)
 game.player.position=home+Vector3.BACK*8;game.player.velocity=Vector3.ZERO
 var start:Vector3=game.player.position
 Input.action_press("move_right")
 await stepper.advance(45,func(dt):game.player._physics_process(dt);army.integration_tick(dt);army.flush_presentation())
 Input.action_release("move_right")
 check(game.player.position.distance_to(start)>1.0,"Actual movement input still moves the player after enemy casting")
 game.player.velocity=Vector3.ZERO
 for i in 32:
  var angle=i*TAU/32
  spawn_spirit([325,326,327,328][i%4],home+Vector3(sin(angle)*10,0,cos(angle)*10))
 game.player.position=home;game.model.update_vision(home)
 advance(600)
 var nodes=get_node_count();var resources=Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
 advance(600)
 check(army.handles.size()==32,"Simultaneous casting retains all 32 native enemies")
 check(get_node_count()==nodes and Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)<=resources,"Warmed simultaneous spells retain node and resource counts")
 await capture_element("simultaneous-native-casters")
 check(FileAccess.get_sha256(game.settings_path)==saved,"Enemy spell changes preserve saved settings")
 check(game.crowd.army.presentation.projectile_batches.keys().filter(func(key):return key.begins_with("element-")).size()==8,"All four elements and their existing trails/impacts use prepared batches")
 game.queue_free();paused=false;await frames(3)
 if FileAccess.file_exists(cfg):DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("ENEMY_ELEMENTAL_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
