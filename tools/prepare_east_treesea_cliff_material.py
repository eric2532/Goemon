"""Review native moss-cliff paint at undistorted world scale on the existing mass."""
import hashlib
import json
from pathlib import Path
from PIL import ImageOps
from prepare_east_treesea_cliffs import products, ROOT
from review_east_backgrounds import Native

OUT = ROOT / 'build/Other Files/Asset Toolkit/East Gate Region/Scenery Pass2026-12-02/Forest137Study/Native UV Trial'

def build():
    record, atlas = products()
    native = Native().crop(13720)
    crop = record['source_patch']['crop']
    patch = native.crop(tuple(crop))
    assert patch.size == (16, 32)
    x, y, w, h = record['cap_paint']['cave']
    assert (w, h) == (128, 128)
    for row in range(4):
        for column in range(8):
            tile = ImageOps.mirror(patch) if column % 2 else patch
            if row % 2:
                tile = ImageOps.flip(tile)
            atlas.paste(tile, (x + column * 16, y + row * 32))
    record['context']['wall_tiles'] = {str(s): [x, y, 128, 128] for s in range(13720, 13756)}
    record['context']['wall_tile_scale'] = [32, 32]
    record['texture_path'] = 'res://' + str((OUT / 'paint.png').relative_to(ROOT))
    record['material_trial'] = 'Same native patch without the previous 4x horizontal / 2x vertical rescale; world texels stay square. Existing cliff geometry/source profiles/cells unchanged.'
    record['material_preparer_sha256'] = hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / 'data.json').write_text(json.dumps(record, ensure_ascii=False, separators=(',', ':')) + '\n')
    atlas.save(OUT / 'paint.png')
    print('TREESEA_CLIFF_MATERIAL: 36 original profiles/30321 anchors; square native texels; private only')

if __name__ == '__main__':
    build()
