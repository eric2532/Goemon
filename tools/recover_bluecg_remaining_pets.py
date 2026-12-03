"""Recover evidence-backed remaining pets through the existing lossless packer.

World sizes are provisional; old forms and original archives remain unchanged.
"""
import argparse
import hashlib
import json
import re
import shutil
import statistics
import sys
from concurrent.futures import ProcessPoolExecutor
from multiprocessing import get_context
from pathlib import Path

from PIL import ImageChops

from recover_crossgate_mantises import ROOT, declared_frame_fallback, declared_source_blank, recover
from crossgate_pet_action_fallbacks import effective_clips
from crossgate_pet_source_streams import apply_source_stream_extensions

REPORT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
CONFIG = ROOT / 'tools/crossgate_pet_families.json'
OUT = ROOT / 'assets/characters/crossgate/companions'
REQUIRED = (0, 3, 5, 8, 10, 1)


def init_scan(source, family_profiles, pixel_world, corrections):
    global scan_cg, scan_sounds, scan_families, scan_pixel_world
    sys.path.insert(0, str(source / 'tools'))
    import cg_assets as scan_cg
    import cg_sounds as scan_sounds
    apply_source_stream_extensions(scan_cg)
    for pack, rows in corrections.items():
        scan_cg.graphic_dimensions().setdefault(pack, {}).update(rows)
    scan_families, scan_pixel_world = family_profiles, pixel_world


def scan_row(row):
    try:
        return True, provisional_profile(row, scan_cg, scan_sounds, scan_families, scan_pixel_world)
    except (ValueError, OSError, AssertionError, KeyError) as error:
        return False, dict(id=row['id'], key=row['key'], name=row['name'], reason=str(error))


def pack_family(source, folder, rows, legacy_contacts=True):
    staged = REPORT / 'Staging' / folder
    profiles = {row['key']: dict(row, portrait_path=f'res://assets/characters/crossgate/companions/{folder}/portraits.png', portrait_cell=cell)
                for cell, row in enumerate(rows)}
    recover(source, [(row['id'], row['key']) for row in rows], staged, {row['id'] for row in rows if row['xl']}, profiles,
            legacy_contacts=legacy_contacts, cue_limit=20, indexed_source=True)
    shutil.copytree(staged, OUT / folder, dirs_exist_ok=True)


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    staged = path.with_suffix(path.suffix + '.tmp')
    staged.write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n')
    staged.replace(path)


def body_sample(image, x, y):
    # Remove padding/dark ground shadows; colorful effects remain a disclosed limit.
    red, green, blue, alpha = image.split()
    light = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    mask = ImageChops.multiply(alpha, light.point(lambda value: 255 if value > 48 else 0))
    box = mask.getbbox() or alpha.getbbox()
    if box is None:
        raise ValueError('No visible grounded idle body sample')
    return [x + box[0], y + box[1], x + box[2], y + box[3]]


def fit_original_anchor(profile, baseline, pixel_world):
    samples = profile['idle_body_samples']
    factor = pixel_world * profile['visual_scale']
    width = statistics.median(s['bounds'][2] - s['bounds'][0] for s in samples) * factor
    height = statistics.median(s['bounds'][3] - s['bounds'][1] for s in samples) * factor
    # Raise below-floor bright feet only; never lower a source hover pose onto the ground.
    source_bottom = statistics.median(s['bounds'][3] for s in samples)
    ground = baseline.get('ground_shift', 0) if baseline else max(0, round(source_bottom) - 10)
    low = max(0, (10 + ground - statistics.median(s['bounds'][3] for s in samples)) * factor)
    profile['ground_shift'] = ground
    profile['source_ground_shift'] = 0
    profile['ground_fit_status'] = 'provisional; original source origin retained in provenance'
    if ground >= 12 and 'large upward floor correction; review feet/effects in game' not in profile['scale_review_flags']:
        profile['scale_review_flags'].append('large upward floor correction; review feet/effects in game')
    profile['body'] = [-width * .4, low, -width * .3, width * .4, low + height, width * .3]


