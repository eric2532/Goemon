extends "res://scripts/recovered_goemon_gameplay_tests.gd"
## Source audio IDs overlap world status numbers; they must remain sound events.
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Kit=preload("res://scripts/forest/crowd/army_kit_data.gd")
const IDS=[275,282,284,290,302]
func run():
 create_timer(120).timeout.connect(func():printerr("BLUECG_SOURCE_AUDIO_TIMEOUT");quit(1))
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 game.player.select_character(34)
 game.set_process(false);game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.music.stop()
 var army=game.army_runtime;var fx=game.crowd.army.presentation
 army.clear();game.model.enemies.clear();game.settings.forest_pet_loadout=[]
 game.paused=false;game.transitioning=false;game.sound_library.recording=false
 army.compact_scene_events=true;army.record_events=false
 var data=Kit.from_model(game.model)
 for direction in 8:
  var at=direction*42
  for i in 42:data.hound_attacks[at+i]=0
  data.hound_attacks[at]=30;data.hound_attacks[at+1]=6
  for i in IDS.size():
   data.hound_attacks[at+2+i*2]=i*3
   data.hound_attacks[at+3+i*2]=20000+IDS[i]
  data.hound_attacks[at+12]=27;data.hound_attacks[at+13]=10000
 army.configure_kits(data);army.set_navigation(99999,{"width":0})
 var point=game.player.position
 var handle=army.spawn(100001,0,19,point,100000,.5)
 army.native.set_pet_skin(handle,0)
 army.native.set_targets({"ids":PackedInt64Array([0]),"kinds":PackedInt32Array([0]),"positions":PackedVector3Array([point+Vector3.FORWARD*1.5]),"hp":PackedFloat32Array([100000])})
 fx.suspend_audio();fx.effects.clear()
 var voices=fx.voices.duplicate();var heard={}
 for tick in 120:
  army.native.step(1.0/60);army.dispatch_events()
  army.latest=army.render_snapshot();army.presentation_dirty=true;army.presentation_delta=1.0/60
  army.flush_presentation()
  for id in IDS:
   if fx.voices.any(func(voice):return voice.playing and voice.stream==Pets.sounds[id]):heard[id]=true
  if heard.size()==IDS.size():break
 for id in IDS:check(heard.has(id),"Original source cue %d reaches the voice pool despite its world-status number"%id)
 check(fx.effects.is_empty(),"Sound markers cannot create guardian arrival/affliction effects")
 check(not fx.labels.any(func(label):return label.visible and label.text=="MISS"),"Source sound 302 cannot create a false dodge")
 check(game.model.enemies.is_empty(),"Sound markers cannot spawn world reinforcements")
 check(fx.voices==voices,"Source sound routing reuses the existing audio pool")
 game.queue_free();current_scene=null;paused=false;await frames(4)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("BLUECG_SOURCE_AUDIO_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
