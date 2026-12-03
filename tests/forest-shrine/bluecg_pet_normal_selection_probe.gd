extends SceneTree
## A normal default launch draws first; selections then use the actual Q equipment UI.
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Roles=preload("res://scripts/forest/forest_enemy_roles.gd")
const OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Normal Selection Review/"
var game
var checks=0
var failures=0
var drawn_frames=0
var observations=[]
func press_key(code:int):
 var event=InputEventKey.new();event.physical_keycode=code;event.pressed=true;game._input(event)
 event.pressed=false;game._input(event)
func _initialize():
 RenderingServer.frame_post_draw.connect(func():drawn_frames+=1)
 create_timer(180).timeout.connect(func():printerr("BLUECG_NORMAL_SELECTION_TIMEOUT");quit(1))
 run.call_deferred()
func check(ok:bool,message:String):
 checks+=1;print("PASS "if ok else "FAIL ",message)
 if not ok:failures+=1
func run():
 if DisplayServer.get_name()=="headless":printerr("Normal selection probe requires rendered Godot");quit(1);return
 DirAccess.make_dir_recursive_absolute(OUT);root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 var config="/tmp/bluecg-normal-selection-%d.cfg"%OS.get_process_id()
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path=config;root.add_child(game);current_scene=game
 for tick in 6:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 var default_loadout:Array=game.settings.forest_pet_loadout.duplicate()
 check(default_loadout==Pets.sanitized(Pets.DEFAULT),"Normal launch retains the default companion pack before any selection")
 game.equipment_hub.enter_map();game.tuning.invincible=true
 # These are real rendered frames with the untouched default scene/loadout.
 # A frame callback records submission; it does not prove a GPU fence has drained.
 var before_draw=drawn_frames
 for tick in 30:await process_frame
 await RenderingServer.frame_post_draw
 var default_draw_count=drawn_frames-before_draw
 check(drawn_frames>before_draw,"The normal default scene draws before changing its selected pages")
 check(root.get_texture().get_image().save_png(OUT+"default-before-any-selection.png")==OK,"Captured the default drawn scene")
 check(game.model.phase=="wave" and not game.paused,"The normal entered map accepts P summons")
 press_key(KEY_P)
 var default_handles=[]
 for tick in 300:
  await process_frame;default_handles.clear()
  for key in default_loadout:
   var handle:int=game.army_runtime.handles.get(game.army_runtime.HOUND_ID-Pets.skin(key),0)
   if handle!=0:default_handles.append(handle)
  if default_handles.size()==default_loadout.size():break
 check(default_handles.size()==default_loadout.size(),"Actual P summons the entire untouched default pack")
 var before_default_pets=drawn_frames
 for tick in 30:await process_frame
 await RenderingServer.frame_post_draw
 var default_pet_draw_count=drawn_frames-before_default_pets
 check(root.get_texture().get_image().save_png(OUT+"default-pack-summoned-before-Q.png")==OK,"The default pack is summoned and drawn before later Q selections")
 var initial_mesh:QuadMesh=game.crowd.army.meshes[Roles.GATEKEEPER_HOUND]
 var original_frames=initial_mesh.material.get_shader_parameter("frames")
 var original_pixels=initial_mesh.material.get_shader_parameter("pixels")
 for key in ["original:2812","ex:971"]:
  var event=InputEventAction.new();event.action="character_toggle";event.pressed=true
  game._input(event);await process_frame
  var released=InputEventAction.new();released.action="character_toggle";released.pressed=false;game._input(released)
  check(is_instance_valid(game.equipment_hub),"Q opens the real equipment owner after initial scene drawing")
  if not is_instance_valid(game.equipment_hub):break
  var hub=game.equipment_hub;hub.party[1].pressed.emit();hub.change_pet_button.pressed.emit()
  for tick in 3:await process_frame
  var picker=hub.pet_picker;var skin=Pets.skin(key)
  check(is_instance_valid(picker) and picker.is_visible_in_tree() and picker.target_slot==0,"The actual equipment picker targets the first existing pet slot")
  var selection_started=Time.get_ticks_usec()
  picker.cards[skin].pressed.emit()
  var selection_ms=(Time.get_ticks_usec()-selection_started)/1000.0
  check(game.settings.forest_pet_loadout[0]==key and game.settings.forest_pet_loadout.size()==default_loadout.size(),"Actual pet-card selection preserves the other default companions")
  game.back_from_equipment()
  press_key(KEY_P)
  var summon_presses=1
  if game.army_runtime.pending_hounds.is_empty() and not game.army_runtime.handles.has(game.army_runtime.HOUND_ID-skin):
   press_key(KEY_P);summon_presses+=1
  var handle=0
  for tick in 300:
   await process_frame
   handle=game.army_runtime.handles.get(game.army_runtime.HOUND_ID-skin,0)
   if handle!=0:break
  check(handle!=0,"The selected form arrives through the ordinary native loadout lifecycle")
  for tick in 8:await process_frame
  await RenderingServer.frame_post_draw
  var mesh:QuadMesh=game.crowd.army.meshes[Roles.GATEKEEPER_HOUND]
  var frames=mesh.material.get_shader_parameter("frames");var pixels=mesh.material.get_shader_parameter("pixels")
  check(frames.get_instance_id()==original_frames.get_instance_id() and frames.get_rid()==original_frames.get_rid(),"Normal selection retains the immutable frame resource/RID")
  check(pixels.get_instance_id()==original_pixels.get_instance_id() and pixels.get_rid()==original_pixels.get_rid(),"Normal selection updates the shared pixel-array resource/RID")
  check(root.get_texture().get_image().save_png(OUT+key.replace(":","-")+"-after-real-selection.png")==OK,"Captured the ordinary selected-pet scene")
  observations.append({"key":key,"selection_callback_ms":selection_ms,"drawn_frames":drawn_frames,"native_handle":handle,"P_commands":summon_presses,"pack":game.settings.forest_pet_loadout.duplicate(),"prepared_pages":mesh.get_meta("prepared_pages",[])})
 var report={"checks":checks,"failures":failures,"catalog_count":Pets.COUNT,"initial_default_pack":default_loadout,"initial_default_native_handles":default_handles,"drawn_default_frames_before_selection":default_draw_count,"drawn_summoned_default_frames_before_selection":default_pet_draw_count,"selections":observations,"scope":"Normal default Explore launch, actual first rendered frames, P summons the untouched default pack and it draws before Q equipment/party/change/card controls. P performs the ordinary recall/resummon after each equipment change. Temporary settings only. No production renderer change, source-art resize or army-count reduction.","limits":"Read the process log for Metal fence warnings. Frame submission is not GPU fence completion. Callback wall time is not gameplay FPS or a leak result.","source_pins":{}}
 for path in ["res://scripts/forest/crowd/hound_sprites.gd","res://assets/materials/hound_sprite.gdshaderinc","res://assets/characters/crossgate/guard_pets/motions.json"]:report.source_pins[path]=FileAccess.get_sha256(path)
 FileAccess.open(OUT+"review.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  ")+"\n")
 game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null
 for tick in 6:await process_frame
 DirAccess.remove_absolute(config)
 print("BLUECG_NORMAL_SELECTION_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
