"""Private exact-tuple Minokia BG alpha proposal; original images/maps stay intact."""
import argparse
import hashlib
import io
import json
from pathlib import Path

from PIL import Image, ImageDraw

from review_east_backgrounds import CATALOG, ROOT, Native, decode

OUT = ROOT/'assets/maps/falan/east_region/stilt_bg_pilot'
REVIEW = ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/BG Pilot Alpha'
CONTRACT = ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/source-contracts.json'


def sha(value):
    return hashlib.sha256(value).hexdigest()


def png(image):
    stream = io.BytesIO(); image.save(stream, format='PNG', optimize=True); return stream.getvalue()


def products():
    proof = json.loads(CONTRACT.read_text()); mask_path = OUT/'mask-source.json'; mask = json.loads(mask_path.read_text())
    assert proof['source_catalog_sha256'] == sha(CATALOG.read_bytes())
    source = json.loads(CATALOG.read_text())['maps']['BlueCrossgate/map/0/43500.dat']
    width, height, raw, values, bits, aliases = decode(source); count = width*height
    assert sha(raw) == proof['source_raw_sha256'] and sha(bits) == proof['source_walk_sha256']
    form = next(row for row in proof['forms'] if row['graphic'] == mask['graphic'] and row['source_cell'] == mask['anchor'])
    native = Native(); body = Image.new('L', (900, 1000)); lanterns = body.copy()
    for points in mask['non_blue_regions']: ImageDraw.Draw(body).polygon([tuple(p) for p in points], fill=255)
    for points in mask['opaque_lantern_regions']: ImageDraw.Draw(lanterns).polygon([tuple(p) for p in points], fill=255)
    original = Image.new('RGBA', body.size); retained = original.copy(); removed = original.copy()
    atlas = Image.new('RGBA', (1024, 512)); water_atlas = atlas.copy(); records = []; placements = {}; changed = 0
    water_preview = original.copy(); water_pixels = 0
    for slot, row in enumerate(form['background_context_tuples']):
        x, z = row['cell']; index = z*width+x; serial = row['graphic']; graphic = native.table[serial][0]
        assert values[index] == row['native_graphic'] and aliases.get(values[index], values[index]) == serial
        image = native.crop(serial).copy(); assert image.size == (64, 47) and sha(image.tobytes()) == row['rgba_sha256']
        clean = image.copy(); selected = image.copy(); underlay = Image.new('RGBA', image.size); delta = 0
        nearby = []
        for zz in range(max(0, z-12), min(height, z+13)):
            for xx in range(max(0, x-12), min(width, x+13)):
                code = int(values[zz*width+xx])
                if 5000 <= code <= 5008: nearby.append(((xx-x)**2+(zz-z)**2, zz*width+xx, xx, zz, code))
        assert nearby, 'Native water sample unavailable around the bounded pilot'
        _, _, wx, wz, water_code = min(nearby); water = native.crop(water_code)
        assert water.size == image.size
        px = (x+z-209)*32+graphic['origin'][0]+400
        py = (z-x+7)*24+graphic['origin'][1]+650
        for yy in range(image.height):
            for xx in range(image.width):
                red, green, blue, alpha = image.getpixel((xx, yy)); point = (px+xx, py+yy)
                in_frame = 0 <= point[0] < body.width and 0 <= point[1] < body.height
                water_blue = blue > green*1.05 and green > red*1.15
                owned = alpha and in_frame and ((body.getpixel(point) and not water_blue) or lanterns.getpixel(point))
                if owned:
                    clean.putpixel((xx, yy), (red, green, blue, 0)); delta += 1
                    if water.getpixel((xx, yy))[3]:
                        underlay.putpixel((xx, yy), water.getpixel((xx, yy))); water_pixels += 1
                else: selected.putpixel((xx, yy), (red, green, blue, 0))
        assert clean.convert('RGB').tobytes() == image.convert('RGB').tobytes()
        tx, ty = 2+(slot % 8)*68, 2+(slot//8)*51; atlas.paste(clean, (tx, ty)); water_atlas.paste(underlay, (tx, ty))
        if delta: placements[str(index)] = {'rect': [tx, ty, 64, 47], 'origin': graphic['origin'], 'page': 0}
        records.append({**row, 'placement_index': index, 'rect': [tx, ty, 64, 47], 'removed_alpha_pixels': delta,
                        'derivative_rgba_sha256': sha(clean.tobytes()), 'rgb_unchanged': True,
                        'inferred_water_reference': {'cell': [wx, wz], 'native_graphic': water_code, 'rgba_sha256': sha(water.tobytes())},
                        'inferred_water_rgba_sha256': sha(underlay.tobytes())})
        original.alpha_composite(image, (px, py)); retained.alpha_composite(clean, (px, py)); removed.alpha_composite(selected, (px, py)); water_preview.alpha_composite(underlay, (px, py)); changed += delta
    probes = 0
    for box in mask['protected_water_rects']:
        assert original.crop(tuple(box)).tobytes() == retained.crop(tuple(box)).tobytes(), 'Protected water/reflection changed'
        probes += sum(pixel[3] > 0 for pixel in original.crop(tuple(box)).getdata())
    assert len(records) == 45 and changed > 0 and raw == decode(source)[2]
    record = {'source': 43500, 'anchor': [108, 101], 'graphic': 1233284, 'status': 'PRIVATE requires exact alpha visual approval; no runtime registration',
              'source_raw_sha256': sha(raw), 'source_walk_sha256': sha(bits), 'source_catalog_sha256': sha(CATALOG.read_bytes()),
              'source_contract_sha256': sha(CONTRACT.read_bytes()), 'mask_source_sha256': sha(mask_path.read_bytes()), 'source_art_catalog_pins': native.pins,
              'source_tuple_count': len(records), 'changed_tuple_count': len(placements), 'removed_alpha_pixels': changed, 'protected_water_pixels': probes,
              'placements': placements, 'tuples': records, 'inferred_hidden_water_pixels': water_pixels,
              'preserved': ['Every original map/walk/PG1 byte and original graphic file', 'Every RGB byte in each derivative', 'All BG outside the exact pilot tuple list', 'All RGBA in the explicit visible-water/reflection probes'],
              'limits': ['Manual structural/lantern contours plus a gold-only blue-water criterion; not a universal semantic mask.', 'Probe/source checks do not approve all water/body edge pixels; inspect the native retained/removed comparison before any scene or Main enrollment.', 'Separate optional hidden-water continuation samples the nearest original5000..5008tile, only inside removed structural alpha and that native water tile alpha. It is inferred paint, not recovered occluded source pixels. No support, collision, route, actor or 3D cottage is added by this preparer.']}
    outputs = {'data.json': (json.dumps(record, indent=2)+'\n').encode(), 'atlas-0.png': png(atlas), 'inferred-water-atlas-0.png': png(water_atlas)}
    # The other three gold houses reuse the exact same relative native subtuples.
    # Keep each hidden-water sample local to its own recorded placement.
    family_rows = []; family_houses = []; water_cache = {}; water_images = []
    for house in [form for form in proof['forms'] if form['graphic'] == mask['graphic']]:
        hx, hz = house['source_cell']; bx, bz = mask['anchor']
        assert house['foreground_rgba_sha256'] == form['foreground_rgba_sha256']
        context = {tuple(row['cell']): row for row in house['background_context_tuples']}
        roof_index = hz*width+hx
        assert aliases.get(values[count+roof_index], values[count+roof_index]) == mask['graphic']
        family_houses.append({'cell': [hx, hz], 'native_graphic': int(values[count+roof_index]),
                              'graphic': mask['graphic'], 'rgba_sha256': house['foreground_rgba_sha256'],
                              'borders_existing_town_component': house['borders_existing_town_component']})
        for pilot in records:
            x, z = pilot['cell']; x += hx-bx; z += hz-bz; index = z*width+x
            exact = context[(x, z)]
            assert (exact['native_graphic'], exact['graphic'], exact['rgba_sha256']) == (pilot['native_graphic'], pilot['graphic'], pilot['rgba_sha256'])
            assert values[index] == exact['native_graphic']
            if not pilot['removed_alpha_pixels']: continue
            image = native.crop(exact['graphic']); rect = pilot['rect']; clean = atlas.crop((rect[0], rect[1], rect[0]+64, rect[1]+47))
            nearby = []
            for zz in range(max(0, z-12), min(height, z+13)):
                for xx in range(max(0, x-12), min(width, x+13)):
                    code = int(values[zz*width+xx])
                    if 5000 <= code <= 5008: nearby.append(((xx-x)**2+(zz-z)**2, zz*width+xx, xx, zz, code))
            assert nearby
            _, _, wx, wz, code = min(nearby); water = native.crop(code); underlay = Image.new('RGBA', image.size)
            for yy in range(47):
                for xx in range(64):
                    if image.getpixel((xx, yy))[3] and not clean.getpixel((xx, yy))[3]: underlay.putpixel((xx, yy), water.getpixel((xx, yy)))
            key = sha(underlay.tobytes())
            if key not in water_cache:
                water_cache[key] = len(water_images); water_images.append(underlay)
            slot = water_cache[key]; water_rect = [2+(slot % 8)*68, 2+(slot//8)*51, 64, 47]
            family_rows.append({**exact, 'placement_index': index, 'house_cell': [hx, hz], 'rect': rect, 'water_rect': water_rect,
                                'removed_alpha_pixels': pilot['removed_alpha_pixels'], 'derivative_rgba_sha256': pilot['derivative_rgba_sha256'],
                                'water_rgba_sha256': key, 'water_reference': {'cell': [wx, wz], 'native_graphic': code, 'rgba_sha256': sha(water.tobytes())}})
    water_height = 1 << max(0, ((len(water_images)+7)//8*51+2-1).bit_length())
    family_water = Image.new('RGBA', (1024, water_height))
    for slot, image in enumerate(water_images): family_water.paste(image, (2+(slot % 8)*68, 2+(slot//8)*51))
    assert len(family_houses) == 4 and len(family_rows) == 168
    family = {'source': 43500, 'source_size': [width, height], 'graphic': mask['graphic'],
              'source_raw_sha256': sha(raw), 'source_walk_sha256': sha(bits),
              'source_contract_sha256': sha(CONTRACT.read_bytes()), 'pilot_mask_source_sha256': sha(mask_path.read_bytes()),
              'status': 'Approved bounded gold-cottage owner; rear depth and hidden-water continuation remain inference.',
              'houses': family_houses, 'backgrounds': family_rows, 'exact_context_tuple_count': 180,
              'changed_tuple_count': len(family_rows), 'removed_alpha_pixels': changed*4,
              'protected_water_pixels_per_house': probes, 'unique_water_tiles': len(water_images),
              'preserved': record['preserved'], 'limits': record['limits']+['Three gold houses border the original town component; the southern fourth is disconnected. No new route is inferred.']}
    outputs['gold-family.json'] = (json.dumps(family, indent=2)+'\n').encode()
    outputs['gold-water-atlas-0.png'] = png(family_water)
    views = {'original-bg.png': original, 'retained-bg.png': retained, 'removed-structure.png': removed}
    water_preview.alpha_composite(retained)
    for box in mask['protected_water_rects']: assert original.crop(tuple(box)).tobytes() == water_preview.crop(tuple(box)).tobytes()
    outputs['inferred-water-source-review.png'] = png(water_preview)
    return outputs, views


def main():
    parser = argparse.ArgumentParser(description=__doc__); parser.add_argument('--check', action='store_true'); args = parser.parse_args()
    outputs, views = products(); stale = []
    for name, value in outputs.items():
        target = OUT/name
        if args.check:
            if not target.exists() or target.read_bytes() != value: stale.append(name)
        else:
            OUT.mkdir(exist_ok=True); target.write_bytes(value)
    if stale: raise SystemExit('Stale private stilt BG candidate: '+','.join(stale))
    if not args.check:
        REVIEW.mkdir(parents=True, exist_ok=True)
        for name, image in views.items(): image.save(REVIEW/name)
        sheet = Image.new('RGB', (1170, 340), '#243039'); draw = ImageDraw.Draw(sheet)
        for slot, (name, image) in enumerate(views.items()):
            crop = image.crop((270, 540, 660, 845)); background = Image.new('RGBA', crop.size, '#243039'); background.alpha_composite(crop)
            sheet.paste(background.convert('RGB'), (slot*390, 30)); draw.text((slot*390+8, 8), name, fill='white')
        sheet.save(REVIEW/'exact-alpha-review.jpg', quality=95)
    print('Verified' if args.check else 'Prepared', 'gold stilt BG: four exact45-tuple contracts,168 changed floor tuples; original sources unchanged.')


if __name__ == '__main__': main()
