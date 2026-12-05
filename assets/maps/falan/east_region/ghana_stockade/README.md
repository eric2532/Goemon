# Shared source-specific stockades

This directory is the authoritative five-master library for11140/11142/11143/11145/11146. Current Main dispatches them through the regional_stockades placement owner/group44at1,036exact original PG1anchors on27maps, including all48Ghana placements. Source100/Survival and Il/Alyut's separate owners are unchanged.

Measurements: tools/prepare_east_ghana_stockade.py produces data.json for the original11145pilot; tools/prepare_east_stockade_shapes.py produces shapes.json for the other four original arrangements. Both support --check. Native source RGBA/origins/footprints and original Ghana tuples/raw/walk/size are guarded. Original cap regions define cut centers.11140is a five-log cluster;11142a low three-log section;11143a descending four-log section;11146a staggered three-log section. They are not remapped to11145's arrangement.

The geometry recipe is scripts/forest/forest_east_ghana_stockade_parts.gd. It reuses the original closed stone sections with the existing0.045/0.1village fit,12-sided closed Tina logs, rear rope rods and existing bark/endgrain materials. Original native paint is projected onto curved fronts; the flat bark strips are removed.11140's inferred back alone gains depth1.5mto support its cluster; the original front stays fixed. Shared materials and original bitmaps are untouched.

Run the Python preparers, then the corresponding Godot preparers through Play Goemon.command --headless --script. Do not edit generated.res files. Source inputs are hashed and validated on first load. The single cached runtime loader accepts mesh(g,serial), with the old mesh(g)remaining compatible for11145. Current regional ownership lives in forest_east_regional_stockades.gd; legacy Ghana validate/owns helpers remain compatible with original callers.

The original11145resource passed9/0. The four-shape preparation30/0proves finite/closed physical volume, both native cut-center axes, exact save/reload and bit-identical11145arrays/material values after the shared builder extension. Combined inventory:5meshes,2,192master triangles,15serialized materials,4existing textures. Local Ghana before54/0/default57/0has8literal camera/cell pairs and4normal crossings; supplemental current close61/0has8more views. All24final local images were inspected. Some pieces are partly obscured by neighbouring old props and trees; native paint and masonry still need finish. Region-level936/0is recorded separately and does not imply whole-map acceptance or foreground smoothness.

Reports: build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/. The original33-placement pilot publication under Stockade Preview/ is historical; keep its source pins. Runtime builds no geometry during play and changes no collision, NPC, encounter, route or Survival owner.

## Il/Alyut batch reuse and full-file dependencies

The later existing native prop batch now reuses11143/11145/11146at46original
placements (24Il/22Alyut) with the same saved resources/frame, no extra height fit.
The regional1036placements are unchanged. Full five-IDfamily active is1082/1107
on29maps;25gate-owned11140/11142placements remain separate. Source43600is
魯米那斯; the Ghana folder/helper names are compatibility names, not Ghana3000.

Whole forest_east_village_props.gd is an offline source input, even when only its
batch dispatch changes. Rebuild11145with prepare_east_ghana_stockade.gd9/0then
prepare_east_stockade_shapes.gd30/0. Preserve the prior .res files and run
 east_gate_stockade_dependency_refresh.gd with --output=res://PATH/ ending in /
and prior files under that directory's Before/. Current21/0compares actual arrays,
bounds, shader settings and texture pixels, validates all five current guards and
scans all East-region saved resources for this dependency. Never patch stored
hashes or bypass guards. Historical capture source pins stay historical.

Current scoped proof: Stockade Shapes/Legacy Owners/publication.json and REVIEW.md.
Before172/0/current263/0has four literal pairs, four road directions and full
protected state. All9images inspected; Alyut roof-occluded reverse is not depth
signoff; reachable65,48flank is an after-only supplement. Native materials, tall
panels/screens, stable/cliffs/grass and whole villages remain unfinished.

## Dependency refresh after stable routing (2026-12-04)

The later11082village batch branch again uses proper9+30resource rebuilds and
old/current21/0array/material-pixel/live-guard comparison, recorded in East Gate
Region/Alyut Stable/Stockade Refresh/. Geometry and texture pixels stay exact.
This supersedes only dependency metadata freshness; no claim that the earlier
27-map or46-stockade rendered sweeps were repeated. Their original pins remain
historical and link current scoped stable29/15and cached-map54evidence.


### Sea guard annex wall reuse (2026-12-05)

15004now reuses unchanged11143/11146masters at original native anchors/frame.
forest_venoa_annex_stockades.gd changes only source-facing UVs/materials to the
original cave palette with identical alpha; rounded bark/endgrain/rope/rear
masonry remain separate existing parts. No second fit or edits to saved masters,
source bitmaps or shared village builder. Two setup caches776triangles/10surfaces.
Saved positions/topology exact; Godot re-packs normal/tangent directions with
measured maxima0.00005993/0.00004624 (0.00007check), diagnosed separately from
older crate backend vertex/count differences.179/0wall,188/0furniture,146/0gate
checks;11literal pairs/22inspected images.37otherprops/static collisions exact.
11143front/flank and11146rear show volume;11146front remains cave-occluded.
3asset PASS; no whole-room, normal-input, FPS/forest/long-session acceptance.
Current evidence: Venoa Scenery2026-12-04/Sea Cave Approach/annex-stockades-publication.json.
