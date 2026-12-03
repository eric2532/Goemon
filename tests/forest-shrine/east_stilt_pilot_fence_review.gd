extends "res://tests/forest-shrine/east_stilt_pilot_maps_review.gd"
const Fence=preload("res://tests/forest-shrine/east_stilt_fence_camera_candidate.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Pilot Private Fence Camera/"
func sites()->Array:return [[43500,1233284,SUBJECT,"minokia-pilot-fence-candidate",Vector2i(114,102),Vector2i(110,112)]]
func additional_source_paths()->Array:return ["tests/forest-shrine/east_stilt_fence_camera_candidate.gd","scripts/forest/forest_original_water_camera.gd","scripts/forest/forest_east_native_trees.gd"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var result=Fence.apply(game.world.map_features,43500,state);check(not result.has("error"),"Exact source fence receives the private measured camera split")
 game.camera_rig.water_camera.sync(null);game.camera_rig.water_camera.sync(game.world.map_features)
 return result
func fixture_scope()->String:return "Private source43500boundary711upper camera exclusion above measured fence top+.03m. All17original BG/PGfence tuples, full player-collision union, Native payload, walk/links/actors and existing road movement retained. Same reachable baseline normal stand114,102and corner110,112; current cottage/BG art unchanged. No Main/shared camera edit or runtime publication."