def annotate_source_data(profile, pet_data):
    actor = pet_data['actors'].get(str(profile['id']), {})
    candidates = [(name, pet_data['profiles'][name]) for name in actor.get('candidates', []) if name in pet_data['profiles']]
    if profile['category'].startswith('BlueCG · '):
        profile['source_group'] = profile['category'].removeprefix('BlueCG · ')
        races = {row.get('race') for _, row in candidates if row.get('race')}
        profile['category'] = next(iter(races)) if len(races) == 1 else 'Recovered pets'
    profile['source_pet_data'] = dict(file='godot/assets/exploration/pet-data.json',
        identity=actor.get('identity'), default=actor.get('default'),
        classicBirthSkills=actor.get('classicBirthSkills', []),
        profiles=[dict(name=name, race=row.get('race'), specialSkills=row.get('specialSkills', []), source=row.get('source')) for name, row in candidates])
    profile['behavior_basis'] = 'Existing native Goemon acquisition, equipped skill loadouts and commands; original turn-based server AI is not recovered client behavior.'
    if 'pet_number' in profile:
        profile['source_pet_data'].update(selected_pet_number=profile['pet_number'],archived_pet_profile=profile['pet_profile'])
        profile['behavior_basis'] += ' This selectable pet-number identity preserves its archived stats/innates as source facts; gameplay uses existing Goemon combat stats and shared equipped skills. Original server formulas and innate behavior are not implemented as source-identical.'


