"""Reconcile the existing waterfront graphic audit with exact native PG1 tuples."""
import hashlib
import json
from pathlib import Path
from review_east_backgrounds import decode
import prepare_east_planter_review_sites as planner

ROOT=Path(__file__).resolve().parents[1]
REGION=ROOT/'build/Other Files/Asset Toolkit/East Gate Region'
OUT=REGION/'Regional Waterfront Props'
IDS=[10424,10627,10628,10632,10718,10719,10720,10721,1233156,1233167,1233168]

def build():
    usage_path=REGION/'Visual Landmarks/source-object-usage.json'
    usage=json.loads(usage_path.read_text())['graphics']
    for serial in IDS:assert usage[str(serial)]['map_count']==len(usage[str(serial)]['maps'])
    sources=sorted(set().union(*(set(usage[str(serial)]['maps'])for serial in IDS)))
    assert len(sources)==16 and sum(usage[str(serial)]['placements']for serial in IDS)==1900
    catalog=json.loads(planner.CATALOG.read_text())
    ledger={int(row['id']):row for row in json.loads((REGION/'region-checklist.json').read_text())['maps']}
    rows=[];totals={serial:0 for serial in IDS};published=None
    for ident in sources:
        w,h,raw,values,bits,aliases=decode(catalog['maps'][f'BlueCrossgate/map/0/{ident}.dat'])
        placements=[dict(serial=int(aliases.get(s,s)),cell=[i%w,i//w])for i,s in enumerate(values[w*h:])if int(aliases.get(s,s))in IDS]
        counts={str(serial):sum(p['serial']==serial for p in placements)for serial in IDS if any(p['serial']==serial for p in placements)}
        for serial,count in counts.items():totals[int(serial)]+=count
        row=dict(source=ident,runtime=int(ledger[ident]['observed']['runtime']),title=ledger[ident]['title'],size=[w,h],counts=counts,placements=placements,source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest())
        if ident==43500:published=row
        else:rows.append(row)
    assert totals=={serial:usage[str(serial)]['placements']for serial in IDS},('Reconcile source layers; do not shrink the frozen usage',totals)
    assert len(published['placements'])==684 and len(rows)==15 and sum(len(row['placements'])for row in rows)==1216
    OUT.mkdir(parents=True,exist_ok=True)
    census=dict(appearances=IDS,matched_maps=15,placements=1216,maps=rows,previously_active=published,all_source_maps=sources,all_family_placements=1900,usage_census_sha256=hashlib.sha256(usage_path.read_bytes()).hexdigest(),scope='Exact PG1reconciliation of all11graphic IDs from the existing717-map usage audit. Keep684published Minokia placements; remaining1216on15maps require current model/frame/collision/travel/visual review. No regional discovery or layout copying.')
    (OUT/'region-placement-census.json').write_text(json.dumps(census,ensure_ascii=False,indent=2)+'\n')
    planner.OUT=OUT;sites=planner.build()
    (OUT/'region-review-sites.json').write_text(json.dumps(sites,ensure_ascii=False,indent=2)+'\n')
    print('Prepared1216pending waterfront tuples/15maps;684Minokia retained;1900total/16maps.')
    print('Entry-connected candidates:',[(r['source'],r['entry_connected_candidates'])for r in sites['maps']])

if __name__=='__main__':build()
