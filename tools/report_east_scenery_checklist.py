"""Track scenery acceptance separately from East Gate source/route counters."""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REGION = ROOT / 'build/Other Files/Asset Toolkit/East Gate Region'
OUT = REGION / 'Scenery Pass2026-12-02'
GROUPS = {
    6: 'Komatei ruin sections', 7: 'room columns', 8: 'Lektal annexes',
    9: 'room furniture', 10: 'ground motifs', 11: 'MagicShop10075',
    12: 'casework', 13: 'counter/table forms', 14: 'Native27 trees',
    15: 'mounted details', 16: 'misc furniture', 17: 'market goods',
    18: 'small ceremonial hourglasses', 19: 'roof3255',
    20: 'display furniture', 21: 'counter segments', 22: 'Nature240',
    23: 'ball pier1230127', 24: 'carved pier1230051', 25: 'embedded carved wall1230054',
    26: 'Minokia gold stilt cottages',
    27: 'Minokia lamps, vanes, native signs, curbs and descending banks',
    28: 'Minokia red stilt cottage pilot',
    29: 'Minokia blue stilt cottage family',
    30: 'Minokia native stable shelter',
    31: 'Minokia native livestock shed',
    32: 'Minokia northern green-tower cottages',
    33: 'Source-matched existing Falan low brick planter masters',
    34: 'Native trimmed hedge crowns and separate pale masonry',
    35: 'Native X-run, junction and corner hedge variants',
    36: 'Native carved gateway posts and Z headers',
    37: 'Source-sized complete wood/metal noticeboards',
    38: 'Native ivy column with a brick plinth and pale rim',
    39: 'Source-sized plain brick piers with separate stone caps',
    40: 'Minokia complete northern twin-turret cottage',
    41: 'Minokia mossy stone arch and open timber gate leaves',
    42: 'Minokia source-sized plank shipping crates',
    43: 'Regional source-sized arched leaves and masonry log screens',
    44: 'Regional source-aligned round-log stockades',
    45: 'Original arched gate leaves with separate masonry posts',
    46: 'Regional original mossy stone arches and open timber gates',
}


def read(path):
    return json.loads(path.read_text())


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def relative(path):
    return str(path.relative_to(ROOT))


def freshness(report):
    hashes = report.get('source_hashes', report.get('runtime_source_hashes', {}))
    changed = []
    for name, expected in hashes.items():
        path = ROOT / name.removeprefix('res://')
        if not path.is_file() or digest(path) != expected:
            changed.append(name)
    return dict(recorded_files=len(hashes), changed=changed,
                current_for_recorded_files=not changed if hashes else None,
                scope='Stored observations only; no gameplay or visual check rerun by this report.')


