# Native Minokia curb paint

Explore map43500 uses these two shared UV derivatives through OriginalMaps
group27:282 original10627 placements and368 original10628 placements. Other
maps retain their existing owners. Court.parapet remains the authoritative
geometry; every vertex, normal, index and primitive slot is unchanged.

`tools/prepare_east_native_curbs.py` rectifies separate visible native coping
and complete wall samples from10628. The wall retains its pale carved middle
and lower brick band. The old projection folded the entire isometric drawing,
including raised rails/side/filled transparent pixels, across the top.
Regenerate derivatives with that tool and verify with `--check`.

`data.json` records the initial private preparation scope; current publication
is the43500-only branch in `forest_original_maps.gd`. The source native atlas,
raw map, walk bits and collision stay intact. The existing Court profile is
still an approximate reconstruction. This bounded UV repair does not accept
all village masonry or the whole map.

Source/geometry/actual comparison evidence is under
`build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/`.
