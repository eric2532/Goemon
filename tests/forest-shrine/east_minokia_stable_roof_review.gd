extends "res://tests/forest-shrine/east_minokia_stable_stalls_wide.gd"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Roof Finish/Canonical/"
func fixture_scope()->String:return "Default stable with source-matched reverse roof. Six literal source-connected before eyes; original road/Native/collision/48NPC/travel. No private replacement. Roof geometry/visible source paint unchanged; hidden slope continues original plank/straw treatment. Horse anatomy and surrounding scenery remain unfinished."
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_minokia_stable_roof_review.gd"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var preserved=super.prepare_candidate(state)
 check(Stable.mesh(Maps.Art.data().graphics["11082"]).get_meta("stable_reverse_roof_native",false),"Default stable uses native plank/straw paint on the reverse roof")
 return preserved
