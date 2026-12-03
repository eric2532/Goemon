# 法蘭城遺跡 route art

Active only on source map59510. The original MAP, CUT, atlases, ground tiles,
collision, NPCs, encounters and crossings remain owned by the existing loader.

Entrance graphic300972/group175 reunites its foreground silhouette with the
lower cylinder painted into BG. Its measured native deck ellipse supplies the
round footprint. The lower visible masonry and openings retain original pixels;
the inset deck, connected parapet and hidden continuation use simple geometry
and original stone samples. Hidden depth and rear paint are inferred. The lamp
crest retains its source drawing. The adjacent original wall fragment remains.

The central blue rotunda/group152 uses its original roof on an oblate curved
surface and its lower original façade on a curved shell. Its rear is incomplete.
The other recovered architectural faces keep their original placement and paint,
with narrow edges. Original paving/pier fragments stay on the ground instead of
standing as tall slabs. This is a focused hybrid pass, not a complete3D map rebuild.

Editable measurements and preparation: `tools/prepare_falan_ruins_hybrid.py`.
Runtime: `scripts/forest/forest_falan_ruins_hybrid.gd`, called by the existing
Elsa scenery owner during setup. Meshes/materials are cached; combat and movement
perform no preparation, asset loads or scene scans for this art.

Rebuild with `python3 tools/prepare_falan_ruins_hybrid.py`. Preserve the original
props atlases and source archive. No optimized mesh route or army bake changes.

Review through `/Users/eric/Desktop/Play Goemon.command --script
res://tests/forest-shrine/falan_ruins_review.gd -- --delivery`; `--before` restores
original art inside the fixture only. Add `--crossings` for the existing ordinary
entrance/exit checks once after the visual candidate is final. The independent
`falan_ruins_asset_review.gd` records the source camera, normal yaw and second yaw.
Pixel/projection preservation: `test_falan_ruins_hybrid.py`.

Evidence: `build/Other Files/Asset Toolkit/Falan Ruins/Hybrid/` and `before/`.
Remaining work includes thin broken façades, the broken/skeletal rotundas,
original foliage cards, far-side masonry continuation and flat painted cliffs.
The wider Explore/map audit remains paused. No app export is part of this pass.
