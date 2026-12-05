# Regional timber placement contract

The original data.json contains the placement manifest for the three authoritative minokia_timber masters (11079 arched leaf,11147 three-log screen,11148 four-log corner). No duplicate mesh source is created. tools/prepare_east_regional_timber.py builds data.json from the existing reconciled Regional Rollout census; --check verifies it without writing.

scripts/forest/forest_east_regional_timber.gd validates original map size, raw/walk hashes and exact PG1cell/graphic tuples once per map. OriginalMaps group43 uses its cached cell ownership and delegates mesh loading to forest_east_minokia_timber.gd. It contains351placements on33source maps. Source59001uses runtime1059001. Source100and Survival are outside this owner. No collider, route, NPC, encounter or source art changes.

Review: build/Other Files/Asset Toolkit/East Gate Region/Minokia Timber/Regional Rollout/publication.json and REVIEW.md. Before700/0, default766/0,60literal camera/cell matches,30normal crossings,33equal complete gameplay payloads. All saved masters/anchors verified. Three maps33298/45013/46005have ownership-only evidence and need reachable review stands.33500gate remains partly occluded. Supplemental and Better Sites views reconstruct the verified old renderer in their reference test scenes; current production assets remain active.

One Metal fence timeout occurred during the original43000sweep; fresh41/0and later63/0processes were clean after an unchanged-geometry ground cache refresh. This is not a performance qualification. Native paint, inferred backs/stone, opposite gate leaves, adjacent tall walls and whole-map finishing remain open. Keep the historical pilot publication pins; use the regional publication for current ownership.

A later Main addition owns only source43600/11145stockades through group44. Its fresh17/0review preserves the earlier11147x2/11148x4masters/counts. Regional publication retains historical full-sweep pins and links the later bounded validation; it does not claim the766-check sweep was rerun on that later Main.

## Native11080 counterpart follow-up

The later gate_11080.json is generated/checked by tools/prepare_east_gate_11080_placements.py
from the existing frozen source census. It verifies exact tuple/raw/walk/frame at
33000/33298(647,360) and33500(33,103). Existing group43 delegates these three tuples
to native_gate_11080. Total group43 is now354placements on the same33maps; original
data.json351placements and all three original saved masters remain byte-identical.
Fresh regional before34/0/current40/0retain four literal pairs/two normal roads;
33298remains ownership-only. See Regional Arch Gates/Legacy Gate Pair/. This does
not rerun or replace historical766-check evidence.
