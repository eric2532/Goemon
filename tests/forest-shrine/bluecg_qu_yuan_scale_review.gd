extends "res://tests/forest-shrine/bluecg_pet_enemy_scale_review.gd"
func human_key()->String:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--pet-key="):return arg.trim_prefix("--pet-key=")
 return "joy:615"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Qu Yuan Scale Review/"
func review_pairs()->Array:return [{"key":human_key()}]
func review_roles()->Array:
 var skin=Pets.skin(human_key())
 return [1.0,Dimensions.KAZ_HEIGHT/(81.0*Dimensions.Roles.HOUND_PIXEL_SIZE*Dimensions.Roles.HOUND_SCALE*Dimensions.companion_scale(skin))] if skin>=0 else [1.0]
func capture_pair(row:Dictionary,home:Vector3,factor:float):
 var skin=Pets.skin(row.key)
 check(skin>=0,"Confirmed Qu Yuan source form is imported")
 if skin<0:return
 Dimensions.world_profiles.enemy_role_scale=1.0
 Dimensions.world_profiles.forms[Dimensions.base_form(row.key)].world_scale=factor
 var army=game.army_runtime;army.finish_integration();army.clear();game.model.enemies.clear()
 game.settings.forest_pet_loadout=[row.key];army.refresh_kits();army.queue_hounds()
 for i in 200:
  army.integration_tick(1.0/60)
  if army.pending_hounds.is_empty():break
 var pet:int=army.handles.get(army.HOUND_ID-skin,0)
 check(pet!=0,"Native human pet arrives")
 if pet==0:return
 var at=home+Vector3(4.5,0,0);at.y=game.world.height_at(at.x,at.z)+.05
 army.set_pose(pet,at,PI);army.native.set_guard(pet,at,0)
 var mesh=Pets.make_mesh([row.key])
 mesh.material.set_shader_parameter("pet_profiles",preload("res://scripts/forest/crowd/hound_sprites.gd").profile_texture(Dimensions.scales(Pets.ROOT,Pets.motions()),Dimensions.origin_offsets(Pets.ROOT,Pets.motions())))
 check(is_equal_approx(army.pet_geometry[Dimensions.offset(19,skin)+6],Dimensions.companion_scale(skin)),"World-only fit preserves authored native range/stride factor")
 game.crowd.army.presentation.tick(2.0)
 var overlay=CanvasLayer.new();root.add_child(overlay)
 var label=Label.new();label.text="Qu Yuan beside Kaz | PROVISIONAL\n"+("Source-unit baseline" if factor==1.0 else "Existing Bei source-body fit")+" | world factor %.5f\nOriginal BlueCG world size unverified; native stats/range unchanged"%factor
 label.position=Vector2(410,150);label.add_theme_font_size_override("font_size",19);label.add_theme_constant_override("outline_size",6);label.add_theme_color_override("font_outline_color",Color.BLACK);overlay.add_child(label)
 for moment in 3:
  var snap=army.render_snapshot()
  for i in snap.handles.size():
   if snap.handles[i]==pet:snap.pose_time[i]=moment*.35
  game.crowd.present_army(snap,[]);game.forest_ui.sync()
  for i in 3:await process_frame
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(review_path()+("baseline" if factor==1.0 else "human-fit")+"-idle-%d.png"%moment)==OK,"Captured provisional human fit comparison")
 overlay.queue_free();await process_frame
func finish_review():
 FileAccess.open(review_path()+"review.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"pet_key":human_key(),"source_scale_status":"provisional","basis":"32 exact existing Bei bow-member idle frames and existing81px human-body fit; original world scale unverified","native_factor_changed":false},"  "))
