extends "res://tests/forest-shrine/east_minokia_stable_stalls_replay.gd"
const Stalls=preload("res://scripts/forest/forest_east_minokia_stalls.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/Canonical/"
func fixture_scope()->String:return "Default43500stable11082with cached separate feeding objects. No private swap. Exact four source-connected detail cameras replayed; original road/Native/collision/48NPC/travel retained. Shared shed arrays have independent CPU equality proof. Close crops are detail evidence, not full-building framing."
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_east_minokia_stalls.gd","assets/maps/falan/east_region/stable_stalls/surfaces.png","assets/maps/falan/east_region/stable_stalls/source.json","tools/prepare_east_stable_stalls.py","build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/Before Matched/review.json"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var preserved=super.prepare_candidate(state);var g:Dictionary=Maps.Art.data().graphics["11082"];var expected=Stable.mesh(g);var count_=0;var at=Maps.point(43500,Vector2i(135,110))
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=11082:continue
  check(batch.multimesh.mesh==expected,"Default stable uses the cached separated feeding objects")
  for i in batch.multimesh.instance_count:
   count_+=1;check((batch.transform*batch.multimesh.get_instance_transform(i)).is_equal_approx(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))),"Original stable source anchor, scale and orientation remain exact")
 check(count_==1 and expected.get_meta("stable_stall_buckets",[]).size()==3 and expected.get_meta("stable_horse_heads",0)==3,"One original stable contains its three original feeding bays")
 check(expected.get_meta("stable_rectangular_detail_cards",-1)==0,"Old combined rectangular horse/bucket/floor pictures are absent")
 var green:Dictionary=game.world.map_features.get_meta("minokia_green_tower_compounds",{})
 check(green.get("houses",0)==3 and green.get("changed_bg_tuples",0)==171,"Accepted northern green-tower cottages stay active")
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Detail Depth/Before Matched/review.json"));check(before.failures==0 and before.captures.size()==4,"Four current matched before views are retained")
 return {"default_stable_stalls":true,"original_anchor_count":count_,"private_swap":false,"preserved_owners":preserved}
