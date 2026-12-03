"""Prepare the native13720..55 cliff family for a private connected-mass review."""
from collections import Counter
import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image, ImageOps
from prepare_abanis_cliffs import edge_paint, measured_profile
from review_east_backgrounds import CATALOG, Native, decode

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build/Other Files/Asset Toolkit/East Gate Region/Scenery Pass2026-12-02/Forest137Study/Candidate'
IDS = range(13720, 13756)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def products():
    catalog = json.loads(CATALOG.read_text())
    source = catalog['maps']['BlueCrossgate/map/0/11032.dat']
    width, height, raw, values, bits, aliases = decode(source)
    native = Native()
    graphics, profiles, originals, coverage = {}, {}, {}, {}
    for serial in IDS:
        graphic = native.table[serial][0]
        image = native.crop(serial)
        assert hashlib.sha256(image.tobytes()).hexdigest() == graphic['rgba_sha256']
        assert graphic['footprint'] == [1, 1] and not graphic['ground']
        graphics[str(serial)] = graphic
        originals[serial] = image
        profiles[str(serial)], coverage[serial] = measured_profile(image, graphic)

    # Same source family supplies hidden rock/moss; do not wrap black occlusion art.
    # This entirely visible patch belongs to13720's recovered stone face.
    crop = (17, 42, 33, 74)
    patch = originals[13720].crop(crop)
    assert patch.getchannel('A').getextrema() == (255, 255)
    assert sum(max(pixel[:3]) <= 45 for pixel in patch.getdata()) / (patch.width * patch.height) < .2
    tile = Image.new('RGBA', (32, 64))
    tile.paste(patch, (0, 0))
    tile.paste(ImageOps.mirror(patch), (16, 0))
    tile.paste(ImageOps.flip(tile.crop((0, 0, 32, 32))), (0, 32))

    paintings = {serial: edge_paint(image, tile) for serial, image in originals.items()}
    for serial in IDS:
        # Three twelve-part orientation sets include opaque black hidden backs.
        family = 13720 + (serial - 13720) // 12 * 12
        candidates = range(family, family + 12)
        profiles[str(serial)]['paint_source'] = max(candidates, key=coverage.get) if coverage[serial] < .2 else serial

    atlas = Image.new('RGBA', (2048, 1024))
    x, y, row_height = 2, 2, 0
    for serial in IDS:
        image = paintings[serial]
        if x + image.width + 2 > atlas.width:
            x, y, row_height = 2, y + row_height + 4, 0
        atlas.paste(image, (x, y))
        profiles[str(serial)]['paint_rect'] = [x, y, image.width, image.height]
        x += image.width + 4
        row_height = max(row_height, image.height)
    cap_y = y + row_height + 4
    assert cap_y + 128 < atlas.height
    atlas.paste(tile.resize((128, 128), Image.Resampling.NEAREST), (2, cap_y))

    cells = width * height
    placements, counts = [], Counter()
    for index, value in enumerate(values[cells:2 * cells]):
        serial = aliases.get(value, value)
        if serial not in IDS:
            continue
        assert not bits[index >> 3] & (1 << (index & 7)), 'A cliff fragment overlaps original open ground'
        placements.append([index % width, index // width, serial])
        counts[serial] += 1
    assert len(placements) == 30321 and len(counts) == 36

    record = {
        'schema': 1, 'source': 11032, 'size': [width, height],
        'source_raw_sha256': hashlib.sha256(raw).hexdigest(),
        'source_walk_sha256': hashlib.sha256(bits).hexdigest(),
        'source_art_catalog_pins': native.pins,
        'preparer_sha256': sha(Path(__file__)),
        'placements': placements, 'counts': dict(counts),
        'graphics': graphics, 'profiles': profiles,
        'cap_paint': {'cave': [2, cap_y, 128, 128]},
        'source_patch': {'graphic': 13720, 'crop': list(crop), 'rgba_sha256': hashlib.sha256(patch.tobytes()).hexdigest()},
        'context': {'minimum_crown_fraction': .8, 'preserve_profile_height': True,
                    'tile_unseen_faces': True, 'original_palette': False,
                    'wall_subdivisions': 2, 'cap_fan': False},
        'scope': 'Private11032only. Reuse OriginalCliffs connected cells/corners and native measured contour/relief. All30321source footprints stay closed; no raw/walk/collision/route/actor changes. Source-visible rock/moss RGB is retained in prepared paint. Hidden backs/caps use the same family patch; unseen depth and joins are reconstruction. No Main enrollment or visual acceptance.',
    }
    return record, atlas


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    record, atlas = products()
    text = json.dumps(record, ensure_ascii=False, separators=(',', ':')) + '\n'
    if args.check:
        assert (OUT / 'data.json').read_text() == text
        assert Image.open(OUT / 'paint.png').convert('RGBA').tobytes() == atlas.tobytes()
    else:
        OUT.mkdir(parents=True, exist_ok=True)
        (OUT / 'data.json').write_text(text)
        atlas.save(OUT / 'paint.png')
    print('TREESEA137_SOURCE:36native profiles/30321closed placements; private only')


if __name__ == '__main__':
    main()
