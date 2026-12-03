extends "res://tests/forest-shrine/bluecg_human_pet_scale_review.gd"
## One original-geometry representative per new mail family, plus the red recolor.
const NEW_FITS="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/declared-image-provisional-body-fits.json"
const NAMED_FITS="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/numbered-new-body-fit-proposals.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/New Form Scale Review/"+review_mode_name()+"/"
func review_pairs()->Array:
 var fits:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(NEW_FITS));var seen={};var rows=[]
 for form in fits.mail_forms:
  if seen.has(form.geometry_family):continue
  seen[form.geometry_family]=true
  rows.append({"key":form.key,"name":form.name,"pet_identity_confirmed":true,
   "world_scale_at_authored_factor1":form.world_scale,"basis_kind":"Common Kaz83px calibration; original source hover retained",
   "fit_title":"Initial chibi fit for user review"})
 var red:Dictionary=fits.red_gyarados
 rows.append({"key":red.key,"name":red.name,"pet_identity_confirmed":true,
  "world_scale_at_authored_factor1":red.world_scale,"basis_kind":"800-frame alpha/XY/clock match to existing blue form",
  "fit_title":"Existing blue-form fit, distinct original red pixels"})
 var named:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(NAMED_FITS))
 var additions:Array=named.known_enemy_forms+[named.witch_proposal,named.mini_wolf_proposal]+named.adult_wolf_proposals
 for form in additions:
  var skin:int=Pets.skin(form.key)
  check(skin>=0,"New named physical form is present for normal-camera review: "+str(form.key))
  if skin<0:continue
  rows.append({"key":form.key,"name":str(Pets.motions().variants[skin].get("label",form.key)),"pet_identity_confirmed":true,
   "world_scale_at_authored_factor1":form.world_scale,"basis_kind":"Exact established enemy base"if form.get("enemy_counterpart")!=null else "Provisional player-pixel family calibration",
   "fit_title":"Initial body/feet fit for user review"})
 return rows
func review_roles_for(row:Dictionary)->Array:
 var roles:Array=super.review_roles_for(row)
 return [roles[0]] if roles.size()==2 and is_equal_approx(roles[0],roles[1]) else roles
func capture_pair(row:Dictionary,home:Vector3,factor:float):
 await super.capture_pair(row,home,factor)
 if row.key=="ex:1738":await capture_red_blue_pair(home)
func capture_red_blue_pair(home:Vector3):
 var army=game.army_runtime;army.finish_integration();army.clear();game.model.enemies.clear()
 game.settings.forest_pet_loadout=["ch1:456","ex:1738"];army.refresh_kits();army.queue_hounds()
 for tick in 240:
  army.integration_tick(1.0/60)
  if army.pending_hounds.is_empty():break
 var skins=[Pets.skin("ch1:456"),Pets.skin("ex:1738")];var handles=[]
 for index in 2:
  var handle:int=army.handles.get(army.HOUND_ID-skins[index],0);handles.append(handle)
  check(handle!=0,"The original blue/red Gyarados pair summons through native ownership")
  if handle==0:return
  var at=home+Vector3.RIGHT*(-4.5 if index==0 else 4.5);at.y=game.world.height_at(at.x,at.z)+.05
  army.set_pose(handle,at,PI);army.native.set_guard(handle,at,0)
 check(Dimensions.companion_body(skins[0]).is_equal_approx(Dimensions.companion_body(skins[1])),"Original recolors retain the same provisional current-game body fit")
 check(Dimensions.world_scale("ch1:456")==1.0 and Dimensions.world_scale("ex:1738")==1.0,"The existing blue fit remains unchanged while the new red form reuses it")
 var layer=CanvasLayer.new();root.add_child(layer);var label=Label.new();layer.add_child(label)
 label.position=Vector2(410,150);label.add_theme_font_size_override("font_size",18);label.add_theme_constant_override("outline_size",6);label.add_theme_color_override("font_outline_color",Color.BLACK)
 label.text="Blue ch1:456 / Kaz / Red ex:1738 | PROVISIONAL\nAll800 source frames share alpha, origins and clocks; colors remain original\nExisting blue scale preserved; original BlueCG world size unverified"
 for moment in 3:
  var snap:Dictionary=army.render_snapshot()
  for index in snap.handles.size():
   if snap.handles[index] in handles:snap.pose_time[index]=moment*.35
  game.crowd.present_army(snap,[]);game.forest_ui.sync()
  await process_frame;await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(review_path()+"red-blue-gyarados-current-fit-idle-%d.png"%moment)==OK,"Captured original red/blue relative-fit comparison")
 layer.queue_free();await process_frame
func finish_review():
 FileAccess.open(review_path()+"review.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"mode":review_mode_name(),"catalog_count":Pets.COUNT,"source_world_scale_verified":false,"fit_evidence_sha256":FileAccess.get_sha256(NEW_FITS),"named_fit_sha256":FileAccess.get_sha256(NAMED_FITS),"forms":human_results,"scope":"Actual normal camera: six new original-geometry mail groups and all supplemental named physical forms, source-unit baseline versus initial provisional implementation fit; red/blue comparison reuses the established blue shape fit. All old pet sizes unchanged."},"  ")+"\n")
