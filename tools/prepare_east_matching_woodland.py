"""Private10085 study: reuse its own complete prepared woodland canopy."""
import hashlib
import json
from pathlib import Path

from PIL import Image
from east_region_tree_families import branch_centerlines
from prepare_east_source100_rounded_leaf import rounded_leaf

ROOT = Path(__file__).resolve().parents[1]
NATIVE = ROOT / 'assets/maps/falan/east_region/native_trees'
OUT = ROOT / 'build/Other Files/Asset Toolkit/East Gate Region/Runtime Audit/Matching Woodland10085 Candidate'


def main():
    spec = json.loads((NATIVE / 'data.json').read_text())['graphics']['10085']
    flora = json.loads((ROOT / 'assets/maps/falan/flora/source.json').read_text())
    master = flora['graphics']['cg_woodland']
    assert master['serial'] == 10085 and master['source_rgba_sha256'] == spec['source_rgba_sha256']
    assert master['origin'] == [-value for value in spec['origin']]
    leaves = Image.open(NATIVE / '10085-foliage.png').convert('RGBA')
    wood = Image.open(NATIVE / '10085-branches.png').convert('RGBA')
    native = leaves.copy(); native.alpha_composite(wood)
    # Retain actual brown fork pixels; hidden round sections use the existing timber recipe.
    for y in range(round(native.height * .85)):
        for x in range(native.width):
            r, g, b, a = native.getpixel((x, y))
            if a >= 128 and r > g * 1.05 and r > b * 1.08 and max(r, g, b) > 45:
                wood.putpixel((x, y), (r, g, b, a))
    paths, tone = branch_centerlines(wood, 1)
    assert paths
    crop = (90, 79, 96, 89)
    leaf, mean = rounded_leaf(leaves.crop(crop))
    OUT.mkdir(parents=True, exist_ok=True)
    leaf.save(OUT / '10085-rounded-leaf.png')
    native.save(OUT / '10085-native.png')
    wood.save(OUT / '10085-branches.png')
    spec.update(branches=paths, bark_color=tone, branch_depth=.45,
                texture_root='res://' + str(OUT.relative_to(ROOT)) + '/')
    inputs = [NATIVE / '10085-foliage.png', NATIVE / '10085-branches.png',
              ROOT / 'assets/maps/falan/flora/source.json',
              ROOT / 'assets/models/environments/wind_meadow/crossgate_flora/cg_woodland.glb']
    record = dict(graphic=10085, spec=spec, master_source=master['serial'],
                  metres_per_source_pixel=flora['metres_per_pixel'], crop=crop,
                  paint_mean_linear=mean,
                  source_hashes={str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest() for p in inputs},
                  scope='Private exact-source compatible canopy study. Reuses every cg_woodland canopy vertex/UV/index, with its source-coordinate scale and orientation; no crown-point resampling or stacked masters. Existing source wood plus actual upper brown-fork pixels use the same tapered-limb owner. Rounded leaf alpha and hidden depth are inferred. No runtime enrollment.')
    (OUT / 'source.json').write_text(json.dumps(record, indent=2) + '\n')
    print(f'WOODLAND10085_PRIVATE_SOURCE: exact master identity; {len(paths)} native fork paths; no canonical changes')


if __name__ == '__main__':
    main()
