extends "res://tests/forest-shrine/venoa_sea_approach_scenery_review.gd"
func run():
 OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Inner Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));root.size=Vector2i(1440,900)
 if OS.get_cmdline_user_args().has("--require-active"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Active Inner/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--ceiling-finish"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Active Ceiling/" if OS.get_cmdline_user_args().has("--require-active") else "res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Ceiling Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--full-rock"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Inner Full Rock Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--floor-finish"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Active Floor/" if OS.get_cmdline_user_args().has("--require-active") else "res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Floor Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--stair-finish"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Active Stair Material/" if OS.get_cmdline_user_args().has("--require-active") else "res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Stair Material Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--cliff-frame"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Active Cliff Frame/" if OS.get_cmdline_user_args().has("--require-active") else "res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Cliff Frame Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--cliff-backing"):
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Active Cliff Backing/" if OS.get_cmdline_user_args().has("--require-active") else "res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Cliff Backing Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-inner-sea-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var components=[]
 var routes=[[15003,Vector2(57,48),Vector2(-9,-3)],[15004,Vector2(27,-36),Vector2(-12,57)]]
 if OS.get_cmdline_user_args().has("--cliff-backing") or OS.get_cmdline_user_args().has("--cliff-frame") or OS.get_cmdline_user_args().has("--ceiling-finish") or OS.get_cmdline_user_args().has("--floor-finish") or OS.get_cmdline_user_args().has("--stair-finish"):routes.push_front([15005,Vector2(-15,-60),Vector2(9,27)])
 for route in routes:
  var id:int=route[0];var arrival:Vector2=route[1];var destination:Vector2=route[2]
  var layout=Tour.Indoor.layout(id);layout.seed=90824;Tour.travel(game,layout,{"arrival":arrival,"yaw":0.,"velocity":Vector3.ZERO})
  game.player.set_physics_process(true)
  for i in 12:await physics_frame
  game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting()
  check(game.model.falan_floor==id,"Direct original sea-cave floor loads "+str(id))
  var connected=floor_component(id,arrival);check(not connected.is_empty(),"Original arrival has a connected component "+str(id))
  if connected.is_empty():continue
  var target=arrival.move_toward(destination,24.);var sample:Vector2=connected[0]
  for p:Vector2 in connected:
   if p.distance_squared_to(target)<sample.distance_squared_to(target):sample=p
  components.append({"floor":id,"entry_component_cells":connected.size(),"arrival":var_to_str(arrival),"second":var_to_str(sample)})
  if OS.get_cmdline_user_args().has("--stair-finish"):
   var views=[]
   for step:Vector2 in [Vector2(0,3),Vector2(-3,0),Vector2(3,0),Vector2(0,-3)]:
    if connected.has(arrival+step):views.append(arrival+step)
   check(views.size()>=2,"Original stair has two source-open adjacent views "+str(id))
   for i in mini(2,views.size()):await capture_site("floor%d-angle%d"%[id,i+1],views[i],arrival,id)
  else:
   await capture_site("floor%d-entry"%id,arrival,sample,id)
   await capture_site("floor%d-corridor"%id,sample,destination,id)
  if OS.get_cmdline_user_args().has("--walk"):
   var walk_target=arrival
   for step:Vector2 in [Vector2(0,3),Vector2(3,0),Vector2(-3,0),Vector2(0,-3)]:
    if connected.has(arrival+step) and connected.has(arrival+step*2):walk_target=arrival+step*2;break
   check(walk_target!=arrival,"Original inner sea-floor arrival has a walking segment "+str(id))
   if walk_target!=arrival:
    game.player.position=game.model.world_point(arrival,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
    crossings.append({"floor":id,"forward":await walk_to_local(walk_target),"normal_stair_return":await walk_to_local(arrival,"south_lakes" if id==15005 else "interior",-1 if id==15005 else 15005 if id==15003 else 15003)})
   game.player.set_physics_process(false)
 var report={"checks":checks,"failures":failures,"sites":sites,"captures":frames,"components":components,"crossings":crossings,"scope":"Owned rock finish on original 15003/15004 source-connected entry and corridor viewpoints. Require-active checks the material from the live map owner. Geometry, collision, source artwork, NPCs, encounters and travel unchanged; complete scenery acceptance remains pending."}
 if OS.get_cmdline_user_args().has("--ceiling-finish"):report.scope="Temporary ceiling-material comparison on three original sea-cave floors. Native wall finish stays active; original ceiling mesh, relief, cutaway, height and collision unchanged. Existing stone texture replaces noisy full-archive ceiling paint. No production ceiling change."
 if OS.get_cmdline_user_args().has("--ceiling-finish") and OS.get_cmdline_user_args().has("--require-active"):report.scope="Active stone ceiling on three original sea-cave floors, compared to the original interior ceiling material at matched normal-camera/player transforms. Original roof geometry, relief, height, cutaway and collision stay unchanged; normal source exits/stair returns checked. Wall fallback-face improvements retained. Whole-map scenery still unfinished."
 if OS.get_cmdline_user_args().has("--full-rock"):report.scope="Temporary complete-volume stone finish against accepted fallback-only materials in15003/15004. Original meshes, silhouettes, source atlas files, placements, palette tint, NPCs, encounters, collision and navigation preserved. No production full-stone activation; scenery acceptance remains pending."
 if OS.get_cmdline_user_args().has("--floor-finish"):report.scope="Temporary floor-only matte stone comparison on15005/15003/15004. Original tile variation supplies broad wear; continuous native stone grain replaces noisy emission. Every floor UV/vertex, original pool mesh/material/coverage, source anchor and physical route retained. No production ground activation."
 if OS.get_cmdline_user_args().has("--floor-finish") and OS.get_cmdline_user_args().has("--require-active"):report.scope="Actual active matte blue stone floors on15005/15003/15004 versus native painted floor material, at literal camera/player matches. Current floor geometry/UVs and every pool material/vertex remain exact across the material comparison. Source-confirmed descending stair openings are separately verified; original physical plans and travel retained."
 if OS.get_cmdline_user_args().has("--stair-finish"):report.scope="Temporary stone tread/riser finish on all six original13268/13269stairs. Two shared materials reuse native grain in three dimensions, with lighter caps and darker sides. Existing boxes, source anchors, meshes/normals/UVs, pit bottoms, ramps, collision and transfers remain unchanged. No production stair-material activation."
 if OS.get_cmdline_user_args().has("--stair-finish") and OS.get_cmdline_user_args().has("--require-active"):report.scope="Actual active stone treads/risers on all six source stairs/70original surfaces. Before reconstructs native13268/13269triplanar art; exact current prepared materials render after. Original mesh arrays/transforms, dark pit materials and collision shapes remain exact. Whole-map scenery acceptance still pending."
 if OS.get_cmdline_user_args().has("--cliff-frame"):report.scope="Temporary native cliff Y-frame and source6.21m ceiling comparison on15005/15003/15004. XZ placements/mesh attributes, floors/pools, all other props and static collisions retained. No production activation or normal-input/FPS acceptance."
 if OS.get_cmdline_user_args().has("--cliff-frame") and OS.get_cmdline_user_args().has("--require-active"):report.scope="Active native cliff Y-frame and source6.21m ceiling on15005/15003/15004 at literal matched normal-camera/player transforms. Original XZ placements/mesh attributes, floors/pools, other props and static collisions retained; old city templates remain cached unchanged for other regions. Wall gaps/shore geometry remain unfinished. No normal-input/FPS or whole-map acceptance."
 if OS.get_cmdline_user_args().has("--cliff-backing"):report.scope="Temporary source-confirmed cliff interior joins on15005/15003/15004. Existing905native source profiles, all other geometry/roots/materials/visibility and static collision retained. Added backing only within original1x1rock cells, excluding every pool and walk cell, reusing existing continuous cliff kit/material. Hidden backs inferred from original shadow-only cliff graphics. No production activation or input/FPS/whole-map acceptance."
 if OS.get_cmdline_user_args().has("--cliff-backing") and OS.get_cmdline_user_args().has("--require-active"):report.scope="Active source-confirmed rock interior joins on15005/15003/15004, using the existing continuous cliff kit. Original905native profiles/roots/materials/visibility, floors/pools/stairs/props/NPC sprite sizes and static collisions exact. Added backing only inside original1x1rock cells, excluding every source pool and walk cell; source-shadow interiors infer unseen backs to existing ceiling. No input/FPS/whole-map acceptance."
 var file=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("VENOA_INNER_SEA_REVIEW checks=",checks," failures=",failures);quit(1 if failures else 0)
