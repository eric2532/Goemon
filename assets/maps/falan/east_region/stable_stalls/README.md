# Minokia stable details and roof

The original source43500 stable11082 remains at cell(135,110), with its original
3×8 footprint, native bitmap, source collision and group30 placement. Its owner
is `scripts/forest/forest_east_minokia_stable.gd`; it caches one completed mesh.
`Stable.build` is also used by the livestock shed and must remain independent
of the stable-only finishes.

`tools/prepare_east_stable_stalls.py` derives this folder’s atlas and provenance
from preserved native pail/horse pixels and existing building materials. Run it
with `--check` to verify those derivatives. The static bucket/rail/horse geometry
uses the existing timber, vessel and primitive helpers in
`forest_east_minokia_stalls.gd`.

The reverse roof uses the measured visible roof’s original plank/straw pixels.
`Stable.finish_roof` moves the ten original hidden-slope triangles to that
existing material and pairs their layer heights/long-axis ends with the observed
slope. It preserves every vertex, normal, winding and bound. It does not modify
the shared roof builder, original front paint, shed, atlas or other map owners.
The extra material surface belongs to this single stable; no frame-time geometry
or material creation is added.

Focused contracts: `east_minokia_stable_roof_preflight.gd` and
`east_minokia_stalls_preflight.gd`. Actual matched views and normal road input:
`east_minokia_stable_roof_review.gd`. Evidence lives under
`build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Roof Finish/`.
Technical preservation does not certify the appearance: source-painted trim,
hidden horse anatomy, end-wall finish and the surrounding village still need
visual work.

## Alyut and Kuruks reuse (2026-12-04)

The same cached11082mesh now serves Alyut2400(58,46) through the existing village
batch and Kuruks43000(502,838) through existing group30. Minokia43500(135,110)
retains its original path. All three frozen regional contexts share the exact
original RGBA539x431/origin(-295,-410)/3x8frame. The builder, native pixels,
materials and shed remain unchanged; no second height fit is applied.

Current evidence: East Gate Region/Alyut Stable/publication.json and REVIEW.md.
Before41/0/current44/0 retain four literal pairs and three normal crossings;
all eight images inspected. Horse anatomy, head cutouts and roof/wood finish
remain below the quality bar. Both continental caches rebuilt4/0with identical
geometry; actual cached paths54/0pass. Five stockade dependencies properly
rebuilt9+30and compared21/0after the helper edit. No whole-map/FPS acceptance,
Survival edit or app export. Keep historical Minokia review pins intact.
