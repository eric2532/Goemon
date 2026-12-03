extends "res://tests/forest-shrine/east_blue_stilt_maps_review.gd"
const BlueAssembly=preload("res://tests/forest-shrine/east_blue_stilt_bg_candidate.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Blue Private Compound/"
func sites()->Array:return [[43500,1233286,Vector2i(125,101),"minokia-blue-compound",Vector2i(131,102),Vector2i(119,109)]]
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_blue_stilt_maps_review.gd","tests/forest-shrine/east_blue_stilt_bg_candidate.gd"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var gold=super.prepare_candidate(state);observations.append(gold)
 var blue=BlueAssembly.apply(game.world.map_features,state);check(not blue.has("error"),"Private blue pilot replaces only its exact BG triangles and original PG1roof");return blue
func fixture_scope()->String:return "PRIVATE blue125,101actual comparison, with published4gold cottages retained. Blue native source RGBA/PG1alpha and measured gold geometry are preserved; exact selected blue BG triangles use the separately reviewed alpha derivative and local hidden-water continuation. All other source BG/PG, collision, walk, actors, seed, Native data and links remain unchanged. No blue Main hook or new route."
