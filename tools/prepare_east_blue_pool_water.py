"""Reuse the audited three bounded blue-cottage pool contracts; no runtime enrollment."""
import argparse
import hashlib
import json
from pathlib import Path
from review_east_backgrounds import CATALOG, ROOT, Native, decode

CONTRACT = ROOT / 'build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Cottage Pool Contracts/source-pools.json'
OUTPUT = ROOT / 'assets/maps/falan/east_region/blue_stilt_study/pool-water.json'


def product():
    catalog = json.loads(CATALOG.read_text())
    width, height, raw, values, bits, aliases = decode(catalog['maps']['BlueCrossgate/map/0/43500.dat'])
    proof = json.loads(CONTRACT.read_text())
    digest = lambda data: hashlib.sha256(data).hexdigest()
    assert digest(raw) == proof['source_raw_sha256'] and digest(bits) == proof['source_walk_sha256']
    native = Native()
    lots = []
    owned = set()
    for expected, count in [([125, 101], 110), ([108, 124], 108), ([48, 143], 114)]:
        lot = next(row for row in proof['source_lots'] if row['graphic'] == 1233286 and row['house_cell'] == expected)
        assert lot['eligible_for_private_datum_review'] and not lot['bridge_deck_guard_band'] and not lot['open_water_cells']
        assert lot['pure_water_cells'] == len(lot['tuples']) == count
        for row in lot['tuples']:
            x, y = row['cell']; index = y * width + x
            assert (x, y) not in owned and not bits[index >> 3] & (1 << (index & 7))
            assert values[index] == row['native_graphic'] and values[width * height + index] == row['original_pg1']
            assert aliases.get(values[index], values[index]) == row['graphic'] and 5000 <= row['graphic'] <= 5008
            assert digest(native.crop(row['graphic']).tobytes()) == row['rgba_sha256']
            owned.add((x, y))
        lots.append({'house_cell': expected, 'pure_water_cells': count, 'bounds_exclusive': lot['closed_component_bounds_exclusive'], 'tuples': lot['tuples']})
    assert len(owned) == 332
    return (json.dumps({'source': 43500, 'source_size': [width, height], 'source_raw_sha256': digest(raw), 'source_walk_sha256': digest(bits), 'source_contract_sha256': digest(CONTRACT.read_bytes()), 'lots': lots, 'original_y': -2.1, 'candidate_y': .012, 'translation': 2.112, 'scope': 'Prepared only. Three separately audited closed blue pools. Only BGwater is listed: existing PG1 props/markers remain in place and unchanged. Preserve native UV/RGBA/XZ and gameplay. Southern61,177 joins the outer region and is deliberately excluded. No runtime enrollment or route invention.'}, indent=2) + '\n').encode()


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args(); data = product()
    if args.check:
        assert OUTPUT.read_bytes() == data, 'Blue pool contract is stale'
    else:
        OUTPUT.write_bytes(data)
    print(('Verified' if args.check else 'Prepared') + ' 332 original closed water cells across three blue pools; no activation.')
