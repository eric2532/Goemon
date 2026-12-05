# Minokia mossy arch and open gates

Authoritative source preparation is `tools/prepare_east_minokia_arch_gates.py`;
`--check` verifies the PNG/JSON derivatives. Original map43500, RGBA, signed
origins and footprints remain unchanged. The source list has five PG1 placements:
11332(66,120),11331(70,120),11076(66,122),11075(70,122)and11075(17,114).
Native source composition confirms the first four form one cottage approach.

The actual old renderer is `forest_original_map_solids.gd::mesh`:11331/11332
use `pillar` and11075/11076use `prop`. Their full bitmap was spread around simple
boxes. The original crop and PG1 layer are correct. Actual UV tracing finds11
triangle centroids sampling transparent source regions that the opaque solid
atlas fills with streaks. New visible paint uses native alpha, with independent
physical backs instead of those filled pixels. Do not flatten these structures.

The arch uses the existing closed `Shapes.extrude` builder. Its observed square
post depth projects32×24pixels, corresponding to3m. A directional erosion of the
native stone silhouette recovers a front profile for that depth. The terminal
edges include0.45mof inferred mortar bedding to join the crown. Native observed
face paint remains separate from the weathered stone backs and mossy top faces.
The signed dark unseen-face region belongs to the physical stone silhouette,
but is excluded from native face paint. Discarding it from both had cut a wedge
through the crown: the original source pair is continuous. Original grey mortar
pixels inside the stone are retained; detached checkerboard shadow is excluded.
Hidden depth, mortar bedding and rear finish are reconstruction from one view.

Open leaves reuse `forest_east_il_gate_parts.gd::build` with these original
outlines, floor edges, source-specific posts and metal bands. Existing11077/11078
Il gate geometry/bounds/surfaces remain byte-identical (two original hashes).
Their default input and band construction are unchanged. Each Minokia leaf has
closed thickness, an arched timber rim, separate metal straps, native observed
paint and an independently grained wood back. Leaf/post/ground alpha partitions
sum exactly to original alpha, and original RGB is preserved.

`tools/prepare_east_minokia_arch_gates.gd` prepares the four immutable `.res`
resources offline and checks source identity, finite section geometry and exact
save/reload arrays. The runtime `mesh` method loads cached resources only; its
offline `build` method is not a frame-time or exported-game image reader.
`validate` checks original raw/walk hashes and all five original PG1 tuples.
The helper creates no collision, route, NPC, encounter or door trigger.

Evidence is under
`build/Other Files/Asset Toolkit/East Gate Region/Minokia Canal Props/`.
Source/reverse studio review and original-road baseline precede enrollment;
`publication.json`, when present, records the actual active scope and limitations.
Never treat the preparer's count alone as acceptance: the initial surface split
logged renderer errors despite its reported count and was rejected. The original
crown gap and stretched upper-face paint were also rejected in images.

The small west leaf's16,114/18,114walk pockets are disconnected from the normal
arrival component; original19,117NPC306326starts the46051branch, with later
returns to23,116. Preserve those source routes and use real reachable road views.
Tiled rear material, shallow carved details, other scenery and whole-map quality
remain separate review work. No foreground forest-performance claim follows from
these short static views.

## Regional reuse and crown correction

Group46 reuses these same four resources at59 original PG1 anchors on22 maps,
including11 source-matched arch pairs. Minokia retains its five group41 anchors;
three Il/Alyut placements remain under separate owners and inside the goal.
The complete frozen census remains67 placements/25 maps.

The three separate Il/Alyut pieces now use these saved masters in the existing
village prop batch. Their before52/0/default50/0 has four literal reachable
camera/cell pairs, both roads in both directions and complete gameplay/physics/
palisade/native-prop pose preservation. Only eight duplicate Alyut north-gate
visual boxes are removed. All four gate resources remain byte-identical. All67
placements of this four-ID family are active; other IDs such as Il11079 and the
Alyut southern11079/11080pair and whole-map quality remain unfinished.

The structural-mask correction preserves both native front PNGs byte for byte,
both gate geometry/normal/UV arrays exactly, all four bounds and every original
anchor. The library now has3662 triangles/24 surfaces. Source/save/reload16/0
and crown11/0 prove closed sections,419 former void samples filled in a1647-point
crown band and492 unobstructed central-passage samples through6.5m. Two older
diagnostic assertions incorrectly treated the defective upper contour as the
reference; those failures are retained. No collision is generated by this mesh.

Actual matched scenery/road evidence is recorded separately under
`East Gate Region/Regional Arch Gates/Crown Repair/`. Current source and resource
hashes live there; earlier Minokia/rollout capture pins remain historical.