def provisional_profile(row, cg, cg_sounds, family_profiles, pixel_world):
    apply_source_stream_extensions(cg)
    source_key=row.get('source_key',row['key'])
    ident, _, clips = cg.actor(source_key)
    assert ident == row['id']
    declarations=row.get('action_fallbacks',{})
    idle_fallbacks=row.get('idle_direction_fallbacks',{})
    by_pose = effective_clips(clips,declarations,idle_fallbacks) if declarations or idle_fallbacks else {(clip['action'], clip['direction']): clip for clip in clips}
    missing_actions, archival_gaps, missing_audio = [], [], set()
    for action in REQUIRED:
        for direction in range(8):
            clip = by_pose.get((action, direction))
            if clip is None or not clip['frames']:
                if action != 8:
                    raise ValueError(f'Missing required action {action}, direction {direction}')
                missing_actions.append(action)
    for clip in clips:
        cg_sounds.clip_cues(clip, missing=missing_audio)
    # Validate every source graphic; a specifically declared intact-frame fallback retains its original timing.
    frame_fallbacks=[]
    for clip in cg.clip_metadata(source_key)['clips']:
        if not clip['available']:
            message = dict(action=clip['action'], direction=clip['direction'], errors=clip['errors'])
            native=by_pose[(clip['action'],clip['direction'])]
            declared=[f for f in row.get('frame_fallbacks',[]) if (f['action'],f['direction'])==(clip['action'],clip['direction'])]
            if declared or row.get('blank_graphics'):
                for i in range(len(native['frames'])):
                    try:cg.frame_parts(source_key,native['index'],i)
                    except ValueError as error:
                        if declared_source_blank(row,cg,source_key,native,i) is not None:continue
                        fallback=declared_frame_fallback(row,native,i,error,by_pose)
                        if fallback is None:raise
                        source_clip,source_frame,declaration=fallback
                        cg.frame_parts(source_key,source_clip['index'],source_frame)
                        frame_fallbacks.append(declaration)
                continue
            if clip['action'] in REQUIRED and not (clip['action'] == 8 and clip['frameCount'] == 0):
                raise ValueError(f"Source action {clip['action']}, direction {clip['direction']}: {'; '.join(clip['errors'])}")
            archival_gaps.append(message)
    samples = []
    for direction in (3, 4, 5):
        clip = by_pose[(0, direction)]
        for frame in sorted({0, len(clip['frames']) // 2, len(clip['frames']) - 1}):
            samples.append(dict(direction=direction, frame=frame,
                                bounds=body_sample(*cg.frame_parts(source_key, clip['index'], frame))))
    widths = [sample['bounds'][2] - sample['bounds'][0] for sample in samples]
    heights = [sample['bounds'][3] - sample['bounds'][1] for sample in samples]
    exact_base=family_profiles.get(source_key) if source_key!=row['key'] else None
    visual_scale, baseline = 1.0, exact_base or family_profiles.get(ident)
    if baseline:
        visual_scale = baseline['visual_scale'] / (2 if baseline['xl'] else 1)
        basis = f"Existing fitted source silhouette family: {baseline['key']}; provisional in-game size."
    else:
        basis = 'Existing hound source-pixel density (.0375 * HOUND_SCALE); not evidence of original world size.'
    width = statistics.median(widths) * pixel_world * visual_scale
    height = statistics.median(heights) * pixel_world * visual_scale
    label = row['names'][0] if '#' in row['name'] and row['names'] else row['name']
    category = row.get('category',baseline['category'] if baseline else 'BlueCG · ' + row['group'])
    gaps = []
    if missing_actions:
        gaps.append('Source hurt action 8 is absent/empty; shared hit flash uses idle art.')
    if missing_audio:
        gaps.append('No source sound-table sample for cues: ' + ', '.join(map(str, sorted(missing_audio))))
    if archival_gaps:
        gaps.append('Unavailable optional source clips listed in archival_gaps; no substituted frames.')
    for action,declaration in declarations.items():
        if any(c.get('fallback_provenance') for (a,_),c in by_pose.items() if a==int(action)):
            gaps.append(f"No original action {action}; labeled Goemon adaptation uses original action {declaration['source_action']}. {declaration['reason']}")
    for fallback in frame_fallbacks:
        gaps.append(f"Original action {fallback['action']} direction {fallback['direction']} frame {fallback['frame']} graphic {fallback['graphic']} is damaged; displays intact original action {fallback['source_action']} direction {fallback['source_direction']} frame {fallback['source_frame']}. Timing and cues stay original; substituted picture is labeled fallback.")
    for direction,declaration in idle_fallbacks.items():
        gaps.append(f"No original idle direction {direction}; labeled Goemon facing fallback reuses original idle direction {declaration['source_direction']} with its original drawings/clock/cues. {declaration['reason']}")
    profile = dict(id=ident, key=row['key'], label=label, category=category,
                effect=False, xl=False, visual_scale=visual_scale,
                body=[-width * .4, 0.0, -width * .3, width * .4, height, width * .3],
                missing_audio=sorted(missing_audio),
                missing_actions=sorted(set(missing_actions)), source_records=[source_key],
                source_confirmation=row['confirmation'], source_evidence=row['evidence'],
                source_gaps=gaps, archival_gaps=archival_gaps,
                scale_status='provisional', scale_basis=basis, idle_body_samples=samples,
                scale_review_flags=(["extreme provisional body height"] if height < .6 or height > 10 else [])
                + (["variable idle silhouette/effects; manual body fit needed"] if max(heights) > min(heights) * 1.35 else []))
    fit_original_anchor(profile, baseline, pixel_world)
    if exact_base:
        for field in ('body','visual_scale','xl','ground_shift'):
            if field in exact_base:profile[field]=exact_base[field].copy() if field=='body' else exact_base[field]
        profile['scale_basis']=f"Same original art form {source_key}; exact existing body, visual scale and prepared origin reused. Shares one adjustable world-scale value with that form."
    if row.get('graphic_dimensions'):
        profile['graphic_dimensions'] = row['graphic_dimensions']
    if row.get('frame_fallbacks'):
        profile['frame_fallbacks'] = row['frame_fallbacks']
    if row.get('blank_graphics'):
        profile['blank_graphics']=row['blank_graphics']
    if row.get('run_action') is not None:
        profile['run_action']=row['run_action']
        gaps.append('Source run action 3 contains an authored transparent blank; movement uses the same form\'s original walk action 1 loop (labeled run fallback).')
    for field in ('source_key','pet_number','pet_profile','action_fallbacks','idle_direction_fallbacks','original_noncombat_pet','source_missing_gameplay_actions','playability_status'):
        if field in row:profile[field]=row[field]
    if row.get('original_noncombat_pet'):
        profile['missing_actions']=sorted(set(profile['missing_actions'])|{int(action) for action in row['source_missing_gameplay_actions']})
        gaps.append('This original mail/walking pet explicitly cannot battle. Goemon combat is an adaptation using existing original drawings and shared controls/stats/skills; no original attack, cast, hurt, guard or defeat behavior is claimed.')
        gaps.append('No original cast action 6 or guard action 9; the existing shared attack-clock/pose and idle-guard fallbacks are explicitly labeled in prepared provenance.')
    if 'source_key' in row:profile['motion_key']=source_key
    return profile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('--queue', type=Path, default=REPORT / 'confirmed-missing-initial.json')
    parser.add_argument('--checkpoint',type=Path,default=REPORT/'recovery-preflight.json')
    parser.add_argument('--batch-size', type=int, default=24)
    parser.add_argument('--limit', type=int)
    parser.add_argument('--scan-only', action='store_true')
    parser.add_argument('--workers', type=int, default=2)
    parser.add_argument('--modern-contacts',action='store_true',help='Use proven source flags 10000..19999 as impacts, with 20000+ sound-only.')
    args = parser.parse_args()
    assert 0 < args.batch_size <= 48
    assert 0 < args.workers <= 4
    sys.path.insert(0, str(args.source / 'tools'))
    import cg_assets as cg
    import cg_sounds
    apply_source_stream_extensions(cg)
    config = json.loads(CONFIG.read_text())
    queue = json.loads(args.queue.read_text())['pets']
    assert len({row['key'] for row in queue}) == len(queue)
    known = {v['key']: v for family in config['families'] for v in family['variants']}
    correction_path = REPORT / 'source-dimension-corrections.json'
    repairs = json.loads(correction_path.read_text())['forms'] if correction_path.exists() else {}
    for row in queue:
        if row['key'] in repairs:
            row['graphic_dimensions'] = repairs[row['key']]
            for pack, corrections in repairs[row['key']].items():
                cg.graphic_dimensions().setdefault(pack, {}).update(corrections)
    old_profiles = {v['key']: v for family in config['families'] if not family['folder'].startswith('bluecg_remaining_') for v in family['variants']}
    for profile in known.values():
        for pack, corrections in profile.get('graphic_dimensions', {}).items():
            cg.graphic_dimensions().setdefault(pack, {}).update(corrections)
    family_profiles = {}
    skins = json.loads((args.source / 'godot/assets/exploration/skins.json').read_text())['skins']
    appearances = {skin['id']: [member['id'] for member in skin['members']] for skin in skins}
    for family in json.loads((args.source / 'data/crossgate/character-families.json').read_text())['families']:
        members = {member for appearance in family['appearances'] for member in appearances.get(appearance, [])}
        baseline = next((profile for profile in old_profiles.values() if profile['id'] in members), None)
        if baseline:
            family_profiles.update({member: baseline for member in members})
    bank=ROOT/'assets/characters/crossgate/guard_pets/motions.json'
    if bank.exists():
        family_profiles.update({profile['key']:profile for profile in json.loads(bank.read_text())['variants']
                                if 'body' in profile and 'visual_scale' in profile})
    kaz = float(re.search(r'const GOEMON_HEIGHT=([\d.]+)', (ROOT / 'scripts/character_proportions.gd').read_text())[1])
    pixel_world = 1.4 * kaz / 78
    pet_data = json.loads((args.source / 'godot/assets/exploration/pet-data.json').read_text())
    scan_path = args.checkpoint
    scan = json.loads(scan_path.read_text()) if scan_path.exists() else dict(queue_sha256=hashlib.sha256(args.queue.read_bytes()).hexdigest(), ready=[], blocked=[])
    assert scan['queue_sha256'] == hashlib.sha256(args.queue.read_bytes()).hexdigest()
    scan['blocked'] = [row for row in scan['blocked'] if row['key'] not in repairs]
    for profile in scan['ready']:
        exact_base=family_profiles.get(profile.get('source_key')) if profile.get('source_key')!=profile['key'] else None
        if exact_base:
            for field in ('body','visual_scale','xl','ground_shift'):
                if field in exact_base:profile[field]=exact_base[field].copy() if field=='body' else exact_base[field]
        else:fit_original_anchor(profile, family_profiles.get(profile['id']), pixel_world)
    done = {v['key'] for v in scan['ready']} | {v['key'] for v in scan['blocked']}
    todo = [row for row in queue[:args.limit] if row['key'] not in done]
    with ProcessPoolExecutor(max_workers=args.workers, mp_context=get_context('fork'),
                            initializer=init_scan, initargs=(args.source, family_profiles, pixel_world, cg.graphic_dimensions())) as workers:
        for ready, profile in workers.map(scan_row, todo):
            scan['ready' if ready else 'blocked'].append(profile)
            print('READY' if ready else 'BLOCKED', len(scan['ready']), profile['id'], profile['key'], profile.get('reason', ''), flush=True)
            write_json(scan_path, scan)
    if args.scan_only:
        return
    for profile in scan['ready']:
        annotate_source_data(profile, pet_data)
    write_json(scan_path, scan)
    pending = [profile for profile in scan['ready'] if profile['key'] not in known]
    next_batch = 1 + sum(family['folder'].startswith('bluecg_remaining_') for family in config['families'])
    batches = [(f'bluecg_remaining_{next_batch + number:03d}', pending[start:start + args.batch_size])
               for number, start in enumerate(range(0, len(pending), args.batch_size))]
    with ProcessPoolExecutor(max_workers=args.workers, mp_context=get_context('fork')) as workers:
        jobs = [(folder, rows, workers.submit(pack_family, args.source, folder, rows, not args.modern_contacts)) for folder, rows in batches]
        for folder, rows, job in jobs:
            job.result()
            # Publish only a fully decoded family, retaining all earlier source-key slots.
            config['families'].append(dict(name='Remaining BlueCG pets', folder=folder, variants=rows,
                                           legacy_contacts=not args.modern_contacts, cue_limit=20, indexed_source=True))
            recovered_keys={row['key'] for row in rows}
            config['unresolved']=[row for row in config['unresolved'] if row.get('key') not in recovered_keys]
            write_json(CONFIG, config)
            print('PUBLISHED', folder, len(rows), flush=True)
    # Metadata-only refresh also makes a resumed run retain matching guide data and useful race filters.
    for family in config['families']:
        if not family['folder'].startswith('bluecg_remaining_'):
            continue
        path = OUT / family['folder'] / 'motions.json'
        data = json.loads(path.read_text())
        by_key = {variant['key']: variant for variant in data['variants']}
        for profile in family['variants']:
            annotate_source_data(profile, pet_data)
            for field in ('category', 'source_group', 'source_pet_data', 'behavior_basis'):
                if field in profile:
                    by_key[profile['key']][field] = profile[field]
        write_json(path, data)
    write_json(CONFIG, config)
    summary=REPORT/'recovery-summary.json' if args.checkpoint==REPORT/'recovery-preflight.json' else args.checkpoint.with_name(args.checkpoint.stem+'-summary.json')
    write_json(summary, dict(ready=len(scan['ready']), blocked=scan['blocked'],
               appended=sum(len(f['variants']) for f in config['families'] if f['folder'].startswith('bluecg_remaining_')),
               note='Scale provisional; existing native pet lifecycle/Goemon combat rules. Source files do not establish original server skills, acquisition or scale.'))


if __name__ == '__main__':
    main()
