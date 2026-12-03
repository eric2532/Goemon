extends "res://tests/forest-shrine/bluecg_pet_recovery_test.gd"
const Formation=preload("res://scripts/forest/party_formation.gd")
const LARGE_PACKS=[
 ["joy:187","joy:188","joy:190","joy:191","joy:192"],
 ["v3:657","v3:658","puk2:1232","puk2:1233","puk2:1235"],
 ["puk3:876","puk2:49","puk2:61","puk2:64","puk2:65"]]
var samples=[]
var results=[]

func arrive_measured()->int:
 var count=0
 for i in 50:
  var started=Time.get_ticks_usec()
  ticks(1);count+=1;samples.append(Time.get_ticks_usec()-started)
  if game.army_runtime.pending_hounds.is_empty():break
 game.forest_ui.sync()
 return count

func run():
 create_timer(180).timeout.connect(func():printerr("BLUECG_LARGE_ARRIVAL_TIMEOUT");quit(1))
 cfg="/tmp/bluecg-large-pet-arrival-%d.cfg"%OS.get_process_id()
 var posts=Formation.POSTS.duplicate()
 check(Formation.summon_extent(PackedFloat32Array())==1.0,"Empty selection preserves ordinary arrival distances")
 check(Formation.summon_extent(PackedFloat32Array([2.8,2.8,2.8,2.8,2.8]))==1.0,"Ordinary five-pet bodies preserve arrival distances")
 check(is_equal_approx(Formation.summon_extent(PackedFloat32Array([5,1,1,5,1])),10.3/7.0),"Broad adjacent bodies receive sufficient bounded search extent")
 check(Formation.POSTS==posts,"Search extent preserves the existing preferred formation posts")
 var mode="survival" if "--survival-only" in OS.get_cmdline_user_args() else "explore"
 await start_mode(mode)
 var army=game.army_runtime
 var original:Vector3=game.player.position
 for pack_index in LARGE_PACKS.size():
  var pack:Array=LARGE_PACKS[pack_index]
  army.recall_hounds();ticks(2)
  var gear=game.settings.gear_loadouts.duplicate(true)
  check(game.save_pet_loadout(pack,{}),"Save five broad source forms through the existing loadout")
  game.load_settings()
  check(game.settings.forest_pet_loadout==pack and game.settings.gear_loadouts==gear,"Saved keys reload without changing equipment")
  var radii=PackedFloat32Array()
  for pet_key in pack:
   var body=Dimensions.companion_body(Pets.skin(pet_key))
   radii.append(Vector2(body.size.x,body.size.z).length()*.5)
  var source_extent=Formation.summon_extent(radii)
  check(source_extent>1.0,"The previously failing pack requires broader landing search")
  var arrivals=[];var node_counts=[];var resource_counts=[];var retired=[]
  for cycle in 3:
   press_p();arrivals.append(arrive_measured())
   var handles=handles_for(pack)
   var arrived=population()==5 and army.pending_hounds.is_empty() and handles.all(func(handle):return handle!=0 and army.valid(handle))
   check(arrived,"%s pack %d cycle %d: all five source forms arrive within50ticks"%[mode,pack_index,cycle])
   if not arrived:
    print("BLUECG_LARGE_ARRIVAL_DIAGNOSTIC pending=",army.pending_hounds," pack=",pack)
    army.recall_hounds();continue
   check(handles.all(func(handle):return handle not in retired) and retired.all(func(handle):return not army.valid(handle)),"Repeated summons use fresh handles while previous owners remain retired")
   var positions=handles.map(func(handle):return army.unit_state(handle).position)
   key(KEY_F);check(army.hound_order==army.HoundOrder.HOLD,"F retains the existing Hold command")
   key(KEY_Z);check(army.hound_order==army.HoundOrder.RETURN,"Z retains the existing Return command")
   game.player.position=original+Vector3.RIGHT*12
   game.player.position.y=game.world.height_at(game.player.position.x,game.player.position.z)
   game.model.update_vision(game.player.position);ticks(100)
   for i in pack.size():
    check(army.unit_state(handles[i]).position.distance_to(positions[i])>.05,"Actual native following movement: "+pack[i])
   game.player.position=original;game.model.update_vision(original)
   press_p();ticks(2)
   check(population()==0 and handles.all(func(handle):return not army.valid(handle)),"P recalls every native handle without leaving a pending arrival")
   retired.append_array(handles)
   await frames(2)
   node_counts.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
   resource_counts.append(int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)))
  results.append({"mode":mode,"pack":pack,"radii":Array(radii),"extent":source_extent,
   "frames_to_arrive":arrivals,"nodes_after_recall":node_counts,"resources_after_recall":resource_counts})
 samples.sort()
 var summary={"mode":mode,"checks":checks,"failures":failures,"packs":results,
  "manual_integration_flush_p95_us":samples[int(samples.size()*.95)],"manual_integration_flush_max_us":samples[-1],
  "timing_scope":"Headless focused native integration/presentation callback samples; no rendered frame-rate or full-army smoothness claim."}
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/large-arrival-"+mode+".json",FileAccess.WRITE)
 if file!=null:file.store_string(JSON.stringify(summary,"  ")+"\n")
 await close_mode()
 print("BLUECG_LARGE_ARRIVAL_RESULT ",JSON.stringify(summary))
 quit(1 if failures else 0)
