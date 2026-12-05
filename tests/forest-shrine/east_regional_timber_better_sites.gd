extends "res://tests/forest-shrine/east_regional_timber_supplemental.gd"
func family_root()->String:return TIMBER_REGION+"Better Sites/"
func sites_file()->String:return TIMBER_REGION+"Better Sites/region-review-sites.json"
func family_source_paths()->Array:return super.family_source_paths()+["tests/forest-shrine/east_regional_timber_supplemental.gd"]
