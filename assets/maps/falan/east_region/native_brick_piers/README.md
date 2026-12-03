# Native10463 plain brick pier

Authoritative preparation: `tools/prepare_east_native_brick_piers.py` and
`tools/prepare_east_native_brick_piers.gd`. Original40×119RGBA, origin(-20,-101),
footprint1×1 and hash
`1f9a8b34c2b2b2631da13f985264a7a22a9431734722be39b35124b18a1db32e`
remain unchanged.

The native cap diamond corners(20,0)/(0,15)/(20,30)/(40,15) constrain the square
width1.875m and height3.87m in the existing original-map projection. The generic
pillar had a2.7mcap and an exaggerated T silhouette. The replacement preserves
the original height, anchor and walk ownership, with a narrower1.5mbrick shaft,
wider brick foot and separate closed pale stone cap. The observed source front
and cap painting remain exact; hidden rear brick color/courses and6cmcap depth
are inferred. Do not call the unseen sides independently verified original art.

Reuse: existing `forest_east_fallback_families.profile`, coastal native projection,
and shared stone shader. The rear material is an owned duplicate with0.42×0.135m
brick courses; the default3.3×1.65mcastle blocks were rejected in private review.
Other assets' materials remain unchanged. One118-triangle/three-surface immutable
resource is shared by106original placements across9audited map contexts. No
per-frame construction, new renderer, navigation owner or simulation.

Rebuild references/census with the Python tool, then prepare through the desktop
launcher using `--headless --script res://tools/prepare_east_native_brick_piers.gd`.
Use `-- --check` to reproduce saved arrays and input hashes. Never edit generated
`.res` files. The preparer checks both closed physical solids and native cap
corner projection separately; the thin native paint overlay is not mistaken for
an open physical back. Painted top has3mmclearance above the closed stone core.

Actual-map evidence: `tests/forest-shrine/east_native_brick_piers_review.gd` and
`build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Brick Piers/`.
33298/46005have ownership-only checks from previously recorded entrances; their
piers lack current planned nearby arrival-connected views. Do not invent a
landing or move scenery to manufacture visual evidence. Broader scene quality,
remaining visual limits and forest foreground performance remain separate work.
