"""Reuse original entry planning for the remaining native hedge variants."""
import json
from pathlib import Path
import prepare_east_planter_review_sites as planner

planner.OUT=Path(__file__).resolve().parents[1]/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/Remaining Variants'
data=planner.build()
(planner.OUT/'region-review-sites.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
for row in data['maps']:print(row['source'],'entry components',row['recorded_entry_components'],'eligible',row['entry_connected_candidates'],'selected',len(row['candidates']))
