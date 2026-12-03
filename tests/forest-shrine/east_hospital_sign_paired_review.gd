extends "res://tests/forest-shrine/east_bar_curb_paired_review.gd"
## Source-specific hospital contour; both images in each pair share the same camera.
func sign_serial()->int:return 1233167
func sign_cell()->Vector2i:return Vector2i(46,90)
func road_start()->Vector2i:return Vector2i(48,94)
func road_end()->Vector2i:return Vector2i(52,94)
func second_stand()->Vector2i:return Vector2i(41,94)
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Hospital Paired/"
func sites()->Array:return []
func additional_source_paths()->Array:return super.additional_source_paths()+["assets/maps/falan/east_region/native_signs/1233167-source.res","tools/prepare_east_bar_cpu_image.gd"]
func fixture_scope()->String:return "Private exact hospital1233167 at46,90 comparison only. Original map/walk, source anchor,48NPCs, Native collision and links retained; no Main hook or Survival edit. Both before/after cameras are identical and source-reachable."
func prepare_candidate(_state:Dictionary)->Dictionary:
 var g:Dictionary=Maps.Art.data().graphics[str(sign_serial())]
 bar_mesh=Maps.Forms.Details.sign_mesh(sign_serial(),g)
 check(bar_mesh!=null and bar_mesh.get_meta("native_bar_sign",0)==sign_serial(),"Hospital has its own native contour and four separate surfaces")
 if bar_mesh==null:return {"error":"No hospital candidate"}
 var image:Image=bar_mesh.get_meta("native_bar_source_image")
 var source=Image.load_from_file(ProjectSettings.globalize_path(Maps.Art.ROOT+Maps.Art.data().pages[int(g.page)]));source.convert(Image.FORMAT_RGBA8)
 check(image.get_data()==source.get_region(Rect2i(g.rect[0],g.rect[1],g.rect[2],g.rect[3])).get_data(),"Hospital contour consumes every exact original RGBA byte on CPU")
 var a:Array=bar_mesh.get_meta("native_bar_arrays");var uv_error=0.;var front_plane=true
 for i in a[0][Mesh.ARRAY_VERTEX].size():
  var p:Vector3=a[0][Mesh.ARRAY_VERTEX][i];var uv:Vector2=a[0][Mesh.ARRAY_TEX_UV][i]
  var expected=Vector2(-float(g.origin[0])+(p.x+p.z)*32./3.,-float(g.origin[1])+(p.z-p.x)*8.-p.y/.045)
  uv_error=maxf(uv_error,(uv*Vector2(source.get_size())-Vector2(g.rect[0],g.rect[1])).distance_to(expected));front_plane=front_plane and (absf(p.x+.06)<.000001 if sign_serial()==1233168 else absf(p.z-.06)<.000001)
 check(uv_error<.001 and front_plane,"Every hospital face UV matches the native crop on its12cm board")
 var at=Maps.point(43500,sign_cell());var gbox=Maps.Forms.mesh(sign_serial(),"prop",g,Maps.Art.solid_texture(int(g.page))).get_aabb()
 var local=bar_mesh.get_aabb().merge(gbox);local.position+=Vector3(at.x,0,at.y);target_bounds=AABB(local.position*game.model.falan_scale,local.size*game.model.falan_scale)
 candidates_ready=errors==0
 return {"hospital_source_cell":[46,90],"source_graphic":1233167,"source_rgba_sha256":g.rgba_sha256,"maximum_uv_error_pixels":uv_error,"candidate_bounds":var_to_str(bar_mesh.get_aabb())}
func walk_pilot_road():
 if not candidates_ready:return
 var start=Maps.point(43500,road_start());var goal=Maps.point(43500,road_end());await position_at(start)
 var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Normal input crosses the original hospital road")
 var center=Vector2(target_bounds.get_center().x,target_bounds.get_center().z)/game.model.falan_scale
 collect_camera_canopies(1233167)
 for i in 2:
  var view=await camera_view(43500,road_start()if i==0 else second_stand(),center,target_bounds.get_center().y,i==1,target_bounds)
  check(not view.is_empty()and view.clear,"Hospital view is legal, clear and fully framed"+str(i))
  if view.is_empty()or not view.clear:return
  view["camera"]=game.camera_rig.camera.global_transform
  views.append(view)
 for i in views.size():
  await position_at(views[i].at);game.camera_rig.camera.global_transform=views[i].camera;game.camera_rig.camera.reset_physics_interpolation()
  await capture("before-"+str(i),43500,views[i].cell,"Unchanged original hospital box; frozen paired camera")
 observations.append(replace_exact(sign_serial(),sign_cell(),bar_mesh))
 for i in views.size():
  await position_at(views[i].at);game.camera_rig.camera.global_transform=views[i].camera;game.camera_rig.camera.reset_physics_interpolation()
  await capture("after-"+str(i),43500,views[i].cell,"Private source-specific hospital sign; exact same before camera")
