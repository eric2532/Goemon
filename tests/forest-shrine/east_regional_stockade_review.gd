extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Stockades=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const STOCKADE_REGION="res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/Regional Rollout/"
func family_root()->String:return STOCKADE_REGION
func census_file()->String:return STOCKADE_REGION+"region-placement-census.json"
func sites_file()->String:return STOCKADE_REGION+"region-review-sites.json"
func appearance_ids()->Array:return [11140,11142,11143,11145,11146]
func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 var complete=Stockades.mesh(g,serial)
 if after()or current_source==43600:return complete
 var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var shell=Maps.Forms.Street.Harbor.structure();shell.box(complete.get_aabb())
 return Maps.Forms.Tina.join(old,shell.finish(),Transform3D.IDENTITY)
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_east_ghana_stockade.gd","scripts/forest/forest_east_ghana_stockade_parts.gd","scripts/forest/forest_east_village_props.gd","scripts/forest/forest_tina_street_details.gd","tools/prepare_east_stockade_shapes.py","tools/prepare_east_stockade_shapes.gd","tools/prepare_east_planter_review_sites.py","tests/forest-shrine/east_regional_stockade_review.gd"]
 for name in DirAccess.get_files_at(Stockades.ROOT):
  if name.get_extension()in["json","res"]:paths.append(Stockades.ROOT+name)
 if after():paths.append_array(["scripts/forest/forest_east_regional_stockades.gd","assets/maps/falan/east_region/regional_stockades/data.json","tools/prepare_east_regional_stockades.py"])
 return paths
func deterministic_review()->bool:return true
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row);var renderers=[]
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial not in appearance_ids():continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var spec:Dictionary=Stockades.data().graphics["11145"]if serial==11145 else Stockades.shape_data().graphics[str(serial)];var kind=Maps.Forms.kind(serial,false,g)
  check(g.rgba_sha256==spec.source_rgba_sha256 and g.origin==spec.origin and g.footprint==spec.footprint,"Same original stockade crop/origin/footprint "+str(current_source)+"/"+str(serial))
  if after()or current_source==43600:check(node.multimesh.mesh==Stockades.mesh(g,serial),"Current map uses saved source-specific stockade "+str(current_source)+"/"+str(serial))
  else:
   var old=Maps.Forms.mesh(serial,kind,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));check(kind=="detail_palisade"and node.multimesh.mesh==old,"Actual pre-rollout renderer uses the unscaled Street stockade "+str(current_source)+"/"+str(serial))
  renderers.append({"serial":serial,"kind":kind,"count":node.multimesh.instance_count,"bounds":var_to_str(node.multimesh.mesh.get_aabb()),"original_height_frame":Maps.Forms.HEIGHT_PER_PIXEL,"shared_builder_height_frame":Maps.Forms.Street.Harbor.PIXEL_HEIGHT})
 observations.append({"actual_stockade_renderers":renderers});return result
func camera_choice(seed:Vector2i,bounds:AABB,second:bool)->Dictionary:
 var result=await super.camera_choice(seed,bounds,second)
 if result.has("camera"):result.target_bounds=var_to_str(bounds)
 return result
func capture_view(name:String,view:Dictionary):
 await super.capture_view(name,view)
 if not captures.is_empty()and captures[-1].name==name and view.has("target_bounds"):
  var bounds:AABB=str_to_var(view.target_bounds);var camera:Camera3D=game.camera_rig.camera;var pixels=Rect2(camera.unproject_position(bounds.get_endpoint(0)),Vector2.ZERO)
  for i in range(1,8):pixels=pixels.expand(camera.unproject_position(bounds.get_endpoint(i)))
  captures[-1].target_screen_bounds=[pixels.position.x,pixels.position.y,pixels.size.x,pixels.size.y]
func review_map(row:Dictionary,sites:Dictionary,hashes:Dictionary):
 if not sites.candidates.is_empty():await super.review_map(row,sites,hashes);return
 var source=int(row.source);check(source==33298,"Only the already-recorded33298entry lacks a nearby stockade stand")
 if source!=33298:return
 var first_check=checks;var first_error=errors;var first_observation=observations.size();var loaded=await load_entry(source,Vector2i(314,346));check(loaded,"Recorded original33298entry loads");var protected=protected_state()if loaded else{}
 check(loaded and protected.raw==sites.source_raw_sha256 and protected.walk==sites.source_walk_sha256,"Ownership-only stockade source raw/walk remain original")
 if after():
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(family_root()+"Before/33298-checkpoint.json"));prior.protected.run_seed=int(prior.protected.run_seed);check(prior.protected==protected,"Ownership-only33298source/Native/collision/NPC/links/seed match before")
 var instances=counts_and_anchors(row)if loaded else{};var changed=Sources.changed(hashes);check(changed.is_empty(),"Ownership-only stockade sources stay frozen")
 var record={"source":source,"checks":checks-first_check,"failures":errors-first_error,"chosen":{},"views":[],"captures":[],"protected":protected,"instances":instances,"normal_crossing":{"attempted":false,"reason":"No recorded original-entry-connected nearby stockade review stand; no view or crossing signoff."},"observations":observations.slice(first_observation),"source_hashes":hashes,"source_changed":changed,"scope":"Original recorded33298entry ownership only. No invented route or landing. Nearby visual/crossing review remains pending."}
 var file=FileAccess.open(review_path()+"33298-checkpoint.json",FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close();print("STOCKADE_OWNERSHIP_ONLY source=",source," checks=",record.checks," failures=",record.failures)
