extends "res://tests/forest-shrine/east_red_stilt_entry_review.gd"
## Accepted main volume plus its source-local roof wing and matching rear paint.
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Red Wing Actual/"
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_red_stilt_entry_review.gd"]
func fixture_scope()->String:return "Actual43500private Red68,82wholecompound with original full body/roof/stairs/pilings retained and adjoining native131x119roof wing reconstructed. Only55exact BGtuples and96closed water datum cells plus onePGroof are assigned; southern50,176unchanged. Source-frontPNG/existinggeometry unchanged; Red-only rear palette/arcUV/native timber sample adjusted. Original Native/collision/48NPC/seed/walk/links retained; entry/return passed separately26/0. Gold untouched; no runtime hook."
func walk_pilot_road():
 if not ready:return
 var proof=Assembly.apply(game.world.map_features,source_state);observations.append(proof)
 check(not proof.has("error"),"Private complete red compound includes exact six-cell roof wing")
 if proof.has("error"):return
 check(Red.mesh().get_meta("red_roof_wing",false),"Source-local roof wing is present before its six structural BGtiles are removed")
 collect_camera_canopies(1233283)
 var first=await front_right_camera()
 check(not first.is_empty(),"Source-valid front-right eye frames the complete red compound")
 if not first.is_empty():await matched_capture("red-wing-front-right",first)
 var rear=await red_camera(1)
 check(not rear.is_empty(),"Second reachable eye shows the adjoining roof wing/rear depth")
 if not rear.is_empty():await matched_capture("red-wing-rear",rear)
 var start=Maps.point(43500,Vector2i(62,92));var target=Maps.point(43500,Vector2i(66,92));await position_at(start)
 var direction=(target-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for index in 360:
  await physics_frame
  if map_position().distance_to(target)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Original front town road remains traversable with the adjoining roof wing")
