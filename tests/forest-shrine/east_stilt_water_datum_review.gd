extends "res://tests/forest-shrine/east_stilt_gold_canonical_review.gd"
const WaterDatum=preload("res://tests/forest-shrine/east_stilt_water_datum_candidate.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Pilot Private Water Datum/"
func sites()->Array:return [[43500,1233284,Vector2i(108,101),"minokia-pilot-water-datum",Vector2i(114,102),Vector2i(110,112)]]
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_stilt_gold_canonical_review.gd","tests/forest-shrine/east_stilt_water_datum_candidate.gd","tests/forest-shrine/east_stilt_bg_candidate.gd","scripts/forest/forest_painterly_surface.gdshader","scripts/forest/forest_painterly_environment.gd"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var gold=super.prepare_candidate(state);observations.append(gold)
 var candidate=WaterDatum.apply(game.world.map_features,state);check(not candidate.has("error"),"Private water diagnostic only raises the161exact native pilot water tuples")
 return candidate
func fixture_scope()->String:return "PRIVATE water-datum diagnosis on the canonical4gold-cottage map. Exactly161closed pure-water BGtuples inside source96..119/90..114move vertically+2.112m from -2.10to.012, matching mixed-water floor datum. Original UV/sourcealpha/textures/normals/indices and xzfootprints remain unchanged; no source/collision/Native/NPC/travel changes. Same pilot gameplay cells/pitches as the frozen canonical baseline. No Main/default publication."
