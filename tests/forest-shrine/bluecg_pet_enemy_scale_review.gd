extends "res://tests/forest-shrine/bluecg_pet_scale_review.gd"
const PAIR_OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Enemy Scale Review/"
const Patrols=preload("res://scripts/forest/crowd/falan_frontier_sprites.gd")
const Bears=preload("res://scripts/forest/crowd/habaru_sprites.gd")
const PAIRS=[
 {"key":"original:2812","title":"Small: Earth mouse","source":Patrols,"skin":5},
 {"key":"original:2807","title":"Medium: Cave bear","source":Bears,"skin":4},
 {"key":"original:2876","title":"Large: Tree spirit","source":Patrols,"skin":4},
]
func review_profile()->Dictionary:return Dimensions.world_sizes()
func review_pairs()->Array:return PAIRS
func review_path()->String:return PAIR_OUT
func review_mode_name()->String:return "explore"
func review_roles()->Array:return [1.0,Dimensions.Roles.MAP_ENEMY_SCALE]
func review_roles_for(_row:Dictionary)->Array:return review_roles()
func finish_review():pass

func run():
 if DisplayServer.get_name()=="headless":printerr("Enemy scale comparison requires rendered Godot");quit(1);return
 DirAccess.make_dir_recursive_absolute(review_path());root.size=Vector2i(1280,800);root.set_flag(Window.FLAG_NO_FOCUS,true)
 var original=review_profile()
 var cfg="/tmp/bluecg-pet-enemy-scale-%d.cfg"%OS.get_process_id()
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path=cfg;root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival" if review_mode_name()=="survival" else "ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_pet_loadout=[];game.settings.forest_pet_skills={}
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false;game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 if review_mode_name()=="explore":
  Tour.travel(game,Tour.outdoor_layout(get_meta("falan_venture"),"east_gate"),{"arrival":Vector2(3,242),"yaw":0.0})
  for i in 6:await physics_frame
 for node in [game,game.player,game.army_runtime,game.camera_rig]:node.set_process(false);node.set_physics_process(false)
 game.exploration_loot.set_process(false);game.tuning.invincible=true
 var home:Vector3=game.player.position;home.y=game.world.height_at(home.x,home.z)+.05;game.player.position=home;game.player.velocity=Vector3.ZERO
 game.model.waves.patrol_posts.clear();game.model.waves.crossgate_pet_test=true;game.model.waves.pending=999;game.model.waves.spawn_clock=100000
 game.model.update_vision(home)
 game.camera_rig.yaw=0;game.camera_rig.pitch=.36;game.camera_rig.distance=14
 game.camera_rig.current_distance=game.camera_rig.combat_distance();game.camera_rig.reset_follow();game.camera_rig.update_camera(1.0)
 for row in review_pairs():
  for role in review_roles_for(row):
   Dimensions.world_profiles=original.duplicate(true);Dimensions.world_profiles.enemy_role_scale=role
   await capture_pair(row,home,role)
 Dimensions.world_profiles=original
 game.sound_library.cancel();game.music.stop();game.queue_free();current_scene=null
 for i in 6:await process_frame
 DirAccess.remove_absolute(cfg)
 finish_review()
 print("BLUECG_PET_ENEMY_SCALE_REVIEW_RESULT checks=",checks," failures=",failures," original_scale_verified=false")
 quit(1 if failures else 0)

