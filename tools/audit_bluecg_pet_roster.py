"""Reconcile original BlueCG pet evidence, source records and the playable sprite bank.

This audit checks assets/actions, not appearance, world scale or gameplay. Only a
separate per-form verification ledger can mark an entry complete.
"""
import argparse
from collections import Counter, defaultdict
from datetime import date
import hashlib
import json
import re
from pathlib import Path
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
ACTION_NAMES = {0: 'idle', 1: 'walk', 3: 'run', 5: 'attack', 6: 'cast', 8: 'hurt', 9: 'guard', 10: 'defeat'}
REQUIRED_CHECKS = ('acquisition_equipment', 'summon_recall', 'movement', 'attack_contacts',
                   'skills_effects_audio', 'beast_master_commands', 'explore_survival_scale', 'repeated_use')
REUSABLE_BIRTH_ACTIONS = {
    'attack': 'native normal attack', 'guard': 'native defense command',
    'combo': 'kazi/combo', 'sure_strike': 'shin/sure-strike',
    'earth': 'kazi/meteor', 'ice': 'kazi/ice', 'pet_fire': 'kazi/fire', 'wind': 'kazi/wind',
}


def read(path):
    return json.loads(path.read_text())


def image_evidence(images):
    evidence = defaultdict(list)
    for image in images:
        for match in image['matches']:
            evidence[(match['spriteId'], match['key'])].append(dict(
                names=image['names'], image=image['image'], image_sha256=image.get('imageSha256'),
                source_archive=image.get('sourceArchive', 'preserved BlueCG original'),
                clip=match['clip'], frame=match['frame'], mirrored=match['mirrored']))
    return evidence


def classify(ident, key, album_ids, evidence, playable, roles, known_aliases):
    if key in known_aliases:
        return 'archive_alias'
    if (ident, key) in evidence or ident in album_ids and key in playable:
        return 'confirmed_pet'
    if key in playable:
        return 'previously_reviewed_playable_form'
    if ident in roles['bosses']:
        return 'enemy_reference_only'
    if ident in album_ids or ident in roles['pets']:
        return 'alternative_source_record'
    return 'unconfirmed_source_record'


