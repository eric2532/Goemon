"""Reuse four prepared native arch/gate masters at the frozen regional PG1tuples."""
import argparse,hashlib,json
from pathlib import Path
from review_east_backgrounds import CATALOG,Native,decode
ROOT=Path(__file__).resolve().parents[1]
CENSUS=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Regional Gate Leaves/next-arch-gate-census.json'
OUT=ROOT/'assets/maps/falan/east_region/regional_arch_gates/data.json'
MODELS=ROOT/'assets/maps/falan/east_region/minokia_arch_gates/data.json'
def product():
 census=json.loads(CENSUS.read_text());models=json.loads(MODELS.read_text());catalog=json.loads(CATALOG.read_text());native=Native();maps={};pairs=0
 for serial in [11075,11076,11331,11332]:
  g=native.table[serial][0];spec=models['graphics'][str(serial)]
  assert g['rgba_sha256']==spec['source_rgba_sha256']and g['origin']==spec['origin']and g['footprint']==spec['footprint']and hashlib.sha256(native.crop(serial).tobytes()).hexdigest()==spec['source_rgba_sha256']
 for row in census['maps']:
  if row['source']in[2000,2400,43500]:continue
  source=row['source']
  for part in row['placements']:
   if part['serial']!=11332:continue
   assert any(p['serial']==11331 and p['cell']==[part['cell'][0]+4,part['cell'][1]]for p in row['placements']), 'Original arch pair must retain the verified four-cell crown spacing'
   pairs+=1
  w,h,raw,v,bits,aliases=decode(catalog['maps'][f'BlueCrossgate/map/0/{source}.dat'])
  assert hashlib.sha256(raw).hexdigest()==row['source_raw_sha256']and hashlib.sha256(bits).hexdigest()==row['source_walk_sha256']and [w,h]==row['size']
  expected={(p['cell'][0],p['cell'][1],p['serial'])for p in row['placements']};actual={(i%w,i//w,int(s))for i,s in enumerate(v[w*h:])if int(s)in[11075,11076,11331,11332]};assert actual==expected
  maps[str(source)]={k:row[k]for k in ['size','placements','counts','source_raw_sha256','source_walk_sha256']}
 assert len(maps)==22 and sum(len(m['placements'])for m in maps.values())==59 and pairs==11
 return (json.dumps(dict(schema=1,appearances=[11075,11076,11331,11332],maps=maps,source_maps=22,placements=59,paired_arches=11,geometry_source='assets/maps/falan/east_region/minokia_arch_gates/',source_census_sha256=hashlib.sha256(CENSUS.read_bytes()).hexdigest(),scope='Exact original PG1tuples only; reuse the unchanged four saved masters. Existing43500group41and separate Il/Alyut owners remain distinct. Source100/Survival excluded. No collision, actor, encounter, door, route, terrain or gameplay change.'),indent=2)+'\n').encode()
if __name__=='__main__':
 parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args();body=product()
 if args.check:assert OUT.read_bytes()==body,'Stale regional arch/gate placement guard'
 else:OUT.parent.mkdir(parents=True,exist_ok=True);OUT.write_bytes(body)
 print('Verified'if args.check else'Prepared','4native masters/59exact PG1placements/22source maps; Minokia5and Il/Alyut3remain separate')
