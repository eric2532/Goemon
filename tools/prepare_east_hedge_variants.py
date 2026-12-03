"""Prepare the four remaining native hedge bindings from the frozen map audit."""
import hashlib
import json
from collections import Counter
from pathlib import Path
from review_east_backgrounds import Native, decode

ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges'
OUT=BASE/'Remaining Variants'
ASSETS=ROOT/'assets/maps/falan/east_region/native_hedges/variants'
IDS=[10466,10469,10470,10471]


def build():
    OUT.mkdir(exist_ok=True);ASSETS.mkdir(exist_ok=True)
    ledger_path=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/region-checklist.json'
    catalog_path=ROOT/'assets/maps/original_crossgate/east/catalog.json'
    ledger=json.loads(ledger_path.read_text());catalog=json.loads(catalog_path.read_text());native=Native();graphics={}
    for serial in IDS:
        g=native.table[serial][0];im=native.crop(serial)
        assert hashlib.sha256(im.tobytes()).hexdigest()==g['rgba_sha256']
        greens=[(r/255,g/255,b/255)for r,g,b,a in im.getdata()if a>128 and g>r+5 and g>b+3]
        assert len(greens)>1000
        linear=lambda c:c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
        mean=[sum(linear(p[c])for p in greens)/len(greens)for c in range(3)]
        im.save(ASSETS/f'{serial}-native.png')
        graphics[str(serial)]={**g,'native_leaf_mean_linear':mean,'green_pixels':len(greens),
            'shape':'x_run'if serial==10466 else'z_junction'if serial==10470 else'corner_positive'if serial==10469 else'corner_negative',
            'inferred_base':[3.01,.48,2.2]if serial==10466 else[2.2,.48,3.01]if serial==10470 else[2.6,.48,2.6],
            'inferred_center':[.2,0,.2]if serial==10469 else[-.2,0,.2]if serial==10471 else[0,0,0]}
    maps=[];old_counts={};scanned=0
    for source in ledger['maps']:
        if source.get('observed',{}).get('owner')!='original_maps':continue
        ident=int(source['id']);w,h,raw,values,bits,aliases=decode(catalog['maps'][f'BlueCrossgate/map/0/{ident}.dat']);n=w*h;scanned+=1
        old=Counter(str(s)for s in values[n:]if s in[10465,10467,10468])
        if old:old_counts[ident]=dict(old)
        placements=[dict(serial=int(s),cell=[i%w,i//w])for i,s in enumerate(values[n:])if s in IDS]
        if placements:maps.append(dict(source=ident,runtime=int(source['observed']['runtime']),title=source['title'],placements=placements,counts=dict(Counter(str(p['serial'])for p in placements)),source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest()))
    previous=json.loads((BASE/'region-placement-census.json').read_text());assert old_counts=={r['source']:r['counts']for r in previous['maps']}
    assert {r['source']:r['counts']for r in maps}=={r['source']:r['counts']for r in previous['other_hedge_variants_pending']}
    assert scanned==710 and len(maps)==10 and sum(len(r['placements'])for r in maps)==1262
    inputs={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest()for p in[Path(__file__).resolve(),ledger_path,catalog_path]}
    original={str(s):hashlib.sha256((ASSETS.parent/f'{s}.res').read_bytes()).hexdigest()for s in[10465,10467,10468]}
    data=dict(appearances=IDS,graphics=graphics,source_hashes=inputs,accepted_resources=original,
        inferences=['10466retains the source X-oriented straight run. Other variants reuse the existing dense volume for bounded junction/corner depth within the original cell.','Native pixels, source origins, anchors and original closed-walk cells remain unchanged; unseen back faces and compact corner depth are inferred.','Existing three hedge resources remain byte-identical.'])
    (ASSETS/'data.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
    census=dict(appearances=IDS,maps=maps,matched_maps=10,placements=1262,original_map_contexts_scanned=710,ledger_fixed_maps=717,source_hashes=inputs,accepted_resources=original,
        source_census_reproduced=True,whole_family_maps=len(set(old_counts)|{r['source']for r in maps}),whole_family_placements=1426+1262,
        scope='Exact remaining four IDs from the frozen audit. Ten maps contain these1262pieces; eleven contain the full seven-IDfamily. No route discovery or geometry activation.')
    (OUT/'region-placement-census.json').write_text(json.dumps(census,ensure_ascii=False,indent=2)+'\n')
    print('Remaining native hedges:1262placements/10maps; full family2688/11; existing1426census reproduced.')


if __name__=='__main__':build()
