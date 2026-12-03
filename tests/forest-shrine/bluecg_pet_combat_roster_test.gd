extends SceneTree
## Every real form must deliver ordinary allied damage, beyond playing its cue clock.
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Kit=preload("res://scripts/forest/crowd/army_kit_data.gd")
var failures=0
var checks=0
func _initialize():run.call_deferred()
func run():
 var model=load("res://scripts/forest/forest_model.gd").new();model.reset(42)
 var runtime=load("res://scripts/forest/crowd/army_runtime.gd").new()
 if not runtime.configure(null):quit(1);return
 runtime.configure_kits(Kit.from_model(model))
 var timelines: Array=Pets.motions().timelines
 for skin in Pets.COUNT:
  runtime.clear();runtime.set_navigation(skin+1,{"width":0})
  var pet=runtime.spawn(-10000-skin,1,19,Vector3.ZERO,100000,.5)
  runtime.native.set_pet_skin(pet,skin);runtime.native.set_guard(pet,Vector3.ZERO,18.0)
  var foe=runtime.spawn(10000,0,19,Vector3(0,0,-3),100000,.5)
  runtime.native.set_pet_skin(foe,0)
  runtime.apply_hit(foe,{"element":"stun","status_seconds":30.0})
  runtime.native.set_targets({"ids":PackedInt64Array([0]),"kinds":PackedInt32Array([0]),"positions":PackedVector3Array([Vector3(1000,0,1000)]),"hp":PackedFloat32Array([100000])})
  var hit=false
  var longest=0.0
  for direction in 8:longest=maxf(longest,float(timelines[(skin*8+direction)*42])/30.0)
  for tick in ceili((longest+5.0)*60):
   runtime.step(1.0/60,{})
   for event in runtime.take_events():
    if event.kind=="damage" and event.source_id==-10000-skin and event.target_id==10000 and event.amount>0:hit=true
   if hit:break
  checks+=1
  if not hit:
   failures+=1
   push_error("No ordinary allied damage for "+Pets.key(skin)+" pet="+str(runtime.unit_state(pet))+" foe="+str(runtime.unit_state(foe)))
  if skin%100==0:print("BLUECG_PET_COMBAT_PROGRESS ",skin,"/",Pets.COUNT)
 runtime.clear();runtime.free();model=null
 await process_frame
 print("BLUECG_PET_COMBAT_RESULT forms=",Pets.COUNT," checks=",checks," failures=",failures)
 quit(1 if failures else 0)
