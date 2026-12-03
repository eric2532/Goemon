extends "res://tests/forest-shrine/east_embedded_wall_profile_review.gd"
## Isolate the accepted emblem from the remaining private wall forms.
const OUT54="res://build/Other Files/Asset Toolkit/East Gate Region/Mouse Room Piers/Carved 54 Five Maps 2026-12-02/"
func review_path()->String:return OUT54+(""if view_phase.is_empty()else view_phase+"/")
func source_census_path()->String:return OUT54+"native-placements.json"
func site_owned(_source:int,serial:int)->bool:return serial==1230054
func candidate_ids()->Array:return [1230054]
func comparison_sites()->Array:
 return [[33600,1230054,Vector2i(46,27),"ruins-floor1-emblem",Vector2i(44,27),Vector2i(44,29)],[33601,1230054,Vector2i(28,27),"ruins-basement1-emblem",Vector2i(26,27),Vector2i(26,29)],[33604,1230054,Vector2i(26,34),"ruins-basement4-emblem",Vector2i(24,34),Vector2i(25,36)],[33608,1230054,Vector2i(89,54),"ruins-lowest-emblem",Vector2i(87,54),Vector2i(90,54)],[35003,1230054,Vector2i(29,12),"ancient-laboratory-entry-emblem",Vector2i(27,12),Vector2i(28,14)]]
func fixture_source_paths()->Array:
 return super.fixture_source_paths()+["tests/forest-shrine/east_embedded_wall_profile_review.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib","scripts/forest/crowd/army_runtime.gd","scripts/forest/crowd/army_kit_data.gd","scripts/forest/forest_enemy_roles.gd","scripts/forest/crowd/east_region_sprites.gd","scripts/forest/crowd/falan_frontier_sprites.gd","assets/characters/crossgate/east_region/motions.json","assets/characters/crossgate/falan_encounters/motions.json"]
func fixture_scope()->String:return "All119original1230054placements in five source maps. Matched canonical Before/private54-only After and second reachable cameras per map; other carved forms retain canonical owners. Native DLL, kit serializer, bank sources, layout/walk/links and complete Native payload are pinned. Source-guided geometry and higher-resolution front paint are inferred; original art stays preserved. No Main hook or whole-map/whole-region completion."
