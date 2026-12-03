extends "res://tests/forest-shrine/east_10074_region_review.gd"
## Focused replay after legacy East population/name and source100 arrival fixes.
func candidate_swap()->bool:return false
func review_path()->String:return Rounded.ROOT+"Context Fix Canonical/"
func sites()->Array:
 return super.sites().filter(func(row):return int(row[0])in[32286,32469])
func review_source_paths()->Array:
 return super.review_source_paths()+["tests/forest-shrine/east_10074_region_review.gd","tests/forest-shrine/east_10074_runtime_context_review.gd"]
