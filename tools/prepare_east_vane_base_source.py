"""Separate the shared native post base from its disconnected checkerboard shadow."""
import argparse
from collections import deque
import hashlib
import io
import json
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'assets/maps/falan/east_region/classic_architecture/posts'
OUT = ROOT / 'assets/maps/falan/east_region/native_signs'


def products():
    inputs = {}
    profiles_path = SOURCE / 'data.json'
    profiles = json.loads(profiles_path.read_text())['graphics']
    inputs[str(profiles_path.relative_to(ROOT))] = hashlib.sha256(profiles_path.read_bytes()).hexdigest()
    crops = []
    for serial in [10718, 10719, 10720, 10721]:
        path = SOURCE / f'{serial}-front.png'
        inputs[str(path.relative_to(ROOT))] = hashlib.sha256(path.read_bytes()).hexdigest()
        image = Image.open(path).convert('RGBA')
        crops.append(image.crop((0, image.height - 48, 56, image.height)))
    assert all(image.tobytes() == crops[0].tobytes() for image in crops)
    image = crops[0]
    assert hashlib.sha256(image.tobytes()).hexdigest() == '50a07eb1e768257327e9371fe65d9083add6920aba6eeb65a96a7ec9b63ee4ec'
    seen, components = set(), []
    for y in range(48):
        for x in range(56):
            if (x, y) in seen or image.getpixel((x, y))[3] < 128:
                continue
            queue, points = deque([(x, y)]), []
            seen.add((x, y))
            while queue:
                at = queue.popleft()
                points.append(at)
                for nx, ny in [(at[0]-1, at[1]), (at[0]+1, at[1]), (at[0], at[1]-1), (at[0], at[1]+1)]:
                    if 0 <= nx < 56 and 0 <= ny < 48 and (nx, ny) not in seen and image.getpixel((nx, ny))[3] >= 128:
                        seen.add((nx, ny))
                        queue.append((nx, ny))
            components.append(points)
    components.sort(key=len, reverse=True)
    assert len(components[0]) == 640 and all(len(c) == 1 for c in components[1:])
    keep = set(components[0])
    clean = image.copy()
    for y in range(48):
        for x in range(56):
            if (x, y) not in keep:
                clean.putpixel((x, y), (0, 0, 0, 0))
            else:
                assert clean.getpixel((x, y)) == image.getpixel((x, y))
    buffer = io.BytesIO()
    clean.save(buffer, format='PNG')
    # The old42percent scan truncates only10718's final broad arrow rows.
    pole = profiles['10718']
    original = Image.open(SOURCE / '10718-front.png').convert('RGBA')
    width = lambda y: [x for x in range(original.width) if original.getpixel((x, y))[3] > 128]
    thin_start = next(y for y in range(54, 103) if all(0 < len(width(row)) <= 7 for row in range(y, y+8)))
    assert thin_start == 78 and pole['ornament_cut_y'] == 76
    cut = thin_start + 1
    height = (-pole['origin'][1] - cut) * .045
    shaft_x = [x for y in range(cut-1, cut+2) for x in width(y)]
    radius = round((max(shaft_x)-min(shaft_x)+1)/(2*math.sqrt(2)*(32/3)), 6)
    profile = [row for row in pole['profile'] if row[1] < height]
    profile.append([radius, round(height, 6)])
    runs = []
    for y in range(cut):
        start = None
        for x in range(original.width+1):
            opaque = x < original.width and original.getpixel((x, y))[3] > 128
            if opaque and start is None:
                start = x
            elif not opaque and start is not None:
                runs.append([start, x, y])
                start = None
    data = dict(source_serials=[10718, 10719, 10720, 10721], native_crop_size=[56, 48],
                native_crop_rgba_sha256=hashlib.sha256(image.tobytes()).hexdigest(),
                retained_body_pixels=640, disconnected_shadow_pixels=sum(map(len, components[1:])),
                frame_offset=[29, 39], center=[-0.06770833333333326, -0.06770833333333326],
                parts=[dict(name='foot', width=1.125, height=.18, center_y=.09),
                       dict(name='body', width=.82, height=.62, center_y=.49),
                       dict(name='cap', width=1.0, height=.15, center_y=.875)],
                collar_bottom=.855, replace_below=1.125, inputs=inputs,
                corrections={'10718': dict(ornament_cut_y=cut, profile=profile, ornament_runs=runs)},
                source_observed='Identical square body, projecting lower foot/top cap and round metal socket in all four native drawings.',
                inferred='Unseen sides and small bevel depths reuse existing coping parts; dimensions follow the native visible body and omit the disconnected shadow.')
    return {'vane-base-front.png': buffer.getvalue(),
            'vane-base.json': (json.dumps(data, indent=2) + '\n').encode()}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    for name, content in products().items():
        path = OUT / name
        if args.check:
            assert path.read_bytes() == content, f'Stale native base derivative: {name}'
        else:
            path.write_bytes(content)
    print('Verified shared native base and disconnected shadow separation.' if args.check else 'Prepared shared native base; original artwork unchanged.')
