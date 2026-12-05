"""Reconcile the one pending direct stable with its frozen native source census."""
import hashlib
import json
from collections import deque
from pathlib import Path
from review_east_backgrounds import decode
import prepare_east_planter_review_sites as planner

ROOT=Path(__file__).resolve().parents[1]
REGION=ROOT/'build/Other Files/Asset Toolkit/East Gate Region'
OUT=REGION/'Alyut Stable/Regional43000'

def build():
    frozen=json.loads((REGION/'Visual Landmarks/Remaining Fallback Audit/final-boxes.json').read_text())
    row=next(r for r in frozen['runtime_dispatch_delegates'] if r['graphic']==11082)
    assert not row['remaining_contexts']
    assert {int(r['context']['map']):int(r['context']['count']) for r in row['resolved_runtime_contexts']}=={43000:1,43500:1}
    catalog=json.loads(planner.CATALOG.read_text())
    w,h,raw,values,bits,aliases=decode(catalog['maps']['BlueCrossgate/map/0/43000.dat'])
    placements=[dict(serial=11082,cell=[i%w,i//w]) for i,s in enumerate(values[w*h:]) if int(aliases.get(s,s))==11082]
    assert len(placements)==1
    ledger=json.loads((REGION/'region-checklist.json').read_text())
    source=next(r for r in ledger['maps'] if int(r['id'])==43000)
    census=dict(appearances=[11082],matched_maps=1,placements=1,maps=[dict(source=43000,runtime=int(source['observed']['runtime']),title=source['title'],size=[w,h],counts={'11082':1},placements=placements,source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest())],scope='Existing frozen11082contexts: Minokia43500already repaired; direct43000pending same source. Separate Alyut2400context remains under its legacy owner. Exact PG1tuple only; no routes invented or full-region discovery repeated.')
    OUT.mkdir(parents=True,exist_ok=True)
    (OUT/'region-placement-census.json').write_text(json.dumps(census,ensure_ascii=False,indent=2)+'\n')
    planner.OUT=OUT
    sites=planner.build()
    if not sites['maps'][0]['candidates']:
        routes=json.loads(planner.ROUTES.read_text())
        assert [43500,144,113,43000,512,841] in routes['fixed']
        opened=lambda p:0<=p[0]<w and 0<=p[1]<h and bool(bits[(p[1]*w+p[0])>>3]&(1<<((p[1]*w+p[0])&7)))
        seed=(512,841)
        assert opened(seed)
        connected={seed};todo=deque([seed])
        while todo:
            x,y=todo.popleft()
            for p in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
                if p not in connected and opened(p):connected.add(p);todo.append(p)
        nearest=lambda target:min(connected,key=lambda p:((p[0]-target[0])**2+(p[1]-target[1])**2,p))
        cell=placements[0]['cell'];normal=nearest((cell[0]-3,cell[1]+2));second=nearest((cell[0]+10,cell[1]+6))
        assert max(max(abs(p[i]-cell[i])for i in range(2))for p in [normal,second])<=24
        candidate=dict(serial=11082,cell=cell,entry=dict(cell=list(seed),kind='original fixed-warp landing',from_source=43500),entry_safe_cell=list(seed),entry_component_cells=len(connected),normal_seed=list(normal),second_seed=list(second),score=(cell[0]-seed[0])**2+(cell[1]-seed[1])**2)
        sites['maps'][0].update(candidates=[candidate],entry_connected_candidates=1,large_footprint_seed_note='The small-prop planner eight-cell seed search missed the front of this3x8stable. Both replacement seeds belong to the exact original Minokia exit component; existing camera/physics/visibility review still required.')
    (OUT/'region-review-sites.json').write_text(json.dumps(sites,ensure_ascii=False,indent=2)+'\n')
    print('Prepared one original43000stable tuple:',placements[0]['cell'])

if __name__=='__main__':build()
