"""Prepare exact same-source timber rollout sites from the existing regional audit."""
import hashlib
import json
from pathlib import Path
from review_east_backgrounds import decode
import prepare_east_planter_review_sites as planner

ROOT=Path(__file__).resolve().parents[1]
REGION=ROOT/'build/Other Files/Asset Toolkit/East Gate Region'
OUT=REGION/'Minokia Timber/Regional Rollout'

def build():
    OUT.mkdir(parents=True,exist_ok=True)
    candidates=json.loads((REGION/'Minokia Timber/regional-candidates.json').read_text())
    ledger={int(r['id']):r for r in json.loads((REGION/'region-checklist.json').read_text())['maps']}
    catalog=json.loads(planner.CATALOG.read_text());rows=[]
    for row in candidates['maps']:
        ident=row['source'];w,h,raw,v,bits,aliases=decode(catalog['maps'][f'BlueCrossgate/map/0/{ident}.dat']);n=w*h
        placements=[dict(serial=int(aliases.get(s,s)),cell=[i%w,i//w])for i,s in enumerate(v[n:])if int(aliases.get(s,s))in [11079,11147,11148]]
        counts={str(s):sum(p['serial']==s for p in placements)for s in [11079,11147,11148]if any(p['serial']==s for p in placements)}
        assert counts==row['counts'],('Reconcile frozen audit before rollout',ident,counts,row['counts'])
        assert row['source_owner']=='original_maps'
        rows.append(dict(source=ident,runtime=int(ledger[ident]['observed']['runtime']),title=row['title'],size=[w,h],counts=counts,placements=placements,source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest()))
    assert len(rows)==33 and sum(len(r['placements'])for r in rows)==351
    census=dict(appearances=[11079,11147,11148],maps=rows,matched_maps=33,placements=351,active_maps=[43500],scope='Read-only reconciliation of frozen source audit to exact native PG1 tuples. Other32maps are candidates, not active or visually accepted; same renderer/height frame, normal roads and actual views still required.')
    (OUT/'region-placement-census.json').write_text(json.dumps(census,ensure_ascii=False,indent=2)+'\n')
    planner.OUT=OUT;sites=planner.build();(OUT/'region-review-sites.json').write_text(json.dumps(sites,ensure_ascii=False,indent=2)+'\n')
    print('Prepared33source maps/351original placements; only Minokia is active.')
    print('Entry-connected review candidates:',sum(r['entry_connected_candidates']>0 for r in sites['maps']),'maps;',sum(not r['entry_connected_candidates']for r in sites['maps']),'without a recorded connected eye.')

if __name__=='__main__':build()
