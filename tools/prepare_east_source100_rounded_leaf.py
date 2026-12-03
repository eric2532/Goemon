"""Prepare the source-pinned rounded leaf and its private review images."""
from pathlib import Path
import hashlib
import json
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'build/Other Files/Asset Toolkit/East Gate Region/Runtime Audit/Source100 Missing13/Tree Whole Canopy Candidate'
OUT = BASE / 'Rounded Leaf Material Candidate'
SOURCE = BASE / '10074-native.png'
CACHE = ROOT / 'assets/maps/falan/east_region/native_trees'
BOUNDS = (90, 79, 96, 89)


def linear(channel):
    value = channel / 255
    return value / 12.92 if value <= .04045 else ((value + .055) / 1.055) ** 2.4


def srgb(value):
    return round(255 * (value * 12.92 if value <= .0031308 else 1.055 * value ** (1 / 2.4) - .055))


def rounded_leaf(crop):
    assert crop.getchannel('A').getextrema() == (255, 255)
    means = [sum(linear(pixel[channel]) for pixel in crop.getdata()) / 60 for channel in range(3)]
    softened = crop.copy()
    softened.putdata([tuple(srgb(means[channel] + (linear(pixel[channel]) - means[channel]) * .3) for channel in range(3)) + (255,) for pixel in crop.getdata()])
    leaf = softened.resize((48, 48), Image.Resampling.NEAREST)
    mask = Image.new('L', (48, 48))
    ImageDraw.Draw(mask).ellipse((0, 0, 47, 47), fill=255)
    leaf.putalpha(mask)
    assert all(abs(sum(linear(pixel[channel]) for pixel in softened.getdata()) / 60 - means[channel]) < .002 for channel in range(3))
    assert .6 < sum(value >= 128 for value in mask.getdata()) / (48 * 48) < .8
    paint_mean = [sum(linear(pixel[channel]) for pixel in softened.getdata()) / 60 for channel in range(3)]
    return leaf, paint_mean


def prepare_cached_leaf():
    source = CACHE / '10074-foliage.png'
    original = source.read_bytes()
    crop = Image.open(source).convert('RGBA').crop(BOUNDS)
    leaf, paint_mean = rounded_leaf(crop)
    destination = CACHE / '10074-rounded-leaf.png'
    leaf.save(destination)
    spec = json.loads((CACHE / 'data.json').read_text())['graphics']['10074']
    record = {
        'graphic': 10074,
        'source_rgba_sha256': spec['source_rgba_sha256'],
        'source_png': str(source.relative_to(ROOT)),
        'source_png_sha256': hashlib.sha256(original).hexdigest(),
        'crop': BOUNDS,
        'paint_mean_linear': paint_mean,
        'leaf_sha256': hashlib.sha256(destination.read_bytes()).hexdigest(),
        'inferred': 'Rounded leaf alpha and30%linear-light crop contrast; reuse the intact whole woodland canopy and source-traced wood. No source art, placement, collision or navigation changes.',
    }
    assert source.read_bytes() == original
    (CACHE / '10074-rounded-leaf.json').write_text(json.dumps(record, indent=2) + '\n')
    return destination


def main():
    source_bytes = SOURCE.read_bytes()
    native = Image.open(SOURCE).convert('RGBA')
    crop = native.crop(BOUNDS)
    leaf, paint_mean = rounded_leaf(crop)
    assert SOURCE.read_bytes() == source_bytes
    OUT.mkdir(parents=True, exist_ok=True)
    crop.save(OUT / 'native-leaf-crop.png')
    leaf.save(OUT / 'native-rounded-leaf.png')
    native.save(OUT / '10074-native.png')
    record = {
        'source_sha256': hashlib.sha256(source_bytes).hexdigest(),
        'native_crop': BOUNDS, 'native_crown_mean_linear': [.08857533158190967, .27643328086817054, .07347200953225301],
        'paint_mean_linear': paint_mean,
        'inferred': 'Rounded alpha outline and30%linear-light contrast on one native leaf paint crop. Whole canopy topology/UV, source wood and placement remain unchanged; original leaf shading stays active.',
        'scope': 'Private single-crown material review only; no canonical enrollment or field acceptance.',
        'leaf_sha256': hashlib.sha256((OUT / 'native-rounded-leaf.png').read_bytes()).hexdigest(),
    }
    (OUT / 'source.json').write_text(json.dumps(record, indent=2) + '\n')
    cached = prepare_cached_leaf()
    assert cached.read_bytes() == (OUT / 'native-rounded-leaf.png').read_bytes()
    print('EAST10074_ROUNDED_LEAF_SOURCE_PASS')


if __name__ == '__main__':
    main()
