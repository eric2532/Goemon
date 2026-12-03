extends "res://tests/forest-shrine/bluecg_pet_recovery_test.gd"
## Real native lethal hit, existing corpse pool, authored picture-slot clock.
const DEFEAT_OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Defeat Sequence Review/"
const FORM="ex:971"
var observations=[]
var cleanup_observations=[]
var capture_dir=DEFEAT_OUT

func corpse_for(skin:int)->Array:
 return game.crowd.army.presentation.corpses.filter(func(row):return int(row.get("skin",-1))==skin)

func live_pool_state()->Dictionary:
 var fx=game.crowd.army.presentation
 var batch=fx.corpse_batches[game.army_runtime.Roles.GATEKEEPER_HOUND]
 return {"corpses":fx.corpses.size(),"effects":fx.effects.size(),"nodes":fx.get_child_count(),"labels":fx.labels.size(),"voices":fx.voices.size(),"batches":fx.corpse_batches.size(),"multimesh_id":batch.multimesh.get_instance_id(),"mesh_id":batch.multimesh.mesh.get_instance_id(),"visible_instances":batch.multimesh.visible_instance_count,"resource_count":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"node_count":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"texture_memory":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)}

func capture_slot(cycle:int,slot:int,age:float):
 if DisplayServer.get_name()=="headless"or cycle>0 or "--cleanup-only"in OS.get_cmdline_user_args():return
 var fx=game.crowd.army.presentation
 var visible=[]
 for label in fx.labels:
  visible.append(label.visible);label.visible=false
 var layer=CanvasLayer.new();root.add_child(layer)
 var label=Label.new();layer.add_child(label)
 label.text="Bruya ex:971 | actual native defeat | source slot %02d /17 | %.3fs\n"%[slot,age]+("Slot0 picture uses intact source frame1: labeled fallback"if slot==0 else "Original defeat picture; authored1.6s/18-slot clock")+"\nWorld size provisional; existing corpse pool"
 label.position=Vector2(410,180);label.add_theme_font_size_override("font_size",18);label.add_theme_constant_override("outline_size",5);label.add_theme_color_override("font_outline_color",Color.BLACK)
 await frames(2);await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(capture_dir+"ex-971-defeat-slot-%02d.png"%slot)==OK,"Captured actual corpse source slot%d"%slot)
 layer.queue_free();await frames(2)
 for i in visible.size():fx.labels[i].visible=visible[i]

