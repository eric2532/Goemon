"""Source-pinned masonry/coping paint for the private Minokia curb UV repair."""
import argparse
import hashlib
import io
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT/'assets/maps/falan/east_region/native_curbs'
REVIEW = ROOT/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Curb Source'


def products():
    source = ROOT/'assets/maps/original_crossgate/catalog.json'
    catalog = json.loads(source.read_text())
    records = {str(code): catalog['graphics'][str(code)] for code in (10627, 10628)}
    g = records['10628']
    page = Image.open(source.parent/catalog['pages'][g['page']]).convert('RGBA')
    x, y, w, h = g['rect']
    native = page.crop((x, y, x+w, y+h))
    assert hashlib.sha256(native.tobytes()).hexdigest() == g['rgba_sha256']
    # Retain the pale carved middle and brick base on the side, plus a quiet top patch.
    # Hidden black backs, cast shadow and already drawn edges are not surface paint.
    quads = {'masonry': [24, 43, 24, 82, 51, 65, 51, 26],
             'coping': [16, 26, 24, 32, 36, 25, 28, 19]}
    atlas = Image.new('RGBA', (256, 128))
    views = {'10628-native.png': native}
    for index, (name, quad) in enumerate(quads.items()):
        tile = native.transform((128, 128), Image.Transform.QUAD, quad, Image.Resampling.BILINEAR)
        assert min(pixel[3] for pixel in tile.getdata()) == 255
        assert min(max(pixel[:3]) for pixel in tile.getdata()) > 10
        atlas.paste(tile, (index*128, 0))
        views[name+'-rectified.png'] = tile
    stream = io.BytesIO(); atlas.save(stream, format='PNG', optimize=True)
    record = {'graphics': records, 'paint_source': 10628, 'paint_source_atlas': catalog['pages'][g['page']],
              'paint_source_rgba_sha256': g['rgba_sha256'], 'rectification_quads': quads,
              'atlas_size': [256, 128], 'atlas_sha256': hashlib.sha256(stream.getvalue()).hexdigest(),
              'scope': 'Private UV-only test. Exact current parapet geometry. Initial runtime scope must be43500PG1only.',
              'limits': ['The Court parapet silhouette remains approximate; this test isolates the full-sprite cap UV error.',
                         'The unseen masonry surfaces reuse the same native visible brick and coping samples.']}
    return {'surfaces.png': stream.getvalue(), 'data.json': (json.dumps(record, indent=2)+'\n').encode()}, views


def main():
    parser = argparse.ArgumentParser(description=__doc__); parser.add_argument('--check', action='store_true'); args = parser.parse_args()
    outputs, views = products()
    if args.check:
        assert all((OUT/name).read_bytes() == value for name, value in outputs.items()), 'Regenerate native curb paint'
    else:
        OUT.mkdir(parents=True, exist_ok=True); REVIEW.mkdir(parents=True, exist_ok=True)
        for name, value in outputs.items(): (OUT/name).write_bytes(value)
        for name, image in views.items(): image.save(REVIEW/name)
        drawing = views['10628-native.png'].resize((480, 720), Image.Resampling.NEAREST).convert('RGB')
        draw = ImageDraw.Draw(drawing)
        for name, quad in json.loads(outputs['data.json'])['rectification_quads'].items():
            draw.line([(quad[i]*8, quad[i+1]*8) for i in (0, 2, 4, 6, 0)], fill='red' if name=='masonry' else 'cyan', width=2)
        drawing.save(REVIEW/'native-sampling.png')
    print('Verified native curb paint' if args.check else 'Prepared native curb paint; no runtime route changed')


if __name__ == '__main__': main()
