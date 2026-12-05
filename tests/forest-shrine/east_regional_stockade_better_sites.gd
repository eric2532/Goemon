extends "res://tests/forest-shrine/east_regional_stockade_supplemental.gd"
func family_root()->String:return STOCKADE_REGION+"Better Sites/"
func sites_file()->String:return STOCKADE_REGION+"Better Sites/region-review-sites.json"
func census_file()->String:return STOCKADE_REGION+"Better Sites/review-census.json"
func family_source_paths()->Array:return super.family_source_paths()+["tests/forest-shrine/east_regional_stockade_better_sites.gd"]
