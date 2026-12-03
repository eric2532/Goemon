extends "res://tests/forest-shrine/east_stilt_pilot_maps_review.gd"
## Actual published owner, with no private scene swap or camera patch.
const Gold=preload("res://scripts/forest/forest_east_stilt_backgrounds.gd")
const CameraOwner=preload("res://scripts/forest/forest_east_stilt_camera.gd")
const BEFORE="res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Pilot Private Fence Camera/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Gold Canonical/"
func additional_source_paths()->Array:return ["scripts/forest/forest_east_stilt_backgrounds.gd","scripts/forest/forest_east_stilt_camera.gd","scripts/forest/forest_east_native_trees.gd","scripts/forest/forest_world.gd","scripts/forest/forest_model.gd","scripts/forest/forest_falan_tour.gd","scripts/forest/forest_falan_interior.gd","tools/prepare_east_stilt_bg_pilot.py",Gold.ROOT+"gold-family.json",Gold.ROOT+"mask-source.json",Gold.ROOT+"atlas-0.png",Gold.ROOT+"gold-water-atlas-0.png",BEFORE]
func sites()->Array:return [
 [43500,1233284,Vector2i(108,101),"minokia-gold-pilot",Vector2i(114,102),Vector2i(110,112)],
 [43500,1233284,Vector2i(108,101),"minokia-gold-pilot-front",Vector2i(114,96),Vector2i(102,109)],
 [43500,1233284,Vector2i(125,124),"minokia-gold-125124",Vector2i(131,125),Vector2i(119,132)],
 [43500,1233284,Vector2i(68,143),"minokia-gold-68143",Vector2i(74,144),Vector2i(62,151)]]
func prepare_candidate(state:Dictionary)->Dictionary:
 var features=game.world.map_features;var proof:Dictionary=features.get_meta("minokia_gold_compounds",{});var fence:Dictionary=features.get_meta("minokia_low_fence_camera",{})
 check(proof.get("houses",0)==4 and proof.get("changed_bg_tuples",0)==168 and proof.get("original_floor_triangles",0)==336 and proof.get("no_gpu_readback",false),"Canonical owner activates all four exact gold compounds without uploaded-ground readback")
 check(fence.get("minokia_low_fence_camera",false)and fence.get("exact_tuple_count",0)==17 and is_equal_approx(fence.get("camera_split_height",0.),3.),"Canonical exact eastern fence camera split is active")
 var expected=[]
 for house:Dictionary in Gold.new(state).data.houses:expected.append(Maps.point(43500,Vector2i(house.cell[0],house.cell[1])))
 var observed=[]
 for batch:MultiMeshInstance3D in features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=1233284:continue
  check(batch.multimesh.mesh==Cottages.mesh(1233284),"Canonical gold batch shares the approved complete cottage mesh")
  for index in batch.multimesh.instance_count:
   var pose=batch.multimesh.get_instance_transform(index);check(pose.basis.is_equal_approx(Basis.IDENTITY),"Gold cottage keeps original scale and orientation")
   var at=pose.origin+batch.position;observed.append(Vector2(at.x,at.z))
 check(observed.size()==4 and expected.all(func(at):return observed.count(at)==1),"All four gold source anchors occur exactly once, including the disconnected southern original")
 var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BEFORE));var original:Dictionary=prior.observations.filter(func(item):return item.has("native_navigation_sha256"))[0]
 check(digest(var_to_bytes(Runtime.navigation_data(game.model)))==original.native_navigation_sha256 and digest(var_to_bytes(game.model.scenery_obstacles))==original.scenery_obstacles_sha256 and digest(var_to_bytes(Maps.links(43500,game.model.seed_value)))==original.links_sha256,"Published scenery retains the original complete Native navigation, collision obstacles and travel links against the matched before report")
 return {"canonical_gold_owner":proof,"canonical_low_fence_camera":fence,"gold_exact_anchor_count":observed.size(),"reachable_gold_house_count":3,"disconnected_southern_house_cell":[49,189],"southern_route_invented":false,"private_scene_swap":false}
func fixture_scope()->String:return "Canonical current43500 via proper EastRegion travel and original143,114seed. All4gold source anchors/168exactBGtuples use the approved production owner; no scene swap or private camera patch. Matched pilot normal/corner/front plus two reachable views of each other town-adjacent gold house. Southern49,189is verified in the active batch only; no route to it is invented. Other cottages and village surroundings remain unfinished. Rear joins/helmet depth and hidden native-water continuation are recorded inference."
