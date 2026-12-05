# Il and Alyut native prop derivatives

Run `python3 tools/prepare_east_village_props.py` and `--check` from the complete source. `data.json` records every original map object, the existing owner or selected visual, original cells/footprints/origins, native RGBA hashes and the resulting atlas rectangles. The source maps and native artwork remain intact. Only known checkerboard ground-shadow alpha is removed; every RGB pixel is preserved.

`scripts/forest/forest_east_village_props.gd` is a setup-time scenery helper. Il calls it from its existing native-object batch; Alyut calls it from its existing village scenery hook. Doors, collisions, navigation, events, NPCs and encounters retain their existing owners. Laruka and the West region do not use these replacements. Shared measured Tina forms are copied into the village height frame; original front UVs remain intact, while vertical UVs on tiled reverse faces retain their world texture pitch.

Reuse contracts:

- Graphics11044 and11082 use source-measured post feet, eaves and ridge anchors with existing coastal timber/roof primitives. Observed faces retain source paint; hidden sides use separate timber/thatch surfaces. Graphic11072 reuses coastal round stone/timber, native rock and roof primitives, with a source11072 stone crop retained in the derivative atlas. Graphic11014 uses the source2×4footprint, shared pitched roof/posts and stacked Tina log profiles with their original bark/end tiles. The stable is decorative and adds no room or route.
- Flowering trees12172–12174 fit individual source-measured crown sizes and native trunk feet using the existing Wind Meadow `cg_silverleaf` master. These volumes are an inferred 3D reconstruction. Pink flowers12175 and other fine flora retain native alpha artwork with shallow painted edges.
- Carts11022/11023 reuse the market-cart torus/spoke technique and coastal planks/bars, sized from the source wheels and footprints. Their decks tip toward the ground as in the original, with separate native wood tiles instead of projecting the whole front sprite around solid disks. Tied hay bundles and sheaves use closed source-shaped profiles. Stockades reuse the original measured source front and closed stone base; their reverse timbers use rounded Tina bark/end profiles and the observed4/3/3cut-log counts for11143/11145/11146, with the original outline and collider owner preserved. Round barrels, mushrooms, fences, headstones and furniture reuse the original-map/coastal geometry. Brick planters use the existing Il/Laruka brick atlas and Wind Meadow leafy shrub. The partly occluded barrel pile retains its complete native silhouette and paint as a shallow relief.
- Thin signs, tools, fences, clothes and irregular small cutouts retain source art instead of stretching its front face around a box. Edge depth, hidden well/stable structure, wood-board thickness, cart tilt, wheel/spoke depth, tied straw profiles, water depth and shared foliage geometry are inferred, without adding doors, rooms or paths.

Actual review evidence belongs in `build/Other Files/Asset Toolkit/East Gate Region/Village Props/` and `Verification/VillageProps/`. `east_village_props_review.gd` checks all126 source graphics and captures normal gameplay-camera views from two connected source walk-grid corners for the Il wells/garden and Alyut stable/both farm carts. A passing geometry check does not replace inspection of those images.

## Saved native gate volumes

The existing `batch` now uses `minokia_arch_gates/11075.res` and `11076.res` for
Il2000(60,71) and Alyut2400(57,33)/(60,33), retaining original poses and the
shared .045 height frame without another fit. Source RGBA, origins and footprints
match. Editable geometry/native partitions remain authoritative in
`tools/prepare_east_minokia_arch_gates.py` and
`forest_east_minokia_arch_gates.gd`; no new asset copy, material or per-frame owner.
`mesh` retains its prior relief reference for other callers. The original source
atlas/maps/masks and all four existing11075..11078saved gate resources are exact.

Only the eight duplicate visual boxes in `alyut_north_gate` are removed. Its
palisade/fences/physics and every other procedural gate caller remain unchanged.
Before52/0/default50/0 has four literal reachable camera/cell pairs, four normal
road directions, complete Native/obstacles/NPC/links/seed/physics and all native
prop poses preserved. All eight final images are inspected. Two historical Il
probes omitted existing closed ground or scenery AABB clearance; final checks
use both owners and confirm player stands after physics, without changing masks.
Evidence: `East Gate Region/Regional Arch Gates/Legacy Owners/`.

Il's adjacent11079 at60,72 and Alyut's southern11079(65,64) now reuse the
unchanged minokia_timber/11079.res. Alyut11080(68,64) uses the source-specific
native_gate_11080/11080.res. Eight AlyutSouthGate duplicate visual boxes are
removed; its original rotation, wall boxes, collision and all other callers stay
exact. Legacy before54/0/current52/0 retains four literal pairs/four normal road
directions/full Native/NPC records/physics/prop poses. This review includes Il's
already active11075mate; only three placements are new here. See Regional Arch
Gates/Legacy Gate Pair/ for current proof and exact partial-occlusion limits.

Any edit to this helper, including batch dispatch alone, invalidates five saved
stockade resources because their complete source_inputs include its file hash.
Rebuild with prepare_east_ghana_stockade.gd (9/0) then
prepare_east_stockade_shapes.gd (30/0). Do not patch metadata or bypass guards.
Current rebuild21/0 proves old/current arrays, bounds, shader parameters and
texture pixels exact, all five live loaders accept current inputs, and no other
East-region saved resource depends on this helper. Historical stale baseline
with green34/0but five ScriptErrors/ten null-multimeshes is rejected and archived.

Native stockades, village cliff/grass/ground/water/roof finish and foreground
dense-forest verification remain open. No whole-map acceptance, Survival edit
or app export follows from these integrations.

## Saved stockade batch follow-up

Existing batch now selects the source-specific saved11143/11145/11146meshes at
46original tuples (24Il/22Alyut). It validates source RGBA and numeric origin/
footprint against the original archive, then uses the existing guarded loader.
Props.mesh stays the old reference. No second height fit or collider change.
Proper9+30rebuild plus21/0comparison again keeps all five library geometry/
material pixels exact and dependencies current. Before172/0/current263/0checks
all46anchors, full gameplay/physics/prop preservation, four literal camera/cell
pairs and four original road directions. All9final images inspected; Alyut
reverse is roof-occluded, so extra reachable65,48flank shows side depth. The
25gate-owned11140/11142placements are separate, not counted fixed. Evidence:
Stockade Shapes/Legacy Owners/. Stable11082Alyut58,46still uses the old facade;
its native RGBA/3x8frame match the prepared Minokia stable and should be reviewed
for reuse next. Tall11149panels/screens and full scenery remain open.

## Stable11082 reuse (2026-12-04)

Alyut58,46 now selects forest_east_minokia_stable.mesh through the same batch.
It uses original archive graphics, not a new atlas/model copy. Native art,
origin and3x8footprint match the existing Minokia stable. Props.mesh remains the
old reference for other callers. The one new batch branch and the separate
Kuruks group30predicate are the only production edits in this follow-up.
Alyut before28/0/current29/0 preserves both literal views, both normal road
directions, full physics/NPC records/Native/links and every native prop pose.
Both clear eyes inspected; horse/head/material finish still needs work.

The helper's full-file dependency rule still applies. All five stockades were
properly rebuilt9+30and their arrays/material pixels/live guards compared21/0.
Latest proof and scoped current source pins are under East Gate Region/Alyut
Stable/. Older publications retain historical pins with follow-up links.
Whole villages,25gate-owned stockades, tall panels and forest qualification
remain open.
