"""Reuse the frozen gate census and existing route/walk review planner; no rediscovery."""
import json
from pathlib import Path
import prepare_east_planter_review_sites as planner
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Regional Gate Leaves'
SOURCE=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/Regional Rollout/next-gate-parts-census.json'
if __name__=='__main__':
 census=json.loads(SOURCE.read_text());census['maps']=[dict(r,runtime=r['source'])for r in census['maps']if r['source']!=2000]
 assert len(census['maps'])==6 and sum(len(r['placements'])for r in census['maps'])==19
 (OUT/'region-placement-census.json').write_text(json.dumps(census,ensure_ascii=False,indent=2)+'\n')
 planner.OUT=OUT;plan=planner.build();(OUT/'region-review-sites.json').write_text(json.dumps(plan,ensure_ascii=False,indent=2)+'\n')
 for r in plan['maps']:print(r['source'],r['title'],'entry-connected candidates',len(r['candidates']))
