"""Recover native board bounds and reuse the frozen regional map census."""
import hashlib
import json
from collections import Counter
from pathlib import Path
from review_east_backgrounds import Native, decode
from recover_venoa_walls import native_without_ground_shadow

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/maps/falan/east_region/native_noticeboards'
REPORT=ROOT/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Noticeboards'
IDS=[10413,10415,10416]
FEET={10413:[(3,40,11,61),(20,55,30,68)],10415:[(0,66,12,84),(29,84,44,99)],10416:[(0,85,11,98),(29,64,44,82)]}

def build():
    OUT.mkdir(exist_ok=True);REPORT.mkdir(exist_ok=True);native=Native();graphics={}
    prior=json.loads((ROOT/'assets/maps/falan/east_region/classic_architecture/data.json').read_text())['graphics']
    for serial in IDS:
        g=native.table[serial][0];im=native.crop(serial);digest=hashlib.sha256(im.tobytes()).hexdigest();assert digest==g['rgba_sha256']
        clean,shadow=native_without_ground_shadow(im)
        if str(serial) in prior:assert list(clean.getbbox())==prior[str(serial)]['visible']
        im.save(OUT/f'{serial}-native.png')
        feet=[]
        for left,top,right,bottom in FEET[serial]:
            points=[(x,y)for y in range(top,bottom)for x in range(left,right)if im.getpixel((x,y))[3]>230 and max(im.getpixel((x,y))[:3])-min(im.getpixel((x,y))[:3])>3]
            low=max(y for x,y in points);xs=[x for x,y in points if y>=low-3];feet.append([sum(xs)/len(xs),low])
        graphics[str(serial)]=dict(origin=g['origin'],footprint=g['footprint'],size=list(im.size),visible=list(clean.getbbox()),source_rgba_sha256=digest,removed_review_shadow_pixels=len(shadow),source_axis='x'if serial==10416 else'z',master='forest_falan_street_details.prepare',feet_pixels=feet,foot_sample_rects=FEET[serial],fit='Visible foot contact colors and structural top; remaining checkerboard shadows/transparent poster padding never set scale.')
        if serial==10413:graphics[str(serial)].update(native_board_width_pixels=31,native_poster_width_pixels=29)
    ledger_path=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/region-checklist.json';catalog_path=ROOT/'assets/maps/original_crossgate/east/catalog.json'
    ledger=json.loads(ledger_path.read_text());catalog=json.loads(catalog_path.read_text());maps=[];scanned=0
    for row in ledger['maps']:
        if row.get('observed',{}).get('owner')!='original_maps':continue
        source=int(row['id']);w,h,raw,v,bits,aliases=decode(catalog['maps'][f'BlueCrossgate/map/0/{source}.dat']);n=w*h;scanned+=1
        placements=[dict(serial=aliases.get(s,s),cell=[i%w,i//w])for i,s in enumerate(v[n:])if aliases.get(s,s)in IDS]
        if placements:maps.append(dict(source=source,runtime=int(row['observed']['runtime']),title=row['title'],placements=placements,counts=dict(Counter(str(p['serial'])for p in placements)),source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest()))
    assert scanned==710 and len(maps)==8 and sum(len(r['placements'])for r in maps)==11
    inputs={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest()for p in [Path(__file__).resolve(),ledger_path,catalog_path]}
    data=dict(appearances=IDS,graphics=graphics,source_hashes=inputs,scope='Whole existing Falan wood/metal boards; source-specific orientation and visible bounds. No original pixel, footprint, placement, collision or route edit.')
    (OUT/'data.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
    (REPORT/'region-placement-census.json').write_text(json.dumps(dict(appearances=IDS,maps=maps,matched_maps=8,placements=11,original_map_contexts_scanned=scanned,source_hashes=inputs,scope=data['scope']),ensure_ascii=False,indent=2)+'\n')
    print('Prepared exact three native board references;11original placements/8maps. No activation.')

if __name__=='__main__':build()
