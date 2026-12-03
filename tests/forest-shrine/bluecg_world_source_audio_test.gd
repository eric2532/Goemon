extends "res://tests/forest-shrine/bluecg_pet_recovery_test.gd"
## Original East enemy sound markers must retain their type through both event transfers.
const Kit=preload("res://scripts/forest/crowd/army_kit_data.gd")
const East=preload("res://scripts/forest/crowd/east_region_sprites.gd")
const CASES=[[117,302],[250,302],[209,290],[210,290],[257,290]]

func reset_audio(fx):
 fx.suspend_audio();fx.effects.clear()
 for label in fx.labels:label.hide()

func run():
 create_timer(120).timeout.connect(func():printerr("BLUECG_WORLD_SOURCE_AUDIO_TIMEOUT");quit(1))
 cfg="/tmp/bluecg-world-source-audio-%d.cfg"%OS.get_process_id()
 await start_mode("explore")
 game.player.select_character(34)
 game.set_process(false);game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.music.stop()
 game.paused=false;game.transitioning=false;game.sound_library.recording=false
 var army=game.army_runtime;var fx=game.crowd.army.presentation
 East.make_mesh()
 var data=Kit.from_model(game.model)
 check(data.cave_sprites==East and 20 in data.soldier_kinds,"Actual East mode enables its native enemy profile and prepared timelines")
 army.configure_kits(data)
 var pool_nodes=fx.voices.duplicate()
 var point=game.player.position
 var serial=0
 for compact in [true,false]:
  for pair in CASES:
   serial+=1;army.clear();game.model.enemies.clear();reset_audio(fx)
   army.compact_scene_events=compact;army.record_events=false
   army.set_navigation(90000+serial,{"width":0});fx.cave_sprites=East
   var skin:int=pair[0];var sound:int=pair[1];var id:int=100000+skin
   game.model.enemies[id]={"id":id,"variant":20,"skin":skin,"hp":1000000.0,"max_hp":1000000.0,"pos":point}
   var handle=army.spawn(id,0,20,point,1000000.0,.5)
   check(handle!=0 and army.native.set_pet_skin(handle,skin),"Original East enemy skin is prepared: %d"%skin)
   army.native.set_targets({"ids":PackedInt64Array([0]),"kinds":PackedInt32Array([0]),
    "positions":PackedVector3Array([point+Vector3.FORWARD*1.5]),"hp":PackedFloat32Array([1000000]),"player_dodge_chance":0.0})
   var stream:AudioStream=East.sounds.get("%d:%d"%[skin,sound])
   check(stream!=null,"The actual East source sound bank contains %d:%d"%[skin,sound])
   var heard=false;var transferred=false;var audio_only_effects=true
   for tick in 240:
    army.native.step(1.0/60);army.dispatch_events()
    var source_events=[]
    for event in army.presentation_events:
     if event.kind=="status" and int(event.get("action_index",0))==500+sound:
      transferred=true
      check(event.get("source_sound",false) and int(event.get("source_id",0))==id,
       "Original kind20 audio marker preserves its type and source through "+("compact" if compact else "full")+" transfer")
      source_events.append(event)
    army.presentation_events.clear()
    var effects_before_sound=fx.effects.duplicate(true)
    fx.present(source_events,{})
    audio_only_effects=audio_only_effects and fx.effects==effects_before_sound
    heard=fx.voices.any(func(voice):return voice.playing and voice.stream==stream)
    if heard:break
   check(transferred and heard,"Original world cue %d:%d reaches its existing pooled voice"%[skin,sound])
   check(not fx.labels.any(func(label):return label.visible and label.text=="MISS"),"World source sound302 cannot create a false MISS label")
   check(audio_only_effects,"World source sounds cannot add or change effects from actual combat")
   check(game.model.enemies.size()==1 and game.model.enemies.has(id),"World source sounds cannot spawn reinforcements")
   check(fx.voices==pool_nodes,"World source audio reuses the existing voice nodes")
 reset_audio(fx)
 fx.present([{"kind":"status","unit_kind":20,"action_index":802,"position":point}],{})
 check(fx.labels.any(func(label):return label.visible and label.text=="MISS"),"An unflagged real MISS status retains its existing presentation")
 reset_audio(fx)
 await close_mode()
 print("BLUECG_WORLD_SOURCE_AUDIO_RESULT checks=",checks," failures=",failures," cases=",CASES.size()*2)
 quit(1 if failures else 0)
