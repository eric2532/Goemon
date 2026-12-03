"""Preserve the original umbrella/column topiary and its eight frozen placements."""
import hashlib
import json
from collections import Counter
from pathlib import Path
from review_east_backgrounds import Native, decode
import prepare_east_planter_review_sites as planner

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/maps/falan/east_region/native_topiary'
REPORT=ROOT/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Tiered Topiary'

def linear(c):
    c=c/255
    return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4

def build():
    OUT.mkdir(exist_ok=True);REPORT.mkdir(exist_ok=True)
    native=Native();g=native.table[10464][0];im=native.crop(10464)
    assert hashlib.sha256(im.tobytes()).hexdigest()==g['rgba_sha256']
    im.save(OUT/'10464-native.png')
    green=lambda c:c[3]>230 and c[1]>c[0]*1.15 and c[1]>c[2]*1.08
    leaves=[im.getpixel((x,y))for y in range(78)for x in range(im.width)if green(im.getpixel((x,y)))]
    # Pixel enlargement reveals masonry, not roots: front base reaches about92px.
    # A0.84m square base projects6.72pxforward; its inferred floor centre is85px.
    foot=[28,85]
    brick=[im.getpixel((x,y))for y in range(82,93)for x in range(20,38)if (lambda c:c[3]>230 and not green(c) and c[0]<200 and max(c[:3])-min(c[:3])>12)(im.getpixel((x,y)))]
    pale=[im.getpixel((x,y))for y in range(70,83)for x in range(16,42)if (lambda c:c[3]>230 and c[0]>180 and c[1]>170 and c[2]>130 and not green(c))(im.getpixel((x,y)))]
    assert brick and pale
    crowns=[]
    # The stem continues inside the umbrella; disjoint image strips made a false3Dgap.
    for name,lo,hi,depth,box in [('umbrella',0,32,.65,False),('leafy_column',16,78,.72,True)]:
        xs=range(14,42)if box else range(im.width)
        pts=[(x,y)for y in range(lo,hi)for x in xs if green(im.getpixel((x,y)))]
        crowns.append(dict(name=name,rect=[min(x for x,y in pts),min(y for x,y in pts),max(x for x,y in pts)+1,max(y for x,y in pts)+1],depth_to_width=depth,soft_column=box))
    spec=dict(origin=g['origin'],size=list(im.size),footprint=g['footprint'],rgba_sha256=g['rgba_sha256'],foot_pixel=foot,base_registration='Inferred centre from the observed brick front point and0.84m square body. Original cell/origin retained.',crowns=crowns,native_leaf_mean_linear=[sum(linear(c[i])for c in leaves)/len(leaves)for i in range(3)],native_brick_rgb=[sum(c[i]for c in brick)/len(brick)/255 for i in range(3)],native_rim_rgb=[sum(c[i]for c in pale)/len(pale)/255 for i in range(3)],shape='Ivy-covered narrow masonry column with a broad leafy top, visible brick plinth and pale stone rim. No exposed wood or tree roots; the earlier root interpretation was incorrect.')
    (OUT/'data.json').write_text(json.dumps(dict(appearances=[10464],graphics={'10464':spec}),ensure_ascii=False,indent=2)+'\n')
    ledger_path=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/region-checklist.json';catalog_path=ROOT/'assets/maps/original_crossgate/east/catalog.json'
    ledger=json.loads(ledger_path.read_text());catalog=json.loads(catalog_path.read_text());maps=[];scanned=0
    for row in ledger['maps']:
        if row.get('observed',{}).get('owner')!='original_maps':continue
        source=int(row['id']);w,h,raw,v,bits,aliases=decode(catalog['maps'][f'BlueCrossgate/map/0/{source}.dat']);n=w*h;scanned+=1
        placements=[dict(serial=10464,cell=[i%w,i//w])for i,s in enumerate(v[n:])if aliases.get(s,s)==10464]
        if placements:maps.append(dict(source=source,runtime=int(row['observed']['runtime']),title=row['title'],placements=placements,counts=dict(Counter(str(p['serial'])for p in placements)),source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest()))
    assert scanned==710 and len(maps)==3 and sum(len(r['placements'])for r in maps)==8
    (REPORT/'region-placement-census.json').write_text(json.dumps(dict(appearances=[10464],maps=maps,matched_maps=3,placements=8,original_map_contexts_scanned=scanned),ensure_ascii=False,indent=2)+'\n')
    planner.OUT=REPORT;sites=planner.build()
    (REPORT/'region-review-sites.json').write_text(json.dumps(sites,ensure_ascii=False,indent=2)+'\n')
    print('Original10464:8placements/3maps; foot',foot,'crowns',crowns)
    for row in sites['maps']:print(row['source'],'original-entry candidates',row['entry_connected_candidates'])

if __name__=='__main__':build()
