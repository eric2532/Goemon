extends "res://tests/forest-shrine/east_blue_stilt_maps_review.gd"
const Assembly=preload("res://tests/forest-shrine/east_blue_stilt_bg_candidate.gd")
var blue_ready=false
var target_bounds:AABB
var views=[]
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Blue Paired 2026-12-03/"
func sites()->Array:return []
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_blue_stilt_bg_candidate.gd","scripts/forest/forest_east_minokia_lamps.gd","scripts/forest/forest_east_red_stilt_backgrounds.gd"]
func fixture_scope()->String:return "Private blue1233286 at125,101 matched actual-map comparison, two reachable views. Existing Gold4/Red1/lamps21/signs3/curbs remain canonical. Original Native/collision/walk/NPC/seed/travel and ordinary blue-town road preserved. No blue publication or source layout change."
func prepare_candidate(state:Dictionary)->Dictionary:
 var preserved=super.prepare_candidate(state);var g:Dictionary=Maps.Art.data().graphics["1233286"];var proposed=Blue.mesh();var at=Maps.point(43500,Vector2i(125,101));var local=proposed.get_aabb().merge(Maps.Forms.mesh(1233286,"prop",g,Maps.Art.solid_texture(int(g.page))).get_aabb());local.position+=Vector3(at.x,0,at.y)
 target_bounds=AABB(local.position*game.model.falan_scale,local.size*game.model.falan_scale)
 check(proposed.get_meta("shared_gold_geometry",false)and proposed.get_meta("owner_y_conversions",0)==1,"Blue retains measured compatible gold geometry and one owner Y conversion")
 blue_ready=errors==0;return {"preserved_gold":preserved,"blue_candidate_bounds":var_to_str(proposed.get_aabb()),"private_apply":false}
func walk_pilot_road():
 await super.walk_pilot_road()
 if not blue_ready:return
 collect_camera_canopies(1233286);var center=Vector2(target_bounds.get_center().x,target_bounds.get_center().z)/game.model.falan_scale
 for i in 2:
  var view=await camera_view(43500,Vector2i(119,109)if i==0 else Vector2i(131,109),center,target_bounds.get_center().y,true,target_bounds)
  observations.append({"blue_review_eye":i,"camera_search_result":view,"scope":"Original reachable gameplay eye, aimed at the complete cottage; no collision exclusion or source geometry change."})
  check(not view.is_empty()and view.clear and view.framed and view.distance_ok,"Blue paired camera is reachable, clear and at ordinary distance"+str(i))
  if view.is_empty()or not view.clear or not view.framed or not view.distance_ok:return
  view["camera"]=game.camera_rig.camera.global_transform;views.append(view)
 for i in views.size():
  await position_at(views[i].at);game.camera_rig.camera.global_transform=views[i].camera;game.camera_rig.camera.reset_physics_interpolation();await capture("before-"+str(i),43500,views[i].cell,"Unchanged canonical blue source; frozen before camera")
 if views.size()==2:
  var origin=target_bounds.get_center();var a=(views[0].camera.origin-origin).normalized();var b=(views[1].camera.origin-origin).normalized();check(a.dot(b)<.9848,"Blue second reachable eye differs by at least10degrees")
  if a.dot(b)>=.9848:return
 var result=Assembly.apply(game.world.map_features,Maps.state(43500,game.model.seed_value));check(not result.has("error"),"Blue compound replaces exact BG triangles and only its original roof")
 observations.append(result)
 if result.has("error"):return
 for i in views.size():
  await position_at(views[i].at);game.camera_rig.camera.global_transform=views[i].camera;game.camera_rig.camera.reset_physics_interpolation();await capture("after-"+str(i),43500,views[i].cell,"Private complete blue compound; same before camera")