def build():
    ledger_path = REGION / 'region-checklist.json'
    handoff_path = REGION / 'Source Audit/final-source-handoff.json'
    checkpoint_path = REGION / 'latest-checkpoint.json'
    fallback_path = REGION / 'Visual Landmarks/Remaining Fallback Audit/final-boxes.json'
    ledger, handoff, checkpoint, fallback = map(read, [ledger_path, handoff_path, checkpoint_path, fallback_path])
    inputs = {relative(p): digest(p) for p in [ledger_path, handoff_path, checkpoint_path, fallback_path]}
    # These are frozen discovery snapshots; failure means reconcile the handoff, never silently shrink scope.
    for name, expected in handoff['source_snapshots'].items():
        path = REGION / name
        assert digest(path) == expected, f'Pinned source handoff changed: {name}'
        inputs[relative(path)] = expected
    pending, live, generic, legacy = defaultdict(list), defaultdict(Counter), defaultdict(Counter), defaultdict(Counter)
    for row in fallback['runtime_dispatch_delegates']:
        for resolved in row['resolved_runtime_contexts']:
            context = resolved['context']
            live[int(context['map'])][resolved['runtime_owner']] += int(context['count'])
    for row in fallback['final_box_graphics']:
        for context in row['contexts']:
            if 'map' in context:
                generic[int(context['map'])][int(row['graphic'])] += int(context['count'])
            else:
                assert context == {'generated_dependency': True}, f'Unknown fallback context: {context}'
    for row in fallback['legacy_contexts_requiring_separate_audit']:
        legacy[int(row['context']['map'])][int(row['graphic'])] += int(row['context']['count'])

    def work(maps, text, evidence):
        for ident in maps:
            pending[ident].append(dict(work=text, evidence=evidence))

    work([2000], 'Original Il low-frame assembly, all143 bank contacts, exact field gates, six house returns, dock2801 and harbor; green cliffs/stretched source-specific palisade remain unfinished.', 'NEXT_UNFINISHED.md#4; Classic Architecture/BUILDING_WORK_STATE.md')
    work([2400], 'Retain canonical full-source coverage/buildings/banks; repair green cliff slabs and stretched stable art. Separate original100/2400 contexts still private.', 'CURRENT_STATUS.md; NEXT_UNFINISHED.md#1-4')
    work([11003, 11004, 11005, 11028], 'Cave walls/cliff bases and source handoffs need scenery review; preserve existing Habaru/Oznik routes and combat.', 'NEXT_UNFINISHED.md#9; Explore Access/habaru-continuous-journey.json')
    work([11031, 11039, 11040, 32276, 33000, 33298], 'Full ancient-root/canopy compound remains private; preserve exact BG+PG1 composition and source routes.', 'Background Layers/README.md; assets/maps/falan/east_region/root_compounds/data.json')
    work([33500, 33000, 33298], 'Kanabella ornate BG houses:45 exact groups across these three maps; source assemblies exist, measured3D bodies/roofs/doors and actual review remain unfinished.', 'Background Layers/kanabella-house-compounds.json')
    work([43500], 'Minokia has 16 layered cottage placements, 11 town-adjacent. All four gold1233284 cottages and the red1233283 pilot at68,82 are active. The red cottage owns 55 exact BG cells and 96 closed native-water cells; its original68,88 doorway and return pass. BAR1233156 and all 650 native10627/10628 curbs are active only in43500. Canonical red41/0 and final matched/depth views48/0 preserve source, Native collision, 48 NPCs and travel. Remaining cottage placements, rear red paint seams, other gray panels and surroundings remain unfinished. The historical gold camera limits and lower-curb physical-ray obstruction remain explicit.', 'Stilt Compounds/gold-publication-2026-12-02.json; build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/publication.json')
    work([11032], 'The19-family transparent fine-branch grid reduction is active:77/0geometry/material contracts,14/0actual checks,21/0scenery/party/routes and both inspected canonical angles. All965trees/240native enemies retained. Foreground smoothness remains unqualified.', 'Runtime Audit/Source100 Missing13/Tree Whole Canopy Candidate/Rounded Leaf Material Candidate/Transparent Branch Grid Study/publication.json')
    work([43000], 'Continental ground, scenery and cottage-family contexts require actual review; do not apply a universal foreground-roof recipe to mixed BG compounds.', 'Background Layers/README.md; Classic Architecture/BUILDING_WORK_STATE.md')
    work([31954], 'East BeastCastle footprint/71tuple compound retained; roofs, cupola, coping, paving and lower facade require remeasurement; earlier blocky candidate rejected.', 'Classic Architecture/BUILDING_WORK_STATE.md')
    work([33608], 'Keep live exact186BG mouse statue and published ball/carved piers. Embedded1230052/55/56, other borders and surrounding walls remain unfinished.', 'latest-checkpoint.json#embedded_carved_piers; CURRENT_STATUS.md')
    work([31900], 'Bounded low-furniture camera fix is live; lower pedestal remains bed-occluded and coarse room walls unfinished.', 'Display Furniture/Low Prop Camera/publication.json')
    work([32276, 32277], '10075 whole MagicShop reuse is live; contextual camera/clearance review is scoped evidence, not whole-map acceptance.', 'Classic Architecture/BUILDING_WORK_STATE.md')
    work([43000, 43700], 'Keep published3255 roof and two Lektal annex forms/support; inspect adjacent facades/terrain and remaining scenery independently.', 'SHARED_RENDERER_OWNERSHIP.md; Lektal Annexes/VISUAL_REVIEW.md')
    publication_path = ROOT / 'assets/maps/falan/east_region/carved_pier_study/publication-1230054.json'
    publication = read(publication_path)
    assert publication['appearance'] == 1230054 and publication['status'] == 'published_bounded_visual_acceptance'
    assert publication['failures'] == 0 and not publication['fixture_mesh_swap']
    inputs[relative(publication_path)] = digest(publication_path)
    published_maps = {int(k): v for k, v in publication['actual_counts'].items()}
    work(published_maps, 'Carved1230054 is active through group25, with matched and canonical no-swap views. Adjacent scenery and whole-map acceptance remain unfinished.', relative(publication_path))
    tree_root = REGION / 'Runtime Audit/Source100 Missing13/Tree Whole Canopy Candidate/Rounded Leaf Material Candidate'
    tree_census_path = tree_root / 'active-placement-census.json'
    tree_contract_path = tree_root / 'publication-contracts.json'
    tree_census, tree_contract = read(tree_census_path), read(tree_contract_path)
    assert tree_contract['checks'] >= 19 and not tree_contract['failures']
    tree_maps = {int(row['source']): row['placements'] for row in tree_census['maps'] if int(row['source']) != 2000}
    assert sum(tree_maps.values()) == 178 and len(tree_maps) == 16
    for path in [tree_census_path, tree_contract_path]:
        inputs[relative(path)] = digest(path)
    work(tree_maps, 'Tree10074 uses its live rounded volumetric crown in the existing owner. Canonical runtime cleanup, remaining wood detail and normal-population forest verification are still pending; this does not accept the whole map.', relative(tree_contract_path))
    gold_path = REGION / 'Stilt Compounds/gold-publication-2026-12-02.json'
    gold = read(gold_path)
    assert gold['map'] == 43500 and gold['graphic'] == 1233284 and len(gold['houses']) == 4
    assert not gold['native_layout_changed'] and not gold['survival_changed']
    assert gold['changed_bg_tuples'] == 168 and gold['canonical']['script_errors'] == 0
    assert gold['canonical']['failures'] == len(gold['canonical']['camera_limits']) == 2
    assert not gold['canonical']['source_changed_during_run']
    inputs[relative(gold_path)] = digest(gold_path)
    waterfront_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/publication.json'
    waterfront = read(waterfront_path)
    assert waterfront['active'] and waterfront['source'] == 43500
    assert waterfront['red']['source_cell'] == [68, 82]
    assert waterfront['red']['normal_entry_and_return_verified']
    assert waterfront['curbs']['placements'] == [282, 368]
    assert waterfront['canonical']['red']['checks'] == 41 and not waterfront['canonical']['red']['failures']
    assert waterfront['canonical']['final_views']['checks'] == 48 and not waterfront['canonical']['final_views']['failures']
    assert waterfront['no_app_export'] and waterfront['no_foreground_fps_claim']
    inputs[relative(waterfront_path)] = digest(waterfront_path)
    waterfront_parts = [
        dict(appearance=1233283, placements=1, source_cell=[68, 82],
             background_tuples=55, closed_water_cells=96, remaining='Rear paint seams and other cottage placements'),
        dict(appearance=1233156, placements=1, source_cell=[93, 91]),
        dict(appearances=[10627, 10628], placements=650, unchanged_non_uv_geometry=True,
             camera_limit=waterfront['curbs']['lower_center_visibility_limit']),
    ]
    for part in waterfront_parts:
        part.update(evidence=relative(waterfront_path), freshness=freshness(waterfront), whole_map_accepted=False)
    posts_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/posts-publication.json'
    posts = read(posts_path)
    assert posts['active'] and posts['source'] == 43500 and posts['canonical']['checks'] == 70
    assert posts['canonical']['failures'] == 0 and not posts['survival_changed']
    inputs[relative(posts_path)] = digest(posts_path)
    for part in posts['improvements']:
        waterfront_parts.append(dict(**part, evidence=relative(posts_path), freshness=freshness(posts), whole_map_accepted=False))
    work([43500], 'All21 original10424 double street lamps, hospital1233167 and SHOP1233168 are now active through bounded group27. Final default70/0 and six matched views preserve every source transform, Native collision,48NPCs, travel and normal road. Existing matching lamp master is prepared offline; no runtime primitive readback. Other cottages, cliffs, banks and surrounding scenery remain pending.', relative(posts_path))
    blue_path = REGION / 'Stilt Compounds/blue-publication-2026-12-03.json'
    blue = read(blue_path)
    assert blue['active'] and blue['placements'] == 4 and blue['canonical']['checks'] == 88
    assert blue['canonical']['failures'] == 0 and blue['changed_bg_tuples'] == 166
    inputs[relative(blue_path)] = digest(blue_path)
    waterfront_parts.append(dict(appearance=1233286, placements=4, town_adjacent=3,
                                 disconnected_southern=1, evidence=relative(blue_path),
                                 freshness=freshness(blue), canonical_metal_waits=2,
                                 whole_map_accepted=False))
    work([43500], 'Blue1233286 is active at all four original anchors with166exact BG cells and332closed BGwater cells across three audited pools. Paired39/0, CPU10/0, canonical88/0; all six canonical views inspected. Original43520/43573entry/returns pass. Two startup Metal waits remain recorded. Remaining cottage placements, rear paint joins and surrounding scenery remain unfinished.', relative(blue_path))
    green_path = REGION / 'Stilt Compounds/Green Tower/publication.json'
    green = read(green_path)
    assert green['active'] and green['placements'] == 3 and green['runtime_group'] == 32
    assert green['changed_bg_tuples'] == 171 and green['closed_water_cells'] == 313
    assert green['canonical']['checks'] == 91 and green['canonical']['failures'] == 0
    assert green['additional_front_views']['checks'] == 98 and green['additional_front_views']['failures'] == 0
    assert green['untouched_southern_cell'] == [58, 191] and not green['whole_map_accepted']
    inputs[relative(green_path)] = digest(green_path)
    waterfront_parts.append(dict(appearance=1233287, placements=3, source_cells=green['northern_cells'],
                                 background_tuples=171, closed_water_cells=313,
                                 evidence=relative(green_path), freshness=freshness(green),
                                 whole_map_accepted=False))
    work([43500], 'Northern green-tower1233287cottages at44,82/90,82/90,143are active through group32: raised main body, two source roof lobes, green turret, timber ribs and original-loft door. Exact171BG/313closedwater cells; CPU14/0, arrival-connected before98/0, default91/0and six additional front views98/0. All12current images inspected, six matched camera strings/cells exact, three original room entry/returns pass. Shared blue floor arrays remain bit-identical. Crest join can still read as floating; rear palette/windows and hanging-detail depth remain unfinished. Different southern58,191unchanged. These three northern placements have bounded geometry repairs; current cottage totals are recorded in later followups and all village/region finishing remains pending.', relative(green_path))
    twin_path = REGION / 'Stilt Compounds/Twin Turret/publication.json'
    twin = read(twin_path)
    assert twin['active'] and twin['runtime_group'] == 40 and twin['placements'] == 1
    assert twin['canonical_checks'] == 78 and twin['canonical_failures'] == 0
    assert twin['changed_bg_tuples'] == 53 and twin['closed_water_cells'] == 97
    assert twin['untouched_southern_cell'] == [37, 186] and not twin['whole_map_accepted']
    inputs[relative(twin_path)] = digest(twin_path)
    waterfront_parts.append(dict(appearance=1233285, placements=1, source_cell=[67, 115],
                                 background_tuples=53, closed_water_cells=97,
                                 evidence=relative(twin_path), freshness=freshness(twin), whole_map_accepted=False))
    live[43500]['forest_east_twin_turret_stilt'] = 1
    if generic[43500].get(1233285, 0):
        assert generic[43500][1233285] == 2
        generic[43500][1233285] -= 1
    work([43500], 'Complete northern twin-turret1233285at67,115is active/group40: reused main kit, two stacked closed turrets and raised loft supports;53retained BG/97closed water cells. Studio11/0, before67/0, default78/0with two literal cameras/cells74.875degrees apart, all four images inspected, original road and43540entry/return preserved. Source/walk/Native/collision/NPC/travel compare equal across sessions; initial model seeds differ but each session retains its seed.13/16bounded cottage placements now include all11town-adjacent forms. Three disconnected southern placements remain original. Tiled roof/back transitions, crest/hanging details, nearby tall slabs/stretched wooden pieces and village/region finishing remain pending.', relative(twin_path))
    arch_path = REGION / 'Minokia Canal Props/publication.json'
    arch = read(arch_path)
    assert arch['active'] and arch['runtime_group'] == 41 and arch['placements'] == 5
    assert arch['canonical_checks'] == 60 and arch['canonical_failures'] == 0
    assert arch['before_checks'] == 72 and arch['before_failures'] == 1
    assert arch['studio_checks'] == 11 and arch['studio_failures'] == 0
    assert len(arch['literal_camera_cell_matches']) == 2 and arch['old_padding_triangles'] == 11
    west = arch['supplemental_west_gate_review']
    assert arch['active_west_gate_ownership_only'] == [] and not arch['whole_map_accepted']
    assert west['checks'] == 52 and not west['failures'] and west['both_images_inspected']
    assert len(west['views']) == 2 and west['views'][1]['angle'] >= 15
    assert not west['matched_before_available']
    inputs[relative(arch_path)] = digest(arch_path)
    for serial, count_ in arch['counts'].items():
        assert generic[43500].get(int(serial), 0) in [0, count_]
        generic[43500].pop(int(serial), None)
    live[43500]['forest_east_minokia_arch_gates'] = 5
    waterfront_parts.append(dict(appearances=arch['appearances'], placements=5,
                                 evidence=relative(arch_path), freshness=freshness(arch),
                                 missing_matched_before=[17, 114], current_west_views=2, whole_map_accepted=False))
    work([43500], 'Group41activates original11331/11332stone arch and11075/11076open leaves at five exact original PG1anchors. Original pillar/prop recipes sampled the correct source crops but11UVtriangle centroids hit opaque atlas padding over original transparency. Prepared16/0, closed-section/crown studio11/0, unchanged Il arrays2/0and default60/0retain two literal approach-camera/cell matches, three normal roads,43540door return and original source/Native/collision/NPC/travel. All four paired images inspected. Historical before72/1lacked a west17,114view; supplemental read-only52/0now has two inspected clear default-map eyes from connected18,110and19,115roads,143.618degrees apart, without collision edits. No matched west before exists. Angular arch/crown, regular rear finish and wider village/region work remain pending. Ground4/0is recorded; no forest qualification.', relative(arch_path))
    crates_path = REGION / 'Minokia Crates/publication.json'
    crates = read(crates_path)
    assert crates['active'] and crates['runtime_group'] == 42 and crates['placements'] == 5
    assert crates['canonical_checks'] == 77 and not crates['canonical_failures']
    assert crates['preparation_checks'] == 10 and not crates['preparation_failures']
    assert len(crates['matched_views']) == 5 and all(row['exact_cell'] and row['maximum_pose_delta'] <= 1e-6 for row in crates['matched_views'])
    assert crates['occluded_pair'] == 'north-crate-second' and not crates['whole_map_accepted']
    inputs[relative(crates_path)] = digest(crates_path)
    live[43500]['forest_east_minokia_crates'] = 5
    waterfront_parts.append(dict(appearances=crates['appearances'], placements=5,
                                 evidence=relative(crates_path), freshness=freshness(crates),
                                 clear_pairs=4, occluded_pair=crates['occluded_pair'], whole_map_accepted=False))
    work([43500], 'Group42activates the five original11016/11018shipping crates: source-sized closed planks, separate frames/rims/braces and original native paint. Prepared10/0and default77/0retain all five transforms, source/Native/collision/NPC/travel and normal19,116to24,116quay crossing. Five matched camera poses/cells: four literal strings and one9e-10basis assignment delta. All ten paired images inspected; north second is roof-occluded and not a clear depth signoff, and the shipping cluster still lacks a fully clear second eye. Old same-source cold reconstruction confirms geometry/face-fit versus missing-material causes, not stale cache. Native dither/rear finish, adjacent11079at17,115and11147/11148at16/17,116and wider village/region remain unfinished. Ground4/0current; no foreground forest claim.', relative(crates_path))
    timber_path = REGION / 'Minokia Timber/publication.json'
    timber = read(timber_path)
    assert timber['active'] and timber['runtime_group'] == 43 and timber['placements'] == 3
    assert timber['canonical_checks'] == 51 and not timber['canonical_failures']
    assert timber['before_checks'] == 45 and not timber['before_failures']
    assert timber['preparation_checks'] == 12 and not timber['preparation_failures']
    assert timber['studio_checks'] == 5 and not timber['studio_failures']
    assert timber['old_padding_triangles'] == 4 and len(timber['literal_camera_cell_matches']) == 2
    assert not timber['whole_map_accepted'] and timber['regional_rollout']['active_maps'] == [43500]
    inputs[relative(timber_path)] = digest(timber_path)
    for serial in timber['appearances']:
        assert generic[43500].get(serial, 0) == 1
        generic[43500].pop(serial)
    live[43500]['forest_east_minokia_timber'] = 3
    waterfront_parts.append(dict(appearances=timber['appearances'], placements=3,
                                 evidence=relative(timber_path), freshness=freshness(timber),
                                 matched_map_views=2, whole_map_accepted=False))
    work([43500], 'The original group43pilot repaired11079at17,115and11147/11148at16/17,116using an arched leaf/post and distinct three-/four-log screens. Prepared12/0, studio5/0and default51/0retained two literal views and the normal quay crossing. UV4/0confirmed correct crops with four triangles over original transparency; generic geometry also misclassified the shapes. Source-toned stone fill preserves opaque native RGB. This pilot publication is historical; the later regional publication records the current33-map owner. Gate/log/stone finish and whole-map scenery remain unfinished.', relative(timber_path))
    regional_timber_path = REGION / 'Minokia Timber/Regional Rollout/publication.json'
    regional_timber = read(regional_timber_path)
    assert regional_timber['active'] and regional_timber['runtime_group'] == 43
    assert regional_timber['source_maps'] == 33 and regional_timber['placements'] == 351
    assert regional_timber['canonical_checks'] == 766 and not regional_timber['canonical_failures']
    assert regional_timber['literal_camera_cell_matches'] == 60 and regional_timber['normal_crossing_maps'] == 30
    assert regional_timber['ownership_only_maps'] == [33298, 45013, 46005]
    assert not regional_timber['whole_map_accepted'] and not regional_timber['survival_changed']
    inputs[relative(regional_timber_path)] = digest(regional_timber_path)
    regional_timber_maps = {row['source']: row for row in regional_timber['maps']}
    assert len(regional_timber_maps) == 33
    live[43500].pop('forest_east_minokia_timber')
    for ident, row in regional_timber_maps.items():
        for serial, count_ in row['counts'].items():
            assert generic[ident].get(int(serial), 0) == (0 if ident == 43500 else count_)
            generic[ident].pop(int(serial), None)
        live[ident]['forest_east_regional_timber'] = row['instances']
        work([ident], f"Group43now uses the three shared prepared timber masters at{row['instances']}exact original PG1placements here. All351placements across33maps retain source/walk/Native/obstacles/NPC/links/seed and saved mesh/anchor contracts. Before700/0and default766/0have60literal camera/cell pairs and30normal crossings. The initial sweep logged one43000Metal timeout; fresh41/0and later Better Sites63/0were clean, without a cause or performance claim. Supplemental12and Better Sites4matched old-renderer reference views are explicitly reconstructed test scenes. " + row['visual_limit'], relative(regional_timber_path))
    ghana_stockade_path = REGION / 'Stockade Preview/publication.json'
    ghana_stockade = read(ghana_stockade_path)
    assert ghana_stockade['active'] and ghana_stockade['source'] == 43600 and ghana_stockade['runtime_group'] == 44
    assert ghana_stockade['placements'] == 33 and ghana_stockade['canonical_checks'] == 17 and not ghana_stockade['canonical_failures']
    assert ghana_stockade['preparation_checks'] == 9 and ghana_stockade['protected_state_equal']
    assert len(ghana_stockade['literal_camera_cell_matches']) == 2 and ghana_stockade['normal_crossing']['passed']
    inputs[relative(ghana_stockade_path)] = digest(ghana_stockade_path)
    # This handcrafted Street recipe was not a generic box in the frozen fallback census.
    assert not generic[43600].get(11145, 0) and not legacy[43600].get(11145, 0)
    live[43600]['forest_east_ghana_stockade'] = 33
    work([43600], 'Group44replaces33original11145stockade placements with three separately closed round logs and the original stone section. Actual59/0trace proved0.1versus0.045m/pixel mismatch on48placements/five shapes. This historical pilot covered only11145; the later regional publication records allfive shapes and current ownership. Prepared9/0and actual before13/0/default17/0retain both literal camera/cell matches, normal57,28to55,28crossing, complete source/Native/collision/NPC/links/seed and prior timber masters/counts. First flat-strip preview rejected; original numeric count-comparison failure retained.348triangles/5surfaces/3materials/4existing textures. Native paint/masonry finish, other old walls/posts, facade/roof/pier/ground/water and whole-map scenery remain open. No Survival edit or forest timing qualification.', relative(ghana_stockade_path))
    regional_stockades_path = REGION / 'Stockade Shapes/Regional Rollout/publication.json'
    regional_stockades = read(regional_stockades_path)
    assert regional_stockades['active'] and regional_stockades['runtime_group'] == 44
    assert regional_stockades['source_maps'] == 27 and regional_stockades['placements'] == 1036
    assert regional_stockades['before_checks'] == 882 and not regional_stockades['before_failures']
    assert regional_stockades['canonical_checks'] == 936 and not regional_stockades['canonical_failures']
    assert regional_stockades['literal_camera_cell_matches'] == 52 and regional_stockades['normal_crossing_maps'] == 26
    assert not regional_stockades['whole_map_accepted'] and not regional_stockades['survival_changed']
    regional_stockade_maps = {row['source']: row for row in regional_stockades['maps']}
    assert len(regional_stockade_maps) == 27 and sum(row['placements'] for row in regional_stockade_maps.values()) == 1036
    inputs[relative(regional_stockades_path)] = digest(regional_stockades_path)
    assert live[43600].pop('forest_east_ghana_stockade') == 33
    for ident, row in regional_stockade_maps.items():
        for serial, count_ in row['counts'].items():
            assert generic[ident].get(int(serial), 0) in [0, count_]
            generic[ident].pop(int(serial), None)
        live[ident]['forest_east_regional_stockades'] = row['placements']
        work([ident], f"Group44now uses five source-specific round-log/stone masters at{row['placements']}exact original PG1placements here,1036across27maps. The actual old Street renderer used0.1m/pixel in the0.045Explore frame. Before882/0and default936/0retain52literal camera/cell pairs,26normal crossings and complete original raw/walk/Native/obstacles/NPC/links/seed. Main consoles are clean; supplemental reference logged one43000Metal timeout and its current counterpart is checked separately. 魯米那斯43600's four added shapes passed30/0preparation,54/0before,57/0default and61/0close review; accepted11145arrays/material values stay exact. " + row['visual_limit'].replace('Ghana', '魯米那斯43600'), relative(regional_stockades_path))
    work([2000, 2400], 'The regional stockade census also records38Il/33Alyutplacements under their separate existing owners. They are excluded only from the direct OriginalMaps wrapper, not from the scenery goal; source-specific volume/finish and actual views still need review. Preserve their existing source-sized fitting and routes.', relative(regional_stockades_path))
    legacy_stockades_path = REGION / 'Stockade Shapes/Legacy Owners/publication.json'
    legacy_stockades = read(legacy_stockades_path)
    assert legacy_stockades['active'] and legacy_stockades['placements'] == 46 and legacy_stockades['source_maps'] == 2
    assert legacy_stockades['before_checks'] == 172 and not legacy_stockades['before_failures']
    assert legacy_stockades['canonical_checks'] == 263 and not legacy_stockades['canonical_failures']
    assert legacy_stockades['literal_camera_cell_matches'] == 4 and legacy_stockades['normal_crossing_directions'] == 4
    assert legacy_stockades['all_protected_payloads_equal'] and legacy_stockades['all_nine_final_images_inspected']
    assert legacy_stockades['remaining_gate_owned_placements'] == 25 and not legacy_stockades['whole_map_accepted']
    assert legacy_stockades['dependency_refresh']['checks'] == 21 and not legacy_stockades['survival_changed']
    inputs[relative(legacy_stockades_path)] = digest(legacy_stockades_path)
    legacy_stockade_maps = {row['source']: row for row in legacy_stockades['maps']}
    assert set(legacy_stockade_maps) == {2000,2400}
    for ident, row in legacy_stockade_maps.items():
        for serial, count_ in row['counts'].items():
            assert legacy[ident].pop(int(serial)) == count_
        live[ident][legacy_stockades['runtime_owner']] = row['placements']
        work([ident], 'The existing native village batch reuses saved source-specific11143/11145/11146round-log/stone masters at46original tuples,24Il/22Alyut, without another height fit. Before172/0/current263/0retain four literal pairs, four normal road directions and complete Native/NPC records/links/obstacles/physics/native prop poses. All nine final images inspected; roof-occluded Alyut reverse is not depth signoff, and an extra reachable65,48flank shows side depth. Proper9+30resource rebuild and21/0comparison preserve all five saved stockades arrays/material pixels and current guards. The five-ID family is now1082active on29maps of1107total;25separate gate-owned11140/11142placements remain. ' + row['visual_limit'], relative(legacy_stockades_path))
    regional_gates_path = REGION / 'Regional Gate Leaves/publication.json'
    regional_gates = read(regional_gates_path)
    assert regional_gates['active'] and regional_gates['runtime_group'] == 45
    assert regional_gates['source_maps'] == 6 and regional_gates['placements'] == 19
    assert regional_gates['canonical_checks'] == 111 and not regional_gates['canonical_failures']
    assert regional_gates['literal_camera_cell_matches'] == 10 and regional_gates['all_protected_payloads_equal']
    assert not regional_gates['whole_map_accepted'] and not regional_gates['survival_changed']
    regional_gate_maps = {row['source']: row for row in regional_gates['maps']}
    assert len(regional_gate_maps) == 6 and sum(row['placements'] for row in regional_gate_maps.values()) == 19
    inputs[relative(regional_gates_path)] = digest(regional_gates_path)
    for ident, row in regional_gate_maps.items():
        for serial, count_ in row['counts'].items():
            assert generic[ident].get(int(serial), 0) in [0, count_]
            generic[ident].pop(int(serial), None)
        live[ident]['forest_east_regional_gate_leaves'] = row['placements']
        work([ident], f"Group45uses two shared original arched leaf/post masters at{row['placements']}exact PG1placements here,19across6maps. Before99/0/default111/0retain10literal camera/cell pairs,5normal crossings and complete raw/walk/Native/obstacles/NPC/links/seed payloads. Native preparation12/0and actual renderer trace4/0distinguish the old generic box from the other leaf's crate misclassification; no common crop/padding defect is established. One current43000Metal timeout is retained. " + row['visual_limit'], relative(regional_gates_path))
    regional_arches_path = REGION / 'Regional Arch Gates/publication.json'
    regional_arches = read(regional_arches_path)
    assert regional_arches['active'] and regional_arches['runtime_group'] == 46
    assert regional_arches['source_maps'] == 22 and regional_arches['placements'] == 59
    assert regional_arches['canonical_checks'] == 375 and not regional_arches['canonical_failures']
    assert regional_arches['literal_camera_cell_matches'] == 38 and regional_arches['normal_crossing_maps'] == 19
    assert regional_arches['all_protected_payloads_equal'] and not regional_arches['whole_map_accepted']
    assert not regional_arches['survival_changed']
    regional_arch_maps = {row['source']: row for row in regional_arches['maps']}
    assert len(regional_arch_maps) == 22 and sum(row['placements'] for row in regional_arch_maps.values()) == 59
    inputs[relative(regional_arches_path)] = digest(regional_arches_path)
    for ident, row in regional_arch_maps.items():
        for serial, count_ in row['counts'].items():
            assert generic[ident].get(int(serial), 0) in [0, count_]
            generic[ident].pop(int(serial), None)
        live[ident]['forest_east_regional_arch_gates'] = row['placements']
        work([ident], f"Group46uses four shared original arch/gate masters at {row['placements']} exact PG1 anchors here,59across22maps. Before331/0/default375/0retain38literal camera/cell pairs,19normal roads and complete raw/walk/Native/obstacles/NPC/links/seed. All92main/alternate/cached images were inspected. Both continental caches are rebuilt4/0with unchanged geometry/counts; actual cached-path53/0still records two43000Metal waits. Foreground timing remains unverified. " + row['visual_limit'], relative(regional_arches_path))
    arch_crown_path = REGION / 'Regional Arch Gates/Crown Repair/publication.json'
    arch_crown = read(arch_crown_path)
    assert arch_crown['active'] and arch_crown['placements_affected'] == 24 and arch_crown['paired_arches'] == 12
    assert arch_crown['canonical_checks_across_three_runs'] == 177 and not arch_crown['canonical_failures']
    assert arch_crown['literal_camera_cell_matches'] == 12 and arch_crown['normal_crossing_maps'] == 6
    assert arch_crown['native_front_pngs_byte_identical'] and arch_crown['gate_arrays_byte_identical']
    assert arch_crown['all_protected_payloads_equal'] and not arch_crown['survival_changed']
    assert not arch_crown['whole_map_accepted'] and arch_crown['shared_triangles'] == 3662
    inputs[relative(arch_crown_path)] = digest(arch_crown_path)
    arch_crown_counts = {ident: sum(int(regional_arch_maps[ident]['counts'].get(str(serial), 0)) for serial in [11331,11332])
                         for ident in arch_crown['source_maps'] if ident != 43500}
    arch_crown_counts[43500] = 2
    assert len(arch_crown_counts) == 6 and sum(arch_crown_counts.values()) == 24
    for ident in arch_crown_counts:
        work([ident], 'The native structural-mask correction closes the crown wedge without moving original anchors or changing native face paint. Preparation16/0/crown11/0 and actual regional117/0+Minokia60/0 retain12literal prior-active camera/cell pairs, six normal-road maps and original43540entry/return. Both gate arrays/front PNGs/all bounds remain exact. Current capture consoles have no ScriptError/Metal wait; earlier waits and focus limits remain. Source paint, stepped cap joins and surrounding scenery remain unfinished. ' + arch_crown['visual_limits'].get(str(ident), 'Minokia cottage approach, other masonry, ground and village scenery remain unfinished.'), relative(arch_crown_path))
    legacy_arches_path = REGION / 'Regional Arch Gates/Legacy Owners/publication.json'
    legacy_arches = read(legacy_arches_path)
    assert legacy_arches['active'] and legacy_arches['placements'] == 3 and legacy_arches['source_maps'] == 2
    assert legacy_arches['before_checks'] == 52 and not legacy_arches['before_failures']
    assert legacy_arches['canonical_checks'] == 50 and not legacy_arches['canonical_failures']
    assert legacy_arches['literal_camera_cell_matches'] == 4 and legacy_arches['normal_crossing_directions'] == 4
    assert legacy_arches['all_protected_payloads_equal'] and legacy_arches['all_eight_final_images_inspected']
    assert legacy_arches['removed_duplicate_visual_boxes'] == 8 and not legacy_arches['survival_changed']
    assert not legacy_arches['whole_map_accepted'] and legacy_arches['all_67_family_placements_active']
    inputs[relative(legacy_arches_path)] = digest(legacy_arches_path)
    legacy_arch_maps = {row['source']: row for row in legacy_arches['maps']}
    assert set(legacy_arch_maps) == {2000,2400}
    for ident, row in legacy_arch_maps.items():
        for serial, count_ in row['counts'].items():
            assert legacy[ident].pop(int(serial)) == count_
        live[ident][legacy_arches['runtime_owner']] = row['placements']
        work([ident], 'The three remaining11075/11076pieces now reuse the saved native leaf/post masters through the existing village prop batch. Before52/0/default50/0retain four literal reachable camera/cell pairs, four normal road directions and complete Native/obstacles/NPC/links/seed/physics/palisade/native-prop poses. Only eight duplicate visual Alyut north-gate boxes are removed. Fourteen source/resource inputs remain byte-identical, all eight final images inspected, current consoles have no ScriptError/Metal wait. All67placements of this four-ID family are active across25maps; other gate IDs and whole villages remain unfinished. ' + row['visual_limit'], relative(legacy_arches_path))
    gate_pair_path = REGION / 'Regional Arch Gates/Legacy Gate Pair/publication.json'
    gate_pair = read(gate_pair_path)
    assert gate_pair['active'] and gate_pair['placements'] == 6 and gate_pair['source_maps'] == 5
    assert gate_pair['canonical_checks'] == 92 and not gate_pair['canonical_failures']
    assert gate_pair['literal_camera_cell_matches'] == 8 and gate_pair['normal_crossing_directions'] == 6
    assert gate_pair['all_protected_payloads_equal'] and gate_pair['all_16_final_map_images_inspected']
    assert gate_pair['all_four_11080_contexts_active'] and not gate_pair['whole_map_accepted']
    assert not gate_pair['survival_changed'] and gate_pair['stockade_dependency_refresh']['checks'] == 21
    inputs[relative(gate_pair_path)] = digest(gate_pair_path)
    gate_pair_maps = {row['source']: row for row in gate_pair['maps']}
    assert set(gate_pair_maps) == {2000,2400,33000,33298,33500}
    for ident, row in gate_pair_maps.items():
        remaining = legacy[ident] if ident in {2000,2400} else generic[ident]
        for serial, count_ in row['counts'].items():
            assert remaining.pop(int(serial)) == count_
        live[ident][gate_pair['runtime_owner']] = row['placements']
        work([ident], 'Six remaining11079/11080gate pieces on five maps now use saved source-specific volumes. Il/Alyut reuse unchanged11079; all four original11080contexts use its own native outline/post/straps. Legacy54/0before52/0current and regional34/0before40/0current retain eight literal camera/cell pairs, six normal road directions on four maps and protected payloads. All16final map images inspected;33298ownership only. Alyut south removes eight duplicate visual boxes. A stale stockade baseline with five ScriptErrors is rejected; all five saved stockades properly rebuilt,21/0proves identical arrays/material pixels and current guards. Original351timber manifest/three models remain byte-identical. ' + row['visual_limit'], relative(gate_pair_path))
    il_gate_path = REGION / 'Regional Gate Leaves/Il Owner/publication.json'
    il_gate = read(il_gate_path)
    assert il_gate['active'] and il_gate['source'] == 2000 and il_gate['placements'] == 2
    assert il_gate['before_checks'] == 23 and not il_gate['before_failures']
    assert il_gate['canonical_checks'] == 26 and not il_gate['canonical_failures']
    assert il_gate['literal_camera_cell_matches'] == 2 and il_gate['protected_payload_equal']
    assert il_gate['retained_palisade_boxes'] == 99 and il_gate['retained_gate_collision_shapes'] == 4
    assert len(il_gate['crossings']) == 2 and all(row['passed'] for row in il_gate['crossings'])
    assert not il_gate['whole_map_accepted'] and not il_gate['survival_changed']
    inputs[relative(il_gate_path)] = digest(il_gate_path)
    for serial in il_gate['appearances']:
        assert legacy[2000].pop(serial) == 1
    live[2000][il_gate['runtime_owner']] = 2
    work([2000], 'The existing joined Il gate now uses the same two saved native11077/11078masters at original45,32/45,30, without a second height fit. Actual before23/0/default26/0has two literal178.5degree-separated camera/cell pairs and both normal gate passage directions. Original source map/mask/data, Native/obstacles/NPC/links/seed,99palisade boxes, lookout and4physics shapes remain exact; final4images inspected and consoles clean. Integer/decimal metadata is compared by numeric frame; all saved geometry remains bit-identical. Other open_gate_leaves callers are unchanged. ' + il_gate['visual_limit'], relative(il_gate_path))
    stable_reuse_path = REGION / 'Alyut Stable/publication.json'
    stable_reuse = read(stable_reuse_path)
    assert stable_reuse['active'] and stable_reuse['placements'] == 2 and stable_reuse['source_maps'] == 2
    assert stable_reuse['before_checks'] == 41 and not stable_reuse['before_failures']
    assert stable_reuse['canonical_checks'] == 44 and not stable_reuse['canonical_failures']
    assert stable_reuse['literal_camera_cell_matches'] == 4 and stable_reuse['normal_crossing_directions'] == 3
    assert stable_reuse['all_protected_payloads_equal'] and stable_reuse['all_eight_final_images_inspected']
    assert stable_reuse['all_three_audited_contexts_active'] and stable_reuse['dependency_refresh']['checks'] == 21
    assert not stable_reuse['whole_map_accepted'] and not stable_reuse['survival_changed']
    inputs[relative(stable_reuse_path)] = digest(stable_reuse_path)
    stable_reuse_maps = {row['source']: row for row in stable_reuse['maps']}
    assert set(stable_reuse_maps) == {2400,43000}
    assert legacy[2400].pop(11082) == 1
    assert live[43000]['existing-east-profile'] >= 1
    live[43000]['existing-east-profile'] -= 1
    for ident, row in stable_reuse_maps.items():
        live[ident][stable_reuse['runtime_owner']] = 1
        work([ident], 'The original stable now shares the repaired Minokia roof/stall model at its exact native anchor and 3x8 frame. Alyut 28/0 before, 29/0 current; Kuruks 13/0 before, 15/0 current. Four literal camera/cell pairs, three normal crossing directions, original gameplay payloads and all eight final images checked. Original model/art remain unchanged. Five stockade dependencies properly rebuilt and compared 21/0; both ground caches rebuilt 4/0 with identical floor geometry. The original Minokia placement is retained, so all three audited stable contexts are active. ' + row['visual_limit'], relative(stable_reuse_path))
    stable_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/stable-publication.json'
    stable = read(stable_path)
    assert stable['active'] and stable['placements'] == 1 and stable['canonical']['checks'] == 59
    assert stable['canonical']['failures'] == 0 and not stable['survival_changed']
    inputs[relative(stable_path)] = digest(stable_path)
    waterfront_parts.append(dict(appearance=11082, placements=1, source_cell=[135, 110],
                                 evidence=relative(stable_path), freshness=freshness(stable),
                                 whole_map_accepted=False))
    work([43500], 'Stable11082 at135,110 is active through group30: long-axis ridge, upward roof, details below eaves on the measured stall plane, paving and supports. Final59/0 with four inspected captures, original road/Native/collision/48NPC/travel preserved. Earlier56/0 was rejected visually for disappearing roof. Rear material, floor/rail palette and detail-card depth still need finish; whole village remains pending.', relative(stable_path))
    vanes_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/vanes-publication.json'
    vanes = read(vanes_path)
    assert vanes['active'] and vanes['placements'] == 7 and vanes['canonical']['checks'] == 106
    assert vanes['canonical']['failures'] == 0 and vanes['additional_depth']['checks'] == 54
    assert vanes['additional_depth']['angle_degrees'] >= 10 and not vanes['survival_changed']
    inputs[relative(vanes_path)] = digest(vanes_path)
    for part in vanes['improvements']:
        waterfront_parts.append(dict(**part, evidence=relative(vanes_path), freshness=freshness(vanes), whole_map_accepted=False))
    work([43500], 'All7 original10718..10721 weather vanes use prepared native metal/post masters. Paired35/0, default106/0/eight views and fresh10719depth54/0/two clear68degree-separated eyes. Original counts/transforms/road/Native/collision/48NPC/travel retained. Noticeboard10416 and other landscape/cottage finish remain unfinished;10632bank depth is now separately repaired.', relative(vanes_path))
    vane_back_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Reverse Metal/publication.json'
    vane_back = read(vane_back_path)
    assert vane_back['active'] and vane_back['placements'] == 7 and vane_back['canonical_checks'] == 90
    assert vane_back['canonical_failures'] == 0 and vane_back['cpu_checks'] == 28 and vane_back['cpu_failures'] == 0
    assert len(vane_back['literal_camera_cell_matches']) == 10 and vane_back['geometry_positions_winding_exact']
    assert vane_back['material_surfaces_per_asset'] == 2 and vane_back['triangles_added'] == 0 and not vane_back['whole_map_accepted']
    assert vane_back['additional10718_reverse']['checks'] == 54 and vane_back['additional10718_reverse']['failures'] == 0
    assert vane_back['additional10718_reverse']['angle_degrees'] >= 10 and vane_back['additional10718_reverse']['both_images_inspected']
    inputs[relative(vane_back_path)] = digest(vane_back_path)
    for part in waterfront_parts:
        if part.get('appearance') in vane_back['appearances']:
            part['reverse_metal_followup'] = dict(evidence=relative(vane_back_path), freshness=freshness(vane_back))
    work([43500], 'All7native10718..10721reverse ornament faces now use the observed silver detail instead of blank green fill; this unseen paint is inferred. The original closed thin metal is retained. Archived-resource28/0keeps positions/winding/bounds/front points/UV exact, with measured normal-packing error below0.000091. Offline20/0anddefault90/0preserve two materials/no added triangles, ten literal camera/cell matches, original road/Native/collision/48NPC/travel. Additional10718reverse54/0has two inspected55.58degree-separated full-bounds/clear-ray eyes; its matched pair had shown only front/edge. One10719eye remains lamp-occluded with separate clear views. Shafts and stepped-base shape/material finish remain simplified; no whole-prop/village/forest acceptance.', relative(vane_back_path))
    vane_base_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Stepped Bases/publication.json'
    vane_base = read(vane_base_path)
    assert vane_base['active'] and vane_base['placements'] == 7 and vane_base['canonical_checks'] == 110
    assert vane_base['canonical_failures'] == 0 and vane_base['cpu_checks'] == 29 and vane_base['cpu_failures'] == 0
    assert len(vane_base['literal_camera_cell_matches']) == 12 and vane_base['normal_crossing_count'] == 4
    assert vane_base['source_body_pixels_preserved'] == 640 and vane_base['disconnected_shadow_pixels_excluded'] == 51
    assert vane_base['old_generic_boxes_remaining'] == 0 and not vane_base['whole_map_accepted']
    inputs[relative(vane_base_path)] = digest(vane_base_path)
    for serial, count_ in vane_base['counts'].items():
        assert generic[43500].get(int(serial), 0) in [0, count_]
        generic[43500].pop(int(serial), None)
    for part in waterfront_parts:
        if part.get('appearance') in vane_base['appearances']:
            part['stepped_base_followup'] = dict(evidence=relative(vane_base_path), freshness=freshness(vane_base))
    work([43500], 'All7posts10718..10721now reuse one source-matched square plinth with separate foot/body/cap, metal socket and native paint.640identical original body pixels remain;51detached checkerboard shadow dots no longer inflate the radius.10718restores arrow rows76..78and removes its false round cap. Source29/0and saved-resource28/0retain accepted original front/reverse ornaments, grounded cell bounds and closed coherent stone parts. Default110/0has12literal matched eyes/all24images inspected, four normal roads/pier approaches and original transforms/Native/collision/48NPC/travel. Four surfaces replace two; no per-frame geometry owner. Upper reverse shaft finish, inferred backs and wider village/region remain unfinished; no forest qualification.', relative(vane_base_path))
    bank_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/bank10632-publication.json'
    bank = read(bank_path)
    assert bank['active'] and bank['placements'] == 3 and bank['canonical']['checks'] == 40
    assert bank['canonical']['failures'] == 0 and not bank['survival_changed']
    inputs[relative(bank_path)] = digest(bank_path)
    waterfront_parts.append(dict(appearance=10632, placements=3, evidence=relative(bank_path),
                                 freshness=freshness(bank), whole_map_accepted=False))
    work([43500], 'Three10632banks now use the existing downward bank role at original135..137,128. Paired43/0anddefault40/0preserve exact3mXZfootprints, closed source cells, road/Native/collision/48NPC/travel. Clear matched/fresh views show paving and brick faces. First matched eye is roof-occluded with an original boundary755ray limit, not clear evidence. Noticeboard10416, remaining cottages/landscape/material finish remain pending;11083shed is separately repaired.', relative(bank_path))
    shed_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/shed11083-publication.json'
    shed = read(shed_path)
    assert shed['active'] and shed['placements'] == 1 and shed['canonical']['checks'] == 56
    assert shed['canonical']['failures'] == 0 and not shed['survival_changed']
    inputs[relative(shed_path)] = digest(shed_path)
    waterfront_parts.append(dict(appearance=11083, placements=1, source_cell=[135, 127],
                                 evidence=relative(shed_path), freshness=freshness(shed), whole_map_accepted=False))
    work([43500], 'Native livestock shed11083at135,127 is active through group31. Original open pig/fodder front, plaster end/door, long wood roof and two raised vent pairs replace generic stone dividers/repeating roof. Paired32/0anddefault56/0/four inspected views; two fresh reachable angles show depth while matched second eye retains lamp occlusion. Original road/Native/collision/48NPC/travel and bit-identical accepted stable geometry retained. Native detail panels/materials, ornate gateway10047/10048, noticeboard10416and remaining village/region work remain unfinished. Earlier31/0runaway vent projection was rejected visually and never activated.', relative(shed_path))
    lamp_paint_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/lamp-paint-publication.json'
    lamp_paint = read(lamp_paint_path)
    assert lamp_paint['active'] and lamp_paint['placements'] == 21
    assert lamp_paint['topology']['checks'] == 15 and lamp_paint['topology']['failures'] == 0
    assert lamp_paint['canonical']['checks'] == 70 and lamp_paint['canonical']['failures'] == 0
    inputs[relative(lamp_paint_path)] = digest(lamp_paint_path)
    for part in waterfront_parts:
        if part.get('appearance') == 10424:
            part['paint_topology_followup'] = dict(evidence=relative(lamp_paint_path), freshness=freshness(lamp_paint))
    work([43500], 'All21lamp10424native paint surfaces now retain whole triangles:238accidental connections→0, with original solid meshes/bitmaps/anchors unchanged. CPU15/0anddefault70/0/six inspected exact matched cameras preserve road/Native/collision/48NPC/travel. Every weather-vane geometry array stays bit-identical; their separate crossed-head depth/material finish remains pending. Whole village/region unfinished.', relative(lamp_paint_path))
    stalls_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/publication.json'
    stalls = read(stalls_path)
    assert stalls['active'] and stalls['appearance'] == 11082 and stalls['placements'] == 1
    assert stalls['geometry']['checks'] == 10 and stalls['geometry']['failures'] == 0
    assert stalls['canonical']['checks'] == 74 and stalls['canonical']['failures'] == 0
    assert stalls['matched_cameras']['all_six_literal_strings_equal'] and not stalls['whole_map_accepted']
    inputs[relative(stalls_path)] = digest(stalls_path)
    for part in waterfront_parts:
        if part.get('appearance') == 11082:
            part['stall_depth_followup'] = dict(evidence=relative(stalls_path), freshness=freshness(stalls))
    work([43500], 'Stable11082feeding-bay follow-up is active: three original wooden buckets, separate metal bands/feed, timber rails and closed static horse volume replace the combined picture rectangles. CPU10/0verifies exact shell/roof/floor/support geometry, zero open horse-shell edges, original face UVs/bitmap and bit-identical shared shed arrays. Default74/0/six inspected views replay all six before-camera strings literally and retain original road/Native/collision/48NPC/travel. Dark repeating paving/grey pail stage rejected; native pail wood and existing stone corrected. Horse anatomy/hidden shaping and rear palette remain unfinished. Low/full front camera search was collision-blocked; close source-facing views are cropped detail evidence, with separate full-building views. No whole-map/forest-FPS acceptance.', relative(stalls_path))

    stable_roof_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Roof Finish/publication.json'
    stable_roof = read(stable_roof_path)
    assert stable_roof['active'] and stable_roof['canonical_checks'] == 75 and stable_roof['canonical_failures'] == 0
    assert stable_roof['cpu_checks'] == 8 and stable_roof['cpu_failures'] == 0
    assert len(stable_roof['literal_camera_cell_matches']) == 6 and stable_roof['original_triangles_exact']
    assert stable_roof['normal_road_crossing'] and not stable_roof['whole_map_accepted']
    inputs[relative(stable_roof_path)] = digest(stable_roof_path)
    for part in waterfront_parts:
        if part.get('appearance') == 11082:
            part['reverse_roof_followup'] = dict(evidence=relative(stable_roof_path), freshness=freshness(stable_roof))
    work([43500], 'Stable11082reverse roof now carries the original weathered plank/straw paint instead of a repeating golden thatch tile. CPU8/0preserves every triangle/normal/winding/bound and every other array/material; native front paint and shared shed builder remain unchanged. Default75/0retains six literal before-camera/cell matches, original road input, Native/collision/48NPC/travel and prior scenery.7369triangles remain, with one added material surface. Source-painted gable/trim, horse anatomy, rear wall and nearby vane depth remain unfinished. Whole village and foreground forest are not accepted.', relative(stable_roof_path))

    venoa_path = ROOT / 'build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/house-11284-dormer-publication.json'
    venoa = read(venoa_path)
    assert venoa['active'] and not venoa['whole_maps_complete'] and venoa['source_rock_cells'] == 1247
    assert venoa['source_maps'] == [2100, 15005, 15003, 15004]
    assert venoa['source_sea_maps'] == [15005, 15003, 15004]
    assert venoa['reviews']['Active Cliff Backing']['checks'] == 1201 and not venoa['reviews']['Active Cliff Backing']['failures']
    assert venoa['reviews']['Annex Three Post Panel/Native Backing Regression']['checks'] == 148
    assert not venoa['reviews']['Annex Three Post Panel/Native Backing Regression']['failures']
    for name, checks in [('Annex Log Clusters/Native Ground Regression', 175),
                         ('Annex Crossed Ground/Active', 155),
                         ('Annex Three Post Panel/Native Ground Regression', 192)]:
        assert venoa['reviews'][name]['checks'] == checks and not venoa['reviews'][name]['failures']
    assert venoa['literal_pairs'] == 3 and venoa['images_inspected'] == 6
    assert venoa['village_height']['checks'] == 4291 and not venoa['village_height']['failures']
    assert venoa['village_height']['buildings'] == 7 and venoa['village_height']['wall_placements'] == 164
    assert venoa['facade_details']['checks'] == 1630 and not venoa['facade_details']['failures']
    assert venoa['facade_details']['houses'] == 6 and venoa['facade_details']['windows'] == 20 and venoa['facade_details']['doors'] == 4
    assert venoa['height_preservation_regression']['checks'] == 4315 and not venoa['height_preservation_regression']['failures']
    assert venoa['house_11284_projection']['checks'] == 1447 and not venoa['house_11284_projection']['failures']
    assert venoa['house_11284_projection']['missing_backing_anchors'] == [0,1,4,5,8,9]
    assert venoa['house_11284_structure']['checks'] == 1443 and not venoa['house_11284_structure']['failures']
    assert venoa['house_11284_structure']['missing_backing_anchors'] == []
    assert venoa['house_11284_portals']['checks'] == 1586 and not venoa['house_11284_portals']['failures']
    assert venoa['house_11284_portals']['missing_backing_anchors'] == []
    assert venoa['house_11284_dormer']['checks'] == 1630 and not venoa['house_11284_dormer']['failures']
    assert venoa['house_11284_dormer']['shape_checks'] == 191
    work([2100], 'Venoa partial:11283porch/windows/door/cargo and11284roof/caps/4windows/2cased doors retained.11284dormer now follows12source rim points/two actual timber-foot roof contacts, with solid undersides/timber rear instead of a block.1630/0Metal with3literal pairs/6inspected images,191/0geometry/material and4315/0village guard; five other houses/five facade caches/1317unrelated frozen records/static physics preserved. House900→961triangles, same3surfaces/2textures. Current20windows/4doors across6houses/5caches. Actual South Lakes11284/11286shell-copy ownership/reachability/rendering needs next review; no joined Venoa owner is configured. Shutters/flues/stair materials,11286finish,foliage/path/cliff/shore and normal-input/FPS/full-map acceptance remain open.', relative(venoa_path))
    inputs[relative(venoa_path)] = digest(venoa_path)

    planters_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/publication.json'
    planters = read(planters_path)
    assert planters['active'] and planters['placements'] == 940 and len(planters['maps']) == 22
    assert planters['minokia']['checks'] == 170 and planters['minokia']['failures'] == 0
    assert not planters['whole_region_accepted'] and not planters['survival_changed']
    planter_maps = {row['source']: row for row in planters['maps']}
    inputs[relative(planters_path)] = digest(planters_path)
    for ident, row in planter_maps.items():
        work([ident], f"Group33 shares unchanged Falan10427/10452/10453masonry/soil/leaf masters at all{row['placements']}original anchors. "
             + (row['visual_limit'] or 'Two recorded reachable views show a bounded low-bed improvement; whole-map scenery remains unfinished.')
             + ' Regional940counts/resources and20normal roads verified;272/4retains two entry-view failures and two unseeded historical generated-link comparisons. Minokia170/0has six exact matches and both roads. Tall hedge pieces, other scenery and foreground forest timing remain pending.', relative(planters_path))

    hedges_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/publication.json'
    hedges = read(hedges_path)
    assert hedges['active'] and hedges['placements'] == 1426 and len(hedges['maps']) == 10
    assert hedges['minokia']['checks'] == 82 and hedges['minokia']['failures'] == 0
    assert hedges['regional']['checks'] == 131 and hedges['regional']['failures'] == 0
    assert not hedges['whole_region_accepted'] and not hedges['survival_changed']
    hedge_maps = {row['source']: row for row in hedges['maps']}
    inputs[relative(hedges_path)] = digest(hedges_path)
    for ident, row in hedge_maps.items():
        work([ident], f"Group34replaces generic fern pots/green blocks with native trimmed3Dhedge crowns and separate pale masonry at{row['placements']}original10465/10467/10468anchors. "
             + (row['visual_limit'] or 'Both recorded reachable eyes show bounded hedge-volume improvement; whole-map scenery remains unfinished.')
             + ' Minokia82/0and same-seed regional131/0preserve all1426anchors/resources, Native/collision/NPCs/links and ten normal crossings. Sparse first crown was rejected; denser overlap retains960leaf quads/2572triangles/four surfaces. The other four variants are now active through group35; source joins/materials, surroundings and foreground forest verification remain pending.', relative(hedges_path))
    variants_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/Remaining Variants/publication.json'
    variants = read(variants_path)
    assert variants['active'] and variants['placements'] == 1262 and len(variants['maps']) == 10
    assert variants['canonical']['checks'] == 131 and variants['canonical']['failures'] == 0
    assert variants['full_family']['placements_active'] == 2688 and variants['full_family']['maps'] == 11
    assert not variants['whole_region_accepted'] and not variants['survival_changed']
    variant_maps = {row['source']: row for row in variants['maps']}
    inputs[relative(variants_path)] = digest(variants_path)
    for ident, row in variant_maps.items():
        work([ident], f"Group35activates the remaining{row['placements']}native10466/10469/10470/10471pieces as source-directed X-runs/junctions/corners with dense3Dfoliage and separate pale masonry. "
             + (row['visual_limit'] or 'Both original reachable eyes show bounded hedge-volume improvement; whole-map quality remains pending.')
             + ' Current131/0and20literal before-camera matches preserve all1262anchors/resources, original Native/collision/NPCs/links and ten crossings. Existing three hedge resources remain byte-identical. Full seven-type family2688placements/11maps is active, with view limits and source join/material refinement still pending.', relative(variants_path))

    gateways_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Gateway10047 Source/publication.json'
    gateways = read(gateways_path)
    assert gateways['active'] and gateways['placements'] == 10 and len(gateways['maps']) == 3
    assert gateways['canonical']['failures'] == 0 and gateways['canonical']['captures'] == 6
    assert gateways['matched_cameras']['literal_matches'] == 6
    assert not gateways['whole_region_accepted'] and not gateways['survival_changed']
    gateway_maps = {row['source']: row for row in gateways['maps']}
    inputs[relative(gateways_path)] = digest(gateways_path)
    for ident, row in gateway_maps.items():
        work([ident], f"Group36 replaces{row['placements']}original10047/10048profile slabs with closed moulded posts and source-shaped Z headers. Native crops/layer/front UV projection are correct; wrong X geometry/floor shear and smeared extrusion edges were traced to the actual renderer. "
             + (row['visual_limit'] or 'Two original reachable views show a bounded gateway-depth improvement; whole-map scenery remains unfinished.')
             + ' Six literal before-camera matches preserve all ten original anchors, Native/walk/NPCs/links. Both Minokia gateways pass normal exit/return controls. Source44000ceiling uses the existing landmark-headroom rule instead of cutting the gateway. Sculpted joins, side materials and surrounding scenery still need finish.', relative(gateways_path))

    boards_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Noticeboards/publication.json'
    boards = read(boards_path)
    assert boards['active'] and boards['placements'] == 11 and len(boards['maps']) == 8
    assert boards['canonical']['checks'] == 105 and boards['canonical']['failures'] == 0
    assert boards['matched_cameras']['literal_matches'] == 16 and boards['canonical']['normal_crossings'] == 8
    assert not boards['whole_region_accepted'] and not boards['survival_changed']
    board_maps = {row['source']: row for row in boards['maps']}
    inputs[relative(boards_path)] = digest(boards_path)
    for ident, row in board_maps.items():
        work([ident], f"Group37 restores{row['placements']}original10413/10415/10416wood/metal boards from complete existing Falan masters. Nine metal pieces replace generic cubes; two wooden pieces replace cropped native profiles with an added central pole, restoring both source foot contacts. "
             + (row['visual_limit'] or 'Both recorded reachable eyes show bounded board/support depth; whole-map scenery remains unfinished.')
             + ' Current105/0has16literal before-camera matches, all11original anchors/cached resources, identical raw/walk/Native/obstacles/NPC/links/seed and eight normal crossings.27/0reproduces source-sized resources; original lettering/materials preserved. Initial shadow-bounds fit and occluded west-gate views were rejected. Broader scene/tree/terrain finish remains pending.', relative(boards_path))

    topiary_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Tiered Topiary/publication.json'
    topiary = read(topiary_path)
    assert topiary['active'] and topiary['placements'] == 8 and len(topiary['maps']) == 3
    assert topiary['canonical']['failures'] == 0 and topiary['matched_cameras']['literal_matches'] == 6
    assert topiary['canonical']['normal_crossings'] == 3 and not topiary['survival_changed']
    topiary_maps = {row['source']: row for row in topiary['maps']}
    inputs[relative(topiary_path)] = digest(topiary_path)
    for ident, row in topiary_maps.items():
        work([ident], f"Group38 replaces{row['placements']}original10464generic prop boxes with source-sized umbrella foliage, an ivy-covered masonry column, brick plinth and pale rim. The initial wood/root interpretation was rejected after inspecting enlarged native pixels. "
             + (row['visual_limit'] or 'Both recorded reachable eyes show the bounded tree volume; whole-map scenery remains unfinished.')
             + ' All eight anchors/bases/saved resources and original raw/walk/Native/obstacles/NPC/links/seed remain exact. Six literal before-camera matches and three normal crossings; surrounding palms, flowers, buildings, terrain and other scenery remain pending.', relative(topiary_path))

    piers_path = ROOT / 'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Brick Piers/publication.json'
    piers = read(piers_path)
    assert piers['active'] and piers['placements'] == 106 and len(piers['maps']) == 9
    assert piers['canonical']['checks'] == 106 and piers['canonical']['failures'] == 0
    assert piers['matched_cameras']['literal_matches'] == 14 and piers['canonical']['normal_crossings'] == 7
    assert not piers['whole_region_accepted'] and not piers['survival_changed']
    pier_maps = {row['source']: row for row in piers['maps']}
    inputs[relative(piers_path)] = digest(piers_path)
    for ident, row in pier_maps.items():
        work([ident], f"Group39 corrects{row['placements']}original10463brick piers: the generic2.7-wide Tcap becomes the native1.875-wide square cap at the unchanged3.87height. Separate closed brick/stone parts reuse the existing profile builder and exact original front/top paint. "
             + (row['visual_limit'] or 'Both reachable eyes show bounded cap/body depth; whole-map scenery remains unfinished.')
             + ' Default106/0verifies all106anchors/resources and raw/walk/Native/obstacles/NPC/links/seed across9contexts,14literal before-camera/cell matches and7normal roads.33298/46005are ownership-only.11/0and --check reproduce saved arrays; private castle-sized rear bricks were corrected on an owned material. Broader scenery and foreground forest verification remain pending.', relative(piers_path))

    approach_path = REGION / 'Verification/Scenery Pass2026-12-03-Approach Finish/publication.json'
    approach = read(approach_path)
    assert approach['active'] and approach['canonical']['checks'] == 31 and approach['canonical']['failures'] == 0
    assert not approach['ground_candidate']['active'] and not approach['whole_map_accepted']
    inputs[relative(approach_path)] = digest(approach_path)
    buttress_path = REGION / 'Verification/Round Buttress Depth/publication.json'
    buttress = read(buttress_path)
    assert buttress['active'] and buttress['placements'] == 32 and buttress['canonical_checks'] == 69
    assert buttress['canonical_failures'] == 0 and buttress['all_six_camera_strings_literal']
    assert buttress['original_source_contract_checks'] == 24 and not buttress['whole_map_accepted']
    inputs[relative(buttress_path)] = digest(buttress_path)
    bridge_path = REGION / 'Verification/Il Bridge CPU Collision/publication.json'
    bridge = read(bridge_path)
    assert bridge['active'] and bridge['cpu_checks'] == 36 and bridge['actual_checks'] == 173
    assert bridge['stable_before_after_equal'] and not bridge['actual_failures']
    inputs[relative(bridge_path)] = digest(bridge_path)

    moss_path = REGION / 'Verification/TreeSea Ground Trace/publication.json'
    moss = read(moss_path)
    assert moss['active'] and moss['placements'] == 35475
    assert moss['canonical_checks'] == 85 and moss['canonical_failures'] == 0
    assert moss['literal_camera_matches'] == 12 and moss['all_twelve_current_images_inspected']
    assert moss['independent_open_walk_vertices'] == 0 and moss['old_generic_boxes_remaining'] == 0
    moss_maps = {row['source']: row for row in moss['maps']}
    assert set(moss_maps) == set(range(11032, 11038)) and not moss['whole_map_accepted']
    inputs[relative(moss_path)] = digest(moss_path)
    for ident, row in moss_maps.items():
        assert row['protected_state_equal'] and row['normal_crossing'] and row['old_generic_boxes'] == 0
        # Only these six default maps have fresh evidence replacing the frozen generic-box census.
        for serial in moss['appearances']:
            generic[ident].pop(serial, None)
        live[ident]['forest_east_treesea_cliffs'] = row['placements']
        work([ident], f"Native moss-cliff repair is active on{row['placements']}original closed cells, replacing stretched13720..13755generic boxes with prepared joined rock surfaces. Default85/0across six maps retains original source/Native/obstacles/NPC/links/seed,12literal camera matches and6normal crossings; independent open-walk vertices and old generic boxes are zero. "
             + row['visual_limit']
             + ' Whole-map acceptance remains pending. TreeSea965trees/240native enemies and normal movement remain intact, but the fresh forest run15checks/2focus failures skipped timings; foreground smoothness is unqualified.', relative(moss_path))

    maps = []
    for source in ledger['maps']:
        ident = int(source['id'])
        maps.append(dict(key=f'map:{ident}', kind='fixed_map', source=ident,
                         title=source['title'], status='pending',
                         source_layout_complete=source['source_layout_complete'],
                         exterior_source_classification=bool(source.get('outdoor_reference')),
                         incoming=source['incoming'], outgoing=source['outgoing'],
                         available_owner=source.get('observed', {}).get('owner'),
                         recorded_live_dispatch_placements=dict(sorted(live[ident].items())),
                         generic_graphics_remaining=dict(sorted(generic[ident].items())),
                         separate_legacy_graphics_to_review=dict(sorted(legacy[ident].items())),
                         accepted_partial_improvements=([dict(appearances=moss['appearances'], placements=moss_maps[ident]['placements'],
                                                              evidence=relative(moss_path), freshness=freshness(moss),
                                                              visual_limit=moss_maps[ident]['visual_limit'], whole_map_accepted=False)]
                                                        if ident in moss_maps else []) +
                                                       ([dict(appearance=1230054, placements=published_maps[ident],
                                                              evidence=relative(publication_path), freshness=freshness(publication))]
                                                        if ident in published_maps else []) +
                                                       ([dict(appearance=1233284, placements=4, town_adjacent=3,
                                                              disconnected_southern=1, evidence=relative(gold_path),
                                                              camera_limits=gold['canonical']['camera_limits'],
                                                              freshness=freshness(gold))] if ident == 43500 else []) +
                                                       (waterfront_parts if ident == 43500 else []) +
                                                       ([dict(appearances=regional_timber['appearances'], placements=regional_timber_maps[ident]['instances'],
                                                              evidence=relative(regional_timber_path), freshness=freshness(regional_timber),
                                                              ownership_only=regional_timber_maps[ident]['ownership_only'],
                                                              visual_limit=regional_timber_maps[ident]['visual_limit'], whole_map_accepted=False)]
                                                        if ident in regional_timber_maps else []) +
                                                       ([dict(appearance=11145, placements=33, evidence=relative(ghana_stockade_path),
                                                              freshness=freshness(ghana_stockade), matched_map_views=2, whole_map_accepted=False)]
                                                        if ident == 43600 else []) +
                                                       ([dict(appearances=regional_stockades['appearances'], placements=regional_stockade_maps[ident]['placements'],
                                                              evidence=relative(regional_stockades_path), freshness=freshness(regional_stockades),
                                                              ownership_only=regional_stockade_maps[ident]['ownership_only'], visual_limit=regional_stockade_maps[ident]['visual_limit'], whole_map_accepted=False)]
                                                        if ident in regional_stockade_maps else []) +
                                                       ([dict(appearances=legacy_stockades['appearances'], placements=legacy_stockade_maps[ident]['placements'],
                                                              evidence=relative(legacy_stockades_path), freshness=freshness(legacy_stockades),
                                                              visual_limit=legacy_stockade_maps[ident]['visual_limit'], whole_map_accepted=False)]
                                                        if ident in legacy_stockade_maps else []) +
                                                       ([dict(appearances=regional_gates['appearances'], placements=regional_gate_maps[ident]['placements'],
                                                              evidence=relative(regional_gates_path), freshness=freshness(regional_gates),
                                                              ownership_only=regional_gate_maps[ident]['ownership_only'], visual_limit=regional_gate_maps[ident]['visual_limit'], whole_map_accepted=False)]
                                                        if ident in regional_gate_maps else []) +
                                                       ([dict(appearances=regional_arches['appearances'], placements=regional_arch_maps[ident]['placements'],
                                                              evidence=relative(regional_arches_path), freshness=freshness(regional_arches),
                                                              ownership_only=regional_arch_maps[ident]['ownership_only'], visual_limit=regional_arch_maps[ident]['visual_limit'], whole_map_accepted=False)]
                                                        if ident in regional_arch_maps else []) +
                                                       ([dict(appearances=[11331,11332], placements=arch_crown_counts[ident],
                                                              evidence=relative(arch_crown_path), freshness=freshness(arch_crown),
                                                              structural_crown_repair=True, whole_map_accepted=False)]
                                                        if ident in arch_crown_counts else []) +
                                                       ([dict(appearances=legacy_arches['appearances'], placements=legacy_arch_maps[ident]['placements'],
                                                              evidence=relative(legacy_arches_path), freshness=freshness(legacy_arches),
                                                              runtime_owner=legacy_arches['runtime_owner'], visual_limit=legacy_arch_maps[ident]['visual_limit'], whole_map_accepted=False)]
                                                        if ident in legacy_arch_maps else []) +
                                                       ([dict(appearances=list(map(int,gate_pair_maps[ident]['counts'])), placements=gate_pair_maps[ident]['placements'],
                                                              evidence=relative(gate_pair_path), freshness=freshness(gate_pair),
                                                              ownership_only=gate_pair_maps[ident]['ownership_only'], visual_limit=gate_pair_maps[ident]['visual_limit'], whole_map_accepted=False)]
                                                        if ident in gate_pair_maps else []) +
                                                       ([dict(appearance=11082, placements=1, evidence=relative(stable_reuse_path),
                                                              freshness=freshness(stable_reuse), visual_limit=stable_reuse_maps[ident]['visual_limit'], whole_map_accepted=False)]
                                                        if ident in stable_reuse_maps else []) +
                                                       ([dict(appearances=il_gate['appearances'], placements=2,
                                                              evidence=relative(il_gate_path), freshness=freshness(il_gate),
                                                              runtime_owner=il_gate['runtime_owner'], visual_limit=il_gate['visual_limit'], whole_map_accepted=False)]
                                                        if ident == 2000 else []) +
                                                       ([dict(appearances=planters['appearances'], placements=planter_maps[ident]['placements'],
                                                              evidence=relative(planters_path), freshness=freshness(planters),
                                                              whole_map_accepted=False)]
                                                        if ident in planter_maps and not planter_maps[ident]['visual_limit'] else []) +
                                                       ([dict(appearances=hedges['appearances'], placements=hedge_maps[ident]['placements'],
                                                              evidence=relative(hedges_path), freshness=freshness(hedges), whole_map_accepted=False)]
                                                        if ident in hedge_maps and not hedge_maps[ident]['visual_limit'] else []) +
                                                       ([dict(appearances=variants['appearances'], placements=variant_maps[ident]['placements'],
                                                              evidence=relative(variants_path), freshness=freshness(variants), whole_map_accepted=False)]
                                                        if ident in variant_maps and not variant_maps[ident]['visual_limit'] else []) +
                                                       ([dict(appearances=gateways['appearances'], placements=gateway_maps[ident]['placements'],
                                                              evidence=relative(gateways_path), freshness=freshness(gateways), whole_map_accepted=False)]
                                                        if ident in gateway_maps and not gateway_maps[ident]['visual_limit'] else []) +
                                                       ([dict(appearances=boards['appearances'], placements=board_maps[ident]['placements'],
                                                              evidence=relative(boards_path), freshness=freshness(boards), whole_map_accepted=False)]
                                                        if ident in board_maps and not board_maps[ident]['visual_limit'] else []) +
                                                       ([dict(appearances=topiary['appearances'], placements=topiary_maps[ident]['placements'],
                                                              evidence=relative(topiary_path), freshness=freshness(topiary), whole_map_accepted=False)]
                                                        if ident in topiary_maps and not topiary_maps[ident]['visual_limit'] else []) +
                                                       ([dict(appearances=piers['appearances'], placements=pier_maps[ident]['placements'],
                                                              evidence=relative(piers_path), freshness=freshness(piers), whole_map_accepted=False)]
                                                        if ident in pier_maps and not pier_maps[ident]['visual_limit'] else []),
                         active_changes_pending_verification=([dict(appearance=10074, placements=tree_maps[ident],
                                                                   evidence=relative(tree_contract_path), focused_checks=19,
                                                                   canonical_report=relative(tree_root / 'Fixed Maps Canonical/review.json'))]
                                                              if ident in tree_maps else []) +
                                                            ([dict(appearances=planters['appearances'], placements=planter_maps[ident]['placements'],
                                                                   evidence=relative(planters_path), visual_limit=planter_maps[ident]['visual_limit'])]
                                                             if ident in planter_maps and planter_maps[ident]['visual_limit'] else []) +
                                                            ([dict(appearances=hedges['appearances'], placements=hedge_maps[ident]['placements'],
                                                                   evidence=relative(hedges_path), visual_limit=hedge_maps[ident]['visual_limit'])]
                                                             if ident in hedge_maps and hedge_maps[ident]['visual_limit'] else []) +
                                                            ([dict(appearances=variants['appearances'], placements=variant_maps[ident]['placements'],
                                                                   evidence=relative(variants_path), visual_limit=variant_maps[ident]['visual_limit'])]
                                                             if ident in variant_maps and variant_maps[ident]['visual_limit'] else []) +
                                                            ([dict(appearances=gateways['appearances'], placements=gateway_maps[ident]['placements'],
                                                                   evidence=relative(gateways_path), visual_limit=gateway_maps[ident]['visual_limit'])]
                                                             if ident in gateway_maps and gateway_maps[ident]['visual_limit'] else []) +
                                                            ([dict(appearances=boards['appearances'], placements=board_maps[ident]['placements'],
                                                                   evidence=relative(boards_path), visual_limit=board_maps[ident]['visual_limit'])]
                                                             if ident in board_maps and board_maps[ident]['visual_limit'] else []) +
                                                            ([dict(appearances=topiary['appearances'], placements=topiary_maps[ident]['placements'],
                                                                   evidence=relative(topiary_path), visual_limit=topiary_maps[ident]['visual_limit'])]
                                                             if ident in topiary_maps and topiary_maps[ident]['visual_limit'] else []) +
                                                            ([dict(appearances=piers['appearances'], placements=pier_maps[ident]['placements'],
                                                                   evidence=relative(piers_path), visual_limit=pier_maps[ident]['visual_limit'])]
                                                             if ident in pier_maps and pier_maps[ident]['visual_limit'] else []),
                         known_art_work=pending[ident],
                         acceptance_evidence=[], blocker_ids=[]))

    hosts = []
    for source in ledger['outdoor_hosts']:
        hosts.append(dict(key=f"source100:{source['area']}", kind='outdoor_host_window', source=100,
                          title=f"芙蕾雅 / {source['area']}", status='pending',
                          known_art_work=([
                              'Active East Gate footing/support finish:32original round towers now have deeper hidden stone supports. Default69/0normal exit/return and six literal matched inspected views; original362placements/22families/14exterior anchors retained,24/0original source geometry/collision contract. Separate white V traces to lower-details paint, not fins. Two renderer waits, painted openings/bands and ground joins remain open.',
                              'Il bridge collision now uses its retained CPU deck triangles;36/0exact before/after contracts across east_gate/east_coast and173/0real crossing/return retain all240native units. Capture/other renderer waits and foreground forest qualification remain separate.'
                          ] if source['area'] == 'east_gate' else []) + ['Common source-space height/bed/coverage and diagonal products, exact player/pet support and cached East↔North handoff remain unfinished.',
                                          'Tree10074 fixed-map crown has paired visual review; technical cleanup/performance and source100 enrollment remain unfinished. Private10087open-crown study is unapproved. Retain two bounded true-void datum repairs.',
                                          'Cliff12538, cliff/path bases, dense-forest frame-time sample and all changed-map matched captures remain pending.'],
                          acceptance_evidence=([relative(approach_path), relative(buttress_path), relative(bridge_path)] if source['area'] == 'east_gate' else []),
                          accepted_partial_improvements=([dict(evidence=relative(path), freshness=freshness(report), whole_map_accepted=False) for path, report in [(approach_path, approach), (buttress_path, buttress), (bridge_path, bridge)]] if source['area'] == 'east_gate' else []), blocker_ids=[]))
    generators = []
    generated_floors = []
    for source in ledger['generators']:
        generators.append(dict(key=f"generator:{source['config']}", kind='generator_family',
                               config=source['config'], title=source['title'], status='pending',
                               minimum_floors=source['minimum'], maximum_floors=source['maximum'],
                               floor_runtimes=[f['runtime'] for f in source['floors']],
                               source_entry=source['entry'], source_end=source['end'],
                               placement_limits=source['placement_limits'],
                               known_art_work=['Review source-specific generated wall/ground/prop families and representative reachable floor/endpoint views; existing stair/source contracts do not approve scenery.'],
                               acceptance_evidence=[], blocker_ids=[]))
        for floor in source['floors']:
            generated_floors.append(dict(key=f"generated-floor:{floor['runtime']}", kind='generated_floor',
                                         runtime=floor['runtime'], config=source['config'], number=floor['number'],
                                         title=f"{source['title']} / {floor['number']}", status='pending',
                                         present_in_every_generation=floor['number'] <= source['minimum'],
                                         source_contract_verified=floor.get('contract_verified', False),
                                         placement_limits=source['placement_limits'],
                                         known_art_work=['Review this floor through its existing generator owner; source/stair contracts do not establish visual acceptance.'],
                                         acceptance_evidence=[], blocker_ids=[]))
    outside = [dict(key=f'boundary:{ident}', kind='outside_interface', source=ident,
                    title='Other-owner interface' if ident != 100 else 'Source100 portions outside the two East-owned windows',
                    status='outside the region',
                    scope='Connection is preserved. This row does not exclude either source100 East/North window.' if ident == 100 else 'Preserve crossing and existing owner; no regional scenery rebuild here.',
                    exact_landing_held=ident in [59000, 59702, 59721])
               for ident in ledger['boundaries']]

    blockers = []
    for index, source in enumerate(handoff['source_blockers']):
        blockers.append(dict(id=f'source:{index+1}', kind=source['kind'], detail=source,
                             scope='Exact source/handler/provenance limitation; does not block unrelated scenery work.'))
    blockers.append(dict(id='native:107712', kind='native_enemy_contact',
                         detail='Available hatchling107712 art has no attack contact markers required by the native importer; formation20032 remains held. No invented timing.',
                         scope='Combat contract, not a missing scenery asset.'))
    for row in maps:
        for blocker in blockers:
            if isinstance(blocker['detail'], dict) and blocker['detail'].get('map') == row['source']:
                row['blocker_ids'].append(blocker['id'])

    evidence_files = {
        'east_gate': REGION / 'Verification/Source Context Default Off/verification.json',
        'il_alyut_buildings': REGION / 'Village Buildings/review.json',
        'alyut_canonical': REGION / 'Village Props/Cliff Audit/Alyut Canonical Stage/Canonical Review/actual-review.json',
        'habaru_continuous': ROOT / 'build/Other Files/Asset Toolkit/Explore Access/habaru-continuous-journey.json',
        'overseas_fields': REGION / 'Verification/OverseasFields/review.json',
        'shipping': REGION / 'Verification/shipping-world.json',
    }
    evidence = {}
    for name, path in evidence_files.items():
        report = read(path)
        evidence[name] = dict(path=relative(path), sha256=digest(path),
                              recorded_checks=report.get('checks'), recorded_failures=report.get('failures'),
                              freshness=freshness(report))
        inputs[relative(path)] = digest(path)
    route = [
        dict(stop='East Gate approach', maps=[1000, 100], instructions='Explore: walk out at original1000(277,88) to100(475,196), inspect the outward and reachable side view, then cross back.', evidence='east_gate'),
        dict(stop='Il and Alyut streets', maps=[2000, 2400], instructions='Follow their original entrances; inspect source-specific houses, bank/path edges and foliage. Enter and return through the existing house doors. Private low-source scenes are not available in normal play.', evidence='il_alyut_buildings'),
        dict(stop='Alyut → Habaru', maps=[2400, 11005, 11004], instructions='Leave Alyut south gate, follow original cave signs/dry trail, take the Alyut-side cave mouth and stairs to 熊弟. Optional F/Space challenge, full victory and return diamond lead to the outdoor east hospital. Prior proof used invulnerability/damage boost.', evidence='habaru_continuous'),
        dict(stop='Overseas branches', maps=[33000, 43000, 33500, 43500, 43700], instructions='Use the existing Il harbor/crew routes, preserve fares and gates, and wait20 active-play seconds aboard each ship. Review each continent field, Kanabella, Minokia and Lektal from direct-load matched stands while the full pass continues.', evidence='shipping'),
    ]
    decisions_path = OUT / 'review-decisions.json'
    decisions = read(decisions_path) if decisions_path.exists() else []
    rows = maps + hosts + generators + generated_floors + outside
    by_key = {row['key']: row for row in rows}
    assert len(by_key) == len(rows), 'Duplicate checklist key'
    seen = set()
    for decision in decisions:
        key, status = decision['key'], decision['status']
        assert key in by_key and key not in seen, f'Unknown/duplicate review decision: {key}'
        assert status in ['fixed', 'already good', 'blocked'], f'Invalid review status: {status}'
        assert by_key[key]['kind'] != 'outside_interface', 'Outside scope comes from frozen handoff'
        assert decision.get('evidence'), f'Review decision has no evidence: {key}'
        if status == 'blocked':
            assert decision.get('exact_blocker'), f'Blocked row lacks exact external/source blocker: {key}'
        else:
            assert decision.get('matched_view') and decision.get('visual_review'), f'Missing actual visual acceptance: {key}'
            assert decision.get('runtime_active'), f'Accepted scenery is not active: {key}'
        by_key[key].update(status=status, acceptance_evidence=decision)
        seen.add(key)
    for family in generators:
        if family['status'] in ['fixed', 'already good']:
            assert all(floor['status'] in ['fixed', 'already good'] for floor in generated_floors if floor['config'] == family['config']), f"Generator family{family['config']} has unfinished floor rows"
    if decisions_path.exists():
        inputs[relative(decisions_path)] = digest(decisions_path)
    assert len(maps) == handoff['fixed_maps'] == 717
    assert {m['source'] for m in maps} == {int(m['id']) for m in ledger['maps']}
    assert len(generators) == handoff['generated_configs'] == 68
    assert {g['config'] for g in generators} == {g['config'] for g in ledger['generators']}
    assert len(hosts) == 2 and {h['key'] for h in hosts} == {'source100:east_gate', 'source100:north_coast'}
    assert all(len(g['floor_runtimes']) == g['maximum_floors'] for g in generators)
    assert len({f for g in generators for f in g['floor_runtimes']}) == sum(g['maximum_floors'] for g in generators)
    assert {f['runtime'] for f in generated_floors} == {f for g in generators for f in g['floor_runtimes']}
    assert {b['source'] for b in outside} == set(ledger['boundaries'])
    return dict(schema=1, pass_date='2026-12-02', scope=handoff['runtime_completion_statement'],
                purpose='Authoritative scenery acceptance queue; source discovery remains in the frozen existing handoff. No historical counters overwritten.',
                status_rules={'fixed': 'Changed scenery active and visually reviewed in matched direct-load gameplay views, with relevant depth/crossing/performance evidence.',
                              'already good': 'Existing scenery inspected to the requested bar with actual-map visual evidence.',
                              'blocked': 'Exact source/external contract prevents this scoped work; identify blocker and evidence.',
                              'outside the region': 'Separately owned boundary; preserve original connections.',
                              'pending': 'Active implementation or unrun review; not an external blocker or completion claim.'},
                self_checks=dict(fixed_maps=717, generator_families=68, outdoor_windows=2, outside_interfaces=len(outside),
                                 unique_rows=len(rows), generated_floor_rows=len(generated_floors), possible_generated_floors=sum(g['maximum_floors'] for g in generators), omitted_or_duplicate_rows=0),
                status_counts=dict(Counter(row['status'] for row in rows)), source_inputs=inputs,
                dispatch_family_labels={f'OriginalMaps-group{k}': v for k, v in GROUPS.items()},
                dispatch_census_scope='Historical per-map owner/graphic placements from final-boxes; current source fingerprints are recorded below. Current bounded conversions are listed separately in accepted_partial_improvements and do not rewrite the old census. Owner availability is not visual acceptance.',
                dispatch_census_freshness=freshness(dict(source_hashes=fallback.get('dispatch_source_hashes', {}))),
                generated_dependencies_to_review=[int(row['graphic']) for row in fallback['final_box_graphics']
                                                  if any(c.get('generated_dependency') for c in row['contexts'])],
                requested_priority_supplement=dict(
                    checklist='build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/CHECKLIST.md',
                    contexts=11, latest_partial_publication=relative(venoa_path),
                    changed_sea_maps=venoa['source_sea_maps'], changed_village_maps=[2100], whole_maps_accepted=False,
                    note='User-prioritized Venoa/approach/sea contexts are tracked separately. The three sea map IDs are absent from the frozen717-map list; keep that discovery snapshot intact and follow the supplementary checklist too. Farther boat regions deferred.'),
                known_live_family_progress=checkpoint, maps=maps, outdoor_hosts=hosts, generators=generators,
                generated_floors=generated_floors,
                accepted_partial_publications=[dict(path=relative(venoa_path), maps=venoa['source_maps'], source_rock_cells=1247,
                                                    source_cliff_instances_retained=905, mesh_chunks=32,
                                                    canonical_checks=1630, retained_facade_checks=1516, buildings=7, wall_placements=164,
                                                    facade_houses=6, windows=20, doors=4, facade_cached_meshes=5,
                                                    height_preservation_checks=4315, porch_shape_checks=39, shop_projection_checks=1447, retained_shop_structure_checks=1443, retained_shop_structure_shape_checks=147, retained_shop_portal_checks=1586, retained_shop_portal_shape_checks=148, shop_dormer_checks=1630, shop_dormer_shape_checks=191,
                                                    retained_height_checks=4291,
                                                    retained_camp_checks=[175,155,192], retained_cliff_backing_checks=1201,
                                                    literal_matched_views=3,
                                                    freshness=freshness({'source_hashes': venoa['source_inputs']}), whole_maps_accepted=False),
                                               dict(path=relative(publication_path), appearance=1230054,
                                                    placements=119, maps=sorted(published_maps),
                                                    canonical_checks=publication['canonical_checks'],
                                                    freshness=freshness(publication), whole_maps_accepted=False),
                                               dict(path=relative(gold_path), appearance=1233284, placements=4,
                                                    maps=[43500], canonical_checks=90, camera_limitations=2,
                                                    freshness=freshness(gold), whole_maps_accepted=False),
                                               dict(path=relative(waterfront_path), maps=[43500],
                                                    improvements=waterfront_parts, canonical_checks=41,
                                                    final_matched_depth_checks=48,
                                                    freshness=freshness(waterfront), whole_maps_accepted=False),
                                               dict(path=relative(planters_path), appearances=planters['appearances'], placements_active=940,
                                                    maps=sorted(planter_maps), bounded_pair_maps=planters['regional']['bounded_pair_review_maps'],
                                                    visual_limits=planters['regional']['limited_maps'], canonical_checks=272, canonical_failures=4,
                                                    freshness=freshness(planters), whole_maps_accepted=False),
                                               dict(path=relative(hedges_path), appearances=hedges['appearances'], placements_active=1426,
                                                    maps=sorted(hedge_maps), bounded_pair_maps=hedges['regional']['bounded_review_maps'],
                                                    visual_limits=hedges['regional']['visual_limits'], canonical_checks=131, canonical_failures=0,
                                                    freshness=freshness(hedges), whole_maps_accepted=False),
                                               dict(path=relative(variants_path), appearances=variants['appearances'], placements_active=1262,
                                                    maps=sorted(variant_maps), full_family=variants['full_family'], canonical_checks=131, canonical_failures=0,
                                                    freshness=freshness(variants), whole_maps_accepted=False),
                                               dict(path=relative(gateways_path), appearances=gateways['appearances'], placements_active=10,
                                                    maps=sorted(gateway_maps), canonical_checks=gateways['canonical']['checks'], canonical_failures=0,
                                                    freshness=freshness(gateways), whole_maps_accepted=False),
                                               dict(path=relative(boards_path), appearances=boards['appearances'], placements_active=11,
                                                    maps=sorted(board_maps), canonical_checks=105, canonical_failures=0,
                                                    freshness=freshness(boards), whole_maps_accepted=False),
                                               dict(path=relative(topiary_path), appearances=topiary['appearances'], placements_active=8,
                                                    maps=sorted(topiary_maps), canonical_checks=topiary['canonical']['checks'], canonical_failures=0,
                                                    freshness=freshness(topiary), whole_maps_accepted=False),
                                               dict(path=relative(piers_path), appearances=piers['appearances'], placements_active=106,
                                                    maps=sorted(pier_maps), canonical_checks=106, canonical_failures=0,
                                                    freshness=freshness(piers), whole_maps_accepted=False),
                                               dict(path=relative(regional_timber_path), appearances=regional_timber['appearances'], placements_active=351,
                                                    maps=sorted(regional_timber_maps), canonical_checks=766, canonical_failures=0,
                                                    matched_map_views=60, normal_crossing_maps=30, ownership_only_maps=regional_timber['ownership_only_maps'],
                                                    initial_metal_timeouts=1, freshness=freshness(regional_timber), whole_maps_accepted=False),
                                               dict(path=relative(ghana_stockade_path), source=43600, appearance=11145, placements_active=33,
                                                    canonical_checks=17, canonical_failures=0, matched_map_views=2,
                                                    freshness=freshness(ghana_stockade), whole_maps_accepted=False),
                                               dict(path=relative(regional_stockades_path), appearances=regional_stockades['appearances'], placements_active=1036,
                                                    maps=sorted(regional_stockade_maps), canonical_checks=936, canonical_failures=0,
                                                    matched_map_views=52, normal_crossing_maps=26, ownership_only_maps=[33298],
                                                    freshness=freshness(regional_stockades), whole_maps_accepted=False),
                                               dict(path=relative(legacy_stockades_path), appearances=legacy_stockades['appearances'], placements_active=46,
                                                    maps=sorted(legacy_stockade_maps), canonical_checks=263, canonical_failures=0,
                                                    matched_map_views=4, normal_crossing_maps=2, normal_crossing_directions=4,
                                                    additional_flank_views=1, remaining_gate_owned_placements=25,
                                                    freshness=freshness(legacy_stockades), whole_maps_accepted=False),
                                               dict(path=relative(regional_gates_path), appearances=regional_gates['appearances'], placements_active=19,
                                                    maps=sorted(regional_gate_maps), canonical_checks=111, canonical_failures=0,
                                                    matched_map_views=10, normal_crossing_maps=5, ownership_only_maps=[33298],
                                                    freshness=freshness(regional_gates), whole_maps_accepted=False),
                                               dict(path=relative(regional_arches_path), appearances=regional_arches['appearances'], placements_active=59,
                                                    maps=sorted(regional_arch_maps), canonical_checks=375, canonical_failures=0,
                                                    matched_map_views=38, normal_crossing_maps=19, ownership_only_maps=[33298,45013,46005],
                                                    freshness=freshness(regional_arches), whole_maps_accepted=False),
                                               dict(path=relative(arch_crown_path), appearances=[11331,11332], placements_active=24,
                                                    maps=sorted(arch_crown_counts), canonical_checks=177, canonical_failures=0,
                                                    matched_map_views=12, normal_crossing_maps=6, minokia_crossing_directions=3,
                                                    freshness=freshness(arch_crown), whole_maps_accepted=False),
                                               dict(path=relative(legacy_arches_path), appearances=legacy_arches['appearances'], placements_active=3,
                                                    maps=sorted(legacy_arch_maps), canonical_checks=50, canonical_failures=0,
                                                    matched_map_views=4, normal_crossing_maps=2, normal_crossing_directions=4,
                                                    freshness=freshness(legacy_arches), whole_maps_accepted=False),
                                               dict(path=relative(gate_pair_path), appearances=gate_pair['appearances'], placements_active=6,
                                                    maps=sorted(gate_pair_maps), canonical_checks=92, canonical_failures=0,
                                                    matched_map_views=8, normal_crossing_maps=4, normal_crossing_directions=6,
                                                    ownership_only_maps=[33298], freshness=freshness(gate_pair), whole_maps_accepted=False),
                                               dict(path=relative(stable_reuse_path), appearances=[11082], placements_active=2,
                                                    maps=sorted(stable_reuse_maps), canonical_checks=44, canonical_failures=0,
                                                    matched_map_views=4, normal_crossing_maps=2, normal_crossing_directions=3,
                                                    freshness=freshness(stable_reuse), whole_maps_accepted=False),
                                               dict(path=relative(il_gate_path), appearances=il_gate['appearances'], placements_active=2,
                                                    maps=[2000], canonical_checks=26, canonical_failures=0,
                                                    matched_map_views=2, normal_passage_directions=2,
                                                    freshness=freshness(il_gate), whole_maps_accepted=False),
                                               dict(path=relative(approach_path), source=100, window='east_gate',
                                                    canonical_checks=31, canonical_failures=0, fort_placements_retained=362,
                                                    ground_join_candidate_active=False, metal_waits=3,
                                                    freshness=freshness(approach), whole_maps_accepted=False),
                                               dict(path=relative(buttress_path), source=100, window='east_gate', placements_active=32,
                                                    canonical_checks=69, canonical_failures=0, literal_matched_views=6,
                                                    metal_waits=2, freshness=freshness(buttress), whole_maps_accepted=False),
                                               dict(path=relative(bridge_path), source=100, owners=bridge['owners'],
                                                    cpu_checks=36, actual_checks=173, actual_failures=0,
                                                    freshness=freshness(bridge), whole_maps_accepted=False),
                                               dict(path=relative(stable_roof_path), source=43500, appearances=[11082], placements_active=1,
                                                    cpu_checks=8, canonical_checks=75, canonical_failures=0, literal_matched_views=6,
                                                    normal_road_crossing=True, freshness=freshness(stable_roof), whole_maps_accepted=False),
                                               dict(path=relative(vane_back_path), source=43500, appearances=vane_back['appearances'], placements_active=7,
                                                    cpu_checks=28, canonical_checks=90, canonical_failures=0, literal_matched_views=10,
                                                    normal_road_crossing=True, freshness=freshness(vane_back), whole_maps_accepted=False),
                                               dict(path=relative(vane_base_path), source=43500, appearances=vane_base['appearances'], placements_active=7,
                                                    cpu_checks=29, canonical_checks=110, canonical_failures=0, literal_matched_views=12,
                                                    normal_crossings=4, freshness=freshness(vane_base), whole_maps_accepted=False),
                                               dict(path=relative(moss_path), appearances=moss['appearances'], placements_active=35475,
                                                    maps=sorted(moss_maps), canonical_checks=85, canonical_failures=0,
                                                    literal_matched_views=12, normal_crossings=6, old_generic_boxes_remaining=0,
                                                    foreground_forest_qualified=False, freshness=freshness(moss), whole_maps_accepted=False)],
                active_changes_pending_verification=[dict(appearance=10074, placements=178, maps=sorted(tree_maps),
                                                         evidence=relative(tree_contract_path), canonical_runtime_clean=False,
                                                         normal_population_forest_performance_verified=False)],
                outside_interfaces=outside, exact_blockers=blockers, route_evidence=evidence, review_route_draft=route,
                required_final_evidence=['Matched before/after direct-load East Gate view and one per changed map.',
                                         'Second reachable angle for changed trees/planters; short changing-silhouette sequence where relevant.',
                                         'Normal crossings wherever edits touch a path; densest-forest rendered frame-time sample.',
                                         'Scenery active in current source through Play Goemon; Survival unchanged; no app export requested.'])


