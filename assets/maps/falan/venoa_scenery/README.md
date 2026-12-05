# 海洞 to 熊洞 scenery

The expanded [索奇亞 + 維諾亞村 goal](../sokia/README.md#required-索奇亞--維諾亞村-goal-scope--2026-11-26)
requires the entire surrounding outdoor area, every source-confirmed entrance
and each map/zone/floor's complete original encounter roster, including rare
variants, mixed groups and bosses. Historical road-only exclusions and completed
visual reviews below do not complete that goal. Missing maps, missing enemy art
and unverified encounter rules must stay separate and open; verify scenery from
fixed gameplay cameras and representative fights through direct triggers.

The original reference is the adjacent Magic Power archive: Freyja `100.dat`,
熊洞 `11000/11001/11002/11022.dat`, cliff graphic 12543 and the original
13324–13359 cave rock family. Original art, maps, navigation, stairs and bear
slots remain with their existing owners. No Blender master or GLB was replaced.

`cliff_stone.png` and `cliff_moss.png` are native opaque crops of graphic 12543,
mirrored at their edges without resampling or repainting. Exact record, crop
bounds and source RGBA hash are in `provenance.json`. Keep mipmaps enabled in
their import settings. `cave_rock_atlas.png` derives two stone-face samples from
13355. Baked dark crevices are replaced by the nearest solid stone pixel from
the same crop, retaining only original colors; the new geometry supplies the
actual crevices and shading. The original cave atlas stays intact. Rebuild or
check from the complete source:

```sh
python3 tools/recover_venoa_scenery.py
python3 tools/recover_venoa_scenery.py --check
```

Editable procedural geometry remains in
`scripts/forest/forest_freyja_destination_art.gd`: `crag_cluster` assembles nine
of the existing ridge pieces inside each southern cliff footprint; `cave_crags`
fits three narrower stones behind each original cave boundary segment. The
original backing wall is recessed and capped, then shaded as a dark crevice.
Shallow ridge pieces soften pool edges. These are visual surfaces; the existing
collision, native navigation, ceiling headroom, doors and stairs remain intact.

`forest_falan_frontier.gd` changes southern tree presentation to the existing
Wind Meadow cedar/pine/broadleaf family at original anchors. Its native scenery
plan and obstacle bounds remain unchanged. Do not move the collision owner into
these visual recipes. `forest_stone.gdshader` reuses its existing rock/face
texture slots for the new stone/moss blend on owned southern materials only.
`habaru_ceiling.gdshader` applies the darker backing/roof and denser stone paint
only to the Venoa cave family. Other caves retain their existing materials.

All geometry is built at area setup and indexed without changing its shape.
Keep the single extra cave stone surface rather than a node per stone. Preserve
the unmodified source pixels, original wall-face atlas and reusable model masters.
The added crags and unseen rock faces are source-informed 3D interpretations.

Run `tests/forest-shrine/venoa_scenery_review.gd -- --venoa-undersea` through
Play Goemon for matched road, entrance and cave views, complete road clearance,
geometry clearance, all cave floors, native bears, boss and shortcut returns.
Evidence and source references are in
`build/Other Files/Asset Toolkit/Venoa Scenery Recovery/`.

Kili continuation (2026-11-17) reuses the unchanged stone/moss crops and
`crag_cluster` geometry for the same cliff graphics on Sokia's coastal approach,
including its undersea recess. Kili's existing source banks remain separate.
This changes visual surfaces only; the original coast collision, source cells
and mouth profile stay with their current owners. Review evidence is under
`build/Other Files/Asset Toolkit/Kili Village Recovery/`.

## Source-based village forms — 2026-11-23

The current user workflow is source-supported changes by connected area, with
short in-game review notes. Do not generate further walkthroughs or verification
screenshots for this pass; the user will review on a later source launch.

The editable form records are `FORMS` in `tools/recover_venoa_buildings.py`.
They record native foundation stations, visible gable curves, opposite ridge
stations and roof-furniture positions for graphics 11276/11279/11280/11283/11284/
11286. `venoa_buildings.*` contains the generated paint, provenance and runtime
records. The original archive and `coastal_building_art.png` remain unchanged.
Changing form records does not change the maps, door markers or physical plans.

`forest_venoa_buildings.gd` reuses the coastal source mesh/round-part builder and
Tina's source-painted roof clipping. It prepares one immutable mesh per graphic.
The existing coastal loader supplies all seven placements and keeps their old
collision boxes. Other atlases/custom data retain their existing building path.
The old uniform roof/chimney recipe is excluded for these canonical Venoa forms.

Review locations:

- Chimney houses: native flared roofs, paired hollow pots and open stone flues.
- Pink-roofed residence: two raised dormers, with the wider rear eave curve.
- Long equipment shop: raised facade, support posts, cross-gable and both entry
  stair surfaces. Its existing door links and collision remain authoritative.
- Bell building: corrected roof axis, pitched timber belfry, bell and yard wall.

Native pixels establish the visible forms. Hidden depth, obscured foundations,
rear faces, concealed structural details and the single-view-to-3D conversion
remain inferred. These edits have not been accepted as a 1:1 appearance match.

Native wall graphics 11252–11265 now share `solid_native_paint` with the building
preparer. It removes boundary-connected gray-71 checkerboard ground shadow,
then reuses the existing opaque edge extension. It preserves all other opaque
RGB, including black/green flue interiors and dark wood carving. The earlier
brightness filter was incorrect and has been replaced. Source RGBA hashes and
removed shadow counts are stored in both provenance files.

```sh
python3 tools/recover_venoa_walls.py
python3 tools/recover_venoa_buildings.py
python3 tools/recover_venoa_walls.py --check
python3 tools/recover_venoa_buildings.py --check
python3 tests/forest-shrine/test_venoa_paint.py
/Users/eric/Desktop/Play\ Goemon.command --headless --script res://tests/forest-shrine/explore_venoa_buildings_test.gd
/Users/eric/Desktop/Play\ Goemon.command --headless --script res://tests/forest-shrine/explore_southern_walls_test.gd
python3 tools/goemon_assets.py check
```

The focused checks cover source-station projection, mesh reuse, usable normals,
all seven building placements and their seven old physical shapes; the wall
fixture covers 164 placements/physical shapes. They produce no captures. Asset
checks do not establish visual acceptance, frame time or long-session behavior.
Current logs are under `build/Other Files/Asset Toolkit/Explore Visual Match/`.


The final source-camera correction converts the internal .045 m/pixel geometry
once to physical height 1/sqrt(2*((32/3)²-8²)). UV stations and native paint remain
unchanged, and inverse-transpose normals preserve shading. Both the six building
forms and fourteen wall forms receive this correction; no collision changes.
The fixed area list and reference-gap handoff are in the parent Falan README.


## Ruby-region visual reconstruction — 2026-11-25

The current request explicitly requires fixed-view review. Its scoped visual
owner is `scripts/forest/forest_ruby_region_art.gd`, prepared by
`tools/prepare_ruby_region_art.py`. Source trees/palms/fences retain native cells,
fit measured visible bounds and reuse the existing flora, palm and fence masters
with owned palette materials. Existing seven Venoa house placements/forms and
Kili’s native flat-roof kit remain authoritative. Kili/coastal wall ornament
paint is an owned derivative over the existing meshes.

The 12536–12565 cliff family now uses each actual native graphic’s contour and
whole visible paint instead of repeated generic clusters within Venoa and the
reviewed Southern Lakes/Sokia Coast bounds. Only visual duplicates are omitted;
the original physical plans and obstacle owner remain. Source black void is
excluded from rock geometry, and hidden surface depth/color remain a recorded
3D adaptation. Other routes retain their existing visual path.

The complete recipe, fixed-camera metadata, per-map findings and limitations are
under `build/Other Files/Asset Toolkit/Ruby Region Reconstruction/`. Do not
interpret a matched source bound as proof of exact foliage volume or terrain
height; native maps contain no authoritative walkable heightfield.


Single palm crowns additionally fit the original leaf width/height already
measured in `sokia/details.gd`, independently of whole-tree bounds, retaining
the original trunk attachment. Their owned derivative is not stored in the
shared palm cache. Traced and compound crowns keep their existing geometry.
Owned two-sided frond materials apply only to batches fully within this region.
The existing Sokia source/master preservation check still verifies the reused
recipe, source paint, curves and original palm model. Crown depth is a fitted
adaptation from one view; it is not recovered original depth.

The named cave approaches at Southern Lakes (341,496) and Sokia Coast
(237,265) still expose a source-depth blocker: the fitted cliff volumes can
overhang/obscure the recessed mouth from the low gameplay camera. Native open
cells and original isometric bounds are known; their true solid depth/elevation
is not. These views remain explicit unresolved visual mismatches in the handoff,
despite passing transition checks. Do not certify those entrances as 1:1.


## Scoped cliff fallback finish — 2026-12-04

`forest_venoa_cliff_material.gd` owns a cached shader/material variation over the
native Ruby cliff shader. `forest_ruby_region_art.gd::build_cave_walls` applies it
through node overrides only in Southern Lakes and floors15003/15004/15005. It
reuses this directory's cliff_stone.png and cliff_moss.png, with a separate cold
native tint indoors. Native mesh arrays, placement, source textures and physical
owners stay unchanged. Flat ground graphic12544 stays flat. Do not enable raw
restored UVs: rendered comparisons show opaque stretched bands on unseen faces.

The owned material starts fresh and copies native parameters; swapping a shader
on a duplicate failed the rendered source-paint control despite equal CPU
values. The final studio test preserves the source paint interior and silhouette
on12537/13000;13000 has measured filtering differences in a two-pixel cutout-edge
band. This is not full-image pixel identity. The shared native shader and mesh
material remain authoritative and unchanged for all other uses.

Sea Cave Approach/publication.json under the2026-12-04 Venoa review records101/0
approach checks,132/0 inner checks, eight literal camera/player pairs and16
inspected images. Original road crossings, Southern Lakes exit and both inner
stair returns pass. Stretched native fragments, inferred depth/overhang, noisy
ceilings/floors/stairs and full scene quality remain open. No full-map or dense
forest smoothness acceptance is implied. Boats/farther regions are deferred.


Follow-up: source floors15005/15003/15004 now use whole_stone=true in the same
owned material factory, replacing remaining stretched projected fragments with
coherent cold stone. Original source atlas files, masks, mesh arrays, anchors
and palette tint remain; rendered native cave paint is intentionally superseded.
Outdoor Southern Lakes retains fallback-only paint and native greenery. A brown
whole-stone outdoor candidate was rejected for losing that source greenery.

The roof-only ceiling(original) helper reuses cliff_stone.png through the
existing habaru_ceiling shader, retaining is_roof/cutaway, roof relief/height
and physical slabs. Do not apply its XZ roof mapping to side walls. An old
ArchivedCaveRockWalls backing preview was visually rejected despite57 technical
checks: it created tall faces across source water/negative space and streaked
on the sides. It remains hidden; temporary review code is archived/removed.

Current evidence is Sea Cave Approach/stone-publication.json:101/0 approach and
15005,132/0 inner walls,57/0 actual ceiling playback,66/0 ceiling crossing review;
28 current images in14literal normal-camera/player pairs inspected. Geometry,
source material parameters/shared resources and original travel are retained.
Whole-map quality, floors/pools/stairs, bases/joins/mouth, village scenery and
foreground dense-forest smoothness remain unfinished. Earlier fallback-only
publication hashes remain historical; do not rewrite them after this follow-up.


Floor/opening follow-up: `forest_sea_floor_material.gd` and
`forest_sea_floor.gdshader` prepare a matte blue-grey floor for15005/15003/15004
through Ruby.finish. Original floor UVs and broad tile wear remain, with shared
cliff_stone.png grain across joins and normal scene shadows. The floor-only
factory requires the existing undersea_floor_atlas.png. Other cave families,
water materials/coverage and native source atlases stay untouched.

Source13269descending stairs at15005(18,34) and15004(24,13) had two floor
triangles drawn over them. RoomArt.build_floor now derives those visual openings
from the original FREYJA_STAIRS rows. DOWN_CELLS stays unchanged: forest_world
also uses it to cut physical slabs, which this scenery pass preserves. The
frozen-array test removes only6vertices/2triangles per affected map; every other
vertex/normal/four-component tangent/UV and every pool array remains exact.

Current authority: Sea Cave Approach/floor-publication.json. Actual floor
review78/0and opening review34/0retain10literal camera/player pairs,20inspected
images and original walking exits/stair transfers. All final frames are focused;
initial focus-only failures and the verifier's missing tangent-stride handling
remain archived. General assets3 PASS; no dense-forest/FPS acceptance. Stair
top/riser textures remain unfinished and need a separate proper side-face
material pass on the existing boxes, keeping black pits/ramps/anchors intact.


Stair-material follow-up: `forest_sea_stair_material.gd` applies only in Ruby.finish
on15005/15003/15004. Two shared immutable materials reuse the floor shader/native
stone grain in3D with lighter caps/darker sides. Source texture/metadata identifies
70existing box surfaces across six13268/13269stairs; source-free dark pit shaders
are deliberately excluded. The original boxes/normals/UVs/transforms and physical
shape references/transforms remain exact in literal current comparisons.

Sea Cave Approach/stair-publication.json records current12inspected images and
359checks with6walking failures, plus188checks with12six-route/arrival failures.
All walking failures are unfocused-window/no-held-input cases; do not treat them
as passed travel. Historical focused floor78/0and openings34/0stay frozen. Small
window diagnostic confirms NO_FOCUS=false/visible but never focused; supported
CUA window binding fails too. Keep focus gate; no gameplay control/collision edit.
3asset checks pass after activation. No FPS/full-map acceptance. Pool/shore work
is a temporary diagnostic; mixed original bank art contains water AND stone,
so recoloring the pool alone leaves bright blue overlays around its perimeter.


Pool/shore follow-up is now active through the same three-ID Ruby.finish scope.
`forest_sea_pool_material.gd` owns shader variants of the native pool/floor
shaders; shared original shaders and source atlases stay untouched. Soft lit
blue retains source tile wear/native world-space ripples, with roughness.55and
specular.18to avoid the first candidate's broad white reflection. Vertical banks
reuse native stone. Mixed shore art contains blue water AND grey-blue rock;
its original RGB identifies the two finishes while original alpha threshold.5,
anisotropic sampling and source UVs keep cutout outlines. Original129xwater
tiles are water; the mask/crop was not the cause of the bright self-lit palette.

Current authority: Sea Cave Approach/pool-publication.json.651/0actual review,
6literal normal-camera pairs/12inspected images; source counts134/160/255water
cells (549total) and original mesh arrays/transforms exact. Source masks,
collision/travel/NPC/encounter owners unchanged.3asset checks pass. All final
frames are unfocused, so no current walking claim; current focus-dependent
six-stair replay remains pending. Visible shore tile steps, cliff gaps and
guard-area furnishings still need work; full-map/forest performance unaccepted.


15004guard-area fence follow-up: Ruby.build_annex retains all39source placements,
but its18fence-family meshes now keep their existing raw timber/rope atlas
surfaces. `annex_fence_surface` caches owned copies with original_palette=false,
route_finish=0to receive scene light without altering shared originals. The old
full-picture projection smeared isometric art across beams and used flat purple
fallback faces at normal camera. Meshes/UVs/fitting/anchors remain unchanged.

Current authority: Sea Cave Approach/annex-fence-publication.json.135/0actual
review,3literal normal-camera pairs/6inspected images; other21prop material refs/
arrays/transforms exact.3asset PASS. Current frames unfocused, no walking/FPS
claim. Whole room remains unfinished (wall/furniture projections, floor gaps
and cliff joins). Two10451/10455source entries require annex metadata fallback
when missing from the global catalog; verifier must follow the production lookup.


## Guard-room floor support and native gate frame (2026-12-05)

Current authority: Sea Cave Approach/annex-gate-publication.json. The39guard
props arrive after floor construction; a floor-only furnished copy now retains
the original rock tiles beneath their42native footprint cells.38missing cells
add228vertices;133/0headless and154/0graphical checks recover every prior floor
attribute after stripping only additions. Frozen actual static collision records
remain byte-identical. Interior's original furnished dictionary still drives
physical/boundary construction unchanged. Source downstairs fixture0failures.

11078now reuses the unchanged il_gate_parts/11078.res through the existing strict
regional loader. Source origin[-30,-136], footprint[2,1]and alpha silhouette match
the cave's palette2art; existing palette0part materials are reused intentionally.
Original PG1cell(6,41)/identity basis stays fixed. The saved original-owner frame
is.045m/pixel: do NOT apply another Fit.measure. That rejected candidate passed
2Drectangle checks but exceeded the ceiling in normal views. Current direct
master is5.993995m tall,9surfaces/1592triangles, with exact saved arrays/materials.
167/0entry and161/0coastal reviews give5literal pairs/10inspected images.
All38neighbouring props and frozen collision records remain exact in the current
graphical comparison. Asset checks3 PASS; no crossing/FPS/full-map acceptance.

The original entry/coastal walk components are480/34cells. Coastal review uses
the original(-12,57)stair entry; no mask/transition edits join those components.
Two original crates16524/11036had four differing headless/Metal surface arrays
before activation (including positions/counts); preserve both baselines and
backend-differences.json, and use the graphical pre-change record for graphical
preservation. Cause unresolved here. Neighbour wall/pillar/furniture geometry,
scale and paint still need source-based review; retain accepted materials.


### Native guard furnishings (2026-12-05)

15004now uses eight cached original-owner furniture assemblies from existing
components. Separate wood/metal/wax/pot materials replace whole-picture paint;
plain tables/open bins/stool/source-raised candle retain their original roles.
Source17656was incorrectly classified as flat detail; source17195origin[22,-109]
requires table support. Native .045m/pixel projection and base/table contact
are checked together.182/0entry,242/0details,182/0close,167/0coast,15literal
pairs/30images inspected; some views remain obscured, no room quality acceptance.
31otherprops/static collision records exact.6352triangles/17surfaces, setup-only
cache;3asset PASS and319asset audit/0readerrors. No measured FPS/forest/long-session
acceptance; all windows unfocused, normal walking still pending. Retain previous
floor/gate/fences/stairs/pools/NPC improvements. Remaining walls/pillars/barrels/
sack/bound post need source-led work. Current evidence and immutable predecessor:
Venoa Scenery2026-12-04/Sea Cave Approach/annex-furniture-publication.json.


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


### Source casks and bound uprights (2026-12-05)

forest_venoa_annex_barrels.gd reuses existing Street.barrel_mesh10032and its
three source foot/cap centres, applying only Village.village_measured's .1→.045Y
conversion. forest_venoa_annex_post.gd is the authoritative four-upright recipe:
existing closed timber/crossbar/base, inferred hidden rope wrap and visible metal
strips; four measured upper native pixels stay fixed. Native art/cave alpha,
origin and footprint match. Originals/saved masters/shared materials unchanged.
Owned lit clones preserve cask textures; post rope/metal use existing pale linen
and grey metal materials. Two setup caches total2526triangles/5surfaces.
181/0casks,180/0post,214/0retained walls;11pairs/22inspected images. Useful second
angles retained; third wide prop views remain obscured.37otherprops and frozen
static collisions exact.3asset PASS; fresh audit319/0readerrors. No whole-room,
normal-input, dense-forest, FPS or long-session acceptance. Current authority:
Sea Cave Approach/annex-props-publication.json.


### Native guard fence frame and woven platform (2026-12-05)

Ruby.annex_native_fence converts only11363/64/65/66/67/68/75/76from their
legacy city-fit height to the .045original-owner frame. Existing native frame
helper inverse changes Y by0.4489988864; XZ/topology/UVs/colors/tangents and lit
materials stay exact. Eight cached copies serve16original placements.276/0
activation,316/0current scene with platform; original projection rectangles and
physical normals verified. Decorative10451/10455are not remapped to these forms.

forest_venoa_annex_platform.gd is the authoritative16582recipe: original woven
face on reused wood frame/supports at native1.44height, original1x2footprint/root.
Its old .04thin coast_rug box was amplified into a floating block by full-volume
fitting, including the checker shadow. Full sprite/source map inspected; top art
is now bounded to its physical face, shadow excluded. Underside inferred.
178/0active,590triangles/3surfaces. Six literal pairs/12final images inspected
across fence/platform changes;22otherprops/static collisions retained.3asset
PASS. No whole-room, normal-input, forest/FPS or long-session acceptance.
Current authority: Sea Cave Approach/annex-native-frames-publication.json.

Sea15004three11325columns: `scripts/forest/forest_venoa_annex_columns.gd` caches one shared closed base/shaft/cap assembly using existing box and lit stone materials, original irregular shaft/top art. Native source height4.3989m, root cells/physics retained; hidden undersides inferred. Evidence: `Sea Cave Approach/annex-columns-publication.json`,148/0entry +141/0coast,5pairs/10inspected images. Partial prop repair only; no whole-map/input/FPS acceptance. Original10451is the short curved-arm seat already supported by `forest_falan_benches.gd`; prior decorative-fence inventory wording was incorrect.

Sea15004seat10451reuses `forest_falan_benches.gd::shape(true)` via `forest_venoa_annex_seat.gd`: source fit once, native axes/Y, original root/logical footprint;3,012tris/1surface. Three-post panel10455uses `forest_venoa_annex_panel.gd`, existing rounded profiles/closed box rails and source-measured foot/tip pixels,720tris/2surfaces. Hidden rail depth inferred, grey-purple body/pale tips follow original. Current `Sea Cave Approach/annex-woodwork-publication.json`:146/0seat+146/0side+148/0panel+177/0retained column coast;11pairs/22inspected images, partial visual acceptance only. All originals/other props/collision retained.

Sea15005/15003/15004native cliff frame: `forest_ruby_region_art.gd::native_sea_cliff` reuses existing Fit inverse, caches24derivatives for905original MultiMesh placements (188/544/173). Exact XZ/topology/paint/instance roots retained, onlyY/normals corrected; native ceiling138*.045=6.21local metres, other regions untouched. `Sea Cave Approach/cliff-frame-publication.json`:1687/0active +148/0guard,9literal pairs/18inspected images; all physics unchanged while both frames display and15004matches frozen original.3asset PASS. Gaps/joins and four guard props unfinished, no whole-map/input/FPS acceptance.

Sea backing: `scripts/forest/forest_sea_cliff_backing.gd` reuses authoritative `forest_original_cliffs.gd::section_mesh/corner` and original profiles/paint, with the actual active cave stone surface.1247original1x1rock cells (260/741/246), including343shadow-only source backs; all walk/pool cells excluded.905front profiles/549pool cells/physics/NPC sizes retained.8/16/8setup chunks,18768/51156/18136tris; no per-frame reconstruction. `Sea Cave Approach/cliff-backing-publication.json`:1201/0+148/0guard,9pairs/18inspected images. Main gaps close, some joins/tint remain. No whole-map/input/FPS acceptance; do not restore rejected generic archived boundary walls.


Sea15004log clusters11141/11149: `forest_venoa_annex_log_clusters.gd` is the
source recipe, three and two logs respectively. Reuses closed Tina timber,
Harbor bindings and Shapes extrusion for staggered masonry; one cached mesh per
ID,6424triangles/8surfaces total. Source cut centres/heights are measured; hidden
base depth follows source feet. Source image paint only on UPWARD endgrain;
never project whole-picture art around bark/masonry. The Fort shader does not
read vertex colours: masonry uses existing painterly surface with that uniform.
`forest_ruby_region_art.gd::annex_ground_art` fixes ONLY11030flat crossed ground
pieces with direct source-axis UVs and original RGBA crop. Preserve its flat
shape/transparent dither, source root and collision; no city fitting or solid lid.
Current `Sea Cave Approach/annex-camp-details-publication.json` records175/0log,
155/0ground,192/0guard,11pairs/22inspected images and48frozen baselines.11036is
still an unfinished crate fallback for a pale curved head/skull-like source form;
exact identity/species unconfirmed. No whole-map/input/FPS acceptance.


Venoa native-height rendering: `forest_venoa_native_height.gd` owns20cached
Venoa-only derivatives for7houses/164walls. Native.045m/pixel stations were
expanded by `native_coastal_frame()` in shared builders; this scoped owner
removes that Y expansion, retaining exact XZ/UV/colour/topology and all26material
objects. Normals and native roof/eave metadata transform together. Frontier
applies it after house/wall construction for direct/joined Venoa only; original
shared builders remain unchanged for Kili/Il/other callers.120source pins and
70baselines are in `Sea Cave Approach/village-native-height-publication.json`.
Current4291/0Metal,3pairs/6inspected images;1317other scenery records and original
physics exact. Native roof pixels agree within.0001; packed normals within.00015.
Material comparison resolves unset values through Metal shader defaults: frozen
resources stored those defaults explicitly. Do not treat Dummy null values as
changed art or a rendered pass. Actual source material references are identical.

`Village Tree Depth/Current/` is a read-only81/0survey:36actual recovered trees,
15graphic IDs,6native-query-reachable views. Static26generic catalog trees are
skipped by RubyRegionArt.contains. Keep good whole volume assets; source-shape/
proportion/crown review remains.11036candidate work in Annex Pale Remains remains
unaccepted and unconnected: green structural tests did not establish the look.


### Source-measured Venoa facade depth —2026-12-05

`forest_venoa_facade_details.gd` reuses the original village atlas, Tina's
outward frame quads and Il's closed beam helper. Two cached recipes attach by
source_graphic metadata to two11276houses and one11279house.11window frames/sills
project.12m; one stone arch/jamb projects.18m with a low.12mthreshold. Frames are
closed volumes, using separate owned wood/stone sides; source front paint stays
at measured source pixels. No second fit, source bitmap edits, collider additions
or per-frame construction.552unique/792placed triangles,5unique mesh surfaces,
3additive MeshInstance3Dchildren. Original door contour tips remain below grade
to preserve vertical jambs; do not clamp their Y separately and make them lean.

11276's2degree plan lean triggered the old Source.reflection_threshold=.01
rear-face rule on its visible wall/porch. House.prepare now uses.1for this graphic
only, fixing up to165pixel UV errors. Live wall samples agree with frame anchors
to.000063pixels. Positions/normals/topology/UV2/colour/index/bounds stay exact;
other original house meshes/materials/layout/collision remain intact. The
height conversion stays Venoa-only; the same-source11276projection correction
also benefits any existing caller of that graphic.

1462/0+1456/0Metal,6literal normal-camera pairs/12inspected images,1317unrelated
frozen records and original static collision exact,3asset PASS. Existing trees
partly obscure11276and the original chest hides11279's lower doorway; neither
was moved.11280prototype is not active: its existing eaves fail to back four
upper source anchors and a sill exceeds the old XZ envelope by.221m. Fix the
source eaves before extending details there.11283/84/86need their own designs.

Current evidence: `Sea Cave Approach/facade-details-publication.json` under the
Venoa Scenery2026-12-04toolkit folder. Keep all70before resources/binaries;
older native-height views remain immutable. The height fixture's separate
--facade-regression mode excludes additive children and acknowledges only the
measured11276UV correction:4267/0fresh Metal preservation-only checks. Current
publication has131source pins/70baselines/64capture pins/30report pins.
Normal-input/forest FPS/whole-map acceptance pending.


### House 11280 roof and window contact — 2026-12-05

The authoritative source contours remain `FORMS` in
`tools/recover_venoa_buildings.py`, exported to `venoa_buildings.gd/json`.
Only 11280 changes here. Its rear ridge was misidentified at (129,37); the
original graphic shows the ridge near (99,27). Five rear curve samples follow
the visible outline; three concealed right samples follow the front slope.
The original atlas and all other five form records reproduce exactly.

`forest_venoa_buildings.gd` constrains this house's front end plane to a minimum
25 cm left overhang and fits the rear curve to a plane 35 cm beyond the original
rear wall. This is inferred depth behind the same source pixels and foundation.
Reuse the existing bilinear `base_point` eave join so all wall corners meet it.
The native-height owner also converts `native_back_roof_points`; keep all roof
metadata in the same frame as the actual mesh. Other source shapes stay intact.

Projected chimney silhouettes cannot serve as physical roof holes. A separate
14 triangle backing uses the same native atlas crop [70,140,48,48], tiled at
2 metres and 3 mm below the source skin. The material is an owned duplicate;
never change the shared atlas material's tile size. This closes side-view gaps
without chimney picture fragments on the roof or edits to the source bitmap.
11280 now has three building surfaces. Its three source-measured windows reuse
the existing frame cache, adding 180 triangles/two surfaces/one child. All active
facade details now total 14 windows and one door across four houses, three
cached meshes, 732 unique/972 placed triangles. Construction stays at setup.

Current checks: 1474/0 Metal, 45/0 focused geometry/backing, 4275/0 final native
height/material/frozen-scenery preservation; three literal pairs/six inspected
images. Original foundation, root, static collision and 1317 unrelated records
remain exact during both view states. Existing perimeter walls obscure parts
of the views. Source recoverer --check passes; general preservation has three
PASS results and the asset audit reads 319 assets with zero errors. No current
normal-input, foreground forest FPS or whole-map acceptance.

Authority: `Sea Cave Approach/house-11280-eaves-publication.json` under the Venoa
Scenery2026-12-04 toolkit folder: 132 source pins, 70 original baselines,
71 capture pins and 49 report pins. Earlier source/captures remain immutable.
The 42/2 coverage candidate and open-chimney-gap views are retained as rejected.
Next source-specific facade forms are 11283/11284/11286; do not copy the window
layout onto their different dormers, raised shop or statue niches.


### House 11283 porch, infill and cargo — 2026-12-05

Source stations remain authoritative in `tools/recover_venoa_buildings.py`:
`FORMS[11283].porch_posts`, `porch_heads` and `porch_cargo`, exported to the same
native building data. Original atlas bytes, all six original image hashes and
the other five form records stay exact. The foundation/root/entrance/collision
remain with their original owners. Every one of the 16 near/rear roof sample
pixels reprojects within 0.000031 pixels. Main roof depth follows the original
foundation plus 25 cm minimum left overhang; it is not forced out to the posts.
The separate porch header follows observed native heights 4.905/4.77 metres.
Rafter backs, braced infill and prop backs/thickness are explicitly inferred.

Whole-picture projection put the forward gable window onto the wall behind the
porch as well. That wall now has a separate infill material and physical timber
bracing. Keep the single original upper window on its actual gable plane.
One barrel reuses `forest_tina_harbor_details.cask`; two stacked crates reuse
only the accepted `minokia_crates/11018.res` physical surface. Preserve its source
input validation and skip its Minokia picture overlay. These parts are fitted
once in physical 3D dimensions to Venoa's measured feet/height, not subjected to
another isometric image-bounds fit. Shared resources/materials are immutable.
The owned cargo material uses a local brown tint. The native red roof backing
also closes projected dormer-silhouette holes, using the original 48 pixel crop.

11283 is now 1548 triangles/six surfaces/three textures, up from 145 triangles/
two surfaces. Timber/stone/roof/infill/cargo stay combined in the existing cached
house mesh. Its new two windows/wood doorway add 168 triangles/two surfaces/one
child, with a 14 cm wooden door frame depth. Other accepted detail recipes keep
exact position/UV/colour/index bytes and effective materials; their actual live
meshes are frozen in `Remaining Facades/Before/`. Do not overwrite those files.

Final Metal 1516/0, geometry 39/0, native height/material/frozen scene 4307/0;
three literal normal-camera pairs/six inspected images. All 1317 unrelated frozen
records and original static physics stay exact during both displayed states.
The mounted NPC/gate partly obscure the second view; the third remains tree/
gate/NPC obscured. Three asset PASS results, source --check and 319 asset audit/
zero read errors. No normal-input crossing, foreground forest FPS or whole-map
acceptance. Current authority: `Sea Cave Approach/house-11283-porch-publication.json`
under the Venoa Scenery2026-12-04 toolkit folder, with 141 source pins/73 baselines/
78 capture pins/85 report pins.

11284/11286 prototypes are archived and inactive. Actual attachment probes found
missing facade backing, and 11284 has UV errors up to 57.843 pixels. Correct the
source plane/layer classification before adding their raised-shop/relief frames.
Do not remove original relief art or substitute ordinary glass windows there.

## House11284 projection correction; structure still pending

The raised shop's slightly leaning source-left wall had a small negative Z
normal. The old .01 rear-face rule reflected its source paint, with measured
UV error57.84309pixels. Its local threshold is now.1, the same bounded repair
already used for11276. Existing supported samples now match within.0002461pixels.
Only11284UVs change: all positions/normals/other attributes/topology/bounds,
materials, source art, foundation, stair geometry, root and physics stay exact.
No new11284frame is active. Six upper corners remain unbacked (left window0/1,
first door4/5, second door8/9). Those require actual source-plane/gable/bay work;
do not slide frames onto a nearby surface or loosen registration to hide it.

Direct default playable load:1447/0Metal, three literal camera/player pairs and
six inspected images in `House 11284 Shop/Projection Active/`. Viewpoints are
(-3,-33),(12,-18),(39,-18), native-entry reachable by query. The first corrects
the side-wall paint; front/oblique views still show incomplete roof/wall joins
and shallow/missing volume. This is not whole-shop visual acceptance. Every
1406other current geometry record stays exact;1317unrelated frozen baseline
records and original static physics exact in both states. Fresh final village
height/material guard4307/0, three asset PASS and source --check PASS.

Original11283publication and all73baselines/78oldcaptures/85oldreport pins are
retained. Original accepted11276/79/80/83details remain active. Whole village,
11284/86structural finish, vegetation/surroundings, sea finish, held-input normal
crossings and foreground dense-forest timing remain pending. Existing native
window focus/access blocker is unchanged; unfocused Metal captures do not prove
smoothness. No app export or Survival change.

Current11284projection manifest:142source pins/76baselines/85capture pins/95report pins, including all older protected entries. Authority: `Sea Cave Approach/house-11284-projection-publication.json`.

##11284 source gabled caps and real roof/wall intersections active

Two measured source roof-cap contours now sit over the shop's original doorway/
window groups. Only11284gains those source records; all six original RGBA hashes,
whole runtime atlas bytes, origins/rectangles and the five other records stay exact.
Main roof stations, original foundation, support/stair source pixels and house
bounds are unchanged. Source contours determine visible shapes; concealed cap
depth uses the existing source extrusion rule. Roof shell thickness12cm, timber
undersides/fascia and wall continuation behind the overhang are inferred.

The end gable now meets the ACTUAL main roof extrusion at the original wall plane,
clipped to its original foundation width. Copying visible eave pixels onto that
plane was wrong: it left one window corner unbacked. That rejected candidate is
archived in `House 11284 Shop/Inset Pixel Curve Candidate/`. Main and small caps
now use the roof/wall intersection, with clipped infill above the existing wall
and solid curved undersides. Native48pixel roof backing closes projected cutout
holes. Original roof/profile/depth and stair vertices remain exact; tread/riser
vertex max deviation2.3842e-7m. All12sampled facade corners have actual source-
matched wall backing, maxUVerror.0002461pixels. This supersedes the prior six-
missing-corners diagnostic. No11284new frame/recess has been activated yet.

Final default playable Metal1443/0, three literal normal-camera/player pairs/six
inspected images; headless147/0 proves five other house assemblies match the
archived accepted assembler byte-for-byte in every vertex attribute/effective
material. Fresh village Metal4315/0covers20shapes/seven houses/164wall placements/
32material surfaces and1317unrelated frozen records/static physics. All1406other
current geometry records unchanged during matched states. Three asset PASS,
source --check PASS, audit319/0readerrors. House607→803triangles,2→3surfaces, two
shared textures, existing cached house node only. No per-frame or gameplay work.

This is a PARTIAL structural improvement: main dormer still looks blocky, roof/
stair paint and source-led material finish need further care. Doorway recesses
and all raised11284frames remain next;11286relief frames stay inactive. Original
left/front/oblique review points(-3,-33),(12,-18),(39,-18)are query-reachable, not
new held-input traversal evidence. Normal crossings/foreground forest FPS still
lack evidence because native window focus/access is unchanged. No whole shop,
village, sea map or region is accepted. No app export or Survival change.

Current11284structure manifest: 142source pins/81baselines/92capture pins/116report pins. Authority: `Sea Cave Approach/house-11284-structure-publication.json`.

##11284 solid doors and four source-contour windows active

Four source-traced timber window rims/sills and two closed deep casings now attach
to the original shop. Actual glazing/casing contours exclude the painted open
shutters. The front two follow the visible source trapezoids below their gabled
caps. Source doorway records are shared by wall holes,6cmclosed leaves and the
frame owner. Casings project24cm; door backs anchor to unchanged top stairs in
planes parallel to the original wall. Native panel offsets from the broad wall:
first-.5994654m, second+.0641333m; both behind their casing fronts. Native lower
threshold clearances are.045–.05184m and.12312–.12996m. Eight actual interior
samples confirm the old wall door pictures have been removed; no duplicate flat
picture remains across the real opening. Layout/entrance roots/collision and
all original stair vertices stay unchanged.

The earlier main roof contour was wrong: it crossed visible upper-window art.
The source overlay `House 11284 Shop/Portal Depth/roof-contour-review.png` shows
old pink vs reviewed cyan. Ten reviewed rim points replace that eight-point
approximation. First four stations, final eave, ridge depth, original XZbounds
and all body wall/eave tops remain exact. The upper physical envelope changes
11.6189785→12.119174native m; this is one source-contour/depth refinement, not a
global height change. Original bitmap/atlas bytes and all six RGBA hashes are
exact. Only11284roof/doorway source fields change; its other fields and the five
other source form records remain exact. Source flue/roof furniture anchors keep
their original pixels while their inferred depth follows the corrected roof.
This supersedes the earlier claim that retaining all eight old stations was
sufficient to establish the correct source roof shape.

Final Metal1586/0with three literal normal-camera/player pairs/six inspected
images, also literal matches to the prior structural camera/player views.
Metal geometry/material148/0: all24window/casing back corners have source-matched
backing within.0001221pixels, frames are closed volumes, five other house arrays
and four accepted facade caches preserved. Initial headless material diagnostics
were not accepted; actual Metal comparisons pass. Misread initial frame contours
and pre-roof-correction failures are archived, not hidden.

Current six detailed houses carry20windows/four doors across five caches:
1236unique/1476placed detail triangles,11unique detail surfaces. New shop details
336triangles/two surfaces/one child; house803→900triangles, still three surfaces/
two textures. Original roof/leaf material owners reused, with an owned timber
frame tint; setup-only generation, no per-frame work. Fresh Metal native-height/
material guard4315/0covers20shapes/seven houses/164walls/32surfaces;1317unrelated
frozen records/static physics exact. All1406other current geometry records exact
during matched states. Three asset PASS, source --check PASS, audit319/0readerrors.

Partial improvement only: main dormer remains blocky; shutters, flues, stair
paint/timber surfaces and broader village surroundings still need finishing.
11286relief frames remain inactive. Full1522rows plus11supplementary contexts
remain unfinished. Above-boats/farther boat scenery deferred with access intact.
No new held-input crossing or foreground forest timing evidence: native window
access/focus still blocked. No whole-shop/map/region acceptance, export or
Survival change. Review the long two-stair shop via Play Goemon at local points
(-3,-33),(12,-18),(39,-18); these are query-reachable views, not newly walked routes.

Current11284portal manifest: 143source pins/87baselines/99capture pins/147report pins. Authority: `Sea Cave Approach/house-11284-portals-publication.json`. Direct-village captures are current; joined-approach captured coverage remains pending.

##11284 curved, roof-supported dormer active

The old dormer profile sampled shingles/main-roof art instead of its visible
curled front edge. Its unequal eaves plus a flat loft base produced the tall
rectangular side seen in the normal camera. A reviewed12point rim now follows
the original small gable. Source timber feet(333,245)/(367,229) establish its
front plane on the actual main roof. Front/back/side infill clips against that
roof, rather than floating on a flat shelf. Existing roof extrusion reaches the
visible rear ridge(252,110);12cmcurved undersides add thickness. Hidden rear
infill uses existing timber material, with no reflected whole-building image.
The source overlay is `House 11284 Shop/Dormer/profile-review.png`.

Only11284's dormer source record changes. Runtime atlas/six original RGBA hashes,
all other11284fields, five other form records and the complete main roof/body/
foundation/eave/stair metadata remain exact. All five accepted facade caches
are preserved. Actual rim vertices match within.00000163native m; actual native
paint within.0001259pixels. Both source timber feet meet actual painted gable
triangles on the main roof. No native-picture back-gable triangles remain;
22rear triangles use timber. The upper envelope refines12.119174→11.458576native
m; XZfootprint, root placement, main roof/door/window/stair positions and physics
stay unchanged. Concealed depth/undersides/rear are explicitly inferred.

Final1630/0Metal with three literal normal-camera/player pairs/six inspected
images, also matching the prior portal views. Accepted doors/windows remain
visible in BOTH states. First angle partly hides the ornament behind the end
roof; front and oblique angles show its curved volume. Current191/0Metal geometry/
material guard,4315/0Metal village guard, three asset PASS/source --check PASS/
audit319zero read errors. All1407other current geometry records,1317unrelated
frozen records and original static physics retained. House900→961triangles,
still three surfaces/two shared textures; no new nodes or frame-loop work.

The dormer now reads as a roof-supported curved feature rather than a box.
Shutters/flues/stair and timber material finish,11286source relief/facade work,
foliage/grass/path/wall/cliff/shore care and the wider1522+11scope remain open.
No whole shop/map/region acceptance. Foreground forest timing/normal held-input
crossings still lack evidence because native window access/focus is unchanged.
No export or Survival change; above-boats/farther boat work stays deferred.

##Approach ownership correction — next priority

Earlier references to a joined Venoa owner were an assumption. Current source
`CONNECTED_VILLAGES` contains only east_gate→il_village/north_coast→alyut;
south_lakes→venoa is absent. South Lakes `_outer_plan` separately copies Venoa
rows withx>=6:11284at(25.5,-33) and11286at(42,10.5), plusVENOA_TO_ROAD(-222,63),
nominal local positions(-196.5,30)/(-180,73.5). Native-height/facade apply currently
runs for direct Venoa. Source inspection is not runtime reachability/render proof.

Next load the actual South Lakes approach using the existing audit, inventory
those two shell instances and wall owners, verify their original reachability/
visibility, then use the existing native presentation owner for any live copied
shells that lack it. Freeze before views/arrays/physics first; do not assume the
village7house/164wall census applies there. Match normal-camera before/after and
keep original roots/roads/collision/transitions. Do not invent a connected-village
route or declare an unreachable legacy copy a live branch. Broader approach,
village and海洞 finish remains the priority; farther boat scenery stays deferred.

Current11284dormer manifest: 146source pins/92baselines/106capture pins/161report pins. Authority: `Sea Cave Approach/house-11284-dormer-publication.json`. South Lakes approach copies need runtime review; they are not a configured joined Venoa view.
