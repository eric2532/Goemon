"""Choose cliff review stands from the frozen six-map census and original routes."""
import json
from pathlib import Path
import prepare_east_planter_review_sites as planner
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build/Other Files/Asset Toolkit/East Gate Region/Verification/TreeSea Ground Trace/Region'
def build():
    data = json.loads((ROOT / 'assets/maps/falan/east_region/treesea_cliffs/data.json').read_text())
    ledger = json.loads((ROOT / 'build/Other Files/Asset Toolkit/East Gate Region/region-checklist.json').read_text())
    by_id = {int(r['id']): r for r in ledger['maps']}
    routes = json.loads(planner.ROUTES.read_text())
    full, subset = [], []
    for key, row in data['maps'].items():
        source = int(key)
        placements = [dict(serial=p[2], cell=p[:2]) for p in row['placements']]
        counts = {str(s): sum(p['serial'] == s for p in placements) for s in range(13720, 13756)}
        full.append(dict(source=source, runtime=by_id[source]['observed']['runtime'], title=by_id[source]['title'], placements=placements, counts=counts))
        entries = [p[4:6] for p in routes['fixed'] if int(p[3]) == source]
        if not entries:
            entries = [p[1:3] for p in routes['fixed'] if int(p[0]) == source]
        assert entries, f'Use an original route entry for {source}'
        ranked = sorted(placements, key=lambda p: min(sum((a-b)**2 for a,b in zip(p['cell'],e)) for e in entries))
        chosen = []
        for p in ranked:
            if chosen and min(sum((a-b)**2 for a,b in zip(p['cell'],q['cell'])) for q in chosen) < 4:
                continue
            chosen.append(p)
            if len(chosen) == 40:
                break
        subset.append(dict(full[-1], placements=chosen))
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / 'region-placement-census.json').write_text(json.dumps(dict(maps=full), ensure_ascii=False))
    planning = OUT / 'Planning'; planning.mkdir(exist_ok=True)
    (planning / 'region-placement-census.json').write_text(json.dumps(dict(maps=subset), ensure_ascii=False))
    planner.OUT = planning
    plans = planner.build()
    (OUT / 'region-review-sites.json').write_text(json.dumps(plans, ensure_ascii=False, indent=2)+'\n')
    print([(r['source'], r['entry_connected_candidates'], len(r['candidates'])) for r in plans['maps']])
if __name__ == '__main__':
    build()
