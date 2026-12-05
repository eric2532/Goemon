extends "res://tests/forest-shrine/east_regional_arch_gates_review.gd"
## Literal prior active-geometry cameras for every new map containing the arch halves.
func family_root()->String:return ARCH_REGION+"Crown Repair/"
func census_file()->String:return family_root()+"review-census.json"
func sites_file()->String:return family_root()+"region-review-sites.json"
func family_source_paths()->Array:return super.family_source_paths()+["tests/forest-shrine/east_regional_arch_gates_review.gd","tests/forest-shrine/east_minokia_arch_crown_contract.gd"]
