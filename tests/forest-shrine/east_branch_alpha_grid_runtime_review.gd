extends "res://tests/forest-shrine/east_10074_forest_runtime_review.gd"
## One normal populated scene: accepted art, old10074reference, private alpha-grid, restored art.
const Grid=preload("res://tests/forest-shrine/east_branch_transparent_grid_candidate.gd")
func review_path()->String:return Grid.ROOT+"Actual Full Population/"
func review_source_paths()->Array:
 return super.review_source_paths()+["tests/forest-shrine/east_branch_alpha_grid_runtime_review.gd","tests/forest-shrine/east_branch_transparent_grid_candidate.gd",Grid.ROOT+"study.json","tools/study_east_branch_alpha_grid.py"]
func measure_old10074_reference(angle:int,stand:Vector2i,density:Dictionary):
 await super.measure_old10074_reference(angle,stand,density)
 await alpha_trial(angle,stand,density,true)
func measure_forest(angle:int,stand:Vector2i,density:Dictionary,art_phase:String="canonical"):
 await super.measure_forest(angle,stand,density,art_phase)
 if angle==1 and art_phase=="canonical":await alpha_trial(angle,stand,density,false)
func alpha_trial(angle:int,stand:Vector2i,density:Dictionary,measure:bool):
 await alpha_capture("alpha-grid-"+str(angle)+"-before",stand,"Accepted production art before private transparent-grid trial")
 var originals=[];var fog_before=game.world.fog_materials.duplicate();var owned_count=game.world.map_features.get_meta("recovered_canopy_owned_meshes",0)
 var nav=var_to_bytes(game.army_runtime.navigation_data(game.model,true));var links=var_to_bytes(game.model.get_meta("falan_links",[]));var obstacles=var_to_bytes(game.model.scenery_obstacles);var count_=0
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",-1))
  if not Grid.data().treesea_active_counts.has(str(serial)):continue
  originals.append([node,node.multimesh,node.multimesh.get_aabb()]);count_+=node.multimesh.instance_count
  var private_multimesh:MultiMesh=node.multimesh.duplicate();private_multimesh.mesh=Grid.mesh(serial,node.multimesh.mesh);node.multimesh=private_multimesh
 check(count_==965,"Private alpha-grid trial keeps all965original tree instances")
 preload("res://scripts/forest/forest_wind_meadow_art.gd").register_recovered_canopies(game.world,game.world.map_features)
 await alpha_capture("alpha-grid-"+str(angle)+"-after",stand,"Same actual camera and full source population; private alpha-empty fine-grid omission only")
 var bounds_ok=true;var bounds=[]
 for original in originals:
  var node:MultiMeshInstance3D=original[0];var effective=node.multimesh.get_aabb();var physical=node.multimesh.mesh.get_aabb();var submitted=AABB();var first=true
  for i in node.multimesh.instance_count:
   var posed=node.multimesh.get_instance_transform(i)*physical
   submitted=posed if first else submitted.merge(posed);first=false
  var encloses=effective.grow(.0001).encloses(submitted);bounds_ok=bounds_ok and encloses
  bounds.append({"node":str(node.get_path()),"serial":node.get_meta("source_graphic"),"original":var_to_str(original[2]),"private_effective":var_to_str(effective),"retained_physical":var_to_str(submitted),"encloses_retained_geometry":encloses,"original_effective_bound_retained":effective==original[2]})
 check(bounds_ok,"Actual Metal MultiMesh bounds enclose all retained source tree geometry "+str(angle))
 observations.append({"private_alpha_effective_bounds":bounds,"angle":angle,"backend":DisplayServer.get_name()})
 if measure:await measure_forest(angle,stand,density,"private-transparent-grid")
 check(nav==var_to_bytes(game.army_runtime.navigation_data(game.model,true))and links==var_to_bytes(game.model.get_meta("falan_links",[]))and obstacles==var_to_bytes(game.model.scenery_obstacles),"Private alpha-grid trial preserves exact Native navigation/travel/collision")
 for row in originals:row[0].multimesh=row[1]
 game.world.fog_materials=fog_before;game.world.map_features.set_meta("recovered_canopy_owned_meshes",owned_count)
 check(originals.all(func(row):return row[0].multimesh==row[1]),"Private grid restores every accepted original MultiMesh")
 if measure:await measure_forest(angle,stand,density,"canonical-restored-pair")
 observations.append({"private_alpha_grid":{"original_tree_instances":count_,"rule":Grid.RULE,"original_geometry_restored":true,"source_hashes":Grid.data().source_hashes,"scope":"Private mesh-only experiment. Exact source pixels/UVs/bounds are covered separately; screenshots and performance require visual and focus review. No live owner activation."}})
func alpha_capture(label:String,stand:Vector2i,method:String):
 game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();game.ui.hide();game.set_process(false);root.grab_focus()
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(review_path()+label+".png")==OK,"Rendered private alpha comparison "+label)
 captures.append({"name":label,"source":11032,"cell":[stand.x,stand.y],"method":method,"camera":var_to_str(game.camera_rig.camera.global_transform),"projection":game.camera_rig.camera.projection})
 game.set_process(true);game.ui.show()