def reference_scope(source, inputs, album, evidence, source_rows, cg, out):
    """Account for partial raw records and unmatched guide names without guessing forms."""
    facts = read(source / 'research/pet-stat-reference-facts.json')
    birth = read(source / 'research/pet-bluecg-birth-reference-facts.json')
    references = defaultdict(lambda: dict(urls=set(), ids=set(), keys=set()))
    for name, profile in facts['species'].items():
        if profile.get('source'):
            references[name]['urls'].add(profile['source'])
    for species in birth['species']:
        references[species['name']]['urls'].add(species['source'])
    for ident, names in facts['matches'].items():
        for name in names:
            references[name]['ids'].add(int(ident))
    for (ident, key), images in evidence.items():
        for image in images:
            for name in image['names']:
                references[name]['ids'].add(ident)
                references[name]['keys'].add(key)
                references[name]['urls'].add(image['image'])
    for ident, entries in album.items():
        selected = [row['key'] for row in source_rows.values() if row['id'] == ident]
        for entry in entries:
            references[entry['name']]['ids'].add(ident)
            references[entry['name']]['keys'].update(selected)
            references[entry['name']]['urls'].add(inputs['album_facts']['source'])
    reviewed_name_mappings = defaultdict(list)
    for family in inputs['config']['families']:
        for variant in family['variants']:
            name = variant['label'].removeprefix('XL · ')
            if name in references:
                references[name]['ids'].add(variant['id'])
                references[name]['keys'].add(variant['key'])
                reviewed_name_mappings[name].append(dict(key=variant['key'], id=variant['id'], proof='Existing reviewed playable catalog label; not a newly inferred guide-image identity.'))
    names = [dict(name=name, stable_sprite_ids=sorted(proof['ids']), source_keys=sorted(proof['keys']),
        references=sorted(proof['urls']), reviewed_catalog_mappings=reviewed_name_mappings.get(name, []),
        status='mapped_reference_name' if proof['keys'] else 'reference_only_unmapped',
        gap='' if proof['keys'] else 'No exact local source-key mapping is established by the available image/album evidence. This may be an alias, a different edition or unmapped local art; it does not prove source bytes are absent.')
        for name, proof in sorted(references.items())]
    confirmed_ids = set(album) | {ident for ident, _ in evidence}
    confirmed_ids |= {int(ident) for ident, row in inputs['pet_data']['actors'].items() if row.get('identity') == 'pixel-match'}
    reviewed = {key: variant['key'] for family in inputs['config']['families'] for variant in family['variants'] for key in variant.get('source_records', [])}
    alternative_path=out/'source-alternative-classification.json'
    alternatives={row['key']:row for row in read(alternative_path)['records']}if alternative_path.exists()else{}
    native_order={pack:n for n,pack in enumerate(('original','ex','v3','puk2','puk3','joy','joy-ex','ch1'))}
    native_selected={}
    for entry in inputs['source_catalog']['entries']:
        if entry['pack']not in native_order:continue
        rank=(native_order[entry['pack']],int(entry['key'].split(':')[1]))
        if entry['id']not in native_selected or rank>native_selected[entry['id']][0]:native_selected[entry['id']]=(rank,entry['key'])
    records = []
    for entry in inputs['source_catalog']['entries']:
        if entry['id'] not in confirmed_ids:
            continue
        record = dict(id=entry['id'], key=entry['key'], outside_selected_roster=entry['key'] not in source_rows,
            exact_image_proof=(entry['id'], entry['key']) in evidence, pet_album_id=entry['id'] in album,
            pet_data_pixel_identity=inputs['pet_data']['actors'].get(str(entry['id']), {}).get('identity') == 'pixel-match',
            selected_source_keys=[row['key'] for row in source_rows.values() if row['id'] == entry['id']],
            classification='selected_confirmed_form' if entry['key'] in source_rows else 'reviewed_archive_alias' if entry['key'] in reviewed else 'pet_id_alternative_source_record_unreviewed')
        if entry['key'] in reviewed:
            record['reviewed_alias_of'] = reviewed[entry['key']]
        if entry['key']in alternatives:
            alternative=alternatives[entry['key']]
            record['classification']=alternative['classification']
            record['alternative_proof']='source-alternative-classification.json'
            record['native_selected_key']=alternative['native_selected_key']
        elif record['outside_selected_roster']:
            native=native_selected.get(entry['id'],(None,None))[1]
            record['native_selected_key']=native
            if record['exact_image_proof']:record['classification']='supplementary_reference_confirmed_form'
            elif native and native!=entry['key']:
                record['classification']='superseded_native_id_layout'
                record['alternative_proof']='source-native-id-selection-proof.json'
        try:
            ident, _, clips = cg.actor(entry['key'])
            assert ident == entry['id']
            directions = defaultdict(set)
            for clip in clips:
                if clip['frames']:
                    directions[clip['action']].add(clip['direction'])
            record['source_action_directions'] = {str(action): sorted(facings) for action, facings in sorted(directions.items())}
            record['missing_required_animation_headers'] = [dict(action=action, directions=sorted(set(range(8)) - directions[action]))
                for action in (0, 1, 3, 5, 8, 10) if len(directions[action]) < 8]
        except (ValueError, OSError, AssertionError) as error:
            record['source_index_error'] = str(error)
        records.append(record)
    selected_ids = {row['id'] for row in source_rows.values()}
    scope = dict(raw_records=len(inputs['source_catalog']['entries']), selected_candidates=len(source_rows),
        confirmed_pet_ids=len(confirmed_ids), associated_raw_records=len(records),
        associated_records_outside_selected_roster=sum(row['outside_selected_roster'] for row in records),
        exact_image_confirmed_keys_outside_selected_roster=[row['key'] for row in records if row['exact_image_proof'] and row['outside_selected_roster']],
        confirmed_ids_without_selected_candidate=sorted(confirmed_ids - selected_ids),
        partial_associated_raw_records=sum(bool(row.get('missing_required_animation_headers')) or 'source_index_error' in row for row in records),
        reference_names=len(names), reference_only_unmapped_names=sum(row['status'] == 'reference_only_unmapped' for row in names),
        limitation='All raw keys/IDs are cross-joined against the available pet album, exact image evidence and pet-data pixel identities, regardless of their actions. Alternate archive records are accounted for separately. Existing image evidence was built from selected candidates; this cross-join is not a new exhaustive visual/image-match classification of every unconfirmed raw record.')
    search_path=out/'unmapped-reference-source-search.json'
    coverage_path=out/'unmapped-reference-cache-coverage.json'
    if search_path.exists():
        search=read(search_path)
        scope['supplementary_exact_image_search']=dict(complete=search['complete'],processed_nonselected_records=len(search['processed_keys']),
            total_nonselected_records=search['nonselected_records'],logical_frames_checked=search['logical_frames_checked'],
            reference_names=search['reference_names'],names_with_cached_signatures=search['names_with_cached_signatures'],
            exact_matched_reference_names=len({name for match in search['matches']for name in match['names']}),
            source_decode_failure_records=len(search['source_failures']),evidence_file=search_path.name)
        scope['limitation']='All raw keys/IDs are cross-joined regardless of animation completeness. The separate offline exact-RGBA search checks every available action/frame of nonselected raw keys against the recorded cached reference signatures; source decode failures and missing reference signatures remain explicit. A nonmatch does not prove absent local species, and ID reuse does not prove a distinct pet form.'
    complete_path=out/'retrieved-reference-source-search.json'
    if complete_path.exists():
        complete=read(complete_path)
        repair_delta_path=out/'source-frame-index-repair-delta.json'
        repair_delta=read(repair_delta_path)if repair_delta_path.exists()else{}
        repaired_graphics={(row['key'].rsplit(':',1)[0],row['graphic'])for row in repair_delta.get('repaired',[])}
        remaining_failures=[row for row in complete['source_failures']if (row['key'].rsplit(':',1)[0],row.get('graphic'))not in repaired_graphics]
        scope['complete_original_frame_index']=dict(complete=complete['complete'],raw_records=complete['raw_records'],
            processed_records=len(complete['processed_keys']),logical_frame_visits=complete['logical_frames_checked'],
            original_scan_decode_failure_references=len(complete['source_failures']),
            subsequently_repaired_failure_references=len(complete['source_failures'])-len(remaining_failures),
            source_decode_failure_references=len(remaining_failures),
            source_records_with_decode_failures=len({row['key']for row in remaining_failures}),
            repair_overlay_proof=repair_delta_path.name if repair_delta else None,
            source_failure_detail=complete_path.name,pixel_index='source-frame-pixel-hashes.sqlite')
        scope['limitation']='All12936 raw records, including idle-only/partial actors and every available action/facing/frame, are indexed by original cropped RGBA and horizontal mirror under pinned source fingerprints. Verified reference GIFs are joined to this index; supporting matches are redecoded. Reference/source edition differences, ambiguous shared poses and explicit source decoding gaps remain possible. This finite reference join is not universal visual identification of unnamed source artwork, and a nonmatch does not prove absent client bytes.'
    numbered_join_path=out/'numbered-reference-source-joins.json'
    if numbered_join_path.exists():
        joined=read(numbered_join_path)
        scope['numbered_reference_source_join']=dict(complete=joined['complete'],reference_urls=joined['reference_urls'],
            verified_cached_urls=joined['verified_cached_urls'],matched_urls=joined['matched_urls'],
            decoded_source_hash_rows=joined['source_rows_checked'],evidence_file=numbered_join_path.name)
    if coverage_path.exists():
        coverage=read(coverage_path);missing_signatures=set(coverage['names_without_cached_signature'])
        for row in names:
            if row['status']!='reference_only_unmapped':continue
            if row['name']in missing_signatures:
                row['reference_signature_status']='missing_cached_exact_signature'
                row['gap']='The available archived reference set provides no usable verified cached exact image signature for this name. Exact local source-key matching remains blocked; this does not prove missing source artwork.'
            else:
                row['reference_signature_status']='cached_signature_searched'
                row['gap']='No confirmed local source-key identity was established by the recorded exact cached-image search. Nonmatching frames, undecodable source records, aliases, image changes or another edition remain possible; source bytes are not declared absent.'
    (out / 'raw-pet-id-crossjoin.json').write_text(json.dumps(dict(summary=scope, records=records), ensure_ascii=False, indent=2) + '\n')
    (out / 'reference-species-appendix.json').write_text(json.dumps(dict(summary=scope, species=names), ensure_ascii=False, indent=2) + '\n')
    return scope


