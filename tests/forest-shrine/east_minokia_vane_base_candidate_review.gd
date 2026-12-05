extends "res://tests/forest-shrine/east_minokia_vane_base_before.gd"
const CANDIDATE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Stepped Bases/10721-candidate.res"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Stepped Bases/Candidate10721/"
func fixture_scope()->String:return "Private10721square-base candidate at its three original Minokia placements only. Existing12reachable eyes and original road; all other assets/default files stay active. Native upper ornaments/reverse detail retained. Source/Native/collision/48NPC/travel preserved. Not default activation or whole-map acceptance."
func additional_source_paths()->Array:return super.additional_source_paths()+[CANDIDATE,"tools/prepare_east_vane_bases.gd","tools/prepare_east_vane_base_source.py","assets/maps/falan/east_region/native_signs/vane-base.json","assets/maps/falan/east_region/native_signs/vane-base-front.png","tests/forest-shrine/east_minokia_vane_base_candidate_review.gd"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var preserved=super.prepare_candidate(state);var candidate:Mesh=load(CANDIDATE);var count_=0
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=10721:continue
  count_+=batch.multimesh.instance_count;batch.multimesh.mesh=candidate
 check(count_==3,"Only the three original10721placements preview the common square base")
 check(candidate.get_meta("minokia_vane_square_base",false)and candidate.get_meta("minokia_vane_reverse_paint",false),"Candidate retains accepted reverse metal and adds the source square plinth")
 return {"private10721base":true,"placements":count_,"preserved":preserved}
