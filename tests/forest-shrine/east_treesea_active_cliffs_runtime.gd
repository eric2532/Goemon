extends "res://tests/forest-shrine/east_10074_forest_runtime_review.gd"
## Current default cliffs and full native population; no private prior-art swap.
func review_path()->String:return Rounded.ROOT+"TreeSea Active Cliffs2026-12-03/"
func review_source_paths()->Array:
 var paths=super.review_source_paths()+["tests/forest-shrine/east_treesea_active_cliffs_runtime.gd","scripts/forest/forest_east_treesea_cliffs.gd","scripts/forest/forest_original_cliffs.gd","assets/maps/falan/east_region/treesea_cliffs/data.json","assets/maps/falan/east_region/treesea_cliffs/bake.json"]
 for source in range(11032,11038):paths.append("assets/maps/falan/east_region/treesea_cliffs/"+str(source)+".scn")
 return paths
func measure_old10074_reference(_angle:int,_stand:Vector2i,_density:Dictionary):pass
func tree_density(id:int)->Dictionary:
 var result=super.tree_density(id);var scene=game.world.map_features.find_child("TreeSeaNativeCliffs",true,false)
 check(scene!=null and scene.get_meta("treesea_native_cliffs",0)==11032 and scene.get_meta("recovered_cliff_cells").size()==30321,"Dense forest sample uses the default30321cell cliff mass")
 return result
