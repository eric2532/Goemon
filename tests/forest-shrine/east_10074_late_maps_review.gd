extends "res://tests/forest-shrine/east_10074_region_review.gd"
## Fresh process starts with43000, then rechecks the two late maps whose native DLL changed.
func candidate_swap()->bool:return false
func review_path()->String:return Rounded.ROOT+"Late Maps Fresh Canonical/"
func sites()->Array:
 return super.sites().filter(func(row):return int(row[0])in[43000,43900,47006])
func review_source_paths()->Array:
 return super.review_source_paths()+["tests/forest-shrine/east_10074_late_maps_review.gd","tests/forest-shrine/east_10074_region_review.gd"]
