extends SceneTree
## Render current proportions through the real modes and normal follow camera.
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Dimensions=preload("res://scripts/forest/crowd/pet_dimensions.gd")
const Tour=preload("res://scripts/forest/forest_falan_tour.gd")
const OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Scale Review/"
const KEYS=["original:2812","original:2818","original:2876"]
const TITLES=["Small: Earth mouse","Medium: Hellhound","Large: Tree spirit"]
const OFFSETS=[-4.5,4.5,9.0]
var game
var checks=0
var failures=0
var results={}

func _initialize():
 create_timer(300).timeout.connect(func():printerr("BLUECG_SCALE_TIMEOUT");quit(1))
 run.call_deferred()

func check(ok:bool,message:String):
 checks+=1
 print("PASS " if ok else "FAIL ",message)
 if not ok:failures+=1

func run():
 if DisplayServer.get_name()=="headless":printerr("Scale review requires the rendered desktop launcher");quit(1);return
 DirAccess.make_dir_recursive_absolute(OUT)
 root.size=Vector2i(1280,800)
 for mode in ["explore","survival"]:
  await review_mode(mode)
 var first:Dictionary=results.explore
 var second:Dictionary=results.survival
 check(first.pet_scale==second.pet_scale,"Every representative uses the same world-scale factors in Explore and Survival")
 check(first.bodies==second.bodies,"Every representative uses the same fitted native body in both modes")
 var report=FileAccess.open(OUT+"runtime-scale-review.json",FileAccess.WRITE)
 report.store_string(JSON.stringify({"status":"provisional","source_scale_verified":false,"modes":results,"checks":checks,"failures":failures},"  ")+"\n")
 print("BLUECG_SCALE_REVIEW_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)

func review_mode(mode:String):
 var cfg="/tmp/bluecg-scale-review-%s-%d.cfg"%[mode,OS.get_process_id()]
 game=load("res://scenes/forest_title.tscn").instantiate()
 game.settings_path=cfg;root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival" if mode=="survival" else "ForestFalan",true,false).pressed.emit()
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_pet_loadout=KEYS.duplicate()
 game.settings.forest_pet_skills={}
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false
 game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 if mode=="explore":
  Tour.travel(game,Tour.outdoor_layout(get_meta("falan_venture"),"east_gate"),{"arrival":Vector2(3,242),"yaw":0.0})
  for i in 6:await physics_frame
 game.tuning.invincible=true
 game.set_process(false);game.set_physics_process(false)
 game.player.set_process(false);game.player.set_physics_process(false)
 game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 if is_instance_valid(game.exploration_loot):game.exploration_loot.set_process(false)
 var army=game.army_runtime
 army.finish_integration();army.clear();game.model.enemies.clear()
 game.model.waves.patrol_posts.clear();game.model.waves.crossgate_pet_test=true
 game.model.waves.pending=999;game.model.waves.spawn_clock=100000
 army.refresh_kits();army.queue_hounds()
 for i in 150:
  army.integration_tick(1.0/60)
  if army.pending_hounds.is_empty():break
 check(army.pending_hounds.is_empty(),mode+": all three forms summoned through native lifecycle")
 var home:Vector3=game.player.position
 home.y=game.world.height_at(home.x,home.z)+.05
 game.player.position=home;game.player.velocity=Vector3.ZERO
 game.player.facing=Vector3.BACK
 game.model.update_vision(home)
 var factors=Dimensions.scales(Pets.ROOT,Pets.motions())
 var scales=[];var bodies=[]
 for i in KEYS.size():
  var skin=Pets.skin(KEYS[i]);var id=army.HOUND_ID-skin
  check(army.handles.has(id),mode+": native handle exists for "+KEYS[i])
  if not army.handles.has(id):continue
  var at=home+Vector3(OFFSETS[i],0,0)
  at.y=game.world.height_at(at.x,at.z)+.05
  army.set_pose(army.handles[id],at,PI);army.native.set_guard(army.handles[id],at,0)
  scales.append(float(factors[skin]));bodies.append(str(Dimensions.companion_body(skin)))
  check(absf(float(army.unit_state(army.handles[id]).position.y)-at.y)<.01,mode+": grounded foot anchor for "+KEYS[i])
 game.camera_rig.yaw=0.0;game.camera_rig.pitch=.36;game.camera_rig.distance=14.0
 game.camera_rig.current_distance=game.camera_rig.combat_distance()
 game.camera_rig.reset_follow();game.camera_rig.update_camera(1.0)
 game.forest_ui.sync();army.flush_presentation()
 var camera:Camera3D=game.camera_rig.camera
 results[mode]={"pet_scale":scales,"bodies":bodies,"keys":KEYS,"camera_fov":camera.fov,"camera_distance":game.camera_rig.current_distance,"camera_projection":camera.projection,"player_height":Dimensions.KAZ_HEIGHT}
 var overlay=CanvasLayer.new();root.add_child(overlay)
 var heading=Label.new();heading.text=mode.capitalize()+" | PROVISIONAL world sizes | Normal gameplay camera"
 heading.position=Vector2(420,180);heading.add_theme_font_size_override("font_size",21)
 heading.add_theme_color_override("font_color",Color("fff5bd"));heading.add_theme_color_override("font_outline_color",Color.BLACK);heading.add_theme_constant_override("outline_size",7);overlay.add_child(heading)
 var points=[home]
 for i in KEYS.size():points.append(army.unit_state(army.handles[army.HOUND_ID-Pets.skin(KEYS[i])]).position)
 var names=["Player: Kaz"]
 for title in TITLES:names.append(title+"\nPROVISIONAL")
 for i in points.size():
  var label=Label.new();label.text=names[i];label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  label.position=camera.unproject_position(points[i])+Vector2(-90,15);label.size=Vector2(180,54)
  label.add_theme_font_size_override("font_size",17);label.add_theme_constant_override("outline_size",6)
  label.add_theme_color_override("font_outline_color",Color.BLACK);overlay.add_child(label)
 # Let the original summoning effect clear before judging the grounded body.
 for i in 60:army.integration_tick(1.0/60)
 army.flush_presentation()
 # Several grounded idle moments show body changes without changing the camera.
 for frame in 3:
  for i in 18:army.integration_tick(1.0/60)
  army.flush_presentation()
  for i in 3:await process_frame
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(OUT+mode+"-idle-%d.png"%frame)==OK,"Captured "+mode+" grounded idle "+str(frame))
 check(army.recall_hounds(),mode+": recall succeeds for three differently sized forms")
 check(KEYS.all(func(key):return not army.handles.has(army.HOUND_ID-Pets.skin(key))),mode+": recall retires every representative")
 overlay.queue_free();game.queue_free();current_scene=null
 for i in 6:await process_frame
 DirAccess.remove_absolute(cfg)
