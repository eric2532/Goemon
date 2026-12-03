"""Preserve native hedge references and census the existing frozen regional owners."""
import hashlib
import json
from pathlib import Path
from collections import Counter
from review_east_backgrounds import Native, decode

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges'
ASSETS=ROOT/'assets/maps/falan/east_region/native_hedges'
IDS=[10465,10467,10468]


def build():
    OUT.mkdir(exist_ok=True);ASSETS.mkdir(exist_ok=True)
    ledger_path=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/region-checklist.json'
    catalog_path=ROOT/'assets/maps/original_crossgate/east/catalog.json'
    ledger=json.loads(ledger_path.read_text());catalog=json.loads(catalog_path.read_text());native=Native()
    graphics={}
    for serial in IDS:
        g=native.table[serial][0];im=native.crop(serial)
        greens=[(r/255,g/255,b/255)for r,g,b,a in im.getdata()if a>128 and g>r+5 and g>b+3]
        assert len(greens)>1000
        linear=lambda c:c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
        mean=[sum(linear(p[c])for p in greens)/len(greens)for c in range(3)]
        im.save(ASSETS/f'{serial}-native.png')
        graphics[str(serial)]={**g,'native_leaf_mean_linear':mean,'green_pixels':len(greens),'inferred_module_base':[2.2,.48,3.01],'inferred_crown_height':2.7}
    maps=[];low={};other=[];scanned=0
    for source in ledger['maps']:
        if source.get('observed',{}).get('owner')!='original_maps':continue
        ident=int(source['id']);path=f'BlueCrossgate/map/0/{ident}.dat';w,h,raw,values,bits,aliases=decode(catalog['maps'][path]);n=w*h;counts=Counter(values[n:]);scanned+=1
        if any(counts[s]for s in [10427,10452,10453]):low[ident]={str(s):counts[s]for s in [10427,10452,10453]if counts[s]}
        if any(counts[s]for s in [10466,10469,10470,10471]):other.append(dict(source=ident,counts={str(s):counts[s]for s in [10466,10469,10470,10471]if counts[s]}))
        placements=[dict(serial=int(s),cell=[i%w,i//w])for i,s in enumerate(values[n:])if s in IDS]
        if placements:maps.append(dict(source=ident,runtime=int(source['observed']['runtime']),title=source['title'],placements=placements,counts=dict(Counter(str(p['serial'])for p in placements)),source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest()))
    previous=json.loads((OUT.parent/'Minokia Garden Source/region-placement-census.json').read_text())
    assert low=={r['source']:r['counts']for r in previous['maps']} and len(low)==22
    inputs={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest()for p in [Path(__file__).resolve(),ledger_path,catalog_path]}
    data=dict(appearances=IDS,graphics=graphics,source_hashes=inputs,inferences=['Unseen sides, leaf-card distribution and2.2x3.01module depth are inferred within the original source cell.','Original source anchors, source bitmaps, trimmed silhouette and separate pale masonry base remain authoritative.','10466/10469/10470/10471are different remaining variants, recorded explicitly rather than excluded from the full goal.'])
    (ASSETS/'data.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
    census=dict(appearances=IDS,ledger_fixed_maps=717,original_map_contexts_scanned=scanned,maps=maps,matched_maps=len(maps),placements=sum(len(r['placements'])for r in maps),other_hedge_variants_pending=other,source_hashes=inputs,low_planter_census_reproduced=True,scope='Exact native PG1IDs in the frozen717map ledger, with all710original owners scanned. Low-bed22map/940count census independently reproduced. No route discovery, source edit or geometry activation.')
    (OUT/'region-placement-census.json').write_text(json.dumps(census,ensure_ascii=False,indent=2)+'\n')
    print('Native hedge census:',len(maps),'maps;',census['placements'],'placements; other four variants remain recorded.')


if __name__=='__main__':build()
