extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Gates=preload("res://scripts/forest/forest_east_regional_gate_leaves.gd")
const GATE_REGION="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Gate Leaves/"
func family_root()->String:return GATE_REGION
func census_file()->String:return GATE_REGION+"region-placement-census.json"
func sites_file()->String:return GATE_REGION+"region-review-sites.json"
func appearance_ids()->Array:return [11077,11078]
func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 var complete=Gates.mesh(serial,g)
 if after():return complete
 var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var shell=Maps.Forms.Street.Harbor.structure();shell.box(complete.get_aabb())
 return Maps.Forms.Tina.join(old,shell.finish(),Transform3D.IDENTITY)
func deterministic_review()->bool:return true
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_east_regional_gate_leaves.gd","assets/maps/falan/east_region/regional_gate_leaves/data.json","scripts/forest/forest_east_il_gate_parts.gd","tools/prepare_east_regional_gate_leaves.py","tools/prepare_east_regional_gate_leaves.gd","tools/prepare_east_planter_review_sites.py"]
 for name in DirAccess.get_files_at(Gates.MODELS):
  if name.get_extension()in["json","png","res"]:paths.append(Gates.MODELS+name)
 return paths
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row);var renderers=[]
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial not in appearance_ids():continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var spec:Dictionary=Gates.data().graphics[str(serial)];var kind=Maps.Forms.kind(serial,false,g)
  check(g.rgba_sha256==spec.native_rgba_sha256 and g.origin==spec.origin and g.footprint==spec.footprint,"Original gate crop/origin/footprint "+str(current_source)+"/"+str(serial))
  if after():check(node.multimesh.mesh==Gates.mesh(serial,g),"Default saved native gate master "+str(current_source)+"/"+str(serial))
  else:check(node.multimesh.mesh==Maps.Forms.mesh(serial,kind,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial)),"Actual pre-change gate renderer "+str(current_source)+"/"+str(serial))
  renderers.append({"serial":serial,"kind":kind,"count":node.multimesh.instance_count,"bounds":var_to_str(node.multimesh.mesh.get_aabb())})
 observations.append({"actual_gate_renderers":renderers});return result
func review_map(row:Dictionary,sites:Dictionary,hashes:Dictionary):
 if not sites.candidates.is_empty():await super.review_map(row,sites,hashes);return
 var source=int(row.source);check(source==33298,"Only the already-recorded33298entry lacks a nearby gate stand")
 if source!=33298:return
 var first_check=checks;var first_error=errors;var first_observation=observations.size();var loaded=await load_entry(source,Vector2i(314,346));check(loaded,"Recorded original33298entry loads");var protected=protected_state()if loaded else{}
 check(loaded and protected.raw==sites.source_raw_sha256 and protected.walk==sites.source_walk_sha256,"Ownership-only gate source raw/walk remain original")
 if after():
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(family_root()+"Before/33298-checkpoint.json"));prior.protected.run_seed=int(prior.protected.run_seed);check(prior.protected==protected,"Ownership-only33298source/Native/collision/NPC/links/seed match before")
 var instances=counts_and_anchors(row)if loaded else{};var changed=Sources.changed(hashes);check(changed.is_empty(),"Ownership-only gate sources stay frozen")
 var record={"source":source,"checks":checks-first_check,"failures":errors-first_error,"chosen":{},"views":[],"captures":[],"protected":protected,"instances":instances,"normal_crossing":{"attempted":false,"reason":"No recorded original-entry-connected nearby gate review stand; no view or crossing signoff."},"observations":observations.slice(first_observation),"source_hashes":hashes,"source_changed":changed,"scope":"Original recorded33298entry ownership only. No invented route or landing. Nearby visual/crossing review remains pending."}
 var file=FileAccess.open(review_path()+"33298-checkpoint.json",FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close();print("GATE_OWNERSHIP_ONLY source=",source," checks=",record.checks," failures=",record.failures)
