"""Publish original placement contracts for the already prepared timber family."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
CENSUS=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Minokia Timber/Regional Rollout/region-placement-census.json'
OUT=ROOT/'assets/maps/falan/east_region/regional_timber/data.json'

def product():
    census=json.loads(CENSUS.read_text());assert census['matched_maps']==33 and census['placements']==351
    maps={}
    for row in census['maps']:
        assert sum(row['counts'].values())==len(row['placements'])
        assert len({tuple(p['cell'])for p in row['placements']})==len(row['placements'])
        maps[str(row['source'])]={k:row[k]for k in ['size','counts','placements','source_raw_sha256','source_walk_sha256']}
    return (json.dumps(dict(schema=1,appearances=[11079,11147,11148],maps=maps,source_maps=33,placements=351,source_census_sha256=hashlib.sha256(CENSUS.read_bytes()).hexdigest(),geometry_source='assets/maps/falan/east_region/minokia_timber/',scope='Exact original PG1 placements only. Reuse the existing three immutable meshes. Original map retains source ground, collision, actors, encounters and travel.'),indent=2)+'\n').encode()

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--check',action='store_true');args=p.parse_args();body=product()
    if args.check:assert OUT.read_bytes()==body,'Stale regional timber placement contract'
    else:OUT.parent.mkdir(parents=True,exist_ok=True);OUT.write_bytes(body)
    print('Verified'if args.check else'Prepared','33source placement contracts/351original timber props; no geometry duplication.')
