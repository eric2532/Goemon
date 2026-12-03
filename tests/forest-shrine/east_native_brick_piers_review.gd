extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Piers=preload("res://scripts/forest/forest_east_native_brick_piers.gd")
const PIERS_BASE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Brick Piers/"
func family_root()->String:return PIERS_BASE+"Region/"
func census_file()->String:return PIERS_BASE+"region-placement-census.json"
func sites_file()->String:return PIERS_BASE+"region-review-sites.json"
func appearance_ids()->Array:return [10463]
func prepared_mesh(_serial:int,g:Dictionary)->Mesh:return Piers.mesh(g)
func deterministic_review()->bool:return true
func candidate()->bool:return "--candidate"in OS.get_cmdline_user_args()
func review_path()->String:return family_root()+("Candidate/"if candidate()else"Canonical/"if after()else"Before/")
func load_entry(source:int,entry:Vector2i)->bool:
 var loaded=await super.load_entry(source,entry)
 if loaded and candidate():
  for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   if int(node.get_meta("source_graphic",0))==10463:node.multimesh.mesh=prepared_mesh(10463,Maps.Art.data().graphics["10463"])
 return loaded
func review_map(row:Dictionary,sites:Dictionary,hashes:Dictionary):
 if not sites.candidates.is_empty():await super.review_map(row,sites,hashes);return
 var source=int(row.source);var entries={33298:Vector2i(314,346),46005:Vector2i(137,150)};check(entries.has(source),"Unresolved pier view uses a previously recorded original entry")
 if not entries.has(source):return
 var first_check=checks;var first_error=errors;var first_observation=observations.size();var loaded=await load_entry(source,entries[source]);check(loaded,"Recorded entry loads for pier ownership-only review "+str(source))
 var protected=protected_state()if loaded else{};check(loaded and protected.raw==sites.source_raw_sha256 and protected.walk==sites.source_walk_sha256,"Unresolved view still preserves original source raw/walk "+str(source))
 if after():
  var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(family_root()+"Before/"+str(source)+"-checkpoint.json"));before.protected.run_seed=int(before.protected.run_seed);check(before.protected==protected,"Ownership-only source/Native/obstacles/NPC/links/seed match before "+str(source))
 var instances=counts_and_anchors(row)if loaded else{};var changed=Sources.changed(hashes);check(changed.is_empty(),"Ownership-only pier sources stay frozen")
 var record={"source":source,"checks":checks-first_check,"failures":errors-first_error,"chosen":{},"views":[],"captures":[],"protected":protected,"instances":instances,"normal_crossing":{"attempted":false,"reason":"All piers lie beyond the recorded arrival component's planned nearby camera stands. Do not substitute a fake landing or claim a crossing beside them."},"observations":observations.slice(first_observation),"source_hashes":hashes,"source_changed":changed,"phase":"canonical"if after()else"before","scope":"Ownership-only at the exact previously recorded original entry. No pier view/route quality claim; reachable visual review remains pending."}
 var file=FileAccess.open(review_path()+str(source)+"-checkpoint.json",FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close();print("BRICK_PIER_OWNERSHIP_ONLY source=",source," checks=",record.checks," failures=",record.failures)
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row);var records=[]
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",0))==10463:records.append({"node":str(node.get_path()),"actual_bounds":var_to_str(node.multimesh.mesh.get_aabb()),"surfaces":node.multimesh.mesh.get_surface_count(),"source_kind":Maps.Forms.kind(10463,false,Maps.Art.data().graphics["10463"]),"native_brick_pier":node.multimesh.mesh.get_meta("native_brick_pier",0)})
 observations.append({"actual_brick_pier_renderer":records});return result
func family_source_paths()->Array:return ["scripts/forest/forest_east_native_brick_piers.gd","tools/prepare_east_native_brick_piers.gd","tools/prepare_east_native_brick_piers.py",Piers.ROOT+"data.json",Piers.ROOT+"10463-native.png",Piers.ROOT+"10463.res","build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/Region/Canonical/46005-checkpoint.json","build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/Region/Canonical/33298-checkpoint.json"]
