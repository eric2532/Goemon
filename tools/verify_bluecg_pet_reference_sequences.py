"""Verify every cached GIF frame against bounded complete native actor-frame pools."""
import argparse
import hashlib
import json
import sys
from functools import lru_cache
from io import BytesIO
from pathlib import Path

from PIL import Image, ImageOps, ImageSequence

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT.parent / 'Magic Power'
OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
sys.path.insert(0, str(SOURCE / 'tools'))
import cg_assets as cg
from recover_pet_stat_matches import pixel_hash

CACHES = [SOURCE / 'research/pet-stats-expansion-20261030/reference-cache',
          SOURCE / 'research/pet-stats-remaining-20261030/reference-cache',
          Path('/tmp/bluecg-profile-cache'), Path('/tmp/bluecg-pose-reference-cache'), Path('/tmp/ibluecg-cache')]


def cached_reference(url, expected):
    filename = hashlib.sha256(url.encode()).hexdigest()
    rejected = []
    for folder in CACHES:
        path = folder / filename
        if path.exists():
            raw = path.read_bytes()
            digest = hashlib.sha256(raw).hexdigest()
            if digest == expected:
                return raw, str(path), rejected
            rejected.append({'path': str(path), 'sha256': digest})
    raise ValueError('No cached GIF bytes match pinned SHA256: ' + url + '; ' + json.dumps(rejected))


@lru_cache(maxsize=16)
def actor_pool(key):
    ident, _, clips = cg.actor(key)
    signatures = set(); seen = set(); failures = []; decoded = 0
    for clip in clips:
        for index, frame in enumerate(clip['frames']):
            token = (clip['high'], clip['palette'], clip['flags'], frame[0])
            if token in seen:continue
            seen.add(token)
            try:
                art, _, _ = cg.frame_parts(key, clip['index'], index)
                signatures.add(pixel_hash(art)); signatures.add(pixel_hash(ImageOps.mirror(art)))
                decoded += 1
            except (ValueError, OSError, IndexError) as error:
                failures.append({'clip': clip['index'], 'action': clip['action'], 'direction': clip['direction'],
                                 'frame': index, 'graphic': frame[0], 'error': str(error)})
    signatures.discard(None)
    actor_hash = hashlib.sha256(json.dumps(clips, sort_keys=True, separators=(',', ':')).encode()).hexdigest()
    return ident, signatures, failures, decoded, actor_hash


def verify(rows):
    result = []
    for index, row in enumerate(rows):
        entry = {key: row[key] for key in ['image', 'image_sha256', 'names', 'pet_numbers'] if key in row}
        entry['source_keys'] = []
        try:
            raw, cache, rejected = cached_reference(row['image'], row['image_sha256'])
            with Image.open(BytesIO(raw)) as gif:
                ordered = [pixel_hash(frame) for frame in ImageSequence.Iterator(gif)]
            references = set(ordered) - {None}
            assert references, 'Reference contains no visible pixels'
            entry.update(reference_cache=cache, reference_raw_sha256_verified=True,
                         reference_frames=len(ordered), distinct_reference_frame_signatures=len(references),
                         rejected_cache_versions=rejected)
            for candidate in row['candidates']:
                key = candidate['key']
                ident, pool, failures, decoded, actor_hash = actor_pool(key)
                assert ident == candidate['id'], (key, ident, candidate['id'])
                entry['source_keys'].append({'key': key, 'id': ident,
                    'all_reference_frame_pixels_present': references <= pool,
                    'matched_reference_signatures': len(references & pool), 'reference_signatures': len(references),
                    'matching_reference_frames': sum(digest in pool for digest in ordered if digest is not None),
                    'source_unique_frames_decoded': decoded, 'source_decode_gaps': failures,
                    'native_actor_metadata_sha256': actor_hash})
        except (ValueError, OSError, AssertionError) as error:
            entry['error'] = str(error)
        result.append(entry)
        print(json.dumps({'reference': index + 1, 'total': len(rows), 'names': row.get('names', []),
                          'complete_source_keys': [item['key'] for item in entry['source_keys'] if item['all_reference_frame_pixels_present']],
                          'error': entry.get('error')}, ensure_ascii=False), flush=True)
    return result


