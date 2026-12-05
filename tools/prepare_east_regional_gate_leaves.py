"""Original11077/11078gate masters and bounded regional placement contracts."""
import argparse,hashlib,json
from pathlib import Path
from PIL import Image
from review_east_backgrounds import Native,CATALOG,decode
ROOT=Path(__file__).resolve().parents[1];ART=ROOT/'assets/maps/falan/east_region/il_gate_parts';OUT=ROOT/'assets/maps/falan/east_region/regional_gate_leaves/data.json';CENSUS=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/Regional Rollout/next-gate-parts-census.json'
def product():
 n=Native();specs=json.loads((ART/'data.json').read_text())['graphics'];graphics={}
 for serial in [11077,11078]:
  spec=specs[str(serial)];g=n.table[serial][0];original=n.crop(serial);native=Image.open(ART/f'{serial}-native.png').convert('RGBA');assert original.tobytes()==native.tobytes()and g['rgba_sha256']==spec['native_rgba_sha256'];assert g['origin']==spec['origin']and g['footprint']==spec['footprint']
  parts=[Image.open(ART/f'{serial}-{part}.png').convert('RGBA')for part in ['leaf-front','post-front','ground']]
  for p,rgba in enumerate(native.getdata()):
   values=[im.getdata()[p]for im in parts];assert all(v[:3]==rgba[:3]for v in values)and sum(v[3]for v in values)==rgba[3]
  graphics[str(serial)]={k:spec[k]for k in ['native_rgba_sha256','origin','footprint','size']}
 c=json.loads(CENSUS.read_text());catalog=json.loads(CATALOG.read_text());maps={}
 for row in c['maps']:
  if row['source']==2000:continue
  w,h,raw,values,bits,aliases=decode(catalog['maps'][f"BlueCrossgate/map/0/{row['source']}.dat"]);assert hashlib.sha256(raw).hexdigest()==row['source_raw_sha256']and hashlib.sha256(bits).hexdigest()==row['source_walk_sha256'];assert all(int(values[w*h+p['cell'][1]*w+p['cell'][0]])==p['serial']for p in row['placements']);maps[str(row['source'])]=dict(size=[w,h],**{k:row[k]for k in ['placements','counts','source_raw_sha256','source_walk_sha256']})
 assert len(maps)==6 and sum(len(m['placements'])for m in maps.values())==19
 return(json.dumps(dict(schema=1,graphics=graphics,maps=maps,source_maps=6,placements=19,source_census_sha256=hashlib.sha256(CENSUS.read_bytes()).hexdigest(),geometry_source='assets/maps/falan/east_region/il_gate_parts/',scope='Reuse the two original Il leaf/post masters at exact OriginalMaps PG1tuples. Source2000has a separate existing owner, reviewed separately. Source100/Survival excluded; no actor/route/collision edit.'),indent=2)+'\n').encode()
if __name__=='__main__':
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--check',action='store_true');args=p.parse_args();body=product()
 if args.check:assert OUT.read_bytes()==body,'Stale regional gate-leaf contract'
 else:OUT.parent.mkdir(parents=True,exist_ok=True);OUT.write_bytes(body)
 print('Verified'if args.check else'Prepared','two intact native partitions and19exact gate-leaf placements on6OriginalMaps sources')
