extends "res://tests/forest-shrine/east_stilt_pilot_fence_review.gd"
const Assembly=preload("res://tests/forest-shrine/east_stilt_bg_candidate.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Pilot Private Compound/"
func sites()->Array:return [[43500,1233284,SUBJECT,"minokia-pilot-compound",Vector2i(114,102),Vector2i(110,112)]]
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_stilt_pilot_fence_review.gd","tests/forest-shrine/east_stilt_bg_candidate.gd","tools/prepare_east_stilt_bg_pilot.py",Assembly.ROOT+"data.json",Assembly.ROOT+"mask-source.json",Assembly.ROOT+"atlas-0.png",Assembly.ROOT+"inferred-water-atlas-0.png","scripts/forest/forest_world.gd","scripts/forest/forest_model.gd","scripts/forest/forest_falan_interior.gd","scripts/forest/forest_falan_tour.gd"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var fence=super.prepare_candidate(state);observations.append(fence)
 var result=Assembly.apply(game.world.map_features,state);check(not result.has("error"),"Private pilot replaces only its exact BG triangles and original roof")
 return result
func fixture_scope()->String:return "PRIVATE actual43500pilot108,101: exact selected BG triangles use approved private alpha proposal on unchanged floor vertices; one PG1roof becomes the measured complete cottage. Other original art/placements/Native/collision/walk/actors/seed/links retained. Hidden native-water paint continuation and unseen cottage depth are explicit inference. Includes the exact private low-fence upper camera split. No Main/shared owner change or publication."
