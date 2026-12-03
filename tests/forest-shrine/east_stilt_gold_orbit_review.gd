extends "res://tests/forest-shrine/east_stilt_gold_canonical_review.gd"
## A permitted higher gameplay orbit for the two normal-view fence-proxy limits.
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Gold Canonical Higher Orbit/"
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_stilt_gold_canonical_review.gd"]
func ordinary_pitch()->float:return .65
func sites()->Array:return [
 [43500,1233284,Vector2i(125,124),"minokia-gold-125124-orbit",Vector2i(131,125),Vector2i(119,132)],
 [43500,1233284,Vector2i(68,143),"minokia-gold-68143-orbit",Vector2i(74,144),Vector2i(62,151)]]
func fixture_scope()->String:return super.fixture_scope()+" Focused additional views use allowed0.65gameplay orbit pitch; the original0.32normal-view proxy/distance failures remain historical and unresolved. No runtime camera or source change is made."
