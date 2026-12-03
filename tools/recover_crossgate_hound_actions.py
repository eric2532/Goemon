"""Recover original hound casts/guards without rebuilding the approved hound bank."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import struct
import sys
import wave
from PIL import Image

from recover_crossgate_hounds import ACTORS, ROOT, TABLE_WIDTH, index_frame, write_atlas

OUT = ROOT / 'assets/characters/crossgate/hounds/source_actions'
STAGE = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Hound Source Actions'
ACTIONS = (6, 9)
PIXEL_SIZE = .0375


def recover(source, out=OUT):
    sys.path.insert(0, str(source / 'tools'))
    import cg_assets as cg
    import cg_sounds
    original_bank = json.loads((ROOT / 'assets/characters/crossgate/hounds/motions.json').read_text())
    assert [(variant['id'], variant['key']) for variant in original_bank['variants']] == list(ACTORS)
    unique, frames, palettes, rows, variants = {}, [], [], [], []
    source_sounds = {}
    for ident, key in ACTORS:
        original_id, _, clips = cg.actor(key)
        assert original_id == ident
        by_pose = {(clip['action'], clip['direction']): clip for clip in clips}
        metadata = []
        for clip in clips:
            missing = set()
            sounds = cg_sounds.clip_cues(clip, missing=missing)
            assert not missing, (ident, key, clip['action'], clip['direction'], missing)
            sounds += [dict(id=0, frame=number, flag=10000, atMs=number * clip['duration'] / len(clip['frames']), silent=True)
                       for number, frame in enumerate(clip['frames']) if frame[3] == 10000]
            sounds.sort(key=lambda cue: cue['atMs'])
            metadata.append(dict(action=clip['action'], direction=clip['direction'], source_index=clip['index'],
                                 duration_ms=clip['duration'], frames=len(clip['frames']), sounds=sounds))
            for cue in sounds:
                if not cue['id']:
                    continue
                assert str(cue['id']) in original_bank['sounds'], (key, cue['id'])
                source_sounds[str(cue['id'])] = original_bank['sounds'][str(cue['id'])]
        palette = {(0, 0, 0, 0): 0}
        cached = {}
        for action in ACTIONS:
            for direction in range(8):
                clip = by_pose.get((action, direction))
                if clip is None or not clip['frames']:
                    rows.append((len(frames), 0, 1, PIXEL_SIZE))
                    continue
                assert clip['duration'] > 0, (key, action, direction, 'missing original timing')
                start = len(frames)
                for number, frame in enumerate(clip['frames']):
                    token = (frame[:3], clip['palette'], clip['flags'], clip['high'])
                    if token not in cached:
                        # A damaged source action is not replaced by another drawing.
                        image, x, y = cg.frame_parts(key, clip['index'], number)
                        cached[token], palette = index_frame(image, x, y, palette, palettes, unique)
                    frames.append(cached[token])
                rows.append((start, len(clip['frames']), clip['duration'] / 1000, PIXEL_SIZE))
        palettes.append(list(palette))
        variants.append(dict(id=ident, key=key, clips=metadata))
        print('HOUND_ACTIONS', ident, key, flush=True)
    STAGE.mkdir(parents=True, exist_ok=True)
    pages = write_atlas(STAGE, unique, palettes, rows, frames, 2048, TABLE_WIDTH, grouped=True)
    for spec in source_sounds.values():
        path = ROOT / spec['goemon_file']
        assert path.is_file(), path
        with wave.open(str(path)) as stream:
            assert hashlib.sha256(stream.readframes(stream.getnframes())).hexdigest() == spec['pcmSha256']
    files = ['frames.bin', 'palette.png'] + [f'atlas-{page}.png' for page in range(pages)]
    data = dict(variants=variants, actions=ACTIONS, pages=pages, table_width=TABLE_WIDTH,
                clip_count=len(rows), frame_count=len(frames), sounds=source_sounds,
                provenance='Original BlueCG hound action 6 and 9 pixels, positions, timing and directional audio. No frame substitutions or inferred release markers.',
                pixel_size=PIXEL_SIZE,
                source_hashes={str((source / 'data/crossgate' / name).resolve()): hashlib.sha256((source / 'data/crossgate' / name).read_bytes()).hexdigest()
                               for name in ('catalog.json', 'sound-table.json')})
    (STAGE / 'motions.json').write_text(json.dumps(data, separators=(',', ':')) + '\n')
    verify(STAGE, source)
    out.mkdir(parents=True, exist_ok=True)
    for file in files + ['motions.json']:
        shutil.copy2(STAGE / file, out / file)
    print(json.dumps(dict(variants=len(variants), clips=len(rows), frames=len(frames), pages=pages,
                         non_attack_cues=sum(len(c['sounds']) for v in variants for c in v['clips'] if c['action'] in (0, 1, 3, 8, 10)),
                         cast_cues=sum(len(c['sounds']) for v in variants for c in v['clips'] if c['action'] == 6))))


def verify(folder, source=None):
    """Check identity, all directional states, source metadata and frame pointers."""
    data = json.loads((folder / 'motions.json').read_text())
    rows = list(struct.iter_unpack('<4f', (folder / 'frames.bin').read_bytes()))
    assert data['actions'] == list(ACTIONS)
    assert [(v['id'], v['key']) for v in data['variants']] == list(ACTORS)
    assert data['clip_count'] == len(ACTORS) * 8 * len(ACTIONS)
    if source is not None:
        sys.path.insert(0, str(source / 'tools'))
        import cg_assets as cg
        import cg_sounds
        palette = Image.open(folder / 'palette.png').convert('RGBA')
        pages = [Image.open(folder / f'atlas-{page}.png').convert('L') for page in range(data['pages'])]
    compared = 0
    for skin, variant in enumerate(data['variants']):
        clips = {(clip['action'], clip['direction']): clip for clip in variant['clips']}
        if source is not None:
            original = cg.actor(variant['key'])[2]
            for metadata in variant['clips']:
                native = original[metadata['source_index']]
                for field in ('action', 'direction'):
                    assert metadata[field] == native[field]
                assert metadata['duration_ms'] == native['duration'] and metadata['frames'] == len(native['frames'])
                expected = cg_sounds.clip_cues(native)
                expected += [dict(id=0, frame=n, flag=10000, atMs=n * native['duration'] / len(native['frames']), silent=True)
                             for n, frame in enumerate(native['frames']) if frame[3] == 10000]
                assert metadata['sounds'] == sorted(expected, key=lambda cue: cue['atMs'])
            checked = set()
        for ai, action in enumerate(ACTIONS):
            for direction in range(8):
                start, count, duration, pixels = rows[(skin * len(ACTIONS) + ai) * 8 + direction]
                clip = clips[action, direction]
                assert count == clip['frames'] and count > 0, (variant['key'], action, direction)
                assert abs(duration - clip['duration_ms'] / 1000) < .000001
                assert abs(pixels - PIXEL_SIZE) < .000001
                assert start >= 0 and start + count <= data['frame_count']
                if source is None:
                    continue
                for number in range(int(count)):
                    native = original[clip['source_index']]
                    token = (native['frames'][number][:3], native['palette'], native['flags'], native['high'])
                    if token in checked:
                        continue
                    checked.add(token)
                    source_image, sx, sy = cg.frame_parts(variant['key'], clip['source_index'], number)
                    bounds = source_image.getbbox()
                    if bounds is None:
                        source_image = Image.new('RGBA', (1, 1))
                    else:
                        source_image = source_image.crop(bounds)
                        sx += bounds[0]; sy += bounds[1]
                    at = data['clip_count'] + (int(start) + number) * 2
                    (x, y, width, height), (ox, oy, page, palette_row) = rows[at:at + 2]
                    assert (ox, oy) == (sx, sy)
                    region = pages[int(page)].crop((int(x), int(y), int(x + width), int(y + height)))
                    image = Image.frombytes('P', region.size, region.tobytes())
                    image.putpalette(palette.crop((0, int(palette_row), 256, int(palette_row) + 1)).tobytes(), 'RGBA')
                    canonical = Image.new('RGBA', source_image.size)
                    canonical.alpha_composite(source_image)
                    assert image.convert('RGBA').tobytes() == canonical.tobytes(), (variant['key'], action, direction, number)
                    compared += 1
    print('Hound supplemental identity/action/pointer checks passed', flush=True)
    if source is not None:
        print('Hound source pixel/anchor/timing/audio checks passed:', compared, 'distinct source frames', flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=ROOT.parent / 'Magic Power')
    parser.add_argument('--verify', action='store_true')
    args = parser.parse_args()
    if args.verify:
        verify(OUT, args.source)
    else:
        recover(args.source)