def markdown(data):
    def cell(value):
        return str(value).replace('|', '/').replace('\n', ' ')
    lines = ['# East Gate scenery pass — 2026-12-02', '',
             'This is the scenery acceptance checklist. Discovery is reused from the frozen717-map handoff. Source preparation, a live mesh owner and historical numeric passes do not mark a map visually complete.', '',
             '**Venoa priority supplement:** follow the separate11-context [checklist](../../Venoa%20Scenery%202026-12-04/CHECKLIST.md) too. The three海洞map IDs are absent from the frozen717-map discovery list; they are included by the current user request. Frozen1522-row coverage remains intact.', '',
             '**Current priority:** Venoa/immediate approaches and source-confirmed海洞343,497→15005→15003→15004. Above-boats/farther boat-linked regions are deferred; preserve their access.', '',
             '**Final statuses:** fixed; already good; blocked; outside the region. **Pending** is an active work state while implementation or visual review remains, not an external blocker.', '',
             f"Coverage:717 fixed maps +2 source100 windows +68 generator families +725 individual generated-floor rows +{len(data['outside_interfaces'])} outside interfaces. No omitted or duplicate rows. Maximum generated-floor positions:{data['self_checks']['possible_generated_floors']}.", '',
             'Whole-map scenery acceptance remains pending; accepted partial improvements are retained. Per-map existing owners and remaining generic IDs are recorded in scenery-checklist.json. The historical dispatch census may be stale; its fingerprint comparison is explicit in that file.', '',
             '**Active partial improvement:** carved wall1230054 now uses its published3Dform in119original placements across33600/33601/33604/33608/35003. Canonical verification passes170checks with no mesh substitution. Those whole maps remain pending for their surrounding scenery.', '',
             '**Active partial improvements in Minokia43500:** all four original gold-roof cottages retain their approved3Dmodel and exact168-BG owner. The red1233283 cottage at68,82 now has a raised body, roof and side lobe, stairs and supports, owning55 exact BG cells and96 closed native-water cells. Its original doorway and return work. BAR1233156 and all650 native10627/10628 curbs are active only in this map. Red canonical41/0 and final matched/depth48/0 preserve source, Native collision,48NPCs and travel. Remaining cottage placements, rear red paint seams, other gray panels, fences and surroundings remain pending. Historical gold camera limits and the lower-curb physical-ray obstruction remain recorded; whole-map acceptance is pending.', '',
             '**Repeated gray slabs repaired:** all21 original10424 double lamps now reuse the complete matching3Dmaster; hospital1233167 and SHOP1233168 preserve their own original sign paintings. Canonical70/0 and six matched views verify default runtime binding, exact source transforms, Native collision,48NPCs, travel and normal road. The historical private lamp setup fence and report-tool drift remain recorded. Whole Minokia remains pending.', '',
             '**Blue cottages active:** all four original1233286 placements now have raised roofs, bodies, stairs and pilings, with166exact structural BG cells and332closed water BG cells in three audited pools. Canonical88/0, six inspected views and original43520/43573entry/returns pass; two startup Metal waits remain explicit. Southern outer water is unchanged. Remaining cottage placements, rear joins and surrounding scenery remain pending. Stable11082at135,110 now has a bounded geometry repair; finish remains pending.', '',
             '**Northern green-tower cottages active:** three original1233287anchors44,82/90,82/90,143now use raised bodies, two roof lobes, green turrets, ribs and doors through group32. Exact171BG/313water cells, CPU14/0, arrival-connected before98/0, canonical91/0and additional front98/0. All12current images inspected; six before/after camera strings/cells exact; all three normal room entry/returns pass. The distinct southern58,191source is unchanged. Twelve of16audited cottage placements have bounded geometry repairs; four other placements, crest joins, rear materials and village/region finishing remain pending.', '',
             '**Stable geometry repaired:** original11082at135,110 now has the correct long ridge, upward roof faces, clipped native details beneath the eaves, paving and supported posts. Final59/0 and four inspected default views preserve the original road, Native collision,48NPCs and travel. Earlier56/0 was visually rejected despite its technical pass. Material/palette/detail depth and other village scenery remain pending.', '',
             '**Stable feeding objects now separate:** original11082has three wooden buckets with separate metal bands/feed, timber rails and closed static horse volume. CPU10/0preserves the shell/roof/floor/support geometry, original bitmap/face UVs and every shared shed array; horse shells have zero open edges. Default74/0/six inspected before-camera replays match literally6/6and preserve original road/Native/collision/48NPC/travel. Horse anatomy and rear palette still need refinement. Source-facing close views crop the building; separate wide views cover its depth. The blocked low-camera search remains explicit. Whole Minokia is pending.', '',
             '**Weather-vane slabs repaired:** all7 original10718..10721placements now use the measured native cut metal and rounded post/base. Default106/0 preserves every source count/transform and the original road/Native/collision/48NPC/travel. Additional54/0provides two clear10719eyes68degrees apart after an ordinary view was lamp-occluded. Other bank/noticeboard/landscape/cottage work remains pending.', '',
             '**Bank depth restored:** all3 original10632segments at135..137,128 now have a horizontal paving cap and native brick descending to water. Paired43/0andcanonical40/0preserve original XZfootprints, closed bank cells, road/Native/collision/48NPC/travel. One original eye is roof-occluded and boundary-ray blocked; clear matched/fresh bank views are the visual evidence. Other scenery remains pending.', '',
             '**Active work awaiting final verification:** tree10074now uses its rounded volumetric crown in178placements/16owned fixed maps. All paired canonical views were inspected; focused contracts pass19checks. Targeted spawn-name replay has no script errors, while an early population-count fixture assertion and Metal GPU waits keep the combined technical signoff open. Full965-tree/240-enemy samples remain background-only, so smoothness is unverified. Il’s separate town owner is retained.', '',
             '## Review route draft', '']
    for index, stop in enumerate(data['review_route_draft'], 1):
        ev = data['route_evidence'][stop['evidence']]
        lines += [f"{index}. **{stop['stop']}** — {stop['instructions']} Stored evidence: `{ev['path']}`. This report does not rerun that proof.", '']
    lines += ['## Exact blockers', '', 'These affect specific source/quest/combat branches; they do not convert an entire map’s unfinished scenery into a blocked status.', '']
    for blocker in data['exact_blockers']:
        detail = blocker['detail']
        lines += [f"- `{blocker['id']}` / {blocker['kind']}: {detail.get('reason', detail) if isinstance(detail, dict) else detail}"]
    lines += ['', '## Outdoor source100 windows', '', '| Window | Status | Remaining work |', '|---|---|---|']
    for row in data['outdoor_hosts']:
        lines += [f"| {row['title']} | {row['status']} | {' '.join(row['known_art_work'])} |"]
    lines += ['', '## Every fixed map', '', '| Source | Map | Status | Live dispatch / unresolved graphics | Exact known scenery work |', '|---:|---|---|---|---|']
    for row in data['maps']:
        owners = ', '.join(f"{data['dispatch_family_labels'].get(k, k)}:{v}" for k, v in row['recorded_live_dispatch_placements'].items()) or 'existing owner only'
        counts = f"{owners}; {len(row['generic_graphics_remaining'])} generic IDs; {len(row['separate_legacy_graphics_to_review'])} legacy-owner IDs"
        work = ' '.join(x['work'] for x in row['known_art_work']) or 'Actual-map scenery review, matched captures and relevant depth/crossing checks pending.'
        lines += [f"| {row['source']} | {cell(row['title'])} | {row['status']} | {cell(counts)} | {cell(work)} |"]
    lines += ['', '## Every generator family', '', '| Config | Dungeon | Floors | Status | Entry → end |', '|---:|---|---:|---|---|']
    for row in data['generators']:
        lines += [f"| {row['config']} | {cell(row['title'])} | {row['minimum_floors']}–{row['maximum_floors']} | {row['status']} | {row['source_entry']} → {row['source_end']} |"]
    lines += ['', '## Every generated floor', '', '| Runtime | Dungeon / floor | Status | Generation scope |', '|---:|---|---|---|']
    for row in data['generated_floors']:
        scope = 'Every permitted floor-count realization' if row['present_in_every_generation'] else 'Longer permitted realizations only'
        lines += [f"| {row['runtime']} | {cell(row['title'])} | {row['status']} | {scope} |"]
    lines += ['', 'Generator source/stair contracts do not establish original template placement, terminal replay or visual acceptance. Each floor keeps its own status; family summaries cannot hide unfinished floors.', '',
              '## Outside interfaces', '', '| Source | Scope | Status |', '|---:|---|---|']
    for row in data['outside_interfaces']:
        lines += [f"| {row['source']} | {row['title']}; {row['scope']} | {row['status']} |"]
    lines += ['', '## Updating this checklist', '',
              'Run `python3 tools/report_east_scenery_checklist.py` to regenerate, or add `--check` to verify outputs without writing. Record explicit acceptance decisions in this folder’s `review-decisions.json`; no status is inferred from the presence of a runtime owner. Keep map-specific matched/depth/crossing/performance evidence beside each decision.', '',
              'No Godot tests, gameplay replay, export, fresh rendering or frame-time measurement is performed by this generator.', '']
    return '\n'.join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Verify generated outputs and scope without writing')
    args = parser.parse_args()
    data = build()
    outputs = {'scenery-checklist.json': json.dumps(data, ensure_ascii=False, indent=2) + '\n',
               'SCENERY_CHECKLIST.md': markdown(data)}
    if args.check:
        for name, text in outputs.items():
            assert (OUT / name).read_text() == text, f'Stale scenery report: {name}'
    else:
        OUT.mkdir(parents=True, exist_ok=True)
        for name, text in outputs.items():
            (OUT / name).write_text(text)
    print(f"{'Verified' if args.check else 'Generated'} {data['self_checks']['unique_rows']} unique scenery rows:717 fixed maps,2 windows,68 generator families,725 floor rows,{len(data['outside_interfaces'])} boundaries; no omissions/duplicates.")


if __name__ == '__main__':
    main()
