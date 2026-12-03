extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Variants=preload("res://scripts/forest/forest_east_hedge_variants.gd")
const VARIANT_BASE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/Remaining Variants/"
func family_root()->String:return VARIANT_BASE+"Region/"
func census_file()->String:return VARIANT_BASE+"region-placement-census.json"
func sites_file()->String:return VARIANT_BASE+"region-review-sites.json"
func appearance_ids()->Array:return Variants.IDS
func prepared_mesh(serial:int,g:Dictionary)->Mesh:return Variants.mesh(serial,g)
func deterministic_review()->bool:return true
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_east_hedge_variants.gd","tools/prepare_east_hedge_variants.gd","tools/prepare_east_hedge_variants.py",Variants.ROOT+"data.json"]
 for serial in Variants.IDS:paths.append(Variants.ROOT+str(serial)+".res")
 return paths
