extends SceneTree
## Prepared cast clocks, with original-source and Goemon adaptations distinguished.
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Kit=preload("res://scripts/forest/crowd/army_kit_data.gd")
const OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/native-cast-verification.json"
var checks=0
var failures=0
var results={}

func check(ok:bool,message:String):
 checks+=1
 if not ok:failures+=1;push_error(message)

func _initialize():run.call_deferred()

func run():
 var source=Pets.motions();var stride=int(source.timeline_stride)
 check(source.cast_timelines.size()==Pets.COUNT*8*stride,"Every form has eight prepared cast clock rows")
 var model=load("res://scripts/forest/forest_model.gd").new();model.reset(42)
 var runtime=load("res://scripts/forest/crowd/army_runtime.gd").new()
 if not runtime.configure(null):quit(1);return
 runtime.configure_kits(Kit.from_model(model))
 for skin in Pets.COUNT:
  var key_=Pets.key(skin);var directions=[]
  for direction in 8:
   runtime.clear();runtime.set_navigation(skin*8+direction+1,{"width":0})
   var pet_id=-10000-skin
   var pet=runtime.spawn(pet_id,1,19,Vector3.ZERO,100000,.5)
   runtime.native.set_pet_skin(pet,skin);runtime.native.set_guard(pet,Vector3.ZERO,18.0)
   check(runtime.native.set_pet_skills(pet,Pets.skill_codes(["kazi/ice","",""]),3),"Native ice loadout accepted: "+key_)
   var foe=runtime.spawn(10000,0,19,Vector3(0,0,-8),100000,.5)
   runtime.native.set_pet_skin(foe,0)
   var at=(skin*8+direction)*stride
   var duration=float(source.cast_timelines[at]);var cue_count=int(source.cast_timelines[at+1])
   runtime.apply_hit(foe,{"element":"stun","status_seconds":duration/30.0+10.0})
   runtime.native.set_targets({"ids":PackedInt64Array([0]),"kinds":PackedInt32Array([0]),"positions":PackedVector3Array([Vector3.ZERO]),"hp":PackedFloat32Array([100000]),"hound_order":1,"hound_order_serial":skin*8+direction+1,"hound_focus_target":foe,"hound_camera_yaw":(direction-1)*PI/4.0})
   var expected_contacts=[];var expected_sounds=[]
   for cue in cue_count:
    var tick=float(source.cast_timelines[at+2+cue*2]);var code=int(source.cast_timelines[at+3+cue*2])
    if Pets.contact_cue(code):expected_contacts.append(tick/30.0)
    if code%10000!=0:expected_sounds.append([code%10000,tick])
   var contacts=[];var fractions=[];var sounds=[];var started=false;var finished=false;var done_tick=-1.0
   for frame in ceili(duration/30.0/.011)+120:
    runtime.step([.011,.031,.017,.026][frame%4],{})
    for event in runtime.take_events():
     if int(event.source_id)!=pet_id:continue
     if event.kind=="pet_skill_started" and int(event.action_index)==7:started=true
     if event.kind=="pet_skill_contact" and int(event.action_index)==7:
      contacts.append(float(event.source_tick));fractions.append(float(event.amount))
     if event.kind=="status" and int(event.action_index)>=500:sounds.append([int(event.action_index)-500,float(event.source_tick)])
     if event.kind=="done" and started:finished=true;done_tick=float(event.source_tick)
    if finished:break
   var contact_match=contacts.size()==expected_contacts.size()
   if contact_match:
    for i in contacts.size():contact_match=contact_match and absf(contacts[i]-expected_contacts[i])<.0001
   var sound_match=sounds.size()==expected_sounds.size()
   if sound_match:
    for i in sounds.size():sound_match=sound_match and sounds[i][0]==expected_sounds[i][0] and absf(sounds[i][1]-expected_sounds[i][1])<.0001
   var fraction_match=fractions.size()==expected_contacts.size() and not fractions.is_empty()
   if fraction_match:
    for fraction in fractions:fraction_match=fraction_match and absf(fraction-1.0/expected_contacts.size())<.000001
    fraction_match=fraction_match and absf(fractions.reduce(func(total,value):return total+value,0.0)-1.0)<.000001
   check(started and finished,"Ordinary funded ice completes native cast: %s/%d"%[key_,direction])
   check(contact_match,"Prepared cast release times: %s/%d got=%s expected=%s"%[key_,direction,str(contacts),str(expected_contacts)])
   check(sound_match,"Prepared cast audio marker times: %s/%d got=%s expected=%s"%[key_,direction,str(sounds),str(expected_sounds)])
   check(fraction_match,"Prepared native cast contact fractions preserve one cast: %s/%d fractions=%s"%[key_,direction,str(fractions)])
   check(finished and absf(done_tick-duration)<.0001,"Prepared cast duration: %s/%d"%[key_,direction])
   directions.append({"direction":direction,"passed":started and finished and contact_match and sound_match and fraction_match and absf(done_tick-duration)<.0001,"release_seconds":contacts,"release_fractions":fractions,"sound_markers":sounds,"duration_ticks":done_tick,"provenance":source.cast_sources[skin][direction]})
  results[key_]={"native_cast_clock":directions.all(func(row):return row.passed),"directions":directions,
   "all_original_source_release_markers":directions.all(func(row):return str(row.provenance).begins_with("source action 6 and source release marker")),
   "original_server_skill_behavior_verified":false}
  if skin%100==0:print("BLUECG_PET_CAST_PROGRESS ",skin,"/",Pets.COUNT)
 runtime.clear();runtime.free();model=null
 var file=FileAccess.open(OUT,FileAccess.WRITE)
 if file!=null:file.store_string(JSON.stringify({"forms":results,"checks":checks,"failures":failures,"scope":"Prepared cast release/audio/duration with ordinary native ice equipment. Per-direction provenance distinguishes original release markers, provisional releases and adapted fallback states. Original server innate-skill behavior and source world scale are not asserted."},"  ")+"\n")
 await process_frame
 print("BLUECG_PET_CAST_RESULT forms=",Pets.COUNT," directions=",Pets.COUNT*8," checks=",checks," failures=",failures)
 quit(1 if failures else 0)
