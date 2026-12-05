# Native BAR source image

OriginalMaps group27 enrolls only Minokia43500's native33156→1233156 BAR sign
at(93,91). The existing Details.sign_mesh owner builds its thin closed board,
unlettered timber reverse, metal hook/pole and turned base. Forms caches this
explicit detail_sign mesh; global kind classification is unchanged elsewhere.

`tools/prepare_east_bar_cpu_image.gd` is the authoritative Image-resource writer
(and supports `--check`). It crops original alpha-atlas16 at(590,1604,64,145),
verifies native RGBA SHA6b766b803bda44856e4f1b8226670edc0a2322f4d33df621335d642099ded1d2,
and preserves all37120 RGBA bytes in `1233156-source.res`. Runtime contour
preparation reads this CPU Image. Rendering still uses the original alpha
atlas for the face and the old filled solid atlas only for the thin edge.

Art.page_image fell back to Texture2D.get_image for this unprepared page and
hit two Metal fence timeouts in the failed54470 comparison. Do not restore that
GPU source-pixel read. The prepared image and CPU-only verification pass12/0;
this is a setup reliability fix, not an FPS qualification.

Closed12cm board depth, unseen timber back and round metal depth are inferred
from the preserved drawing. Other sign variants remain unconverted. Native
source/map/walk, NPCs, travel and player collision are preserved. Runtime logs
and matched evidence are in the Waterfront Screenshot Defects2026-12-03 toolkit
folder; historical failed/occluded camera attempts remain recorded there.

## Minokia remaining pole props, 2026-12-03

Normal43500 group27 now also owns hospital1233167 at46,90, SHOP1233168 at44,144, and all21 native10424 double lamps. Signs use their own exact CPU Image resources, original front art, closed12cm board edges, reverse wood and round metal poles; SHOP has the opposite source orientation. `prepare_east_bar_cpu_image.gd -- --hospital` / `-- --shop` prepare their crops.

The lamps reuse the complete measured Falan master from `forest_east_architecture_posts.gd`. Run `prepare_east_minokia_lamp.gd` headlessly through Play Goemon.command to rebuild10424-lamp.res. It preserves all four mesh arrays and records master/fit/paint hashes; the normal owner loads it once and verifies those inputs instead of constructing/readback during setup. Preserve existing master art and raw source maps.

Evidence: `build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/posts-publication.json`, default70/0 with six matched views. Private lamp29/1 and its Metal wait are historical, not clean signoff. Other maps/Survival are unchanged. Whole village remains unfinished.

## Original moon/arrow posts, 2026-12-03

Seven43500placements of10718/10719/10720/10721 use their existing measured masters through group27, preserving each original native shape/count/anchor. `prepare_east_minokia_lamp.gd -- --vanes` prepares the four-post resources; current source guards include all directly used geometry helpers and native paints. Runtime caches the immutable resources and performs no primitive build or GPU mesh readback. Source bitmap/alpha-atlas identity is exact for all four drawings.

`vanes-publication.json` under Waterfront Screenshot Defects2026-12-03 records paired35/0, default106/0 and additional54/0two clear10719eyes separated by68.32degrees. The older closed-road35/1and duplicate-eye54/0are retained as historical failures/limits, not final proof. The full map is unfinished; remaining noticeboard/bank/landscape and cottage work is separate.

The Minokia-only preparer now gives the closed reverse ornament faces the
observed silver detail instead of a blank sampled-metal fill. This hidden paint
is inferred. `finish_vane_reverse` in `prepare_east_minokia_lamp.gd` reassigns
complete triangles between the existing two materials; it preserves the front
points/UVs, every geometry position/winding and bound, with no new texture or
triangle. Complete tangent records are retained. The shared post master, lamps
and other-map consumers are unchanged. Rebuild with the same `-- --vanes` command;
the generated resources also guard the preparer's source hash.

`Vane Reverse Metal/publication.json` records offline20/0, archived-resource28/0
and current default90/0with ten literal before-camera/cell matches and normal
road input. One historical10719eye remains lamp-occluded; separate clear views
are retained. Shafts/stepped-base geometry and material finish remain simplified;
neither whole props nor Minokia are signed off.

The crescent10718reverse also has a separate54/0default review with two original
stands and55.58degrees separation; both full-resolution images show the new
reverse detail. Its older matched pair only showed the front/edge. The extra
short timing sample is not forest performance evidence.

## Shared square plinth, 2026-12-03

The four drawings have identical lower48row artwork. The old radius scan counted
51disconnected blue checkerboard shadow dots as body width and assumed a round
cross-section. `tools/prepare_east_vane_base_source.py` is the authoritative
source/part recipe: it retains the640connected body pixels exactly, preserves
all original full images and derives `vane-base-front.png` / `vane-base.json`.
Edit the recipe rather than these generated derivatives. Run with `--check`
to verify reproduction.

`tools/prepare_east_vane_bases.gd` assembles the observed projecting foot, square
body and cap from existing bevelled coping parts, with a separate metal socket
and source face paint. It preserves the original upper metalwork. The common
base arrays are identical across all four exported masters; unseen sides/depth
remain inferred. Source10718also restores arrow rows76..78to the thin ornament
and removes the false wide shaft cap caused by the old42percent scan limit.

Rebuild the Python derivatives, then run
`prepare_east_minokia_lamp.gd -- --vanes` through Play Goemon. Each current vane
has four surfaces: retained metal, native upper/reverse paint, stone and native
base paint. Source hashes guard the complete recipe and material dependencies;
the existing runtime still only loads/caches these immutable meshes. The lamp,
shared post masters, other maps and Survival remain unchanged.

Current contracts: `east_minokia_vane_base_preflight.gd`29/0and saved/reloaded
resources28/0. `east_minokia_vane_base_review.gd`110/0replays12literal before eyes
and crosses four original roads/pier approaches. All24images were inspected.
See `Vane Stepped Bases/publication.json` under the Waterfront toolkit folder.
The earlier reverse-only preflight now uses its archived phase resources;
the lamp topology regression is scoped to10424. Upper reverse shaft material
and wider village scenery remain unfinished; no forest performance claim.
