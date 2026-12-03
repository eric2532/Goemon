extends "res://tests/forest-shrine/east_minokia_stable_stalls_wide.gd"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/Current Screenshot Recheck/"
func fixture_scope()->String:return "Fresh current-source replay for the user's malformed stable screenshot. Default active assets; no private swap. Existing six reachable camera poses and normal road preserved. Roof finish and hidden horse anatomy remain unfinished."
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_minokia_stable_current_screenshot.gd"]
