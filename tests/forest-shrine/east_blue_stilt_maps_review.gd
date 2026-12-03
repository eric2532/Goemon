extends "res://tests/forest-shrine/east_stilt_gold_canonical_review.gd"
## Proper current-map blue baseline; gold remains active and no blue scene swap occurs.
const Blue=preload("res://tests/forest-shrine/east_blue_stilt_candidate.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Blue Actual Baseline/"
func sites()->Array:return [[43500,1233286,Vector2i(125,101),"minokia-blue-baseline",Vector2i(131,102),Vector2i(119,109)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial==1233286
func site_mesh(_source:int,serial:int,_graphic:Dictionary)->Mesh:return Blue.mesh(serial)
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_stilt_gold_canonical_review.gd","tests/forest-shrine/east_blue_stilt_candidate.gd","tools/prepare_east_blue_stilt_compound.py",Blue.ROOT+"data.json",Blue.ROOT+"1233286-front.png",Blue.ROOT+"1233286-native.png",Blue.ROOT+"1233286-surfaces.png",Blue.ROOT+"atlas-0.png",Blue.ROOT+"inferred-water-atlas-0.png"]
func walk_pilot_road():
 var start=Maps.source_point(43500,Vector2i(119,109));var target=Maps.source_point(43500,Vector2i(119,106));await position_at(start)
 var direction=(target-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward");var frames=0
 for index in 360:
  await physics_frame;frames+=1
  if map_position().distance_to(target)<.6 or game.model.falan_floor!=43500:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500,"Ordinary blue-cottage road retains Minokia")
 check((map_position()-start).dot(direction)>7.5 and absf((map_position()-start).cross(direction))<.6,"Ordinary controls traverse the existing open road beside the blue cottage")
 observations.append({"normal_input_walk":true,"source_start":[119,109],"source_target":[119,106],"physics_frames":frames,"final_map_position":var_to_str(map_position()),"scope":"Existing town road only; no stair pocket or house-entry route is inferred."})
func fixture_scope()->String:return "Current canonical43500via proper EastRegion travel, recorded143,114seed and48actors. All4gold compounds remain active; blue1233286at125,101is unchanged source BG+PG. Private blue mesh bounds provide matching cameras only. Original Native/collision/links and ordinary existing119,109to119,106road preserved. No blue swap, Main edit or publication."

func capture(label:String,source:int,stand:Vector2i,method:String):
 if DisplayServer.get_name()=="headless":return
 game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();game.ui.hide();game.set_process(false);root.show();root.grab_focus()
 for index in 6:await process_frame
 # Existing Cape/Sokia fixtures use an explicit draw for native-window captures.
 # A missed frame_post_draw signal must not hold the shared script slot indefinitely.
 var drawn=[false];var fresh=func():drawn[0]=true
 RenderingServer.frame_post_draw.connect(fresh,CONNECT_ONE_SHOT)
 RenderingServer.force_draw(false)
 for index in 30:
  if drawn[0]:break
  await process_frame
 if RenderingServer.frame_post_draw.is_connected(fresh):RenderingServer.frame_post_draw.disconnect(fresh)
 check(drawn[0],"Explicit draw completes a fresh frame "+label)
 if not drawn[0]:
  game.set_process(true);game.ui.show();return
 var shot=root.get_texture().get_image()
 check(shot!=null and not shot.is_empty()and shot.save_png(review_path()+label+".png")==OK,"Rendered "+label)
 captures.append({"name":label,"source":source,"cell":[stand.x,stand.y],"method":method,"camera":var_to_str(game.camera_rig.camera.global_transform),"projection":game.camera_rig.camera.projection,"capture_strategy":"Connect-first force_draw(false) with bounded30frame freshness check; same actual gameplay scene/camera"})
 game.set_process(true);game.ui.show();print("EAST_BLUE_CAPTURE ",label)
