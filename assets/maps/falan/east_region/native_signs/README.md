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
