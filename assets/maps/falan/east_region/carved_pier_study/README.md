# Private carved-pier surface study

`inferred-masonry-albedo-v1.png` is a built-in image_gen material draft for unseen pier faces, not recovered Cross Gate art. The prompt and byte provenance are adjacent. It was prepared as a private candidate; `publication.json` records the later bounded canonical acceptance for appearance1230051, and `publication-1230054.json` records the subsequent embedded emblem. Preserve the generated original; any revision gets a sibling filename.

Original1230051front pixels, footprint, map placements, collision/navigation and quest behavior remain source-owned. Use an independent material at a fixed measured pitch for hidden surfaces, never stretch the complete front drawing around the model. This bitmap alone does not prove seamlessness, material scale, depth, silhouette or gameplay-camera quality.

The authoritative procedural source is `scripts/forest/forest_east_carved_pier_study.gd`; it may reuse the existing closed moulding/profile pieces. The attached-rock trials are rejected and archived under `build/Other Files/Asset Toolkit/East Gate Region/Mouse Room Piers/`. No shared stone shader changes are needed. Future whole-family publication requires the full source census and actual room/camera/native checks.

Appearance1230051 now uses dispatch group24 for178 original placements in ten fixed maps. Canonical review passes44 checks with all six33608 instances and both reachable camera views; the independent native-axis image is diagnostic only. The later bounded source54publication is described below; the remaining variants and surrounding room art remain unfinished. Original51paint is retained at its native resolution.

Prepare the lossless inferred CPU Image with `Play Goemon.command --headless --script res://tools/prepare_east_carved_pier_masonry.gd`; add `-- --check` to verify it. The original atlas CPU page uses `tools/prepare_sokia_server_cpu_pages.gd` with pages=east/atlas-13.png and output=east/carved-cpu-pages. Runtime loads prepared resources at first appearance setup, shares one mesh/material, and never reads a raw PNG for relief. The shared stone shader is unchanged.

The embedded variants use `forest_east_embedded_carved_piers.gd`.
Their measured profile rows come from `tools/fit_east_carved_pier_profiles.py`
and `inferred-profiles.json`; the fitter and mesh retain the same straight
infill corners for each original variant. This reconstructs unseen depth from
native alpha contours, not recovered 3D geometry. The published1230051 master
does not use those candidate rows. `east_embedded_wall_profile_review.gd`
separates an unswapped canonical `--before` view from the private candidate.
Appearance 1230054 is now published only on the original East fixed-map PG1
placements through group 25. `publication-1230054.json` records its 119 placements:
6 on 33600, 14 on 33601, 39 on 33604, 6 on 33608 and 54 on 35003. The other
three variants remain private. The published 1230051 master is unchanged.

The 54 body follows its native curved outline while preserving the straight
embedded infill. Its visible double arches and curved ornament reuse the
existing `inferred-1230054-front-v1.png` proposal, now accepted as a bounded
improvement at gameplay scale. This is interpreted higher-resolution paint,
not recovered native detail or verified writing; the original source pixels
remain intact. Hidden sides use separate masonry at the existing fixed pitch,
rather than wrapping the front over the back. One immutable mesh has 16,166
vertices, 6,072 triangles and two surfaces, shared by the original instances.
Preparation and resource loading happen once per appearance, outside combat.

Matched canonical-before/private-54-after review passes 281 checks across all
five maps; default canonical no-swap verification passes 170. Both have unchanged
pinned sources, including the Native library, kit serializer and bank sources,
with no ScriptErrors. All 15 canonical images were inspected. Normal views are
clear in all five maps; reachable second views are clear on 33600/33604/33608.
Original NPC wings and a name caption obscure the extra second views on
33601/35003, so those are not depth proof. Native-axis views are diagnostics.
Every whole map and the surrounding wall/floor/prop art remain unfinished.

Reproduce the current default through `Play Goemon.command --script
res://tests/forest-shrine/east_carved_54_default_review.gd`. Matched before/after
and canonical images/reports are under `East Gate Region/Mouse Room Piers/
Carved 54 Five Maps 2026-12-02/` in the Asset Toolkit folder. The earlier full
four-variant private swap is not published: its visually unfinished broad
rollout also showed poor frame samples. The 54-only canonical static samples
have p95 17.456–18.549 ms and maximum 47.022 ms at the existing approximately
60 Hz cap, during concurrent CPU asset auditing. These are bounded observations,
not a speedup or whole-game, forest, army or long-session performance claim.
