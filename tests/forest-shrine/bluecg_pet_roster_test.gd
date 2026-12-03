extends "res://tests/forest-shrine/pet_audio_test.gd"
## Exercise the real native clock for every recovered form and camera direction.
const Dimensions=preload("res://scripts/forest/crowd/pet_dimensions.gd")
const CLOCK_OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/normal-attack-clock-verification.json"

func native_attacks():
 var model=load("res://scripts/forest/forest_model.gd").new();model.reset(42)
 var runtime=load("res://scripts/forest/crowd/army_runtime.gd").new();runtime.configure(null);runtime.configure_kits(Kit.from_model(model))
 var source=Pets.motions();var results={};var stride=int(source.timeline_stride)
 # Native KitData receives float32 values, even though JSON numbers are doubles.
 var native_timelines=PackedFloat32Array(source.timelines)
 var crossing_epsilon=1e-8/30.0 # Same phase-tick boundary as Combat::advance.
 for skin in Pets.COUNT:
  var directions=[]
  if skin%100==0:print("PET_NATIVE_CUES_PROGRESS ",skin,"/",Pets.COUNT)
  for direction in 8:
   runtime.clear();runtime.set_navigation(skin*8+direction+1,{"width":0})
   var handle=runtime.spawn(10001,0,19,Vector3.ZERO,100000,.5);runtime.native.set_pet_skin(handle,skin)
   runtime.native.set_targets({"ids":PackedInt64Array([0]),"kinds":PackedInt32Array([0]),"positions":PackedVector3Array([Vector3(0,0,-1.5)]),"hp":PackedFloat32Array([100000]),"hound_camera_yaw":(direction-1)*PI/4.0})
   var at=(skin*8+direction)*stride;var duration=float(native_timelines[at]);var expected_contacts=[]
   for cue in int(native_timelines[at+1]):
    if Pets.contact_cue(int(native_timelines[at+3+cue*2])):expected_contacts.append(float(native_timelines[at+2+cue*2])/30.0)
   var got=[];var windows=[];var finished=false;var started=false;var done_tick=-1.0;var contact_cursor=0;var contacts_match=true
   for tick in ceili(duration/30.0/.011)+120:
    var before=runtime.unit_state(handle);var before_time=float(before.get("action_time",0));var active=started
    runtime.step([.011,.031,.017,.026][tick%4],{})
    var damage_count=0
    for event in runtime.take_events():
     if int(event.source_id)!=10001:continue
     if event.kind=="attack_started":started=true;active=true
     if event.kind=="status" and event.action_index>=500:got.append([int(event.action_index)-500,float(event.source_tick)])
     if event.kind=="external_damage" and int(event.target_id)==0 and event.amount>0:damage_count+=1
     if event.kind=="done":
      finished=true;done_tick=float(event.source_tick)
      break # A single native step can also begin the next swing; it is a different observation.
    var after_time=duration/30.0 if finished else float(runtime.unit_state(handle).get("action_time",0))
    var expected_count=0
    if active:
     while contact_cursor<expected_contacts.size() and expected_contacts[contact_cursor]<=after_time+crossing_epsilon:
      if expected_contacts[contact_cursor]<before_time-crossing_epsilon:contacts_match=false
      contact_cursor+=1;expected_count+=1
    if expected_count!=damage_count:contacts_match=false
    if expected_count>0 or damage_count>0:windows.append({"from_seconds":before_time,"to_seconds":after_time,"expected_contacts":expected_count,"actual_native_contacts":damage_count})
    if finished:break
   var expected=[]
   for cue in source.variants[skin].attack_directions[direction]:
    if int(cue.id)>0:expected.append([int(cue.id),float(cue.atMs)*.03])
   var sounds_match=finished and got.size()==expected.size()
   if sounds_match:
    for j in got.size():sounds_match=sounds_match and got[j][0]==expected[j][0] and absf(got[j][1]-expected[j][1])<.0001
   contacts_match=contacts_match and contact_cursor==expected_contacts.size()
   var duration_match=finished and absf(done_tick-duration)<.0001
   if (not sounds_match or not contacts_match or not duration_match)and failures<3:print("PET_NORMAL_CLOCK_TRACE key=",Pets.key(skin)," direction=",direction," sound=",got," expected_sound=",expected," contacts=",windows," expected_contacts=",expected_contacts," duration=",done_tick," expected_duration=",duration)
   check(sounds_match,"Prepared normal attack audio clock: %s/%d"%[Pets.key(skin),direction])
   check(contacts_match,"Prepared normal contact windows: %s/%d"%[Pets.key(skin),direction])
   check(duration_match,"Prepared normal completion clock: %s/%d"%[Pets.key(skin),direction])
   directions.append({"direction":direction,"passed":sounds_match and contacts_match and duration_match,"contact_seconds":expected_contacts,"native_damage_windows":windows,"duration_ticks":done_tick,"original_server_behavior_verified":false})
  results[Pets.key(skin)]={"native_normal_clock":directions.all(func(row):return row.passed),"directions":directions}
 runtime.clear();runtime.free();model=null
 var file=FileAccess.open(CLOCK_OUT,FileAccess.WRITE)
 if file!=null:file.store_string(JSON.stringify({"forms":results,"scope":"Every prepared normal attack facing: exact audio/completion ticks and native damage in the expected contact step windows (maximum31ms). Original/adapted animation provenance remains in the roster; original server behavior is not asserted."},"  ")+"\n")

func run():
 var source=Pets.motions()
 check(source.variants.size()==Pets.COUNT,"Catalog capacity matches the complete prepared roster")
 var keys={}
 var frames_=FileAccess.get_file_as_bytes(Pets.ROOT+"frames.bin")
 var geometry=Dimensions.geometry(null)
 check(geometry.size()==(Pets.COUNT+Dimensions.CAVE_SKINS+5)*7,"Native geometry includes every form and the existing enemy banks")
 for skin in Pets.COUNT:
  var key_=Pets.key(skin)
  check(not keys.has(key_),"Unique saved form key: "+key_)
  keys[key_]=true
  var user_excluded=bool(source.variants[skin].get("user_excluded",false))
  check(Pets.skin(key_)==skin and Pets.available(skin)==(not user_excluded),"Stable source key is preserved with the requested acquisition policy: "+key_)
  check(Pets.listed(skin)==(not user_excluded and key_ not in Pets.ARCHIVE_ALIAS_KEYS),"Only documented user exclusions and archive aliases are hidden: "+key_)
  check(Dimensions.companion_body(skin).has_volume(),"Form has a fitted collision body: "+key_)
  for action in 6:
   for direction in 8:
    var at=(skin*48+action*8+direction)*16
    var count_=int(frames_.decode_float(at+4))
    var duration=frames_.decode_float(at+8)
    check(count_>0 and duration>0,"Playable directional state %d/%d: %s"%[action,direction,key_])
 native_attacks()
 print("BLUECG_PET_ROSTER_RESULT forms=",Pets.COUNT," checks=",checks," failures=",failures)
 quit(1 if failures else 0)