def audit(source, out):
    paths = {
        'source_roster': source / 'godot/assets/exploration/pets.json',
        'album_facts': source / 'research/pet-reference-facts.json',
        'image_evidence': source / 'research/pet-stat-image-evidence.json',
        'pet_data': source / 'godot/assets/exploration/pet-data.json',
        'roles': source / 'data/crossgate/sprite-roles.json',
        'source_catalog': source / 'data/crossgate/catalog.json',
        'source_exclusions': source / 'research/pet-recovery-audit.json',
        'source_sound_table': source / 'data/crossgate/sound-table.json',
        'classic_skill_facts': source / 'research/pet-classic-skill-facts.json',
        'reference_species_facts': source / 'research/pet-stat-reference-facts.json',
        'reference_birth_facts': source / 'research/pet-bluecg-birth-reference-facts.json',
        'config': ROOT / 'tools/crossgate_pet_families.json',
        'runtime_bank': ROOT / 'assets/characters/crossgate/guard_pets/motions.json',
    }
    inputs = {name: read(path) for name, path in paths.items()}
    roster = inputs['source_roster']['pets']
    bank = inputs['runtime_bank']
    variants = bank['variants']
    hound_substitutions = read(ROOT / 'assets/characters/crossgate/hounds/motions.json').get('substitutions', [])
    playable = {v['key']: v for v in variants}
    if len(playable) != len(variants):
        raise ValueError('Duplicate stable source keys in playable catalog')
    album = defaultdict(list)
    for row in inputs['album_facts']['pets']:
        album[row['spriteId']].append(row)
    evidence = image_evidence(inputs['image_evidence']['images'])
    supplementary_path=out/'supplementary-reference-pet-confirmations.json'
    supplementary=read(supplementary_path)if supplementary_path.exists()else{}
    supplementary_forms=[row for row in supplementary.get('confirmed_forms',[])+supplementary.get('existing_pet_reference_aliases',[])
                         if row.get('pet_detail_confirmations')and row.get('status')!='rejected_shared_pose_reference_match']
    for form in supplementary_forms:
        for match in form['image_evidence']:
            evidence[(form['id'],form['key'])].append(dict(names=match['names'],image=match['reference'],
                image_sha256=match.get('reference_image_sha256'),source_archive='Full nonselected raw-source offline search',
                exact_matched_key=match['key'],clip=match['clip'],frame=match['frame'],mirrored=match['mirrored'],
                pet_detail_confirmations=form['pet_detail_confirmations']))
    named_path=out/'named-source-pet-confirmations.json'
    named_forms=read(named_path)['pets']if named_path.exists()else[]
    for form in named_forms:
        assert form['full_reference_frame_pool_verified']
        evidence[(form['id'],form['key'])].append(dict(names=[form['name']],image=form['image'],
            image_sha256=form['image_sha256'],source_archive='Independently named published BlueCG pet guide',
            guide=form['guide'],source_proof=form['source_proof'],numeric_pet_number=None,
            complete_reference_frame_pool_verified=True))
    numbered_physical_path=out/'numbered-physical-source-confirmations.json'
    numbered_physical_document=read(numbered_physical_path)if numbered_physical_path.exists()else{}
    numbered_physical=numbered_physical_document.get('confirmed_forms',[])
    for form in numbered_physical:
        assert form['source_binding_confirmed']
        primary=form['identity_evidence'].get('primary_named_asset_binding')
        if primary:
            evidence[(form['id'],form['key'])].append(dict(names=[form['label']],image=primary['source'],
                evidence_type='primary_named_asset_id_plus_model_correspondence',source_archive='Primary BlueCG GM model/evolution publication',
                complete_reference_frame_pool_verified=False,limitation=primary['limitation'],pet_detail_confirmations=[form['pet_profile']]))
        for reference in form['identity_evidence']['reference_images']:
            evidence[(form['id'],form['key'])].append(dict(names=[form['label']],image=reference['image'],
                image_sha256=reference['image_sha256'],source_archive='Exact numbered pet image/source-frame binding',
                reference_pin_status=reference['pin_status'],complete_reference_frame_pool_verified=True,
                pet_detail_confirmations=[form['pet_profile']]))
    aliases = {v['key']: v['motion_key'] for v in variants if v.get('motion_key',v['key'])!=v['key']}
    aliases.update({row['key']:row['alias_of']for row in numbered_physical_document.get('source_layout_aliases',[])})
    configured = {v['key']: v for family in inputs['config']['families'] for v in family['variants']}
    for form in numbered_physical:configured.setdefault(form['key'],form)
    origin_path=ROOT/'tools/crossgate_pet_origin_exclusions.json'
    origin_forms=read(origin_path)['forms']if origin_path.exists()else{}
    extra_archive_path=ROOT/'assets/characters/crossgate/pet_source_extras/motions.json'
    extra_archive=read(extra_archive_path)if extra_archive_path.exists()else{}
    extra_archive_forms={form['key']:form for form in extra_archive.get('variants',[])}
    pet_number_path=out/'pet-number-variant-manifest.json'
    pet_number_document=read(pet_number_path)if pet_number_path.exists()else{}
    pet_number_records={row['pet_number']:row for row in pet_number_document.get('records',[])}
    # Guide GIF palette quantization is distinct from original client pixel preservation.
    palette_path=out/'Category Review/elf-palette-correspondence.json'
    palette_bindings=defaultdict(list)
    if palette_path.exists():
        declared_numbers=defaultdict(set)
        declared_path=out/'numbered-all-declared-file-inventory.json'
        if declared_path.exists():
            for image in read(declared_path)['images']:
                declared_numbers[image.get('image_sha256')].update(image.get('pet_numbers',[]))
        for match in read(palette_path)['matches']:
            if match['full_reference_coverage']:
                numbers=set(match['pet_numbers'])|declared_numbers[match['image_sha256']]
                for number in numbers:palette_bindings[(number,match['key'])].append(match)
    pending_identities=pet_number_document.get('append_variants',[])
    for form in pending_identities:configured.setdefault(form['key'],form)
    full_motion_aliases={}
    for number,record in pet_number_records.items():
        base=record.get('base_form')
        if not base:continue
        for alias in record.get('proven_full_body_motion_alias_keys',[]):
            own_number=str(configured.get(alias,{}).get('pet_number',''))
            if alias!=base and (not own_number or own_number==number):full_motion_aliases[alias]=base
    aliases.update(full_motion_aliases)
    unresolved = {v['key']: v for v in inputs['config']['unresolved']}
    source_rows = {v['key']: v for v in roster}
    if len(source_rows) != len(roster):
        raise ValueError('Duplicate stable source keys in selected original roster')
    candidates = {v['key']: dict(v) for v in roster}
    for form in supplementary_forms:
        candidates.setdefault(form['key'],dict(id=form['id'],key=form['key'],name=form['names'][0],group='supplementary-reference-confirmed'))
    for form in named_forms:
        candidates.setdefault(form['key'],dict(id=form['id'],key=form['key'],name=form['name'],group='named-guide-confirmed'))
    for form in numbered_physical:
        candidates.setdefault(form['key'],dict(id=form['id'],key=form['key'],name=form['label'],group='numbered-source-binding-confirmed'))
    for form in pending_identities:
        candidates.setdefault(form['key'],dict(id=form['id'],key=form['key'],name=form['label'],group='independently-numbered-shared-art-identity'))
    for variant in variants:
        candidates.setdefault(variant['key'], dict(id=variant['id'], key=variant['key'],
                            name=variant.get('label', variant['key']), group='existing-form'))
    for variant in inputs['config']['unresolved']:
        candidates.setdefault(variant['key'], dict(id=variant['id'], key=variant['key'], name=variant['key'], group='withheld-form'))
    for row in inputs['source_exclusions']['excluded']:
        for key in row.get('keys', []):
            candidates.setdefault(key, dict(id=row['spriteId'], key=key, name=row.get('name', key), group=row.get('group', 'excluded')))
    required_assets = bank['atlas_paths'] + ['res://assets/characters/crossgate/guard_pets/frames.bin',
        'res://assets/characters/crossgate/guard_pets/palette.png']
    required_assets += ['res://' + s['goemon_file'] for s in bank['sounds'].values()]
    missing_assets = sorted(set(path for path in required_assets if not (ROOT / path.removeprefix('res://')).is_file()))
    binary = (ROOT / 'assets/characters/crossgate/guard_pets/frames.bin').read_bytes()
    if len(binary) % 16:
        raise ValueError('Invalid shared frame table byte count')
    clip_rows = list(struct.iter_unpack('<4f', binary[:bank['clip_count'] * 16]))
    ordinary_clip_count = len(variants) * len(bank['actions']) * 8
    supplemental = {6: bank.get('cast_clip_offset'), 9: bank.get('guard_clip_offset')}
    supplemental = {action: offset for action, offset in supplemental.items() if offset is not None}
    if len(clip_rows) != ordinary_clip_count + len(supplemental) * len(variants) * 8:
        raise ValueError('Shared action table has the wrong number of rows')
    for offset in supplemental.values():
        if offset < ordinary_clip_count or offset + len(variants) * 8 > len(clip_rows):
            raise ValueError('Supplementary action table is outside the shared clip table')
    runtime_index = {v['key']: i for i, v in enumerate(variants)}
    ledger_path = out / 'verification.json'
    ledger = read(ledger_path) if ledger_path.exists() else {}
    source_art_proofs = defaultdict(list)
    resolved_source_art_proofs = defaultdict(list)
    repair_path=out/'source-frame-index-repair-delta.json'
    repaired=read(repair_path)if repair_path.exists()else{}
    repaired_graphics={(row['key'].rsplit(':',1)[0],row['graphic'])for row in repaired.get('repaired',[])}
    for filename in ('existing-puk3-cast-guard-source-gaps.json', 'ch1-491-original-frame-gaps.json', 'ex-971-defeat-frame-proof.json','puk3-618-source-frame-proof.json'):
        path = out / filename
        if not path.exists():
            continue
        proof = read(path)
        for form in proof.get('forms', [proof]):
            if 'key' in form:
                target=resolved_source_art_proofs if (form['key'].rsplit(':',1)[0],form.get('graphic'))in repaired_graphics else source_art_proofs
                target[form['key']].append(dict(path=str(path.resolve()),
                    reason=form.get('reason', form.get('conclusion', form.get('note', ''))),
                    action=form.get('action', form.get('required_action')), direction=form.get('direction'),
                    graphic=form.get('graphic'), fallback=form.get('runtime_fallback'),
                    resolved_by=repair_path.name if target is resolved_source_art_proofs else None))
    sys.path.insert(0, str(source / 'tools'))
    import cg_assets as cg
    rows = []
    for key, candidate in candidates.items():
        ident = candidate['id']
        published = evidence.get((ident, key), [])
        existing = playable.get(key)
        profile = configured.get(key, {})
        pet_number=str(profile.get('pet_number',existing.get('pet_number','')if existing else ''))
        number_record=pet_number_records.get(pet_number,{})
        independent_number=bool(pet_number and number_record.get('status')=='confirmed_unambiguous_art'
            and profile.get('base_form',key)in number_record.get('source_keys',[]))
        palette_matches=palette_bindings.get((pet_number,profile.get('base_form',profile.get('source_key',key))),[])
        palette_number=bool(pet_number and palette_matches and existing)
        independent_number=independent_number or palette_number
        confirmed = bool(published) or ident in album and key in source_rows or independent_number
        classification = classify(ident, key, album, evidence, playable, inputs['roles'], aliases)
        if independent_number or confirmed and classification != 'archive_alias':
            classification = 'confirmed_pet'
        if not confirmed and not existing and key not in unresolved:
            continue
        names = sorted({name for item in published for name in item['names']})
        if ident in album:
            names = sorted(set(names) | {item['name'] for item in album[ident]})
        if independent_number:names=[number_record['name']]
        row = dict(id=ident, key=key, name=candidate['name'], names=names,
                   classification=classification, source_group=candidate['group'],
                   runtime_index=runtime_index.get(key), evidence=published,
                   album_references=album.get(ident, []), status='partial' if existing else 'missing',
                   blockers=[], gaps=[], fallbacks=[], scale_status='provisional',
                   scale_evidence='No explicit original world scale or comparable original gameplay measurement is recorded by this audit.')
        if palette_number:
            row['guide_palette_correspondence']=dict(proof='Category Review/elf-palette-correspondence.json',
                full_reference_frame_coverage=True,exact_cropped_alpha=True,maximum_allowed_visible_rgb_rms=12,
                original_client_colours_preserved=True,exact_reference_rgba_claimed=False,
                reference_images=[dict(image_sha256=m['image_sha256'],url=m['reference_url'])for m in palette_matches])
        row['source_art_gap_proofs'] = source_art_proofs.get(key, [])
        row['resolved_source_art_gap_proofs'] = resolved_source_art_proofs.get(key, [])
        if key in full_motion_aliases:
            row['identity_relationship']=dict(kind='proved_full_body_motion_alias',alias_of=full_motion_aliases[key],
                proof='pet-number-reference-sequence-verification.json',
                note='Complete original RGBA, anchors, action/direction/frame order and durations match; original cue hashes are retained separately. Existing stable selectable keys are preserved, but this is not counted as a new distinct pet identity.')
        motion_key=profile.get('motion_key',existing.get('motion_key',profile.get('source_key',key))if existing else profile.get('source_key',key))
        row['source_motion_key']=motion_key
        if pet_number:
            row['pet_number']=pet_number
            row['pet_number_identity']=dict(independently_confirmed=independent_number,
                shared_art_base_form=profile.get('base_form',key),reference=number_record.get('reference'),
                manifest='pet-number-variant-manifest.json')
        if motion_key!=key:row['source_art_gap_proofs']+=source_art_proofs.get(motion_key,[])
        if motion_key!=key:row['resolved_source_art_gap_proofs']+=resolved_source_art_proofs.get(motion_key,[])
        if key in aliases:
            row['shared_motion_source'if independent_number else 'alias_of'] = aliases[key]
        if key in unresolved:
            row['blockers'].append(unresolved[key]['reason'])
            if not existing:
                row['status'] = 'blocked'
        if 'rewards' in profile:
            row['reward_evidence'] = profile['rewards']
        if 'visual_scale' in profile:
            row['configured_world_scale'] = profile['visual_scale']
        if 'body' in profile:
            row['configured_body'] = profile['body']
        row['declared_source_gaps'] = profile.get('source_gaps', [])
        row['declared_archival_gaps'] = profile.get('archival_gaps', [])
        row['declared_action_adaptations'] = profile.get('action_fallbacks',{})
        row['declared_idle_facing_adaptations'] = profile.get('idle_direction_fallbacks',{})
        row['source_missing_gameplay_actions'] = profile.get('source_missing_gameplay_actions',[])
        row['source_identity_confirmation']=profile.get('identity_evidence',{})
        if confirmed or existing:
            try:
                original_id, _, clips = cg.actor(motion_key)
                if original_id != ident:
                    raise ValueError(f'Animation ID is {original_id}, expected {ident}')
                by_action = defaultdict(list)
                for clip in clips:
                    by_action[clip['action']].append(clip)
                row['source_actions'] = {str(action): dict(name=ACTION_NAMES.get(action, f'action_{action}'),
                    directions=sorted({clip['direction'] for clip in clips_ if clip['frames']}),
                    empty_directions=sorted({clip['direction'] for clip in clips_ if not clip['frames']}),
                    frames=sum(len(clip['frames']) for clip in clips_)) for action, clips_ in sorted(by_action.items())}
                row['source_attack_contacts'] = [{"direction": clip['direction'], "duration_ms": clip['duration'],
                    "markers": [{"frame": n, "flag": frame[3], "at_ms": n * clip['duration'] / len(clip['frames'])}
                                for n, frame in enumerate(clip['frames']) if 10000 <= frame[3] < 20000]}
                    for clip in by_action[5]]
                row['source_audio_gaps'] = [dict(action=clip['action'], direction=clip['direction'],
                    frame=n, sound_id=frame[3] % 10000, flag=frame[3],
                    reason='Original marker has no entry in the recovered original sound table.')
                    for clip in clips for n, frame in enumerate(clip['frames'])
                    if frame[3] % 10000 and str(frame[3] % 10000) not in inputs['source_sound_table']]
                for action in ACTION_NAMES:
                    directions = {clip['direction'] for clip in by_action[action] if clip['frames']}
                    if len(directions) < 8:
                        row['gaps'].append(dict(kind='source_action', action=action, name=ACTION_NAMES[action],
                                               missing_directions=sorted(set(range(8)) - directions)))
            except (ValueError, OSError) as error:
                row['blockers'].append(str(error))
                if not existing:
                    row['status'] = 'blocked'
        if existing:
            metadata = bank.get('supplementary_clips', {}).get(str(runtime_index[key]), existing.get('clips', []))
            at = runtime_index[key] * len(bank['actions']) * 8
            runtime = clip_rows[at:at + len(bank['actions']) * 8]
            row['runtime_missing_actions'] = [dict(action=action, direction=direction)
                for ai, action in enumerate(bank['actions']) for direction in range(8)
                if runtime[ai * 8 + direction][1] <= 0]
            row['runtime_archived_actions'] = sorted({clip['action'] for clip in metadata if not clip.get('unavailable')})
            row['original_archived_action_ids'] = sorted({clip['action'] for clip in metadata if not clip.get('unavailable')and not clip.get('fallback_provenance')})
            row['fallbacks'] += [dict(action=clip['action'],direction=clip['direction'],
                provenance=clip['fallback_provenance'],reason=clip['fallback_provenance']['reason'])
                for clip in metadata if clip.get('fallback_provenance')]
            if not metadata:
                row['gaps'].append(dict(kind='non_attack_audio_metadata',
                    reason='This source bank has no per-action clip metadata for the shared non-attack original-audio lookup.'))
            row['supplementary_runtime_actions'] = []
            for action, offset in supplemental.items():
                direction_rows = clip_rows[offset + runtime_index[key] * 8:offset + runtime_index[key] * 8 + 8]
                source_directions = {clip['direction'] for clip in metadata
                    if clip['action'] == action and clip.get('frames', 0) > 0 and not clip.get('unavailable')}
                row['supplementary_runtime_actions'].append(dict(action=action,
                    directions=[direction for direction, values in enumerate(direction_rows) if values[1] > 0],
                    original_directions=sorted(source_directions)))
                if action == 6:
                    provenance = bank.get('cast_sources', [[] for _ in variants])[runtime_index[key]]
                    row['cast_release_provenance'] = provenance
                    row['fallbacks'] += [dict(action=6, direction=direction, reason=reason)
                        for direction, reason in enumerate(provenance) if not reason.startswith('source action 6 and source release marker')]
                elif action == 9:
                    provenance = bank.get('guard_sources', [[] for _ in variants])[runtime_index[key]]
                    row['guard_pose_provenance'] = provenance
                    row['fallbacks'] += [dict(action=9, direction=direction, reason=reason)
                        for direction, reason in enumerate(provenance)
                        if not reason.startswith(('source action 9', 'source static guard: zero-duration single frame'))]
            playback_actions = set(bank['actions']) | set(supplemental)
            archival_metadata={(clip['action'],clip['direction']):dict(clip,complete=not clip.get('unavailable')) for clip in metadata}
            extra_key=extra_archive.get('aliases',{}).get(key,key)
            for clip in extra_archive_forms.get(extra_key,{}).get('clips',[]):
                archival_metadata[clip['action'],clip['direction']]=dict(clip,archive=str(extra_archive_path.relative_to(ROOT)))
            row['source_actions_without_shared_runtime_pose'] = [dict(action=action,
                name=ACTION_NAMES.get(action, f'action_{action}'), directions=spec['directions'],
                prepared_directions=[direction for direction in spec['directions'] if archival_metadata.get((action,direction),{}).get('complete',False)],
                archive_gaps=[dict(direction=direction,
                    reason=archival_metadata.get((action,direction),{}).get('unavailable','Partial packed source clip or missing metadata'),
                    missing_frames=[slot for slot in archival_metadata.get((action,direction),{}).get('source_frame_slots',[])if slot.get('packed_frame')is None])
                    for direction in spec['directions'] if not archival_metadata.get((action,direction),{}).get('complete',False)],
                standalone_archive=sorted({archival_metadata.get((action,direction),{}).get('archive')for direction in spec['directions']
                    if archival_metadata.get((action,direction),{}).get('archive')}),
                semantics='Numeric slot is verified. Before run/After run/Throw and emote names are inspector labels, not independently established original client triggers.',
                binding_data_gap='Original client phase triggers and authenticated pet action/skill-to-slot, projectile and effect contracts have not been established. No guessed Goemon transition or throw behavior is bound.',
                reason='Outside the eight shared native poses; prepared_directions records packed archive availability separately from missing artwork or runtime binding.')
                for action_, spec in row.get('source_actions', {}).items()
                if (action := int(action_)) not in playback_actions and spec['directions']]
            row['gaps'] += [dict(kind='runtime_action', **gap) for gap in row['source_actions_without_shared_runtime_pose'] if gap['action'] in (6, 9)]
            row['fallbacks'] += [dict(action=clip['action'], direction=clip['direction'], reason=clip.get('fallback', clip.get('unavailable')))
                for clip in metadata if clip.get('fallback') or clip.get('unavailable')]
            for gap in row['gaps']:
                if gap.get('kind') == 'source_action' and gap.get('action') == 8:
                    row['fallbacks'] += [dict(action=8, direction=direction,
                        reason='Source hurt action is absent or empty; the shared native hit flash uses this form\'s idle artwork.')
                        for direction in gap['missing_directions']]
            if profile.get('run_action', 3) != 3:
                row['fallbacks'].append(dict(action=3, source_action=profile['run_action'],
                    reason='The shared run state uses this form\'s authored walking loop; the source sprint is not a usable movement loop.'))
            for state in row['runtime_missing_actions']:
                row['fallbacks'].append(dict(**state, reason='Empty prepared action; shared native presentation may use idle. Requires explicit runtime review.'))
            for substitute in hound_substitutions:
                if substitute['id'] == ident:
                    row['fallbacks'].append(dict(kind='damaged_source_frame_substitution', **substitute))
            row['gaps'].append(dict(kind='verification', pending=[check for check in REQUIRED_CHECKS if not ledger.get(key, {}).get(check)]))
            playback_gap = any(gap.get('kind') == 'runtime_action' for gap in row['gaps'])
            if all(ledger.get(key, {}).get(check) for check in REQUIRED_CHECKS) and not row['blockers'] and not row['runtime_missing_actions'] and not playback_gap and not row['source_art_gap_proofs'] and not missing_assets:
                row['status'] = 'complete'
        for name, clip in source_rows.get(key, {}).get('clips', {}).items():
            if clip.get('fallbackReason'):
                row['fallbacks'].append(dict(legacy_source_preview=name, action=clip.get('requestedAction'), reason=clip['fallbackReason']))
        actor_data = inputs['pet_data']['actors'].get(str(ident), {})
        row['pet_data'] = {field: actor_data[field] for field in ('identity', 'default', 'candidates', 'classicBirthSkills') if field in actor_data}
        row['skill_data'] = dict(identity_status='ambiguous' if len(actor_data.get('candidates', [])) > 1 else actor_data.get('identity', 'unresolved'),
            selected_species=actor_data.get('default', ''), profiles=[])
        row['skill_data']['supplementary_pet_detail_profiles']=[dict(name=fact['name'],source=fact['reference'],
            pet_number=fact['fields'].get('编号'),skill_slots=fact['fields'].get('技能栏'),
            innate_skill_text=fact['fields'].get('其他'),original_acquisition=fact['fields'].get('一级获得方式'),
            note='Archived pet detail identity/acquisition/skill text. Exact original server effects and real-time equivalence are not established.')
            for form in supplementary_forms if form['key']==key for fact in form['pet_detail_confirmations']]
        row['skill_data']['independently_named_guide_profiles']=[dict(pet_profile=form['pet_profile'],
            source_proof=form['source_proof'],numeric_pet_number=None,note=form['behavior_gap'])
            for form in named_forms if form['key']==key]
        row['skill_data']['original_noncombat_pet_contract']=dict(explicit_noncombat=profile.get('original_noncombat_pet',False)or '无法战斗'in profile.get('pet_profile',{}).get('fields',{}).get('其他',''),
            original_text=profile.get('pet_profile',{}).get('fields',{}).get('其他',''),
            note='Original mail/walk pets remain pets. Any Goemon combat pose/skill reuse is an explicit adaptation when source combat actions are absent.')
        for species in actor_data.get('candidates', []):
            original_profile = inputs['pet_data']['profiles'].get(species, {})
            skills = {field: original_profile[field] for field in ('source', 'referenceVersion', 'birthSkills', 'birthSkillSource',
                'birthSkillActions', 'unsupportedBirthSkills', 'specialSkills', 'notes', 'warning') if field in original_profile}
            skills['species'] = species
            skills['reusable_goemon_candidates'] = {action: REUSABLE_BIRTH_ACTIONS[action]
                for action in original_profile.get('birthSkillActions', []) if action in REUSABLE_BIRTH_ACTIONS}
            skills['birth_actions_without_existing_equipment_route'] = [action for action in original_profile.get('birthSkillActions', []) if action not in REUSABLE_BIRTH_ACTIONS]
            row['skill_data']['profiles'].append(skills)
        classic_rows = [reference for reference in inputs['classic_skill_facts']['actors'] if reference['spriteId'] == ident]
        row['skill_data']['classic_reference'] = dict(source=inputs['classic_skill_facts']['source'],
            note='Separate CGMSV/community server reference; not authenticated BlueCG server behavior.',
            species=classic_rows, techniques={str(tech): inputs['classic_skill_facts']['techs'].get(str(tech), {})
                for reference in classic_rows for tech in reference['techIds']}) if classic_rows else {}
        row['skill_data']['runtime_gap'] = 'Existing pet skills are equipped Goemon techniques. Original innate ownership, original turn-based behavior, skill levels, special-skill effects and audio have not been established as identical by this audit.'
        observed=ledger.get(key,{})
        lifecycle_checks=('acquisition_equipment','summon_recall','movement','repeated_use')
        lifecycle=all(observed.get(check)for check in lifecycle_checks)
        native_combat=bool(observed.get('attack_contacts')and observed.get('native_cast_clock'))
        row['playability']=dict(
            status='playable_verified'if existing and native_combat and (lifecycle or runtime_index[key]<617)and not missing_assets else 'needs_gameplay_verification'if existing else 'unavailable',
            saved_controls_lifecycle_verified=lifecycle,native_normal_damage_verified=bool(observed.get('attack_contacts')),
            all_direction_prepared_cast_clock_verified=bool(observed.get('native_cast_clock')),
            all_direction_original_source_cast_release_clock_verified=bool(observed.get('native_cast_clock'))and all(reason.startswith('source action 6 and source release marker')for reason in row.get('cast_release_provenance',[]))and len(row.get('cast_release_provenance',[]))==8,
            actual_shared_skill_effects_both_modes_verified=bool(observed.get('shared_skill_runtime')),
            beast_master_both_modes_verified=bool(observed.get('beast_master_commands')),
            existing_preserved_pipeline=bool(existing and runtime_index[key]<617),
            evidence=observed.get('evidence',{}),
            scope='All newly imported forms require saved equipment, P summon/recall, following and repeat-use evidence. Existing forms retain their working shared pipeline; source-clock and actual ordinary damage are checked per form. Actual shared effects and BeastMaster integration are representative checks, recorded only on forms exercised in both modes.')
        row['source_fidelity']=dict(
            artwork='partial_with_labeled_fallbacks'if row['fallbacks']or row['source_art_gap_proofs']or row.get('declared_archival_gaps')else 'prepared_original_available',
            published_reference_art_version=profile.get('reference_fidelity','no separate version claim'),
            original_innate_behavior='unverified',world_scale='provisional',
            note='Playable verification does not establish missing original server skill behavior, source-size accuracy or visual approval. Exact artwork/action/audio gaps and every fallback remain listed separately.')
        origin_exclusion=origin_forms.get(key,origin_forms.get(profile.get('base_form'),{}))
        if existing and bool(existing.get('user_excluded',False))or origin_exclusion:
            row['status']='user_excluded'
            row['playability']['status']='user_excluded'
            retained=existing or {}
            row['user_exclusion']=dict(origin_franchise=retained.get('origin_franchise',origin_exclusion.get('origin_franchise')),
                reason=retained.get('exclusion_reason',origin_exclusion.get('reason')),evidence=retained.get('exclusion_evidence',retained.get('origin_evidence',origin_exclusion.get('evidence',[]))),
                note='User excluded verified Stone Age content from picker/acquisition. Original assets, stable keys, stored user data and internal source preservation remain retained.')
        rows.append(row)
    row_keys = {row['key'] for row in rows}
    catalog_records = []
    for entry in inputs['source_catalog']['entries']:
        classification = classify(entry['id'], entry['key'], album, evidence, playable, inputs['roles'], aliases)
        if entry['key'] in source_rows and entry['id'] in album:
            classification = 'confirmed_pet'
        catalog_records.append(dict(id=entry['id'], key=entry['key'], classification=classification,
                                    audited_form=entry['key'] in row_keys, actions=entry['actions']))
    id_keys = defaultdict(list)
    for entry in variants:
        id_keys[entry['id']].append(entry['key'])
    summary = dict(date=str(date.today()), source=str(source.resolve()),
        source_catalog_records=len(catalog_records), source_selected_candidates=len(roster),
        confirmed_forms=sum(row['classification'] == 'confirmed_pet' for row in rows),
        audited_forms=len(rows), playable_forms=len(variants),
        classifications=dict(Counter(row['classification'] for row in rows)),
        statuses=dict(Counter(row['status'] for row in rows)),
        confirmed_statuses=dict(Counter(row['status'] for row in rows if row['classification'] == 'confirmed_pet')),
        playability_statuses=dict(Counter(row['playability']['status']for row in rows)),
        playable_with_full_saved_controls=sum(row['playability']['saved_controls_lifecycle_verified']for row in rows),
        source_record_classifications=dict(Counter(row['classification'] for row in catalog_records)),
        duplicate_stable_keys=[], numeric_id_collisions={str(ident): keys for ident, keys in id_keys.items() if len(keys) > 1},
        missing_runtime_assets=missing_assets,
        notes=['Stable identity is the source key. Numeric IDs deliberately collide across archived source records.',
               'Source roster includes enemy/humanoid candidates; membership alone is not pet confirmation.',
               'Pet image/album proof does not establish world scale, real-time behavior or completeness.',
               'enemy_reference_only means enemy evidence without pet evidence, not proof that tameability is impossible.',
               'Archived source alternatives remain indexed separately and are not silently promoted to new distinct pets.',
               'The legacy source hospital preview can contain idle fallbacks; native original actions are audited independently.'],
        skill_coverage=dict(forms_with_species_profiles=sum(bool(row['skill_data']['profiles']) for row in rows),
            forms_with_ambiguous_species=sum(row['skill_data']['identity_status'] == 'ambiguous' for row in rows),
            forms_with_published_birth_skills=sum(any(profile.get('birthSkills') for profile in row['skill_data']['profiles']) for row in rows),
            forms_with_published_special_skills=sum(any(profile.get('specialSkills') for profile in row['skill_data']['profiles']) for row in rows),
            forms_with_unused_shared_cast_or_guard=sum(any(gap.get('kind') == 'runtime_action' for gap in row['gaps']) for row in rows),
            source_sound_ids_without_mapping=sorted({gap['sound_id'] for row in rows for gap in row.get('source_audio_gaps', [])})),
        input_hashes={name: dict(path=str(path.resolve()), sha256=hashlib.sha256(path.read_bytes()).hexdigest()) for name, path in paths.items()})
    if supplementary_path.exists():summary['input_hashes']['supplementary_reference_confirmations']=dict(path=str(supplementary_path.resolve()),sha256=hashlib.sha256(supplementary_path.read_bytes()).hexdigest())
    if named_path.exists():summary['input_hashes']['named_guide_confirmations']=dict(path=str(named_path.resolve()),sha256=hashlib.sha256(named_path.read_bytes()).hexdigest())
    if numbered_physical_path.exists():summary['input_hashes']['numbered_source_bindings']=dict(path=str(numbered_physical_path.resolve()),sha256=hashlib.sha256(numbered_physical_path.read_bytes()).hexdigest())
    if extra_archive_path.exists():summary['input_hashes']['extra_source_action_archive']=dict(path=str(extra_archive_path.resolve()),sha256=hashlib.sha256(extra_archive_path.read_bytes()).hexdigest())
    runtime_sources=['scripts/forest/pet_catalog.gd','scripts/forest/crowd/army_coordinator.gd',
        'scripts/forest/pet_skill_runtime.gd','scripts/forest/team_progression.gd','scripts/player.gd',
        'scripts/forest/pet_skill_caster.gd','scripts/qigong_combat.gd',
        'scripts/forest/crowd/hound_sprites.gd','scripts/forest/crowd/pet_dimensions.gd',
        'tools/crossgate_pet_origin_exclusions.json','tests/forest-shrine/bluecg_pet_recovery_test.gd',
        'tests/forest-shrine/bluecg_pet_origin_exclusions_test.gd','tools/crossgate_pet_source_streams.py',
        'tools/crossgate_pet_source_streams.json','tests/forest-shrine/bluecg_pet_cast_roster_test.gd',
        'tests/forest-shrine/bluecg_pet_roster_test.gd','tests/forest-shrine/bluecg_pet_combat_roster_test.gd']
    summary['runtime_source_hashes']={name:hashlib.sha256((ROOT/name).read_bytes()).hexdigest()
        for name in runtime_sources if (ROOT/name).exists()}
    archive_keys=set(json.loads(re.search(r'const ARCHIVE_ALIAS_KEYS=(\[[^\n]+\])',
        (ROOT/'scripts/forest/pet_catalog.gd').read_text()).group(1)))
    excluded_keys={variant['key']for variant in variants if variant.get('user_excluded',False)}
    summary['runtime_selection_scope']=dict(stored_forms=len(variants),user_excluded_companions=len(excluded_keys),
        archive_aliases=sum(variant['key']in archive_keys for variant in variants),
        listed_companions=sum(variant['key']not in archive_keys|excluded_keys for variant in variants),
        existing_enemy_appearances_retained=True)
    scale_reviews=[]
    for folder in ('Human Scale Review','New Form Scale Review'):
        for mode in ('explore','survival'):
            proof_path=out/folder/mode/'review.json'
            if proof_path.exists():
                proof=read(proof_path)
                scale_reviews.append(dict(path=str(proof_path.relative_to(out)),sha256=hashlib.sha256(proof_path.read_bytes()).hexdigest(),
                    checks=proof['checks'],failures=proof['failures'],catalog_matches=proof['catalog_count']==len(variants),
                    original_world_scale_verified=proof['source_world_scale_verified']))
    summary['initial_provisional_scale_reviews']=dict(receipts=scale_reviews,
        checks=sum(proof['checks']for proof in scale_reviews),failures=sum(proof['failures']for proof in scale_reviews),
        limitation='Cross-mode runtime body/world-scale consistency and visual fitting are separate from original BlueCG in-game size verification. All initial fits remain provisional.')
    elf_compilation=out/'Category Review/elf-complete-compilation.json'
    if elf_compilation.exists():
        elf=read(elf_compilation)
        summary['elf_palette_followup']={k:elf[k]for k in ('published_elf_numbers','uniquely_number_bound','ambiguous_numbered_variants','blocked_reference_bindings','listed_elf_forms','total_stored_selection_keys')}
        summary['elf_palette_followup']['proof']='Category Review/ELF-ROSTER.md'
    summary['numbered_reference_scope']=dict(pet_number_document.get('summary',{}))
    summary['numbered_reference_scope']['planning_snapshot_note']='current_forms and planned_forms_after_append describe the frozen numbered-only plan. Live stored/listed counts are runtime_selection_scope; independently named card-unknown pets are additional.'
    cast_proof_path=out/'final-2532-published-raw-original-cast-marker-audit.json'
    if cast_proof_path.exists():
        cast_proof=read(cast_proof_path)
        bank_path=ROOT/'assets/characters/crossgate/guard_pets/motions.json'
        summary['raw_original_cast_marker_proof']=dict(path=cast_proof_path.name,
            sha256=hashlib.sha256(cast_proof_path.read_bytes()).hexdigest(),
            matches_current_bank=cast_proof['bank_sha256']==hashlib.sha256(bank_path.read_bytes()).hexdigest(),
            source_direction_rows=cast_proof['raw_source_cast_direction_rows_checked'],
            mismatches=cast_proof['mismatch_direction_rows'],source_action_absent=cast_proof['source_action6_absent'])
    out.mkdir(parents=True, exist_ok=True)
    summary['confirmation_scope'] = reference_scope(source, inputs, album, evidence, source_rows, cg, out)
    (out / 'roster.json').write_text(json.dumps(dict(summary=summary, forms=rows), ensure_ascii=False, indent=2) + '\n')
    (out / 'source-records.json').write_text(json.dumps(dict(summary=summary['source_record_classifications'], records=catalog_records), ensure_ascii=False, indent=2) + '\n')
    missing = [row for row in rows if row['classification'] == 'confirmed_pet' and row['runtime_index'] is None and row['status']!='user_excluded']
    (out / 'confirmed-missing.json').write_text(json.dumps(dict(total=len(missing), pets=missing), ensure_ascii=False, indent=2) + '\n')
    lines = ['# Blue Cross Gate pet recovery checklist', '',
        f"Source candidates: {len(roster)}. Original source records indexed: {len(catalog_records)}. Stored runtime source keys: {len(variants)}.", '',
        f"Confirmed local pet forms: {summary['confirmed_forms']}; {summary['confirmed_statuses'].get('partial', 0) + summary['confirmed_statuses'].get('complete', 0)} are present, {summary['confirmed_statuses'].get('user_excluded', 0)} are retained as user-excluded companions, and {summary['confirmed_statuses'].get('blocked', 0)} are blocked. Other withheld records are separated by classification in the JSON roster.", '',
        'A menu entry or a prepared sprite does not count as complete. Playability and original-source fidelity are separate: `playability.status` records actual lifecycle/native combat evidence; the conservative `status` remains partial while exact source behavior, assets or size are unresolved. All world sizes remain provisional unless evidence is attached separately.', '',
        '| Status | Forms |', '| --- | ---: |']
    lines += [f'| {status} | {count} |' for status, count in summary['statuses'].items()]
    selection=summary['runtime_selection_scope']
    lines += ['', f"Live selection: {selection['stored_forms']} stored forms, {selection['listed_companions']} listed companions, {selection['user_excluded_companions']} user-excluded Stone Age companions, and {selection['archive_aliases']} hidden legacy archive aliases. Existing enemy appearances are retained. The numbered-only planning snapshot is separate from these live counts."]
    numbered=summary['numbered_reference_scope']
    lines += ['', f"Published numbered identities: {numbered.get('published_pet_numbers',0)}; exact per-number statuses and specific matching gaps are retained in `pet-number-variant-manifest.json`. Independently named card-unknown pets are additional and have no invented numeric card ID."]
    numbered_status=numbered.get('statuses',{})
    lines += ['', f"Numbered reference coverage: {numbered_status.get('confirmed_unambiguous_art',0)} mapped identities; {numbered_status.get('blocked_source_art_mapping',0)} require a proven reference-to-client-art binding, {numbered_status.get('blocked_multi_art_identity',0)} have unresolved multiple-art identity evidence, and {numbered_status.get('blocked_pet_number_conflict',0)} have conflicting published card numbers. These reference blockers are additional to the local-form table; they do not imply the source image bytes are absent. See `pet-number-blockers.json` for exact URLs, hashes, candidates and reasons."]
    if elf_compilation.exists():
        lines += ['', '## Current 精靈族 follow-up', '',
            'The unified race filter now includes94 Elf forms. All148 attached numbered Elf references are compiled:92 unique numbered runtime bindings, one ambiguous Lucario card represented by two playable source forms, and55 unresolved reference-to-client model bindings. Those55 are explicit blockers, not a claim that the client bytes are absent. See [the complete Elf checklist](<Category Review/ELF-ROSTER.md>) and its per-number source URLs/hashes.', '',
            'The new batch adds25 physical source forms and3 shared numbered identities. The original pets now join the same race filters; 灰熊厲害 and 贊助 remain additional filters. Legacy gameplay families, passives, growth, saved IDs and existing sizes stay intact. World sizes remain provisional. The earlier strict exact-RGBA numbered plan above excludes this later palette-aware follow-up; do not treat it as current combined reference coverage.']
    lines += ['', '## Playability verification', '',
        f"{summary['playability_statuses'].get('playable_verified',0)} forms are playable-verified; {summary['playable_with_full_saved_controls']} have full saved equipment/P/movement/repeat-use receipts. Existing working forms retain their pipeline with per-form native ordinary-damage and all-direction source-cast-clock checks. The three representative sizes have actual shared ice/effects and BeastMaster checks in both modes; those representative checks are not claimed for every form.", '',
        'Source fidelity remains separate. Exact damaged or absent source frames/actions/audio, prepared fallbacks, unresolved original innate server skills and provisional scale are recorded per form; a partial fidelity label is not an unknown playability result.']
    lines += ['', 'Core gameplay binds numeric source poses0/1/3/5/6/8/9/10 to Goemon idle/walk/run/attack/equipped cast/hurt/guard/defeat, with labeled substitutions. Other source poses are listed per form with separate packed-archive coverage and original-trigger gaps. Inspector names such as Before run, After run and Throw do not establish their original trigger or projectile/skill contract; runtime playback of these extra poses is not claimed.']
    lines += ['', 'Actual gameplay review: [provisional small/medium/large pets](<Gameplay/Review Legends/provisional-small-medium-large.png>) and [source-picture gaps and mail-pet adaptations](<Gameplay/Review Legends/source-gaps-and-mail-adaptations.png>). Captions accompany unchanged raw gameplay captures. `final-verification-summary.json` pins final test receipts and retains failed historical checkpoints separately.']
    fit_review=summary['initial_provisional_scale_reviews']
    lines += ['', f"The new-form body/fit reviews passed {fit_review['checks']} checks with {fit_review['failures']} failures across Explore and Survival. They verify runtime consistency and provisional fitting; they do not establish the pets' original in-game world sizes."]
    lines += ['', '## Confirmed missing or blocked', '', '| ID | Source key | Name / aliases | Status | Blocker |', '| --- | --- | --- | --- | --- |']
    lines += [f"| {row['id']} | {row['key']} | {', '.join(row['names']) or row['name']} | {row['status']} | {'; '.join(row['blockers'])} |" for row in missing]
    scope = summary['confirmation_scope']
    lines += ['', '## Confirmation scope and unmapped reference names', '',
        f"The complete raw-key/ID cross-join finds {scope['associated_raw_records']} records associated with confirmed pet IDs, including {scope['associated_records_outside_selected_roster']} alternate records outside the selected hospital roster. It records {len(scope['confirmed_ids_without_selected_candidate'])} confirmed IDs and {len(scope['exact_image_confirmed_keys_outside_selected_roster'])} exact image keys absent from that roster. All {scope['partial_associated_raw_records']} records with partial required-action headers are listed explicitly in `raw-pet-id-crossjoin.json`.", '',
        f"`reference-species-appendix.json` accounts for {scope['reference_names']} reference names. {scope['reference_only_unmapped_names']} have no proven local source-key mapping. They may be aliases, another edition or unmapped local artwork; this does not establish missing source bytes.", '',
        scope['limitation'], '',
        'The JSON roster records source proof, all original directional actions, exact attack markers, current action gaps and labeled fallbacks. `source-records.json` separately accounts for enemy references, unconfirmed creatures and alternate archives. `verification.json` may record the eight end-to-end checks named by `REQUIRED_CHECKS` in the audit script; no inferred visual approval is written by the audit.', '']
    (out / 'checklist.md').write_text('\n'.join(lines))
    print(json.dumps({k: summary[k] for k in ('source_catalog_records', 'audited_forms', 'confirmed_forms', 'playable_forms', 'statuses', 'confirmed_statuses', 'missing_runtime_assets')}, ensure_ascii=False))


def self_test():
    evidence = image_evidence([dict(image='pet.gif', names=['Pet'], matches=[dict(spriteId=7, key='original:3', clip=2, frame=0, mirrored=False)])])
    roles = dict(bosses=[7, 8], pets=[7, 9])
    assert classify(7, 'original:3', {}, evidence, {}, roles, {}) == 'confirmed_pet'
    assert classify(7, 'original:4', {}, evidence, {}, roles, {}) == 'enemy_reference_only'
    assert classify(8, 'original:5', {}, evidence, {}, roles, {}) == 'enemy_reference_only'
    assert classify(9, 'original:6', {}, evidence, {}, roles, {}) == 'alternative_source_record'
    assert classify(7, 'original:7', {}, evidence, {'original:7': {}}, roles, {'original:7': 'original:3'}) == 'archive_alias'
    assert (7, 'original:4') not in evidence
    print('BlueCG pet evidence identity self-check passed')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=ROOT.parent / 'Magic Power')
    parser.add_argument('--out', type=Path, default=DEFAULT_OUT)
    parser.add_argument('--self-test', action='store_true')
    args = parser.parse_args()
    if args.self_test:
        self_test()
    else:
        audit(args.source, args.out)
