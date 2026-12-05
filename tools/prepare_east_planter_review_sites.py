"""Select original-entry-connected review stands from the frozen planter/route census."""
import collections
import hashlib
import json
from pathlib import Path
from review_east_backgrounds import decode

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source'
CATALOG=ROOT/'assets/maps/original_crossgate/east/catalog.json'
ROUTES=ROOT/'assets/maps/falan/east_region/routes.json'


def build():
    census=json.loads((OUT/'region-placement-census.json').read_text())
    catalog=json.loads(CATALOG.read_text());routes=json.loads(ROUTES.read_text());rows=[]
    for row in census['maps']:
        source=row['source'];path=f'BlueCrossgate/map/0/{source}.dat'
        w,h,raw,values,bits,aliases=decode(catalog['maps'][path])
        is_open=lambda p:0<=p[0]<w and 0<=p[1]<h and bool(bits[(p[1]*w+p[0])>>3]&(1<<((p[1]*w+p[0])&7)))
        def nearest(point, allowed=None):
            for radius in range(9):
                choices=[(point[0]+x,point[1]+y)for y in range(-radius,radius+1)for x in range(-radius,radius+1)]
                choices.sort(key=lambda p:(p[0]-point[0])**2+(p[1]-point[1])**2)
                for p in choices:
                    if is_open(p) and (allowed is None or p in allowed):return p
            return None
        entries=[]
        for warp in routes['fixed']:
            if int(warp[3])==source:entries.append(dict(cell=warp[4:6],kind='original fixed-warp landing',from_source=int(warp[0])))
        for section in ['inline_warps','event_links']:
            for warp in routes[section]:
                if int(warp.get('target',-1))==source and warp.get('landing'):entries.append(dict(cell=warp['landing'],kind=section,from_source=int(warp['source'])))
        if not entries:
            for warp in routes['fixed']:
                if int(warp[0])==source:entries.append(dict(cell=warp[1:3],kind='original outgoing connection approach',to_source=int(warp[3])))
        components=[];assigned=set()
        for entry in entries:
            seed=nearest(tuple(entry['cell']))
            if seed is None or seed in assigned:continue
            connected={seed};todo=collections.deque([seed])
            while todo:
                x,y=todo.popleft()
                for p in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
                    if p not in connected and is_open(p):connected.add(p);todo.append(p)
            assigned.update(connected);components.append((entry,seed,connected))
        candidates=[]
        for plant in row['placements']:
            p=tuple(plant['cell'])
            for entry,seed,connected in components:
                at=nearest(p,connected)
                if at is None:continue
                normal=nearest((p[0]-3,p[1]+2),connected);second=nearest((p[0]+3,p[1]+2),connected)
                if normal is None or second is None:continue
                candidates.append(dict(serial=plant['serial'],cell=list(p),entry=entry,entry_safe_cell=list(seed),entry_component_cells=len(connected),normal_seed=list(normal),second_seed=list(second),score=(p[0]-seed[0])**2+(p[1]-seed[1])**2))
                break
        candidates.sort(key=lambda p:p['score'])
        southern_planter=source==33219 and any(p['serial']==10452 and p['cell']==[29,23] for p in candidates)
        if southern_planter:
            southern=next(p for p in candidates if p['serial']==10452 and p['cell']==[29,23])
            candidates.remove(southern);candidates.insert(0,southern)
        chosen=[]
        for candidate in candidates:
            if len(candidates)>5 and chosen and all(sum((a-b)**2 for a,b in zip(candidate['cell'],prior['cell']))<9 for prior in chosen):continue
            chosen.append(candidate)
            if len(chosen)==5:break
        rows.append(dict(source=source,runtime=row['runtime'],title=row['title'],counts=row['counts'],source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest(),recorded_entry_components=len(components),entry_connected_candidates=len(candidates),candidates=chosen))
        if southern_planter:rows[-1]['visual_revision']='Prefer southern pair because original northern images are obscured by a rendered bridge rail despite a clear physics ray. Camera and collision remain unchanged.'
    inputs={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest()for p in [CATALOG,ROUTES,OUT/'region-placement-census.json']}
    return dict(maps=rows,matched_maps=len(rows),source_hashes=inputs,scope='Review planning from existing fixed-map/route records and original walk masks only. Runtime collision, camera framing, actor/link preservation and actual images remain required. No route discovery or terrain edit.')


if __name__=='__main__':
    data=build();(OUT/'region-review-sites.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
    for row in data['maps']:print(row['source'],'entry components',row['recorded_entry_components'],'eligible',row['entry_connected_candidates'],'selected',len(row['candidates']))
