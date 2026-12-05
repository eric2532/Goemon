extends "res://tests/forest-shrine/east_minokia_vane_back_before.gd"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Reverse Metal/Canonical/"
func fixture_scope()->String:return "Default7Minokia metal ornaments with original reverse-face detail.10recorded reachable before eyes, including two clear10719views; original closed thin-metal geometry/two materials, source anchors/Native/collision/48NPC/travel and normal road retained. No private replacement or shared post-master edit."
func additional_source_paths()->Array:return super.additional_source_paths()+["tools/prepare_east_minokia_lamp.gd","tests/forest-shrine/east_minokia_vane_back_review.gd","build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Reverse Metal/preflight.json"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var preserved=super.prepare_candidate(state)
 for serial in Vanes.IDS:check(Vanes.mesh(serial,Maps.Art.data().graphics[str(serial)]).get_meta("minokia_vane_reverse_paint",false),"Default vane%d activates original metal detail on the reverse"%serial)
 return preserved
