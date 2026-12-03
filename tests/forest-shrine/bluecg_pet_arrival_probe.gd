extends "res://tests/forest-shrine/bluecg_pet_recovery_test.gd"
## Read-only diagnostics of the existing arrival owner; no art, stats, placement or formation overrides.
const PROBE_OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/arrival-diagnostics.json"
const PACKS=[
 ["joy:187","joy:188","joy:190","joy:191","joy:192"],
 ["v3:657","v3:658","puk2:1232","puk2:1233","puk2:1235"],
 ["puk3:876","puk2:49","puk2:61","puk2:64","puk2:65"]]
var observations=[]

func spacing_factor(selected:Array)->float:
 var factor=1.0
 var posts=game.army_runtime.PET_FORMATION_POSTS
 for i in selected.size():
  var a=Dimensions.companion_body(Pets.skin(selected[i]))
  var ar=Vector2(a.size.x,a.size.z).length()*.5
  for j in i:
   var b=Dimensions.companion_body(Pets.skin(selected[j]))
   var br=Vector2(b.size.x,b.size.z).length()*.5
   var spacing=maxf(absf(posts[i].x-posts[j].x),absf(posts[i].z-posts[j].z))
   factor=maxf(factor,(ar+br+.3)/spacing)
 return factor

func candidates(skin:int,exact_circle:bool=false,extent:float=1.0)->Dictionary:
 var army=game.army_runtime
 var center:Vector3=game.player.global_position
 var selected=Pets.sanitized(game.settings.forest_pet_loadout)
 var forward:Vector3=game.player.facing.normalized()
 var right=Vector3(-forward.z,0,forward.x)
 var body=Dimensions.companion_body(skin)
 var radius=Vector2(body.size.x,body.size.z).length()*.5
 var pad=Vector3(radius+.15,1,radius+.15)
 var ring=(skin%21)/7
 var angle=(skin%7)*TAU/7+ring*.34+floori(skin/21.0)*.21
 var slot=selected.find(Pets.key(skin))
 var counts={"height":0,"ground":0,"ally":0,"enemy":0,"clear":0}
 var blockers={}
 for attempt in 28:
  var yaw=angle+attempt*2.399963
  var distance=(5.0+((ring+attempt/7)%4)*3.6)*extent
  var point=center+Vector3(sin(yaw),0,cos(yaw))*distance
  if attempt==0 and slot>=0:
   var post:Vector3=army.PET_FORMATION_POSTS[slot]
   point=center+(right*post.x+forward*post.z)*extent
  point.y=game.world.height_at(point.x,point.z)
  if absf(point.y-center.y)>4:counts.height+=1;continue
  if not army.native.ally_ground_clear(point,radius):counts.ground+=1;continue
  var bounds=AABB(point-pad,pad*2)
  var allies=army.native.query_aabb(bounds,1)
  var enemies=army.native.query_aabb(bounds,0)
  var occupied=not allies.is_empty()
  if exact_circle:
   occupied=false
   for handle in allies:
    var state:Dictionary=army.unit_state(handle)
    var other_skin=army.HOUND_ID-int(state.get("logical_id",0))
    if other_skin<0 or other_skin>=Pets.COUNT:occupied=true;break
    var other=Dimensions.companion_body(other_skin)
    var other_radius=Vector2(other.size.x,other.size.z).length()*.5
    var delta:Vector3=point-state.position
    if Vector2(delta.x,delta.z).length()<radius+other_radius+.15:occupied=true;break
  if occupied:
   counts.ally+=1
   for handle in allies:
    var state:Dictionary=army.unit_state(handle)
    blockers[str(state.get("logical_id",0))]={"position":str(state.get("position")),"radius":state.get("radius",-1)}
  elif not enemies.is_empty():counts.enemy+=1
  else:counts.clear+=1
 return {"key":Pets.key(skin),"radius":radius,"counts":counts,"blockers":blockers,"extent":extent,"exact_circle":exact_circle}

func report(mode:String,pack:int,elapsed:int):
 var army=game.army_runtime
 var pending=[]
 for skin in army.pending_hounds:
  var diagnostic=candidates(skin)
  diagnostic.circle_precision=candidates(skin,true)
  diagnostic.body_extent=candidates(skin,false,spacing_factor(PACKS[pack]))
  pending.append(diagnostic)
 var states=[]
 for handle in handles_for(PACKS[pack]):
  if handle!=0 and army.valid(handle):
   var state:Dictionary=army.unit_state(handle)
   states.append({"logical_id":state.get("logical_id"),"position":str(state.get("position")),"radius":state.get("radius",-1)})
 var row={"mode":mode,"pack":pack,"ticks":elapsed,"population":population(),"player":str(game.player.position),"pending":pending,"states":states}
 observations.append(row)
 print("BLUECG_ARRIVAL_PROBE ",JSON.stringify(row))

func run():
 create_timer(180).timeout.connect(func():printerr("BLUECG_ARRIVAL_PROBE_TIMEOUT");quit(1))
 cfg="/tmp/bluecg-arrival-probe-%d.cfg"%OS.get_process_id()
 var modes=["survival"] if "--survival-only" in OS.get_cmdline_user_args() else ["explore"]
 for mode in modes:
  await start_mode(mode)
  for pack in PACKS.size():
   game.army_runtime.recall_hounds();ticks(2)
   var saved=game.save_pet_loadout(PACKS[pack],{})
   check(saved and game.settings.forest_pet_loadout==PACKS[pack],"Arrival probe saves all five selected source keys")
   press_p()
   check(game.army_runtime.pending_hounds.size()==5,"Real P queues all five selected pets")
   ticks(50);report(mode,pack,50)
   ticks(100);report(mode,pack,150)
   ticks(450);report(mode,pack,600)
  await close_mode()
 var file=FileAccess.open(PROBE_OUT,FileAccess.WRITE)
 if file!=null:file.store_string(JSON.stringify(observations,"  ")+"\n")
 print("BLUECG_ARRIVAL_PROBE_RESULT observations=",observations.size()," failures=",failures)
 quit(1 if failures else 0)
