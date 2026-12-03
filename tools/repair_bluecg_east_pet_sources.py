"""Stage and verify the four stale Elsa-derived East sprite references."""
import argparse
import hashlib
import json
import shutil
import struct
from pathlib import Path

from PIL import Image
from prepare_east_region_population import ROOT, stage_native_refresh

EAST = ROOT / 'assets/characters/crossgate/east_region'
ELSA = ROOT / 'assets/characters/crossgate/elsa_region'
STAGE = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/East Elsa Refresh/Staged'
SKINS = {87: 0, 157: 8, 158: 9, 159: 3}
PIN = {'motions.json': '43112870ff2717ce627f2a3f390c7451ef2240e14b5359434ac339993d3f901c',
       'frames.bin': '73e14e9d99c29e637c7b086723d2cdd92bd5ddc68dd5c89e20c8de5e7998bab3',
       'palette.png': '94a22e1b12501e26fa40aef43088f5287dfe9a09dad15edf7ed2e0ebcf390589'}


def unpack(folder):
    data = json.loads((folder / 'motions.json').read_text())
    rows = list(struct.iter_unpack('<4f', (folder / 'frames.bin').read_bytes()))
    return data, rows, Image.open(folder / 'palette.png').convert('RGBA')


def image(folder, data, rows, palette, frame, pages):
    x, y, width, height = map(int, rows[data['clip_count'] + frame * 2])
    ox, oy, page, color = rows[data['clip_count'] + frame * 2 + 1]
    page = int(page)
    if page not in pages:
        path = ROOT / data['atlas_paths'][page].removeprefix('res://') if 'atlas_paths' in data else folder / f'atlas-{page}.png'
        pages[page] = Image.open(path).convert('L')
    crop = pages[page].crop((x, y, x + width, y + height))
    columns = palette.width // 256; px, py = int(color) % columns * 256, int(color) // columns
    result = Image.frombytes('P', crop.size, crop.tobytes())
    result.putpalette(palette.crop((px, py, px + 256, py + 1)).tobytes(), rawmode='RGBA')
    return result.convert('RGBA'), (ox, oy)


def verify(folder):
    old, old_rows, old_palette = unpack(EAST)
    new, rows, palette = unpack(folder)
    source, source_rows, source_palette = unpack(ELSA)
    for name, expected in PIN.items():
        assert hashlib.sha256((ELSA / name).read_bytes()).hexdigest() == expected, name
    assert new['variants'] == old['variants'] and len(new['variants']) == 300
    assert new['timelines'] == old['timelines'] and new['sounds'] == old['sounds']
    assert new['variant_heights'] == old['variant_heights'] and new['variant_sources'] == old['variant_sources']
    assert palette.crop((0, 0, old_palette.width, old_palette.height)).tobytes() == old_palette.tobytes()
    checked = 0; pages, source_pages = {}, {}
    for skin, source_skin in SKINS.items():
        for ai, action in enumerate(new['actions']):
            for direction in range(8):
                row = rows[(skin * len(new['actions']) + ai) * 8 + direction]
                actual = source_rows[(source_skin * len(source['actions']) + source['actions'].index(action)) * 8 + direction]
                assert row[1:] == actual[1:], (skin, action, direction)
                for i in range(int(row[1])):
                    got, origin = image(folder, new, rows, palette, int(row[0]) + i, pages)
                    wanted, source_origin = image(ELSA, source, source_rows, source_palette, int(actual[0]) + i, source_pages)
                    assert got.size == wanted.size and got.tobytes() == wanted.tobytes(), (skin, action, direction, i)
                    assert origin == source_origin
                    checked += 1
    historical = STAGE / 'preservation.json'
    return {'frame_references': checked, 'source_rgba_origins_counts_durations_density_exact': True,
            'native_timelines_audio_variants_heights_preserved': True, 'palette_prefix_preserved': True,
            'unrelated_rows_preserved': json.loads(historical.read_text())['unrelated_rows_preserved'] if historical.exists() else None}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--activate', action='store_true')
    parser.add_argument('--check', action='store_true', help='Verify the published cache without staging or writing it')
    args = parser.parse_args()
    if args.check:
        print(json.dumps(verify(EAST))); return
    if not args.activate:
        try:
            current = verify(EAST)
        except AssertionError:
            pass
        else:
            print(json.dumps(current | {'already_source_exact': True})); return
        stage_native_refresh(list(SKINS), STAGE, {87: PIN})
    report = verify(STAGE)
    (STAGE.parent / 'verification.json').write_text(json.dumps(report, indent=2) + '\n')
    if args.activate:
        # Publish only after the separately rendered staged review has succeeded.
        rendered = STAGE.parent / 'rendered-review.json'
        review = json.loads(rendered.read_text())
        assert review.get('failures') == 0
        assert review['staged_frames_sha256'] == hashlib.sha256((STAGE / 'frames.bin').read_bytes()).hexdigest()
        for name in ['frames.bin', 'palette.png', 'motions.json']:
            temporary = EAST / ('.' + name + '.source-refresh')
            shutil.copyfile(STAGE / name, temporary)
            temporary.replace(EAST / name)
    print(json.dumps(report))


if __name__ == '__main__':
    main()
