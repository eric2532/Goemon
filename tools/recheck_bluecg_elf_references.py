"""Recheck 精靈族 references with exact silhouettes and bounded GIF palette loss.

This identifies candidates, not playable or source-identical GIF colours. Original
client pictures are never changed. Every reference frame must pass independently.
"""
from collections import defaultdict
import argparse
import hashlib
import json
import math
from pathlib import Path
import sys
from PIL import Image, ImageChops, ImageOps, ImageSequence

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT.parent / 'Magic Power'
OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Category Review'
sys.path.insert(0, str(SOURCE / 'tools'))
import cg_assets as cg
from crossgate_pet_source_streams import apply_source_stream_extensions
BODY_ONLY = False


def normalized(image):
    image = image.convert('RGBA')
    if BODY_ONLY:
        red, green, blue, alpha = image.split()
        colour = ImageChops.lighter(ImageChops.lighter(red, green), blue)
        image.putalpha(ImageChops.multiply(alpha, colour.point(lambda value: 255 if value > 16 else 0)))
    bounds = image.getchannel('A').getbbox()
    if bounds is None:
        return None
    image = image.crop(bounds)
    image.paste((0, 0, 0, 0), mask=image.getchannel('A').point(lambda a: 255 if a == 0 else 0))
    return image


def silhouette(image):
    return (image.size, hashlib.sha256(image.getchannel('A').tobytes()).hexdigest())


def colour_error(source, reference):
    if source.size != reference.size or source.getchannel('A').tobytes() != reference.getchannel('A').tobytes():
        return None
    difference = ImageChops.difference(source, reference)
    histograms = [channel.histogram() for channel in difference.split()[:3]]
    count = sum(source.getchannel('A').histogram()[1:]) * 3
    squared = sum(n * value * value for histogram in histograms for value, n in enumerate(histogram))
    absolute = sum(n * value for histogram in histograms for value, n in enumerate(histogram))
    return dict(max_rgb_channel_error=max(high for _, high in difference.getextrema()[:3]),
                rgb_rms_error=math.sqrt(squared / count), mean_rgb_error=absolute / count)


