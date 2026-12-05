"""Publish placement guards for the already prepared five stockade masters."""
import argparse,hashlib,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
CENSUS=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/Regional Rollout/region-placement-census.json'
OUT=ROOT/'assets/maps/falan/east_region/regional_stockades/data.json'
def product():
 c=json.loads(CENSUS.read_text());assert(c['source_maps'],c['placements'])==(27,1036);maps={}
 for row in c['maps']:
  assert row['source']not in[100,2000,2400]
  assert len(row['placements'])==sum(row['counts'].values()) and len({tuple(p['cell'])for p in row['placements']})==len(row['placements'])
  maps[str(row['source'])]={k:row[k]for k in ['size','counts','placements','source_raw_sha256','source_walk_sha256']}
 return(json.dumps(dict(schema=1,appearances=[11140,11142,11143,11145,11146],source_maps=27,placements=1036,maps=maps,source_census_sha256=hashlib.sha256(CENSUS.read_bytes()).hexdigest(),geometry_source='assets/maps/falan/east_region/ghana_stockade/',scope='Exact original PG1tuples only. Reuse five prepared source-specific masters. Source100/Survival and separate Il/Alyut owners excluded. No route, actor, encounter, collision or terrain edit.'),indent=2)+'\n').encode()
if __name__=='__main__':
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--check',action='store_true');args=p.parse_args();body=product()
 if args.check:assert OUT.read_bytes()==body,'Stale regional stockade placement contract'
 else:OUT.parent.mkdir(parents=True,exist_ok=True);OUT.write_bytes(body)
 print('Verified'if args.check else'Prepared','27source contracts/1036original stockade placements; no geometry duplication')
