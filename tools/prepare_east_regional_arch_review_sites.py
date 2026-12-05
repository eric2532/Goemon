"""Plan matched regional arch views from the frozen census and existing route ledger."""
import json
from pathlib import Path
import prepare_east_planter_review_sites as planner
ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Regional Gate Leaves/next-arch-gate-census.json'
OUT=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates'
if __name__=='__main__':
 census=json.loads(SOURCE.read_text());census['maps']=[r for r in census['maps']if r['source']not in[2000,2400,43500]]
 census['source_maps']=len(census['maps']);census['placements']=sum(len(r['placements'])for r in census['maps'])
 census['scope']='Selected22OriginalMaps sources/59original PG1placements from the frozen67piece/25map census. Existing Minokia5and separate Il/Alyut3remain accounted for separately; no route discovery.'
 assert(census['source_maps'],census['placements'])==(22,59)
 (OUT/'region-placement-census.json').write_text(json.dumps(census,ensure_ascii=False,indent=2)+'\n')
 planner.OUT=OUT;plans=planner.build();(OUT/'region-review-sites.json').write_text(json.dumps(plans,ensure_ascii=False,indent=2)+'\n')
 for row in plans['maps']:print(row['source'],row['title'],'entry-connected candidates',len(row['candidates']))
