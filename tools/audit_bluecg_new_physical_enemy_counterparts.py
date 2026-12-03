"""Prove raw new-form/current-enemy motion, ignoring RGB under zero alpha only."""
from functools import lru_cache
import argparse
import hashlib
import json
from pathlib import Path
import struct
import sys
from audit_bluecg_pet_enemy_bases import bank, sample, ROOT

OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
sys.path.insert(0, str(ROOT.parent / 'Magic Power/tools'))
import cg_assets as cg
from crossgate_pet_source_streams import apply_source_stream_extensions


@lru_cache(maxsize=64)
def clips(key):
    return {(row['action'], row['direction']): row for row in cg.actor(key)[2]}


@lru_cache(maxsize=8192)
def raw_frame(key, action, direction, frame):
    clip = clips(key)[action, direction]
    image, x, y = cg.frame_parts(key, clip['index'], frame)
    image.paste((0, 0, 0, 0), mask=image.getchannel('A').point(lambda alpha: 255 if alpha == 0 else 0))
    box = image.getbbox()
    assert box
    image = image.crop(box)
    digest = hashlib.sha256(struct.pack('<2I', *image.size) + image.tobytes()).hexdigest()
    return digest, (x + box[0], y + box[1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--declared', action='store_true', help='Audit the73 exact-declared-image forms instead of the numbered-source delta.')
    parser.add_argument('--keys', nargs='+', help='Audit an explicit bounded list of original source keys.')
    parser.add_argument('--output', help='Report basename under the existing Blue Cross Gate research directory.')
    args = parser.parse_args()
    extensions = apply_source_stream_extensions(cg)
    filename = 'declared-image-physical-source-preflight.json' if args.declared else 'numbered-new-physical-preflight.json'
    if args.keys:
        preflight = {key: {'id': cg.actor(key)[0]} for key in args.keys}
    else:
        preflight = json.loads((OUT / filename).read_text())['forms']
        if isinstance(preflight, list):
            preflight = {row['key']: row for row in preflight}
    old = json.loads((OUT / 'canonical-enemy-source-proof.json').read_text())
    names = sorted({key.split(':')[0] for key in old['forms']} - {'falan_frontier'})
    enemies = [(name, skin, row, sample(name, skin, 0, 4, 0))
               for name in names for skin, row in enumerate(bank(name)[0]['variants'])]
    results = []
    for key, profile in preflight.items():
        signature = raw_frame(key, 0, 4, 0)[0]
        same_id = []
        candidates = []
        for name, skin, row, first in enemies:
            if row['id'] == profile['id']:
                same_id.append(f'{name}:{skin}')
            if first[0] != signature:
                continue
            data, rows, _ = bank(name)
            checked = 0
            differences = []
            deltas = set()
            for action in [0, 3, 5, 8, 10, 1]:
                source_action = row.get('native_action_sources', {}).get(str(action), action)
                for direction in range(8):
                    clip = clips(key).get((source_action, direction))
                    timing = rows[(skin * len(data['actions']) + data['actions'].index(action)) * 8 + direction]
                    if clip is None or timing[1] != len(clip['frames']) or abs(timing[2] - clip['duration'] / 1000) > 1e-5:
                        differences.append([action, direction, 'count/duration'])
                        continue
                    for frame in range(int(timing[1])):
                        a = sample(name, skin, action, direction, 0, frame)
                        b = raw_frame(key, source_action, direction, frame)
                        if a[0] != b[0]:
                            differences.append([action, direction, frame])
                            continue
                        checked += 1
                        deltas.add(tuple(y - x for x, y in zip(a[1], b[1])))
            candidates.append(dict(enemy_form=f'{name}:{skin}', enemy_id=row['id'], exact_source_frames=checked,
                differences=differences, raw_origin_deltas=sorted(deltas),
                exact_source_motion=not differences and len(deltas) == 1, enemy_pixel_size=first[2]))
        results.append(dict(key=key, id=profile['id'], same_id_enemy_rows=same_id,
            same_idle_rgba_candidates=candidates, status='counterpart candidate' if candidates else 'no current enemy counterpart'))
    report = dict(scope='Read-only new raw art/layouts against17active banks/467forms. Alpha-zero RGB is normalized only in comparison; every visible source pixel, timing and anchor is preserved. Matching idle candidates get all normalized6-action directions/frames compared. Raw deltas precede any new prepared ground offset; no size or registry mutation.',
        comparison_contract='RGB under zero alpha is ignored only for comparison; all visible RGBA, timing and XY remain exact. The shared complete-source pixel_hash index already follows this rule.',
        guarded_offline_source_extensions=extensions,source_world_scale_verified=False, forms=results)
    output = 'declared-image-physical-enemy-counterparts.json' if args.declared else 'numbered-new-physical-enemy-counterparts.json'
    if args.output:
        assert Path(args.output).name == args.output
        output = args.output
    (OUT / output).write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps([row for row in results if row['same_idle_rgba_candidates']], ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
