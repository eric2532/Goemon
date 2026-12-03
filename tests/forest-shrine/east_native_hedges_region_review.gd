extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Hedges=preload("res://scripts/forest/forest_east_native_hedges.gd")
const HEDGE_BASE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/"
func family_root()->String:return HEDGE_BASE+"Region/"
func census_file()->String:return HEDGE_BASE+"region-placement-census.json"
func sites_file()->String:return HEDGE_BASE+"region-review-sites.json"
func appearance_ids()->Array:return Hedges.IDS
func prepared_mesh(serial:int,g:Dictionary)->Mesh:return Hedges.mesh(serial,g)
func deterministic_review()->bool:return true
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_east_native_hedges.gd","tools/prepare_east_native_hedges.gd","tools/prepare_east_native_hedges.py",Hedges.ROOT+"data.json"]
 for serial in Hedges.IDS:paths.append(Hedges.ROOT+str(serial)+".res")
 return paths
