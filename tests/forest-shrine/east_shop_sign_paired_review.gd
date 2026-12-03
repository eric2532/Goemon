extends "res://tests/forest-shrine/east_hospital_sign_paired_review.gd"
func sign_serial()->int:return 1233168
func sign_cell()->Vector2i:return Vector2i(44,144)
func road_start()->Vector2i:return Vector2i(46,148)
func road_end()->Vector2i:return Vector2i(50,148)
func second_stand()->Vector2i:return Vector2i(39,148)
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/SHOP Paired/"
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_hospital_sign_paired_review.gd","assets/maps/falan/east_region/native_signs/1233168-source.res"]
func fixture_scope()->String:return "Private exact SHOP1233168 at44,144 comparison only; its own native source painting and mirrored pole orientation. Original walk, source anchor,48NPCs, Native collision and links retained. No Main hook or Survival change; paired before/after cameras are identical."