def main():
    global BODY_ONLY
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--body-only-unresolved', action='store_true')
    parser.add_argument('--all-idle-frames', action='store_true')
    args = parser.parse_args()
    BODY_ONLY = args.body_only_unresolved
    OUT.mkdir(parents=True, exist_ok=True)
    apply_source_stream_extensions(cg)
    rows = json.loads((SOURCE / 'research/pet-stats-remaining-20261030/bwiki-rows.json').read_text())
    numbers = {row['fields']['编号']: row for row in rows if '精' in row.get('fields', {}).get('种族', '')}
    if BODY_ONLY:
        previous = json.loads((OUT / 'elf-palette-correspondence.json').read_text())
        covered = {number for row in previous['matches'] if row['full_reference_coverage'] for number in row['pet_numbers']}
        numbers = {number: row for number, row in numbers.items() if number not in covered}
    inventory = json.loads((OUT.parent / 'numbered-reference-cache-inventory.json').read_text())['images']
    references = []
    seen = set()
    cached_by_sha = {row['image_sha256']: row['cache'] for row in inventory if row.get('cache')}
    reference_cache_gaps = []
    alpha_index = defaultdict(list)
    for row in inventory:
        selected = sorted(set(row.get('pet_numbers', [])) & numbers.keys())
        if not selected or row['image_sha256'] in seen:
            continue
        cache = row.get('cache') or cached_by_sha.get(row['image_sha256'])
        if not cache:
            reference_cache_gaps.append(dict(url=row['url'], pet_numbers=selected))
            continue
        raw = Path(cache).read_bytes()
        assert hashlib.sha256(raw).hexdigest() == row['image_sha256']
        seen.add(row['image_sha256'])
        frames = []
        with Image.open(cache) as image:
            for frame in ImageSequence.Iterator(image):
                art = normalized(frame)
                if art is not None:
                    frames.append(art)
        index = len(references)
        references.append(dict(url=row['url'], image_sha256=row['image_sha256'],
            cache=cache, pet_numbers=selected, names=row['names'], frames=frames))
        for frame, art in enumerate(frames):
            alpha_index[silhouette(art)].append((index, frame))
    catalog = json.loads((SOURCE / 'data/crossgate/catalog.json').read_text())['entries']
    candidates = defaultdict(set)
    support = []
    errors = []
    for ordinal, entry in enumerate(catalog):
        key = entry['key']
        try:
            ident, _, clips = cg.actor(key)
            for clip in clips:
                if clip['action'] != 0 or not clip['frames']:
                    continue
                for source_frame in range(len(clip['frames'])) if args.all_idle_frames else (0,):
                    try:
                        art, _, _ = cg.frame_parts(key, clip['index'], source_frame)
                    except (ValueError, OSError, IndexError) as error:
                        errors.append(dict(key=key, clip=clip['index'], frame=source_frame, error=str(error)))
                        continue
                    art = normalized(art)
                    if art is None:
                        continue
                    for ref, frame in alpha_index.get(silhouette(art), []):
                        delta = colour_error(art, references[ref]['frames'][frame])
                        if delta is not None:
                            candidates[key].add(ref)
                            support.append(dict(key=key, id=ident, reference=ref, source_clip=clip['index'],
                                source_frame=source_frame, reference_frame=frame, **delta))
        except (ValueError, OSError, IndexError) as error:
            errors.append(dict(key=key, error=str(error)))
        if (ordinal + 1) % 1000 == 0:
            print('ELF_IDLE_SCAN', ordinal + 1, '/', len(catalog), 'candidate_keys', len(candidates), flush=True)
    matches = []
    for key, selected in candidates.items():
        ident, _, clips = cg.actor(key)
        source_index = defaultdict(list)
        frame_errors = []
        for clip in clips:
            for frame in range(len(clip['frames'])):
                try:
                    art, x, y = cg.frame_parts(key, clip['index'], frame)
                    art = normalized(art)
                    if art is not None:
                        source_index[silhouette(art)].append((clip['index'], frame, art))
                except (ValueError, OSError, IndexError) as error:
                    frame_errors.append(dict(clip=clip['index'], frame=frame, error=str(error)))
        for ref in sorted(selected):
            reference = references[ref]
            coverage = []
            for number, art in enumerate(reference['frames']):
                best = None
                for mirrored in (False, True):
                    target = normalized(ImageOps.mirror(art)) if mirrored else art
                    for clip, frame, original in source_index.get(silhouette(target), []):
                        delta = colour_error(original, target)
                        if delta is not None and (best is None or delta['rgb_rms_error'] < best['rgb_rms_error']):
                            best = dict(reference_frame=number, source_clip=clip, source_frame=frame,
                                mirrored=mirrored, **delta)
                coverage.append(best)
            matches.append(dict(key=key, id=ident, reference=ref,
                pet_numbers=reference['pet_numbers'], names=reference['names'],
                image_sha256=reference['image_sha256'], reference_url=reference['url'],
                full_reference_coverage=all(row is not None and row['rgb_rms_error'] <= 12 for row in coverage),
                coverage=coverage, source_decode_gaps=frame_errors))
        print('ELF_FULL_ACTOR', key, 'reference_candidates', len(selected), flush=True)
    report = dict(reference_numbers=len(numbers), reference_images=len(references),
        source_actor_records=len(catalog), candidate_actor_keys=len(candidates),
        method='Candidate search uses exact cropped alpha bytes, no scaling/warping. Every reference frame must have exact alpha and visible-pixel RGB RMS error at most12; maxima and means are recorded. This allows GIF palette/dither loss, not arbitrary body edits. Matches remain candidates until uniqueness/source-version review; neither exact RGBA equality nor original world-size verification is claimed.',
        body_only_comparison=BODY_ONLY, all_idle_frames_scanned=args.all_idle_frames,
        body_mask_note='Candidate-only comparison masks RGB<=16 on both sides to ignore dark ground-shadow differences; original source artwork is unchanged.' if BODY_ONLY else '',
        references=[{k: v for k, v in row.items() if k != 'frames'} for row in references],
        matches=matches, initial_support=support, source_idle_decode_errors=errors,
        reference_cache_gaps=reference_cache_gaps)
    name = 'elf-body-correspondence.json' if BODY_ONLY else 'elf-palette-correspondence.json'
    (OUT / name).write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print('ELF_RECHECK_DONE', 'full_matches', sum(row['full_reference_coverage'] for row in matches), flush=True)


if __name__ == '__main__':
    main()