def verify_actor_aliases(result):
    config = json.loads((ROOT / 'tools/crossgate_pet_families.json').read_text())
    profiles = {variant['key']: variant for family in config['families'] for variant in family['variants']}
    @lru_cache(maxsize=16)
    def stream(key):
        profile = profiles.get(key, {})
        motion = profile.get('motion_key', profile.get('source_key', key))
        ident, _, clips = cg.actor(motion)
        art_stream = []; cue_stream = []; gaps = []; checked = 0
        for clip in sorted(clips, key=lambda row: (row['action'], row['direction'])):
            frames = []; cues = []
            for number, frame in enumerate(clip['frames']):
                cues.append(frame[3])
                try:
                    image, x, y = cg.frame_parts(motion, clip['index'], number)
                    bounds = image.getbbox()
                    if bounds:
                        x += bounds[0]; y += bounds[1]; image = image.crop(bounds)
                        value = (pixel_hash(image), x, y)
                    else:value = ('transparent',)
                    frames.append(value); checked += 1
                except (ValueError, OSError, IndexError) as error:
                    gaps.append({'action': clip['action'], 'direction': clip['direction'], 'frame': number, 'error': str(error)})
                    frames.append(('decode gap',))
            art_stream.append((clip['action'], clip['direction'], clip['duration'], frames))
            cue_stream.append((clip['action'], clip['direction'], clip['duration'], cues))
        def digest(value):return hashlib.sha256(json.dumps(value, separators=(',', ':')).encode()).hexdigest()
        return {'key': key, 'resolved_motion_key': motion, 'motion_actor_id': ident,
                'full_original_art_motion_sha256': digest(art_stream), 'original_cue_sha256': digest(cue_stream),
                'logical_frames_checked': checked, 'source_decode_gaps': gaps}
    groups = []; differences = []
    for index, image in enumerate(result['images']):
        keys = [row['key'] for row in image['source_keys'] if row['all_reference_frame_pixels_present']]
        if len(keys) < 2:continue
        records = [stream(key) for key in keys]
        entry = {'image': image['image'], 'names': image.get('names', []), 'source_keys': records,
                 'original_cues_identical': len({row['original_cue_sha256'] for row in records}) == 1}
        if not any(row['source_decode_gaps'] for row in records) and len({row['full_original_art_motion_sha256'] for row in records}) == 1:
            entry['keys'] = keys; groups.append(entry)
        else:differences.append(entry)
        print('FULL_ACTOR_STREAM', index + 1, keys, 'alias' if entry in groups else 'different art/motion', flush=True)
    result['full_body_motion_alias_groups'] = groups
    result['full_body_motion_nonalias_groups'] = differences
    result['alias_proof_scope'] = 'Every original cropped visible RGBA frame, cropped source anchor, direction/action, duration and frame order, after declared current profile.motion_key/source_key selection. Event cue streams are hashed separately and are not discarded. No size inference.'
    result['profile_config_sha256'] = hashlib.sha256((ROOT / 'tools/crossgate_pet_families.json').read_bytes()).hexdigest()
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--input', type=Path, default=OUT / 'pet-number-ambiguous-reference-candidates.json')
    parser.add_argument('--output', type=Path, default=OUT / 'pet-number-reference-sequence-verification.json')
    parser.add_argument('--actor-aliases', action='store_true', help='Add full original actor-stream alias proof to the existing GIF result')
    args = parser.parse_args()
    if args.actor_aliases:
        result = verify_actor_aliases(json.loads(args.output.read_text()))
        args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n'); return
    raw = args.input.read_bytes(); data = json.loads(raw)
    result = {'input_sha256': hashlib.sha256(raw).hexdigest(),
              'scope': 'Every distinct cropped visible GIF RGBA frame is present in the full native actor frame pool, optionally mirrored. No GIF playback/native timing equivalence or original-world-scale claim.',
              'source_root': str(cg.SOURCE), 'actor_pool_cache_limit': 16,
              'images': verify(data['images'])}
    args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')


if __name__ == '__main__':
    main()
