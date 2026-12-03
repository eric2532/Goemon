extends "res://tests/forest-shrine/bluecg_pet_scale_review.gd"
const East=preload("res://scripts/forest/crowd/east_region_sprites.gd")
const STAGE="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/East Elsa Refresh/Staged/"
const REVIEW="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/East Elsa Refresh/"
const FORMS={87:"Baros",157:"Knife chick",158:"Sword ostrich",159:"Hill shark"}

func staged_mesh(folder:String,data:Dictionary)->QuadMesh:
 var pages=[]
 for skin in FORMS:
  for page in data.skin_pages[skin]:
   if int(page) not in pages:pages.append(int(page))
 pages.sort()
 var images:Array[Image]=[Image.create(1024,1024,false,Image.FORMAT_R8)]
 var mapping=PackedInt32Array();mapping.resize(data.pages)
 for page in pages:
  var image:Image=load(data.atlas_paths[page]).get_image();image.convert(Image.FORMAT_R8)
  mapping[page]=images.size();images.append(image)
 var pixels=Texture2DArray.new();check(pixels.create_from_images(images)==OK,"Prepared staged source pages")
 var table=FileAccess.get_file_as_bytes(folder+"frames.bin")
 for frame in int(data.frame_count):
  var at=(int(data.clip_count)+frame*2+1)*16+8
  table.encode_float(at,float(mapping[int(table.decode_float(at))]))
 var lookup=ImageTexture.create_from_image(Image.create_from_data(data.table_width,table.size()/(int(data.table_width)*16),false,Image.FORMAT_RGBAF,table))
 var material=ShaderMaterial.new();material.shader=preload("res://assets/materials/hound_crowd.gdshader")
 material.set_shader_parameter("pixels",pixels);material.set_shader_parameter("frames",lookup)
 material.set_shader_parameter("palette",ImageTexture.create_from_image(Image.load_from_file(folder+"palette.png")))
 material.set_shader_parameter("enemy_size",1.0);material.set_shader_parameter("pixel_size",1.0)
 material.set_shader_parameter("pet_profiles",preload("res://scripts/forest/crowd/hound_sprites.gd").profile_texture(Dimensions.scales(East.ROOT,data),Dimensions.origin_offsets(East.ROOT,data)))
 material.set_shader_parameter("canonical_enemy_role_scale",Dimensions.enemy_role_scale())
 material.set_shader_parameter("clip_rows",data.clip_count);material.set_shader_parameter("actions_per_skin",data.actions.size())
 material.set_shader_parameter("guard_clip",data.actions.find(9))
 var mesh=QuadMesh.new();mesh.material=material;return mesh

func run():
 if DisplayServer.get_name()=="headless":quit(1);return
 root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(REVIEW)
 var cfg="/tmp/bluecg-east-source-review-%d.cfg"%OS.get_process_id()
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path=cfg;root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_pet_loadout=[];game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false;game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 Tour.travel(game,Tour.outdoor_layout(get_meta("falan_venture"),"east_gate"),{"arrival":Vector2(3,242),"yaw":0.0})
 for i in 6:await physics_frame
 for node in [game,game.player,game.army_runtime,game.camera_rig]:node.set_process(false);node.set_physics_process(false)
 game.army_runtime.finish_integration();game.army_runtime.clear();game.model.enemies.clear();game.model.waves.patrol_posts.clear()
 game.exploration_loot.set_process(false)
 var home:Vector3=game.player.position;home.y=game.world.height_at(home.x,home.z)+.05;game.player.position=home;game.player.velocity=Vector3.ZERO
 game.camera_rig.yaw=0;game.camera_rig.pitch=.36;game.camera_rig.distance=14;game.camera_rig.current_distance=game.camera_rig.combat_distance();game.camera_rig.reset_follow();game.camera_rig.update_camera(1.0)
 var old=staged_mesh(East.ROOT,East.motions())
 var candidate:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(STAGE+"motions.json"))
 var fixed=staged_mesh(STAGE,candidate)
 for skin in FORMS:
  var nodes=[]
  for side in 2:
   var at=home+Vector3(-4.5 if side==0 else 4.5,0,0);at.y=game.world.height_at(at.x,at.z)+.05
   var node=MultiMeshInstance3D.new();node.multimesh=MultiMesh.new();node.multimesh.transform_format=MultiMesh.TRANSFORM_3D;node.multimesh.use_custom_data=true
   node.multimesh.mesh=old if side==0 else fixed;node.multimesh.instance_count=1
   node.position=at;node.multimesh.set_instance_transform(0,Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO));node.custom_aabb=AABB(Vector3(-12,-3,-12),Vector3(24,20,24))
   node.set_instance_shader_parameter("use_world_pet_sizes",true);node.set_instance_shader_parameter("map_enemy_scale",Dimensions.Roles.MAP_ENEMY_SCALE)
   game.add_child(node);nodes.append(node)
  var overlay=CanvasLayer.new();root.add_child(overlay)
  var label=Label.new();label.text=FORMS[skin]+" | LEFT: stale cached art | RIGHT: original source rebound\nWorld size provisional; original native clocks/stats/range preserved"
  label.position=Vector2(410,170);label.add_theme_font_size_override("font_size",19);label.add_theme_constant_override("outline_size",7);label.add_theme_color_override("font_outline_color",Color.BLACK);overlay.add_child(label)
  for state in [80,81,82]:
   for node in nodes:node.multimesh.set_instance_custom_data(0,Color(skin,state,.35,0))
   game.forest_ui.sync()
   for i in 3:await process_frame
   await RenderingServer.frame_post_draw
   check(root.get_texture().get_image().save_png(REVIEW+"east-%d-state-%d.png"%[skin,state])==OK,"Captured staged original source "+str(skin))
  overlay.queue_free()
  for node in nodes:node.queue_free()
  await process_frame
 var report=FileAccess.open(REVIEW+"rendered-review.json",FileAccess.WRITE);report.store_string(JSON.stringify({"checks":checks,"failures":failures,"source":"original Elsa prepared bank","activation":"staged only","camera":"normal Explore perspective","staged_frames_sha256":FileAccess.get_sha256(STAGE+"frames.bin")},"  "))
 game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null
 for i in 6:await process_frame
 DirAccess.remove_absolute(cfg)
 print("BLUECG_EAST_SOURCE_REVIEW_RESULT checks=",checks," failures=",failures);quit(1 if failures else 0)
