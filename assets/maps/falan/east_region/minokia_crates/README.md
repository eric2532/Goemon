# Minokia shipping crates

Authoritative native crop and measurement recipe: `tools/prepare_east_minokia_crates.py`. Offline geometry/resource builder: `tools/prepare_east_minokia_crates.gd`. Runtime cache: `scripts/forest/forest_east_minokia_crates.gd`.

Only original PG1 11016 at (14,113), and 11018 at (18,112), (12,113), (13,113), (18,115) in source43500 are eligible. The original source/walk hashes and all five tuples are guarded. Native RGB, signed image origins, footprints and original cell transforms remain authoritative. No object moves to make a road wider. Collision, NPCs, routes and Survival retain their original owner.

Three visible ground corners and the vertical plank run determine each cuboid. Height is52source pixels for11016 and32for11018, in the existing0.045m/pixel map frame. The slightly uneven original corner vectors are retained. Reuse the original Tina crate plank/trim atlas, Source box construction and Il rectangular bars. Plank gaps, rim/brace thickness and hidden rear grain are inferred. The shared scenery box omits its underside: this crate builder closes that face locally rather than changing unrelated scenery.

Run the Python preparer before the Godot builder through Play Goemon.command; use --check for the Python source derivative check. Generated .res files retain exact CPU arrays and source-input hashes, and are never hand edited. Physical edge closure, finite/nondegenerate triangles, observed height and exact save/reload are asserted before saving. Original source/native.png pixels remain untouched; paint.png removes only the native grey checkerboard cast shadow and preserves every RGB byte.

Review artifacts belong in build/Other Files/Asset Toolkit/East Gate Region/Minokia Crates. The first baseline91/1 is retained under Before Failed91-1: only a second fully clear ordinary-distance eye of the shipping cluster was missing, not source/collision/movement preservation. Do not relabel its blocked diagnostic as an accepted second view. A wider original-road search is in progress; production activation and actual matched review remain required.

Active through OriginalMaps group42, only source43500 and the five exact tuples. Final default77/0, five matched poses/cells (four exact strings; one9e-10basis delta), four clear paired views and one roof-occluded north second pair. Keep the unresolved second cluster camera and dithered/rear finish limits explicit. Publication and REVIEW.md above are authoritative evidence. No whole-map acceptance.