func defeat_cycle(cycle:int):
 var army=game.army_runtime;var fx=game.crowd.army.presentation
 var skin=Pets.skin(FORM);var variant:Dictionary=Pets.motions().variants[skin]
 check(game.save_pet_loadout([FORM],{}),"Defeat cycle%d selects stable source key"%cycle)
 press_p();arrive()
 var handle:int=army.handles.get(army.HOUND_ID-skin,0)
 check(handle!=0 and army.valid(handle),"Defeat cycle%d summons through native owner"%cycle)
 if handle==0:return
 var camera:Camera3D=game.camera_rig.camera
 var camera_yaw=atan2(camera.global_basis.z.x,camera.global_basis.z.z)
 var at=game.player.position+Vector3.RIGHT*6;at.y=game.world.height_at(at.x,at.z)
 army.set_pose(handle,at,camera_yaw);army.native.set_guard(handle,at,0)
 if cycle==0 and "--page-map-followup"in OS.get_cmdline_user_args():
  var presented=army.render_snapshot();var index:int=presented.handles.find(handle)
  presented.render_actions=presented.render_actions.duplicate();presented.render_actions[index]=13
  presented.render_time=presented.render_time.duplicate();presented.render_time[index]=.25
  presented.pose_time=presented.pose_time.duplicate();presented.pose_time[index]=.25
  var actual_action=int(army.unit_state(handle).action)
  game.crowd.present_army(presented,[])
  var layer=CanvasLayer.new();root.add_child(layer);var title=Label.new();layer.add_child(title)
  title.text="Original action9 source guard | PRESENTATION PREVIEW\nCopied native render row; allied guard command is not implemented\nPage-map renderer; provisional world scale"
  title.position=Vector2(410,180);title.add_theme_font_size_override("font_size",18);title.add_theme_constant_override("outline_size",5);title.add_theme_color_override("font_outline_color",Color.BLACK)
  await frames(2);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(capture_dir+"ex-971-source-guard-preview.png")==OK,"Captured labeled intact original guard presentation")
  check(int(army.unit_state(handle).action)==actual_action,"Guard picture preview does not invent a native pet command")
  layer.queue_free();await frames(2)
 army.apply_hit(handle,{"amount":1000000.0});army.flush_presentation();ticks(1)
 check(corpse_for(skin).size()==1,"Lethal hit queues one corpse in existing pool")
 check(not army.valid(handle)or float(army.unit_state(handle).get("hp",0))<=0,"Dead native pet does not remain active")
 var frames_data=FileAccess.get_file_as_bytes(Pets.ROOT+"frames.bin")
 var timing=(skin*6+4)*8*16+16 # Death clip slot4, shader-facing direction1.
 var first=roundi(frames_data.decode_float(timing));var count_=roundi(frames_data.decode_float(timing+4));var duration=frames_data.decode_float(timing+8)
 check(count_==18 and is_equal_approx(duration,1.6) and is_equal_approx(variant.fall_duration,duration),"Authored18-slot1.6s death clock reaches corpse lifetime")
 var clip:Dictionary=variant.clips.filter(func(row):return int(row.action)==10 and int(row.direction)==1)[0]
 check(clip.frame_fallbacks.size()==1 and int(clip.frame_fallbacks[0].frame)==0 and int(clip.frame_fallbacks[0].source_frame)==1,"Only damaged source slot0 is declared picture1 fallback")
 var frame0=(int(Pets.motions().clip_count)+first*2)*16
 check(frames_data.slice(frame0,frame0+32)==frames_data.slice(frame0+32,frame0+64),"Prepared slot0 repeats only the declared intact slot1 picture and anchor")
 var batch=fx.corpse_batches[army.Roles.GATEKEEPER_HOUND]
 for slot in count_:
  var target=(slot+.5)*duration/count_
  while corpse_for(skin).size()==1 and float(corpse_for(skin)[0].age)<target:ticks(1)
  var corpses=corpse_for(skin)
  check(corpses.size()==1,"Corpse is not retired before source slot%d"%slot)
  if corpses.size()!=1:break
  var row:Dictionary=corpses[0];var age=float(row.age)
  var pose=batch.multimesh.get_instance_custom_data(0)
  var sampled=mini(int(floor(clampf(pose.b,0,duration)/duration*count_)),count_-1)
  var transform=batch.multimesh.get_instance_transform(0)
  var facing=-transform.basis.z
  var right=Vector3(camera.global_basis.x.x,0,camera.global_basis.x.z).normalized()
  var back=Vector3(camera.global_basis.z.x,0,camera.global_basis.z.z).normalized()
  var direction=posmod(roundi(atan2(facing.dot(right),-facing.dot(back))*8/TAU)+1,8)
  check(batch.visible and batch.multimesh.visible_instance_count==1 and roundi(pose.r)==skin and roundi(pose.g)==4 and sampled==slot and direction==1,"Actual native corpse shader selects intact death slot%d in direction1"%slot)
  check(is_equal_approx(transform.basis.y.length(),1.0),"Complete original motion is shown before cleanup shrink")
  observations.append({"cycle":cycle,"source_slot":slot,"picture_source_slot":1 if slot==0 else slot,"age":age,"custom_time":pose.b,"direction":direction,"visible_instances":batch.multimesh.visible_instance_count})
  await capture_slot(cycle,slot,age)
 ticks(20)
 check(corpse_for(skin).is_empty()and batch.multimesh.visible_instance_count==0,"Corpse retires only after full motion and existing cleanup tail")
 if cycle==0 and DisplayServer.get_name()!="headless":
  await frames(2);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(capture_dir+"ex-971-after-cleanup.png")==OK,"Captured actual empty corpse pool after cleanup")
 army.recall_hounds();ticks(60);await frames(5)
 var state=live_pool_state();state.cycle=cycle;cleanup_observations.append(state)
 check(population()==0 and fx.corpses.is_empty(),"Cycle%d leaves no active pet or persistent corpse"%cycle)

func run():
 create_timer(240).timeout.connect(func():printerr("DEFEAT_SEQUENCE_REVIEW_TIMEOUT");quit(1))
 cfg="/tmp/bluecg-defeat-sequence-%d.cfg"%OS.get_process_id()
 root.set_flag(Window.FLAG_NO_FOCUS,true)
 if "--page-map-followup"in OS.get_cmdline_user_args():capture_dir+="Page Map/"
 DirAccess.make_dir_recursive_absolute(capture_dir);root.size=Vector2i(1280,800)
 await start_mode("explore")
 for cycle in (1 if "--cleanup-only"in OS.get_cmdline_user_args()else 2):await defeat_cycle(cycle)
 if cleanup_observations.size()==2:
  var a:Dictionary=cleanup_observations[0];var b:Dictionary=cleanup_observations[1]
  for field in ["nodes","labels","voices","batches","multimesh_id","mesh_id","resource_count","node_count","texture_memory"]:check(a[field]==b[field],"Repeated lethal lifecycle reuses stable "+field)
 var report={"form":FORM,"checks":checks,"failures":failures,"observations":observations,"after_cleanup":cleanup_observations,"source_picture_gap":"Only direction1 slot0 uses intact original direction1 frame1; damaged original graphic392107 is preserved and explicitly labeled.","source_scale_status":"provisional","production_changes":false}
 report.guard_preview_only="--page-map-followup"in OS.get_cmdline_user_args()
 FileAccess.open(capture_dir+("cleanup-review.json"if "--cleanup-only"in OS.get_cmdline_user_args()else "review.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  ")+"\n")
 await close_mode()
 print("BLUECG_DEFEAT_SEQUENCE_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
