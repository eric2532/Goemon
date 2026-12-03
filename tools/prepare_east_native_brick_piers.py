"""Recover exact10463paint and its placements from the existing region audit."""
import hashlib
import json
from pathlib import Path
from review_east_backgrounds import Native, decode
import prepare_east_planter_review_sites as planner

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/maps/falan/east_region/native_brick_piers'
REPORT=ROOT/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Brick Piers'

def build():
    OUT.mkdir(exist_ok=True);REPORT.mkdir(exist_ok=True)
    native=Native();g=native.table[10463][0];im=native.crop(10463)
    assert im.size==(40,119)and g['origin']==[-20,-101]
    assert hashlib.sha256(im.tobytes()).hexdigest()==g['rgba_sha256']
    im.save(OUT/'10463-native.png')
    brick=[im.getpixel((x,y))for y in range(40,89)for x in range(7,32)if im.getpixel((x,y))[3]>230]
    pale=[im.getpixel((x,y))for y in range(2,28)for x in range(2,38)if (lambda c:c[3]>230 and min(c[:3])>150)(im.getpixel((x,y)))]
    assert pale
    spec=dict(origin=g['origin'],size=list(im.size),footprint=g['footprint'],rgba_sha256=g['rgba_sha256'],cap_corners=[[20,0],[0,15],[20,30],[40,15]],cap_half_width=.9375,height=3.87,shaft_half_width=.75,base_height=.36,stone_cap_thickness=.06,native_brick_rgb=[sum(c[i]for c in brick)/len(brick)/255 for i in range(3)],native_pale_rgb=[sum(c[i]for c in pale)/len(pale)/255 for i in range(3)],scope='Observed pale cap diamond and brick shaft/base; closed rear depth follows the square native cap. Front paint exact, unseen rear palette and stone-cap thickness inferred.')
    (OUT/'data.json').write_text(json.dumps(dict(appearances=[10463],graphics={'10463':spec}),ensure_ascii=False,indent=2)+'\n')
    ledger=json.loads((ROOT/'build/Other Files/Asset Toolkit/East Gate Region/region-checklist.json').read_text());catalog=json.loads((ROOT/'assets/maps/original_crossgate/east/catalog.json').read_text());maps=[];scanned=0
    for row in ledger['maps']:
        if row.get('observed',{}).get('owner')!='original_maps':continue
        source=int(row['id']);w,h,raw,v,bits,aliases=decode(catalog['maps'][f'BlueCrossgate/map/0/{source}.dat']);n=w*h;scanned+=1
        placements=[dict(serial=10463,cell=[i%w,i//w])for i,s in enumerate(v[n:])if aliases.get(s,s)==10463]
        if placements:maps.append(dict(source=source,runtime=int(row['observed']['runtime']),title=row['title'],placements=placements,counts={'10463':len(placements)},source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest()))
    assert scanned==710 and len(maps)==9 and sum(len(r['placements'])for r in maps)==106
    (REPORT/'region-placement-census.json').write_text(json.dumps(dict(appearances=[10463],maps=maps,matched_maps=9,placements=106,original_map_contexts_scanned=scanned),ensure_ascii=False,indent=2)+'\n')
    planner.OUT=REPORT;sites=planner.build()
    for row in sites['maps']:
        if row['source']==43000:
            row['candidates'][0]['normal_seed']=[282,451]
            row['candidates'][0]['second_seed']=[280,456]
            row['visual_revision']='First normal eye was inside an existing rendered wall despite passing physics/frustum diagnostics. Use alternative seeds on the original arrival-connected walk component; runtime guards still verify every stand and normal camera.'
    (REPORT/'region-review-sites.json').write_text(json.dumps(sites,ensure_ascii=False,indent=2)+'\n')
    for row in sites['maps']:print(row['source'],'original-entry candidates',row['entry_connected_candidates'])

if __name__=='__main__':build()
