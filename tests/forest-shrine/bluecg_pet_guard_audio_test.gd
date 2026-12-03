extends "res://scripts/recovered_goemon_gameplay_tests.gd"
## Prepared guard snapshots exercise the real presentation voice pool; this is not an F-command assertion.
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const KEYS=["puk2:17","puk2:18","puk2:19","puk2:20"]
const OWNER=99001

func silence(fx):
 fx.suspend_audio();fx.pet_audio.clear()

func sample(skin:int,direction:int)->Dictionary:
 return {"handles":PackedInt64Array([OWNER]),"pose_rows":PackedInt32Array([skin]),
  "positions":PackedVector3Array([game.player.position]),"yaw":PackedFloat32Array([-(direction-1)*PI/4.0]),
  "kinds":PackedInt32Array([19]),"teams":PackedInt32Array([1]),"render_actions":PackedInt32Array([13]),
  "render_time":PackedFloat32Array([0]),"pose_velocities":PackedVector3Array([Vector3.ZERO]),
  "flash_left":PackedFloat32Array([0]),"status":PackedInt32Array([0]),
  "action_indices":PackedInt32Array([0]),"pose_time":PackedFloat32Array([0])}

func owned_voices(fx)->Array:
 return fx.voices.filter(func(v):return v.playing and v.get_meta("pet_motion_owner",0)==OWNER)

func run():
 create_timer(120).timeout.connect(func():printerr("BLUECG_GUARD_AUDIO_TIMEOUT");quit(1))
 var doc=load("res://scripts/forest/forest_map_document.gd").new();doc.load_wind_meadow()
 await setup_fixture(doc.data)
 game.player.select_character(34)
 game.set_process(false);game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.camera_rig.set_process(false);game.music.stop();game.settings.forest_pet_loadout=[]
 game.army_runtime.clear();game.model.enemies.clear();game.paused=false;game.transitioning=false
 game.sound_library.recording=false
 var fx=game.crowd.army.presentation
 var pool_size:int=fx.voices.size()
 var pool_nodes=fx.voices.duplicate()
 var source_clip_count=0
 for skin in Pets.COUNT:
  for code in Pets.audio_clips[skin]:
   if int(Pets.audio_clips[skin][code].action)==9:source_clip_count+=1
 check(source_clip_count==32,"Exactly four source lizards have guard audio in eight directions")
 var serial=0
 for key in KEYS:
  var skin:int=Pets.skin(key)
  for direction in 8:
   silence(fx);serial+=1;fx.clock=100.0+serial*10
   var clip:Dictionary=Pets.audio_clips[skin].get(9*8+direction,{})
   check(not clip.is_empty() and clip.sounds.size()==1 and int(clip.sounds[0].id)==264 and float(clip.sounds[0].atMs)==0,
    "Original guard cue 264 stays on frame zero: %s direction %d"%[key,direction])
   var s=sample(skin,direction)
   check(int(fx.get_parent().pose_sample(s,0).g)%8==6,"Prepared snapshot selects guard presentation slot 6")
   fx.present_pet_motion(s,0,0)
   var voice=fx.pet_audio.get(OWNER,{}).get("voice")
   check(voice!=null and owned_voices(fx).size()==1 and voice.stream==Pets.sounds[264] and voice in pool_nodes,
    "Guard entry plays one original sample through the existing voice pool")
   if voice==null:continue
   var started=voice.get_meta("started")
   s.pose_time[0]=float(clip.duration_ms)/1000.0*3+.2;fx.clock+=1
   fx.present_pet_motion(s,0,0)
   check(voice.get_meta("started")==started and fx.pet_audio[OWNER].voice==voice,
    "Holding a guard beyond three source cycles never restarts its entry sound")
   s.positions[0]+=Vector3.RIGHT;s.pose_time[0]+=.1;fx.clock+=1
   fx.present_pet_motion(s,0,PI/4)
   check(voice.get_meta("started")==started and voice.position==s.positions[0],
    "Camera turning and movement update the owned voice without restarting guard audio")
   s.render_actions[0]=0;fx.present_pet_motion(s,0,0)
   check(not voice.playing and not fx.pet_audio.has(OWNER),"Leaving the prepared guard retires its audio ownership")
   s.render_actions[0]=13;s.pose_time[0]=0;fx.clock+=1
   fx.present_pet_motion(s,0,0)
   check(owned_voices(fx).size()==1 and fx.pet_audio[OWNER].voice.get_meta("started")==fx.clock,
    "Reentering guard gives exactly one new entry sound")
   check(fx.voices.size()==pool_size and fx.voices==pool_nodes,"Repeated guards reuse the original voice nodes")
 # Source zero-duration static guards must also take the one-shot branch without division by zero.
 silence(fx)
 var static_clip:Dictionary=Pets.audio_clips[Pets.skin(KEYS[0])][9*8].duplicate(true)
 static_clip.duration_ms=0;fx.pet_audio[OWNER]={};fx.clock=900
 fx.pet_motion_cues(static_clip,game.player.position,-.000001,0,OWNER)
 var static_voice=fx.pet_audio[OWNER].voice;var began=static_voice.get_meta("started")
 fx.clock=901;fx.pet_motion_cues(static_clip,game.player.position,0,100,OWNER)
 check(static_voice.get_meta("started")==began and owned_voices(fx).size()==1,
  "A synthetic zero-duration guard cue plays once without looping or division by zero")
 silence(fx)
 check(owned_voices(fx).is_empty(),"Cleanup stops all guard-owned pooled voices")
 fx.clear();game.queue_free();current_scene=null;await frames(4)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("BLUECG_GUARD_AUDIO_RESULT checks=",checks," failures=",failures," source_clips=",source_clip_count)
 quit(1 if failures else 0)
