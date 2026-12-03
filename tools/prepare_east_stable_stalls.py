"""Source-specific Minokia stable materials; reuse native pail, hoop and timber paint."""
import argparse
import hashlib
import io
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/maps/falan/east_region/stable_stalls'


def products():
    profiles = ROOT / 'assets/maps/falan/east_region/landmarks/profiles.json'
    catalog = ROOT / 'assets/maps/original_crossgate/east/catalog.json'
    data = json.loads(catalog.read_text())
    g = data['graphics']['11082']
    page = catalog.parent.parent / data['pages'][int(g['page'])]
    image = Image.open(page).convert('RGBA')
    x, y, w, h = g['rect']
    original = image.crop((x, y, x+w, y+h))
    digest = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
    assert hashlib.sha256(original.tobytes()).hexdigest() == '6a526de422f1c1aae97fd113290b824c1a83678bdf6a97abf0e3a716e5b9b4d2'
    library_path = ROOT / 'assets/maps/original_crossgate/building-surfaces.png'
    base_path = ROOT / 'assets/maps/falan/east_region/landmarks/surfaces.png'
    atlas = Image.open(base_path).convert('RGBA')
    library = Image.open(library_path).convert('RGBA')
    reuse = [((256,1664,384,1792),(384,128)),
             ((0,128,128,256),(256,1152)),
             ((384,2176,512,2304),(128,768)),
             ((256,1664,384,1792),(128,256))]
    for box, at in reuse:
        atlas.paste(library.crop(box), at)
    pail_crop = [59,215,74,231]
    pail = original.crop(pail_crop)
    assert pail.getextrema()[3] == (255,255)
    atlas.paste(pail.resize((128,128),Image.Resampling.BICUBIC), (0,512))
    coats = {}
    for name, box, at in [('brown',[88,192,94,198],(128,512)),('black',[257,321,263,327],(256,512))]:
        patch = original.crop(box)
        assert patch.getextrema()[3] == (255,255)
        atlas.paste(patch.resize((128,128),Image.Resampling.BICUBIC),at)
        coats[name] = dict(native_crop=box, tile=list(at))
    buffer = io.BytesIO();atlas.save(buffer, format='PNG')
    report = dict(source=43500,graphic=11082,source_cell=[135,110],
                  source_rgba_sha256=hashlib.sha256(original.tobytes()).hexdigest(),
                  inputs={str(p.relative_to(ROOT)):digest(p) for p in [profiles,catalog,page,base_path,library_path]},
                  reused_library_crops=[dict(crop=list(box),tile=list(at)) for box,at in reuse],
                  native_pail_crop=pail_crop,horse_coat_samples=coats,
                  inference='Hidden stall depth and static horse volume follow observed front details; source art/placement/collision stay unchanged.')
    return {'surfaces.png':buffer.getvalue(),'source.json':(json.dumps(report,indent=2)+'\n').encode()}


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args()
    for name, content in products().items():
        path=OUT/name
        if args.check:assert path.read_bytes()==content, f'Stale stable derivative: {name}'
        else:OUT.mkdir(parents=True,exist_ok=True);path.write_bytes(content)
    print('Verified stable material derivatives.' if args.check else 'Prepared stable material derivatives; original art unchanged.')
