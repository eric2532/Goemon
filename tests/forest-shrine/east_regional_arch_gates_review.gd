extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Arches=preload("res://scripts/forest/forest_east_minokia_arch_gates.gd")
const ARCH_REGION="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates/"
func family_root()->String:return ARCH_REGION
func census_file()->String:return ARCH_REGION+"region-placement-census.json"
func sites_file()->String:return ARCH_REGION+"region-review-sites.json"
func appearance_ids()->Array:return Arches.IDS
func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 var complete=Arches.mesh(serial,g)
 if after():return complete
 var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var shell=Maps.Forms.Street.Harbor.structure();shell.box(complete.get_aabb())
 return Maps.Forms.Tina.join(old,shell.finish(),Transform3D.IDENTITY)
func deterministic_review()->bool:return true
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_east_minokia_arch_gates.gd","scripts/forest/forest_east_il_gate_parts.gd","tools/prepare_east_minokia_arch_gates.py","tools/prepare_east_minokia_arch_gates.gd","tools/prepare_east_regional_arch_gates.py","tools/prepare_east_regional_arch_review_sites.py","scripts/forest/forest_east_regional_arch_gates.gd","assets/maps/falan/east_region/regional_arch_gates/data.json","tools/prepare_east_planter_review_sites.py"]
 for name in DirAccess.get_files_at(Arches.ROOT):
  if name.get_extension()in["json","png","res"]:paths.append(Arches.ROOT+name)
 return paths
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row);var renderers=[]
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial not in appearance_ids():continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var spec:Dictionary=Arches.data().graphics[str(serial)];var kind=Maps.Forms.kind(serial,false,g)
  check(g.rgba_sha256==spec.source_rgba_sha256 and g.origin==spec.origin and g.footprint==spec.footprint,"Original gate crop/origin/footprint "+str(current_source)+"/"+str(serial))
  if after():check(node.multimesh.mesh==Arches.mesh(serial,g),"Default saved native gate master "+str(current_source)+"/"+str(serial))
  else:check(node.multimesh.mesh==Maps.Forms.mesh(serial,kind,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial)),"Actual pre-change gate renderer "+str(current_source)+"/"+str(serial))
  renderers.append({"serial":serial,"kind":kind,"count":node.multimesh.instance_count,"bounds":var_to_str(node.multimesh.mesh.get_aabb())})
 observations.append({"actual_gate_renderers":renderers});return result
func review_map(row:Dictionary,sites:Dictionary,hashes:Dictionary):
 if not sites.candidates.is_empty():await super.review_map(row,sites,hashes);return
 # These original entries are already recorded by the regional planter/pier/route audit.
 var entries={33298:Vector2i(314,346),45013:Vector2i(93,54),46005:Vector2i(137,150)}
 var source=int(row.source);check(entries.has(source),"Ownership-only arch/gate map has a recorded original entry")
 if not entries.has(source):return
 var first_check=checks;var first_error=errors;var first_observation=observations.size();var loaded=await load_entry(source,entries[source]);check(loaded,"Recorded original entry loads "+str(source));var protected=protected_state()if loaded else{}
 check(loaded and protected.raw==sites.source_raw_sha256 and protected.walk==sites.source_walk_sha256,"Ownership-only arch/gate source raw/walk remain original "+str(source))
 if after():
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(family_root()+"Before/"+str(source)+"-checkpoint.json"));prior.protected.run_seed=int(prior.protected.run_seed);check(prior.protected==protected,"Ownership-only source/Native/collision/NPC/links/seed match before "+str(source))
 var instances=counts_and_anchors(row)if loaded else{};var changed=Sources.changed(hashes);check(changed.is_empty(),"Ownership-only arch/gate sources stay frozen")
 var record={"source":source,"checks":checks-first_check,"failures":errors-first_error,"chosen":{},"views":[],"captures":[],"protected":protected,"instances":instances,"normal_crossing":{"attempted":false,"reason":"No recorded entry-connected nearby arch/gate review stand. Original access remains intact; no view/crossing signoff."},"observations":observations.slice(first_observation),"source_hashes":hashes,"source_changed":changed,"phase":"canonical"if after()else"before","scope":"Exact original-entry ownership only. Visual and nearby crossing review remain pending; no invented route or landing."}
 var file=FileAccess.open(review_path()+str(source)+"-checkpoint.json",FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close();print("ARCH_GATE_OWNERSHIP_ONLY source=",source," checks=",record.checks," failures=",record.failures)
