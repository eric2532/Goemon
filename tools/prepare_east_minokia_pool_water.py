"""Pin only the161closed pilot-pool water tuples diagnosed against the native BG."""
import argparse
import hashlib
import json
from review_east_backgrounds import ROOT,CATALOG,Native,decode
OUT=ROOT/'assets/maps/falan/east_region/stilt_bg_pilot/pilot-water-datum.json'
def product():
    source=json.loads(CATALOG.read_text())['maps']['BlueCrossgate/map/0/43500.dat'];w,h,raw,values,bits,aliases=decode(source);n=w*h;native=Native();rows=[]
    for z in range(90,115):
        for x in range(96,120):
            index=z*w+x;code=int(values[index])
            if not 5000<=code<=5008:continue
            assert not bits[index>>3]&(1<<(index&7))
            serial=aliases.get(code,code);g=native.table[serial][0]
            rows.append({'cell':[x,z],'native_graphic':code,'graphic':serial,'original_pg1':int(values[n+index]),'rgba_sha256':g['rgba_sha256']})
    assert len(rows)==161
    digest=lambda value:hashlib.sha256(value).hexdigest()
    return (json.dumps({'source':43500,'source_size':[w,h],'source_raw_sha256':digest(raw),'source_walk_sha256':digest(bits),'source_bounds':[96,90,24,25],'tuples':rows,'pure_water_cells':161,'original_y':-2.1,'candidate_y':.012,'translation':2.112,'scope':'Only the161verified closed native-water tuples in the pilot pool; not a map-wide water/bridge/boat rule. Native sourceRGBA,UVs,footprints and all gameplay ownership remain unchanged. Runtime enrollment is separate.'},indent=2)+'\n').encode()
def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args();value=product()
    if args.check:
        if not OUT.exists()or OUT.read_bytes()!=value:raise SystemExit('Stale pilot water source contract')
    else:OUT.write_bytes(value)
    print('Verified'if args.check else'Prepared','161closed Minokia pool-water tuples; native source unchanged.')
if __name__=='__main__':main()
