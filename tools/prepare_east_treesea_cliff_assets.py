"""Reuse the measured 36-part moss-cliff family for all six audited TreeSea maps."""
import hashlib
import json
from pathlib import Path
from prepare_east_treesea_cliffs import products, ROOT
from review_east_backgrounds import decode, CATALOG

OUT = ROOT / 'assets/maps/falan/east_region/treesea_cliffs'

def build():
    record, atlas = products()
    catalog = json.loads(CATALOG.read_text())
    maps = {}
    for source in range(11032, 11038):
        w, h, raw, values, bits, aliases = decode(catalog['maps'][f'BlueCrossgate/map/0/{source}.dat'])
        cells = w * h
        placements = []
        for i, value in enumerate(values[cells:]):
            serial = aliases.get(value, value)
            if 13720 <= serial <= 13755:
                assert not bits[i >> 3] & (1 << (i & 7))
                placements.append([i % w, i // w, serial])
        maps[str(source)] = dict(size=[w, h], placements=placements,
                                 source_raw_sha256=hashlib.sha256(raw).hexdigest(),
                                 source_walk_sha256=hashlib.sha256(bits).hexdigest())
    assert [len(maps[str(s)]['placements']) for s in range(11032, 11038)] == [30321, 176, 1334, 1180, 1128, 1336]
    record['maps'] = maps
    record['context'].update(wall_subdivisions=4, wall_relief_scale=.36, wall_relief_limit=.30, respect_source_cells=True)
    record['stone_tone'] = '687760'
    for key in ['placements', 'counts', 'source', 'size', 'source_raw_sha256', 'source_walk_sha256']:
        record.pop(key, None)
    record['source_inputs'] = {p: hashlib.sha256((ROOT / p).read_bytes()).hexdigest()
                             for p in ['tools/prepare_east_treesea_cliff_assets.py', 'tools/prepare_east_treesea_cliffs.py',
                                       'tools/prepare_abanis_cliffs.py', 'scripts/forest/forest_original_cliffs.gd',
                                       'scripts/forest/forest_stone_fort.gd', 'assets/materials/forest_stone.gdshader']}
    record['scope'] = 'Prepared source geometry for 36 native moss-cliff fragments in six audited maps. Original map catalog remains authoritative. No active map hook or visual acceptance is implied by preparation.'
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / 'data.json').write_text(json.dumps(record, ensure_ascii=False, separators=(',', ':')) + '\n')
    atlas.save(OUT / 'paint.png')
    print('TREESEA_ASSET_SOURCES: 36 original profiles / 6 maps / 35475 anchors')

if __name__ == '__main__':
    build()
