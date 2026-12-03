"""Preserve the BAR native bitmap/atlas cause and board-only mask for review."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import re
import sys

from PIL import Image, ImageChops, ImageDraw
from review_east_backgrounds import decode

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/BAR Source'
OWNER = ROOT/'scripts/forest/forest_original_map_details.gd'
CPU_IMAGE = ROOT/'assets/maps/falan/east_region/native_signs/1233156-source.res'
CPU_WRITER = ROOT/'tools/prepare_east_bar_cpu_image.gd'


def products():
    sys.path.insert(0, str(ROOT.parent/'Magic Power/tools'))
    import cg_library as lib
    catalog_path = ROOT/'assets/maps/original_crossgate/east/catalog.json'
    catalog = json.loads(catalog_path.read_text())
    width_cells, height_cells, raw, cells, walk, aliases = decode(catalog['maps']['BlueCrossgate/map/0/43500.dat'])
    index = 91*width_cells+93
    assert cells[index] == 20069 and cells[width_cells*height_cells+index] == 33156
    assert aliases[33156] == 1233156 and walk[index >> 3] & (1 << (index & 7))
    graphic = catalog['graphics']['1233156']
    original = lib.image_from_record(graphic['pack'], graphic['row']).convert('RGBA')
    digest = lambda value: hashlib.sha256(value).hexdigest()
    assert digest(original.tobytes()) == graphic['rgba_sha256']
    page = ROOT/'assets/maps/original_crossgate'/catalog['pages'][graphic['page']]
    solid_page = ROOT/'assets/maps/original_crossgate'/catalog['solid_pages'][graphic['page']]
    x, y, width, height = graphic['rect']
    atlas = Image.open(page).convert('RGBA').crop((x, y, x+width, y+height))
    solid = Image.open(solid_page).convert('RGBA').crop((x, y, x+width, y+height))
    assert original.tobytes() == atlas.tobytes()
    source = OWNER.read_text().split('static func bar_sign_mesh(', 1)[1]
    bar_source = source.split('\nstatic func ', 1)[0]
    assert 'var image:Image=BAR_SOURCE' in bar_source and 'Art.page_image' not in bar_source and '.get_image(' not in bar_source
    assert CPU_IMAGE.is_file() and '--check' in CPU_WRITER.read_text()
    line = re.search(r'var boundary=PackedVector2Array\(\[(.*?)\]\)', source).group(1)
    boundary = [[float(a), float(b)] for a, b in re.findall(r'Vector2\(([-\d.]+),([-\d.]+)\)', line)]
    assert len(boundary) >= 3 and max(p[0] for p in boundary) < 43
    mask = Image.new('L', original.size)
    ImageDraw.Draw(mask).polygon([tuple(p) for p in boundary], fill=255)
    board = original.copy(); board.putalpha(ImageChops.multiply(original.getchannel('A'), mask))
    coloured = [(px, py) for py in range(height) for px in range(width)
                if (lambda c: c[3] >= 128 and ((c[0] > 100 and c[0] > c[1]*1.4 and c[0] > c[2]*1.3)
                    or (c[2] > 80 and c[2] > c[1]*1.3 and c[2] > c[0]*1.3)))(original.getpixel((px, py)))]
    assert coloured and all(mask.getpixel(p) for p in coloured), 'The source lettering/wood colours must remain inside the board mask'
    assert all(not mask.getpixel((44, py)) for py in range(24, height))
    report = {'graphic': 1233156, 'native_pg1': 33156, 'source_serial': graphic['source_serial'],
              'source_native_serial': graphic['source_native_serial'], 'native_pack': graphic['pack'], 'native_row': graphic['row'],
              'source': 43500, 'source_cell': [93, 91], 'pg0': 20069, 'walk_open': True,
              'atlas': str(page.relative_to(ROOT)), 'solid_atlas': str(solid_page.relative_to(ROOT)),
              'atlas_rect': graphic['rect'], 'origin': graphic['origin'], 'footprint': graphic['footprint'],
              'ground': graphic['ground'], 'native_rgba_sha256': digest(original.tobytes()),
              'source_raw_sha256': digest(raw), 'source_walk_sha256': digest(walk),
              'bitmap_equals_original_alpha_atlas': True, 'board_boundary_pixels': boundary,
              'coloured_board_pixels_retained': len(coloured), 'vertical_pole_excluded_before_contour': True,
              'catalog_sha256': digest(catalog_path.read_bytes()), 'owner_sha256': digest(OWNER.read_bytes()),
              'cpu_source_image': str(CPU_IMAGE.relative_to(ROOT)), 'cpu_source_resource_sha256': digest(CPU_IMAGE.read_bytes()),
              'cpu_image_writer': str(CPU_WRITER.relative_to(ROOT)), 'cpu_image_writer_sha256': digest(CPU_WRITER.read_bytes()),
              'runtime_contour_uses_cpu_image': True,
              'scope': 'One BAR bitmap. Native atlas and raw map are preserved; source/solid crops are report evidence only. Contours consume a source-pinned CPU Image; the readable face keeps the original alpha atlas and the thin edge alone uses its solid atlas. No hospital/SHOP publication.'}
    output = {'source-review.json': (json.dumps(report, indent=2)+'\n').encode()}
    for name, image in [('1233156-native-bitmap.png', original), ('1233156-original-alpha-atlas.png', atlas),
                        ('1233156-old-solid-canvas.png', solid), ('1233156-board-only.png', board)]:
        stream = io.BytesIO(); image.save(stream, format='PNG', optimize=True); output[name] = stream.getvalue()
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__); parser.add_argument('--check', action='store_true'); args = parser.parse_args()
    output = products()
    if args.check:
        assert all((OUT/name).read_bytes() == value for name, value in output.items()), 'BAR source report is stale'
    else:
        OUT.mkdir(parents=True, exist_ok=True)
        for name, value in output.items(): (OUT/name).write_bytes(value)
    print(('Verified' if args.check else 'Recorded')+' exact BAR bitmap/alpha-atlas identity and pole-excluded board mask.')


if __name__ == '__main__': main()