func capture_pair(row:Dictionary,home:Vector3,role:float):
 var army=game.army_runtime;army.finish_integration();army.clear();game.model.enemies.clear()
 game.settings.forest_pet_loadout=[row.key]
 # The isolated comparison uses the real native enemy bank in the normal Explore world/camera.
 game.model.set_meta("survival_combat",{"bank":row.source,"floor":0})
 army.refresh_kits();army.queue_hounds()
 for i in 150:
  army.integration_tick(1.0/60)
  if army.pending_hounds.is_empty():break
 var skin=Pets.skin(row.key);var pet:int=army.handles.get(army.HOUND_ID-skin,0)
 check(pet!=0,"Native companion exists for paired "+row.key)
 if pet==0:return
 var left=home+Vector3(-4.5,0,0);left.y=game.world.height_at(left.x,left.z)+.05
 var right=home+Vector3(4.5,0,0);right.y=game.world.height_at(right.x,right.z)+.05
 army.set_pose(pet,left,PI);army.native.set_guard(pet,left,0)
 var enemy:int=army.spawn(7777000+row.skin,0,Dimensions.Roles.SLIME,right,3000,.5)
 check(enemy!=0 and army.native.set_pet_skin(enemy,row.skin),"The paired enemy uses its original prepared bank")
 army.set_pose(enemy,right,PI)
 var mesh:QuadMesh=row.source.make_mesh()
 var source_data:Dictionary=row.source.motions()
 if source_data.has("skin_pages"):
  # The isolated bank override bypasses the real encounter's East.prepare owner.
  preload("res://scripts/forest/crowd/hound_sprites.gd").prepare_pages(row.source.ROOT,source_data,source_data.skin_pages[row.skin].duplicate())
 mesh.material.set_shader_parameter("pet_profiles",preload("res://scripts/forest/crowd/hound_sprites.gd").profile_texture(Dimensions.scales(row.source.ROOT,row.source.motions()),Dimensions.origin_offsets(row.source.ROOT,row.source.motions())))
 mesh.material.set_shader_parameter("canonical_enemy_role_scale",role)
 check(game.crowd.army.meshes[Dimensions.Roles.SLIME]==mesh,"Native renderer uses the selected source bank mesh")
 var actual=Dimensions.bounds(army.pet_geometry,Dimensions.Roles.SLIME,row.skin)
 var expected=Dimensions.scaled_body(Dimensions.companion_body(skin),role)
 check(actual.is_equal_approx(expected),"The paired native collision follows the selected role policy")
 game.crowd.army.presentation.tick(2.0)
 var overlay=CanvasLayer.new();root.add_child(overlay)
 var heading=Label.new();heading.text=row.title+" | "+("SAME FINAL SIZE" if role==1.0 else "RETAIN +38% ENEMY ROLE")+" | PROVISIONAL"
 heading.position=Vector2(410,175);heading.add_theme_font_size_override("font_size",20);heading.add_theme_constant_override("outline_size",7);heading.add_theme_color_override("font_outline_color",Color.BLACK);overlay.add_child(heading)
 var camera:Camera3D=game.camera_rig.camera
 for item in [[left,"Pet: current size preserved"],[home,"Player: Kaz"],[right,"Enemy: same base"+("" if role==1.0 else " x1.38 role")]]:
  var label=Label.new();label.text=item[1];label.position=camera.unproject_position(item[0])+Vector2(-120,18);label.size=Vector2(240,48);label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  label.add_theme_font_size_override("font_size",17);label.add_theme_constant_override("outline_size",6);label.add_theme_color_override("font_outline_color",Color.BLACK);overlay.add_child(label)
 for moment in 3:
  var snap:Dictionary=army.render_snapshot()
  var enemy_row:int=snap.handles.find(enemy)
  check(enemy_row>=0 and int(snap.pose_rows[enemy_row])==row.skin,"The rendered native snapshot retains its source skin")
  if moment==0:print("PAIR_RENDER ",row.key," enemy=",enemy," row=",enemy_row," position=",snap.positions[enemy_row] if enemy_row>=0 else Vector3.ZERO," action=",snap.render_actions[enemy_row] if enemy_row>=0 else -1," status=",snap.status[enemy_row] if enemy_row>=0 else -1," pages=",mesh.get_meta("prepared_pages",[]))
  # Sample the same grounded idle moments, with no combat or camera changes between options.
  for i in snap.handles.size():
   if snap.handles[i] in [pet,enemy]:snap.pose_time[i]=moment*.35
  game.crowd.present_army(snap,[]);game.forest_ui.sync()
  for i in 3:await process_frame
  await RenderingServer.frame_post_draw
  var stem=row.key.replace(":","-")+("-same-final" if role==1.0 else "-enemy-role-138")+"-idle-%d.png"%moment
  check(root.get_texture().get_image().save_png(review_path()+stem)==OK,"Captured paired policy "+stem)
 overlay.queue_free();await process_frame
