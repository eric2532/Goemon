"""Guard the three already-audited direct OriginalMaps11080placements; Alyut stays separate."""
import argparse, hashlib, json
from pathlib import Path
from review_east_backgrounds import CATALOG, decode
ROOT=Path(__file__).resolve().parents[1]
CENSUS=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates/Legacy Gate Pair/Regional11080/region-placement-census.json'
OUT=ROOT/'assets/maps/falan/east_region/regional_timber/gate_11080.json'
def product():
    census=json.loads(CENSUS.read_text());catalog=json.loads(CATALOG.read_text());maps={}
    assert census['appearances']==[11080]and census['source_maps']==census['placements']==3
    for row in census['maps']:
        source=row['source'];w,h,raw,v,bits,aliases=decode(catalog['maps'][f'BlueCrossgate/map/0/{source}.dat'])
        assert [w,h]==row['size']and hashlib.sha256(raw).hexdigest()==row['source_raw_sha256']and hashlib.sha256(bits).hexdigest()==row['source_walk_sha256']
        actual=[dict(serial=11080,cell=[i%w,i//w])for i,s in enumerate(v[w*h:])if int(aliases.get(s,s))==11080]
        assert actual==row['placements']and len(actual)==1
        maps[str(source)]={k:row[k]for k in ['size','placements','source_raw_sha256','source_walk_sha256']}
    assert set(maps)=={'33000','33298','33500'}
    return(json.dumps(dict(schema=1,appearance=11080,source_maps=3,placements=3,maps=maps,census_sha256=hashlib.sha256(CENSUS.read_bytes()).hexdigest(),scope='Three exact original PG1tuples from the frozen final-box audit; existing group43 shares native_gate_11080/11080.res. Original351timber tuples and all source maps remain unchanged. Alyut fourth placement uses its separate existing owner.'),indent=2)+'\n').encode()
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--check',action='store_true');a=p.parse_args();body=product()
    if a.check:assert OUT.read_bytes()==body,'Stale original11080placement contract'
    else:OUT.write_bytes(body)
    print('Verified'if a.check else'Prepared','three original11080placements/three existing regional timber maps')
