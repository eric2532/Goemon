"""Recover Venoa's visible building outlines and opaque native surface paint."""
import argparse
import hashlib
import json
import sys
from pathlib import Path
from PIL import Image
from recover_venoa_walls import solid_native_paint

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/maps/falan'
# Source pixels: left/near/right feet; visible end-gable outline and rear ridge.
FORMS = {
    11276: dict(floor=[[24,316],[172,435],[312,337]], end='right',
                roof=[[171,327],[191,295],[218,246],[243,210],[269,184],[293,193],[319,205],[338,213]], peak=4, rear=[121,65],
                pots=[dict(base=[98,150],top=[98,45],width=3.0,holes=[[84,13],[105,4]]),
                      dict(base=[254,416],top=[254,159],width=3.0,holes=[[242,126],[264,116]],ground=True)],
                porches=[dict(face='left',anchor=[74,267],roof=[[41,241],[72,225],[110,285]],peak=1,rear=[89,213])]),
    11279: dict(floor=[[28,322],[164,416],[326,300]], end='left',
                roof=[[2,196],[22,186],[45,172],[63,184],[88,215],[118,256],[144,287],[166,305]], peak=2,rear=[246,34],
                flues=[[[87,151],[87,111],2.5],[[195,74],[195,29],2.5],[[155,216],[155,166],2.5],[[261,134],[261,80],2.5]],
                porches=[dict(face='left',anchor=[93,278],roof=[[32,258],[94,198],[135,278]],peak=1,rear=[115,183]),
                         dict(face='right',anchor=[277,253],roof=[[228,239],[276,179],[316,207]],peak=1,rear=[255,164])]),
    11280: dict(floor=[[18,289],[173,405],[316,310]], end='right',
                roof=[[181,318],[199,286],[226,237],[249,196],[273,151],[296,170],[330,189],[366,207]],peak=4,rear=[99,27],
                # Rear left curve is visible; the final three concealed right samples follow the front slope.
                back_roof=[[2,174],[19,152],[37,102],[68,57],[99,27],[122,46],[156,65],[192,83]],
                pots=[dict(base=[115,107],top=[115,43],width=3.0,holes=[[105,17],[126,4]]),
                      dict(base=[225,197],top=[225,126],width=3.0,holes=[[216,99],[237,91]])]),
    11283: dict(floor=[[22,319],[161,419],[318,309]], end='right',
                roof=[[196,327],[211,292],[237,243],[262,196],[288,150],[314,169],[341,190],[368,205]],peak=4,rear=[156,55],
                back_roof=[[8,174],[25,150],[65,111],[112,75],[156,55],[181,70],[209,92],[237,110]],
                porch_posts=[[224,447],[316,378]],porch_heads=[[224,338],[316,272]],
                porch_cargo=dict(barrel=dict(foot=[228,404],top=[228,365],radius=.95),
                                 crates=[dict(feet=[[244,383],[267,400],[294,380]],base=0.0,height=1.395),
                                         dict(feet=[[240,348],[257,363],[282,345]],base=1.395,height=.54)]),
                dormers=[dict(face='left',anchor=[90,104],roof=[[56,65],[70,48],[84,40],[100,52],[112,74]],peak=2,rear=[149,0]),
                         dict(face='left',anchor=[211,195],roof=[[182,163],[197,144],[211,136],[228,150],[240,171]],peak=2,rear=[281,96])]),
    11284: dict(floor=[[64,519],[183,617],[558,334]],end='left',
                roof=[[2,353],[21,340],[44,327],[62,326],[83,330],[99,346],[119,380],[145,425],[164,455],[182,472]],peak=3,rear=[485,16],bottom=3.0,
                porches=[dict(face='right',anchor=[329,335],roof=[[249,410],[264,388],[279,369],[303,349],[329,335],[351,346],[370,354]],peak=4,rear=[303,310]),
                         dict(face='right',anchor=[525,192],roof=[[443,267],[457,240],[475,220],[500,203],[525,192],[549,205],[564,213]],peak=4,rear=[499,164])],
                dormers=[dict(face='right',anchor=[333,245],roof_contacts=[[333,245],[367,229]],roof=[[312,235],[320,240],[324,239],[328,231],[332,215],[336,193],[339,177],[342,171],[348,177],[354,186],[361,192],[367,194]],peak=7,rear=[252,110])],
                flues=[[[126,299],[126,263],2.2],[[188,264],[188,221],2.2],[[392,104],[392,66],2.2],[[447,64],[447,30],2.2]],
                doorways=[dict(stair=0,pixels=[[282,374],[303,358],[303,449],[282,465]],inner=[[287,377],[298,369],[298,447],[287,455]]),
                          dict(stair=1,pixels=[[478,230],[499,214],[499,310],[478,326]],inner=[[483,233],[494,225],[494,307],[483,315]])],
                supports=[[64,516],[184,611],[282,522],[356,465],[563,332]],
                stairs=[[[282,466],[319,440],[367,518],[329,546]],[[475,331],[512,305],[560,383],[522,411]]]),
    11286: dict(floor=[[28,257],[188,366],[333,264]],end='left',
                roof=[[4,126],[35,120],[74,110],[118,95],[146,148],[172,207],[196,272]],peak=3,rear=[252,29],
                yard=[[192,366],[216,390],[374,286]],yard_post=[361,291],
                bell=dict(face='left',anchor=[139,101],roof=[[112,35],[132,20],[145,59]],peak=1,rear=[156,5],center=[130,57])),
}


