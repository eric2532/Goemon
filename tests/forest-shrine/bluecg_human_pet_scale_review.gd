extends "res://tests/forest-shrine/bluecg_pet_enemy_scale_review.gd"
## Source art is confirmed; proposed human presentation remains provisional.
const FITS="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Human Scale Review/provisional-human-fits.json"
var human_fits={}
var human_results=[]
func review_mode_name()->String:return "survival"if "--survival"in OS.get_cmdline_user_args()else "explore"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Human Scale Review/"+review_mode_name()+"/"
func review_pairs()->Array:
 human_fits=JSON.parse_string(FileAccess.get_file_as_string(FITS))
 var rows=[]
 for key in human_fits.forms:
  var row:Dictionary=human_fits.forms[key]
  if row.pet_identity_confirmed:rows.append(row)
 return rows
func review_roles_for(row:Dictionary)->Array:
 var skin=Pets.skin(row.key)
 check(skin>=0 and Pets.available(skin),"Confirmed new human has a playable final-bank key: "+row.key)
 if skin<0:return []
 var factor=float(row.world_scale_at_authored_factor1)/Dimensions.companion_scale(skin)
 return [1.0,factor]
func capture_pair(row:Dictionary,home:Vector3,factor:float):
 var skin=Pets.skin(row.key);var base_key=Dimensions.base_form(row.key)
 Dimensions.world_profiles.enemy_role_scale=1.0
 Dimensions.world_profiles.forms[base_key].world_scale=factor
 var army=game.army_runtime;army.finish_integration();army.clear();game.model.enemies.clear()
 game.settings.forest_pet_loadout=[row.key];game.settings.forest_pet_skills={};army.refresh_kits();army.queue_hounds()
 for i in 200:
  army.integration_tick(1.0/60)
  if army.pending_hounds.is_empty():break
 var pet:int=army.handles.get(army.HOUND_ID-skin,0)
 check(pet!=0,"Native human pet arrives: "+row.key)
 if pet==0:return
 var at=home+Vector3.RIGHT*4.5;at.y=game.world.height_at(at.x,at.z)+.05
 army.set_pose(pet,at,PI);army.native.set_guard(pet,at,0)
 var mesh=Pets.make_mesh([row.key])
 mesh.material.set_shader_parameter("pet_profiles",preload("res://scripts/forest/crowd/hound_sprites.gd").profile_texture(Dimensions.scales(Pets.ROOT,Pets.motions()),Dimensions.origin_offsets(Pets.ROOT,Pets.motions())))
 var native_factor=army.pet_geometry[Dimensions.offset(19,skin)+6]
 check(is_equal_approx(native_factor,Dimensions.companion_scale(skin)),"World-only human fit preserves the authored native attack factor")
 check(Dimensions.bounds(army.pet_geometry,19,skin).is_equal_approx(Dimensions.companion_body(skin)),"Native body and sprite share the one provisional form value")
 game.crowd.army.presentation.tick(2.0)
 var layer=CanvasLayer.new();root.add_child(layer);var label=Label.new();layer.add_child(label)
 label.text=row.name+" "+row.key+" beside Kaz | PROVISIONAL\n"+("Source-unit baseline"if factor==1.0 else str(row.get("fit_title","Initial Goemon human fit")))+" | world factor %.5f"%factor+"\n"+row.basis_kind+"; original world size unverified"
 label.position=Vector2(410,150);label.add_theme_font_size_override("font_size",18);label.add_theme_constant_override("outline_size",6);label.add_theme_color_override("font_outline_color",Color.BLACK)
 for moment in 3:
  var presented=army.render_snapshot()
  for i in presented.handles.size():
   if presented.handles[i]==pet:presented.pose_time[i]=moment*.35
  game.crowd.present_army(presented,[]);game.forest_ui.sync()
  await process_frame;await RenderingServer.frame_post_draw
  var stem=row.key.replace(":","-")+"-"+("baseline"if factor==1.0 else "human-fit")+"-idle-%d.png"%moment
  check(root.get_texture().get_image().save_png(review_path()+stem)==OK,"Captured provisional human review: "+stem)
 if row.key=="joy:615" and not is_equal_approx(factor,1.0):
  await capture_bei_anchor_pair(pet,label)
 human_results.append({"key":row.key,"world_scale":factor,"native_attack_factor":native_factor,"source_scale_status":"provisional","basis_kind":row.basis_kind})
 layer.queue_free();await process_frame
func capture_bei_anchor_pair(pet:int,label:Label):
 var player=game.player;var roster=player.RogueRoster
 player.select_character(roster.BEI_ID);game.select_crossgate_skin(roster.BEI_ID,100600)
 var choices:Array=game.skin_weapon_choices(roster.BEI_ID);var bow:int=choices.find("Bow")
 check(bow>=0,"The exact Qu Yuan source comparison uses Bei100600's original bow member")
 if bow>=0:game.select_skin_weapon(roster.BEI_ID,bow)
 var gear=preload("res://scripts/forest/equipment.gd")
 var loadouts:Dictionary=game.settings.get("gear_loadouts",{}).duplicate(true)
 loadouts[gear.character_key(roster.BEI_ID)]={"1":"weapon:bow","active_weapon":"1"}
 check(game.save_equipment_loadouts(loadouts,game.settings.get("skill_item_loadouts",{}),game.settings.get("cosmetic_loadouts",{})),"Reference bow is actually equipped through the existing equipment owner")
 player.model.set_process(false);player.facing=Vector3.BACK
 print("EXACT_BEI_REFERENCE skin=",player.model.variant_skin," weapon=",player.model.current_weapon()," gear=",player.model.gear_weapon)
 check(player.model.variant_skin==100600 and player.model.current_weapon()=="bow","Reference player retains the proved appearance and original bow art")
 check(is_equal_approx(player.model.body_height_pixels,81.0),"Bei reference uses its existing81px body fit")
 label.text="Qu Yuan joy:615 beside Bei100600 Bow | PROVISIONAL\nExact original art:32idle frames/8directions; current-game81px body fit\nNew pet source-foot placement -3px; original BlueCG world size unverified"
 for moment in 3:
  player.model.show_pose(0,moment*.35,true)
  var snap:Dictionary=game.army_runtime.render_snapshot()
  for index in snap.handles.size():
   if snap.handles[index]==pet:snap.pose_time[index]=moment*.35
  game.crowd.present_army(snap,[]);game.forest_ui.sync()
  await process_frame;await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(review_path()+"joy-615-exact-bei-bow-anchor-idle-%d.png"%moment)==OK,"Captured exact-art player/pet foot comparison")
 player.select_character(roster.KAZI_ID);player.model.set_process(false);player.facing=Vector3.BACK;player.model.show_pose(0,0,true)
func finish_review():
 var report={"checks":checks,"failures":failures,"catalog_count":Pets.COUNT,"mode":review_mode_name(),"source_world_scale_verified":false,"fit_evidence_sha256":FileAccess.get_sha256(FITS),"forms":human_results,"scope":"Actual normal gameplay camera: source-unit baseline versus provisional initial fit; one authoritative value per form; old pets/native range/stats unchanged."}
 FileAccess.open(review_path()+"review.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  ")+"\n")
