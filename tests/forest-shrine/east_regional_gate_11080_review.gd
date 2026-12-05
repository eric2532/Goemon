extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Gate=preload("res://scripts/forest/forest_east_gate_11080.gd")
const FAMILY="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates/Legacy Gate Pair/Regional11080/"
func family_root()->String:return FAMILY
func census_file()->String:return FAMILY+"region-placement-census.json"
func sites_file()->String:return FAMILY+"region-review-sites.json"
func appearance_ids()->Array:return [11080]
func deterministic_review()->bool:return true
func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 var model=Gate.mesh(g)
 if after():return model
 var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var shell=Maps.Forms.Street.Harbor.structure();shell.box(model.get_aabb())
 return Maps.Forms.Tina.join(old,shell.finish(),Transform3D.IDENTITY)
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_east_gate_11080.gd","tools/prepare_east_gate_11080.py","tools/prepare_east_gate_11080.gd","tools/prepare_east_gate_11080_placements.py","scripts/forest/forest_east_regional_timber.gd","assets/maps/falan/east_region/regional_timber/data.json","assets/maps/falan/east_region/regional_timber/gate_11080.json"]
 for name in DirAccess.get_files_at(Gate.ROOT):
  if name.get_extension()in["json","png","res"]:paths.append(Gate.ROOT+name)
 return paths
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row)
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",0))!=11080:continue
  var g:Dictionary=Maps.Art.data().graphics["11080"];var spec=Gate.data();var kind=Maps.Forms.kind(11080,false,g)
  check(g.rgba_sha256==spec.source_rgba_sha256 and Vector2(g.origin[0],g.origin[1])==Vector2(spec.origin[0],spec.origin[1])and Vector2(g.footprint[0],g.footprint[1])==Vector2(spec.footprint[0],spec.footprint[1]),"Original11080crop/origin/footprint "+str(current_source))
  check(node.multimesh.mesh==(Gate.mesh(g)if after()else Maps.Forms.mesh(11080,kind,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(11080))),"Actual default11080renderer "+str(current_source))
  observations.append({"source":current_source,"serial":11080,"old_renderer_kind":kind,"actual_bounds":var_to_str(node.multimesh.mesh.get_aabb()),"saved_native_master":after()})
 return result
func review_map(row:Dictionary,sites:Dictionary,hashes:Dictionary):
 if not sites.candidates.is_empty():await super.review_map(row,sites,hashes);return
 var source=int(row.source);check(source==33298,"Ownership-only11080map has its recorded original entry")
 if source!=33298:return
 var first_check=checks;var first_error=errors;var loaded=await load_entry(source,Vector2i(314,346));check(loaded,"Recorded original33298entry loads");var protected=protected_state()if loaded else{}
 check(loaded and protected.raw==sites.source_raw_sha256 and protected.walk==sites.source_walk_sha256,"Ownership-only11080raw/walk stay original")
 if after():
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(FAMILY+"Before/33298-checkpoint.json"));prior.protected.run_seed=int(prior.protected.run_seed);check(prior.protected==protected,"Ownership-only11080gameplay payload equals before")
 var instances=counts_and_anchors(row)if loaded else{};check(Sources.changed(hashes).is_empty(),"Ownership-only11080source pins stay frozen")
 var record={"source":source,"checks":checks-first_check,"failures":errors-first_error,"chosen":{},"views":[],"captures":[],"protected":protected,"instances":instances,"normal_crossing":{"attempted":false,"reason":"No recorded original-entry-connected nearby11080stand; no invented landing or route."},"source_hashes":hashes,"source_changed":Sources.changed(hashes),"phase":"canonical"if after()else"before","scope":"Recorded original-entry ownership only; no nearby visual/crossing signoff."}
 var file=FileAccess.open(review_path()+"33298-checkpoint.json",FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close()
