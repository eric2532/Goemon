extends "res://tests/forest-shrine/east_stilt_gold_canonical_review.gd"
const Pool=preload("res://scripts/forest/forest_east_minokia_pool_water.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Pilot Water Canonical/"
func sites()->Array:return [[43500,1233284,Vector2i(108,101),"minokia-pilot-water-canonical",Vector2i(114,102),Vector2i(110,112)]]
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_stilt_gold_canonical_review.gd","scripts/forest/forest_east_minokia_pool_water.gd",Pool.CONTRACT,"tools/prepare_east_minokia_pool_water.py","scripts/forest/forest_painterly_surface.gdshader","scripts/forest/forest_painterly_environment.gd"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var gold=super.prepare_candidate(state);observations.append(gold);var proof:Dictionary=game.world.map_features.get_meta("minokia_pilot_water_datum",{})
 check(proof.get("pure_water_cells",0)==161 and proof.get("original_floor_triangles",0)==322 and proof.get("same_source_uv_rgba_xz",false)and proof.get("no_gpu_readback",false),"Canonical owner applies only the161exact pilot-water tuples without source-art or footprint change")
 check(is_equal_approx(proof.get("vertical_translation",0.),2.112)and not proof.get("movement_or_native_changes",true),"Canonical water datum retains collision and Native ownership")
 return {"canonical_pilot_water":proof,"private_scene_swap":false}
func fixture_scope()->String:return "CANONICAL161closed native pilot-water tuple datum on current43500. Existing stilt owner skips only these original floor tuples and batches their immutable source CPU arrays with originalUVs/normals/sourceRGBA/XZ, onlyy+2.112m to.012. No scene swap/readback/Main edit, source layout, collision, Native, NPC, travel or Survival change. Same pilot cells/orbits as the frozen canonical before. Other pools/bridges/decks remain unchanged pending individual contracts."
