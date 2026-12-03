# Original10464 ivy-covered masonry column

Editable preparation: `tools/prepare_east_native_topiary.py` and
`tools/prepare_east_native_topiary.gd`. The original56×96RGBA image is preserved,
with origin(-28,-73), footprint1×1 and hash
`9f6546b5aeb0a55b2846f1781046f44b9bc274f9333c6bdea38018181a4d8d37`.

Enlarged native pixels show a broad leafy top, narrow ivy-covered column,
a visible brick plinth and pale stone rim. Earlier handoff prose incorrectly
called it a tree with roots/three tiers. The first prepared pine-wood version was
rejected and retained in Historical Incorrect Wood; do not restore it.

The resource reuses the existing closed moulding profiles from
`forest_east_fallback_families.gd`, source-specific native base paint, shared
stone/brick shading and two complete960-leaf clouds from
`assets/models/environments/wind_meadow/leafy_shrub.glb`. The leafy column uses
the dense softened leaf distribution already used by the native hedges. There
is no tree billboard, solid green core, exposed wood, invented root system or
new simulation/navigation owner. Plants and masonry remain distinct surfaces.

Native crown spans are preserved. The column extends inside the observed
umbrella silhouette, avoiding the false gap caused by disjoint image strips.
Hidden masonry depth, rear palette and the inferred base centre(28,85) remain
interpretations of the single original view. A0.84m brick body projects its front
corner about6.72pixelsforward to the observed lower base. Do not describe this
registration as separately surveyed ground coordinates. Original map cells,
footprints, transforms and gameplay collision remain owned by OriginalMaps.

Rebuild references/census with Python, then run the Godot preparer through
`Play Goemon.command --headless --script res://tools/prepare_east_native_topiary.gd`.
Use the same command with `-- --check` to verify saved arrays and source inputs.
Do not edit the generated `.res` directly. It has4026triangles, five surfaces and
1920individual leaf quads, loaded once and shared across eight original placements
on33500/46010/51002 through existing map batches. No per-frame construction.

Matched actual-map review is `tests/forest-shrine/east_native_topiary_review.gd`.
Evidence and view limits are in
`build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Tiered Topiary/`.
Whole-map scenery and foreground forest performance remain separate requirements.
