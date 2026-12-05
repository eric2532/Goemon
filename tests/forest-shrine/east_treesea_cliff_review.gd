extends "res://tests/forest-shrine/east_10074_forest_runtime_review.gd"
## Matched real-map views; source trees, native encounters and routes stay intact.
const Cliff=preload("res://tests/forest-shrine/east_treesea_cliff_candidate.gd")
func review_path()->String:return Cliff.ROOT+"Actual/"
func review_source_paths()->Array:
 return super.review_source_paths()+["tests/forest-shrine/east_treesea_cliff_review.gd","tests/forest-shrine/east_treesea_cliff_candidate.gd","scripts/forest/forest_original_cliffs.gd","tools/prepare_east_treesea_cliffs.py",Cliff.ROOT+"data.json",Cliff.ROOT+"paint.png"]
func measure_forest(_angle:int,_stand:Vector2i,_density:Dictionary,_art_phase:String="canonical"):pass
func measure_old10074_reference(_angle:int,_stand:Vector2i,_density:Dictionary):pass
func prepare_cliff()->Dictionary:return Cliff.apply(game)
func capture(label:String,source:int,stand:Vector2i,method:String):
 var nav=var_to_bytes(game.army_runtime.navigation_data(game.model,true));var obstacles=var_to_bytes(game.model.scenery_obstacles);var links=var_to_bytes(game.model.get_meta("falan_links",[]));var seed_=game.model.seed_value
 if not await capture_frame(label+"-cliff-before",source,stand,method+"; current source137generic props"):return
 var before=render_counters();var replacement=prepare_cliff()
 for i in 12:await process_frame
 await capture_frame(label+"-cliff-after",source,stand,method+"; private connected native137cliff mass, same camera")
 var after=render_counters()
 check(nav==var_to_bytes(game.army_runtime.navigation_data(game.model,true)),"Connected cliff preview preserves complete Native navigation")
 check(obstacles==var_to_bytes(game.model.scenery_obstacles)and links==var_to_bytes(game.model.get_meta("falan_links",[]))and seed_==game.model.seed_value,"Connected cliff preview preserves original collision/travel/seed")
 check(game.model.enemies.size()==240 and game.army_runtime.handles.size()==240,"Connected cliff preview retains all240native enemies")
 check(replacement.placements==30321 and replacement.mass_chunks<replacement.original_batches,"All30321closed cliff anchors reuse fewer connected batches")
 observations.append({"private_cliff_mass":{"source":source,"stand":[stand.x,stand.y],"placements":replacement.placements,"original_batches":replacement.original_batches,"mass_chunks":replacement.mass_chunks,"triangles":replacement.triangles,"setup_ms":replacement.setup_ms,"render_before":before,"render_after":after,"scope":"Submitted render counters only; window focus/FPS not qualified. Native source layouts, original trees and normal240enemies preserved. Hidden cliff caps/backs are source-family reconstruction."}})
 Cliff.restore(replacement)
 check(nav==var_to_bytes(game.army_runtime.navigation_data(game.model,true)),"Private cliff preview restores original owner without navigation changes")
func capture_frame(label:String,source:int,stand:Vector2i,method:String)->bool:
 if DisplayServer.get_name()=="headless":return false
 game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();game.ui.hide();game.set_process(false)
 for i in 6:await process_frame
 # Same actual scene/camera; avoid waiting forever when the native window does not present.
 # https://docs.godotengine.org/en/4.6/classes/class_renderingserver.html#class-renderingserver-method-force-draw
 var drawn=[false];var fresh=func():drawn[0]=true
 RenderingServer.frame_post_draw.connect(fresh,CONNECT_ONE_SHOT);RenderingServer.force_draw(false)
 for i in 30:
  if drawn[0]:break
  await process_frame
 if RenderingServer.frame_post_draw.is_connected(fresh):RenderingServer.frame_post_draw.disconnect(fresh)
 check(drawn[0],"Explicit draw produces a fresh cliff review frame "+label)
 var saved=false
 if drawn[0]:
  var shot=root.get_texture().get_image();saved=shot!=null and not shot.is_empty()and shot.save_png(review_path()+label+".png")==OK
  check(saved,"Rendered "+label)
  if saved:captures.append({"name":label,"source":source,"cell":[stand.x,stand.y],"method":method,"camera":var_to_str(game.camera_rig.camera.global_transform),"projection":game.camera_rig.camera.projection,"capture_strategy":"Connect-first force_draw(false), bounded30frame freshness; no foreground performance qualification"})
 game.set_process(true);game.ui.show()
 return saved
func render_counters()->Dictionary:
 return {"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"foreground":DisplayServer.window_is_focused()}