def dark_pigment(original, pixel):
    px, py = pixel
    candidates = [(x, y) for y in range(max(0, py-12), min(original.height, py+13))
                  for x in range(max(0, px-12), min(original.width, px+13))
                  if (lambda p: p[3] == 255 and max(p[:3]) <= 65)(original.getpixel((x, y)))]
    assert candidates, ('Missing native flue interior', pixel)
    return list(min(candidates, key=lambda p: (p[0]-px)**2 + (p[1]-py)**2))


def prepare(source):
    sys.path.insert(0, str(source / 'tools'))
    import cg_library as library
    lookup = library.serial_index()
    placements, images, records = {}, {}, {}
    x = y = row_height = 0
    for serial, form in FORMS.items():
        form = json.loads(json.dumps(form))
        entry = lookup[serial]
        original = library.image_from_record(entry['pack'], entry['row'])
        paint, shadow_pixels = solid_native_paint(original)
        if x + original.width + 4 > 1024:
            x = 0
            y += row_height
            row_height = 0
        rect = [x + 2, y + 2, original.width, original.height]
        placements[serial] = rect
        images[serial] = paint
        x += original.width + 4
        row_height = max(row_height, original.height + 4)
        east, south = max(1, entry['east']), max(1, entry['south'])
        origin = [-entry['x'] + (east - south) * 16, -entry['y'] - (east + south - 2) * 12]
        points = form['floor'] + form['roof'] + [form['rear']]
        assert all(0 <= px < original.width and 0 <= py < original.height for px, py in points), serial
        assert all(a[0] < b[0] for a, b in zip(form['roof'], form['roof'][1:])), serial
        for flue in form.get('flues', []):
            flue.append(dark_pigment(original, flue[1]))
        records[serial] = {'pack': entry['pack'], 'row': entry['row'],
                           'rgba_sha256': hashlib.sha256(original.tobytes()).hexdigest(), 'ground_shadow_pixels': shadow_pixels,
                           'rect': rect, 'origin': origin, **form}
    atlas = Image.new('RGBA', (1024, y + row_height))
    for serial, paint in images.items():
        ax, ay, _, _ = placements[serial]
        atlas.paste(paint, (ax, ay))
    rows = ['extends RefCounted', '## Generated by tools/recover_venoa_buildings.py; source-visible forms.',
            'const ATLAS=preload("res://assets/maps/falan/venoa_buildings.png")', 'const FORMS={']
    for serial, record in records.items():
        runtime = {key: value for key, value in record.items() if key not in ['pack', 'row', 'rgba_sha256', 'ground_shadow_pixels']}
        rows.append(f' {serial}:' + json.dumps(runtime, separators=(',', ':')) + ',')
    rows.append('}')
    meta = {'graphics': records, 'height_per_pixel': .045,
            'method': 'Visible native foundations, end-gable curves, rear ridges and roof-furniture stations. Hidden volume, concealed supports and rear paint remain fitted 3D interpretations. No collision or route data is generated.'}
    return atlas, '\n'.join(rows) + '\n', meta


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=ROOT.parent / 'Magic Power')
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    atlas, data, meta = prepare(args.source.resolve())
    path = OUT / 'venoa_buildings'
    if args.check:
        with Image.open(path.with_suffix('.png')) as actual:
            assert actual.tobytes() == atlas.tobytes()
        assert path.with_suffix('.gd').read_text() == data
        assert json.loads(path.with_suffix('.json').read_text()) == json.loads(json.dumps(meta))
        print('PASS: six native Venoa building forms and opaque paint reproduce exactly')
    else:
        atlas.save(path.with_suffix('.png'), optimize=True)
        path.with_suffix('.gd').write_text(data)
        path.with_suffix('.json').write_text(json.dumps(meta, indent=2) + '\n')
        print('Prepared six Venoa building variants; original art preserved')


if __name__ == '__main__':
    main()
