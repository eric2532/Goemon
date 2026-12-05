extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Timber=preload("res://scripts/forest/forest_east_minokia_timber.gd")
const TIMBER_REGION="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Timber/Regional Rollout/"
func family_root()->String:return TIMBER_REGION
func census_file()->String:return TIMBER_REGION+"region-placement-census.json"
func sites_file()->String:return TIMBER_REGION+"region-review-sites.json"
func appearance_ids()->Array:return Timber.IDS
func deterministic_review()->bool:return true
func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 var mesh=Timber.mesh(serial,g)
 if after():return mesh
 var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var skin=Timber.East.structure();skin.box(old.get_aabb())
 return Timber.East.combine([mesh,skin.finish()])
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_east_minokia_timber.gd","tools/prepare_east_minokia_timber.py","tools/prepare_east_timber_review_sites.py","tools/prepare_east_planter_review_sites.py"]
 for name in DirAccess.get_files_at(Timber.ROOT):
  if name.get_extension()in["json","res","png"]:paths.append(Timber.ROOT+name)
 if after():paths.append_array(["scripts/forest/forest_east_regional_timber.gd","tools/prepare_east_regional_timber.py","assets/maps/falan/east_region/regional_timber/data.json"])
 return paths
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
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row);var renderers=[]
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial not in Timber.IDS:continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var source:Dictionary=Timber.data().graphics[str(serial)];var family=Maps.Forms.kind(serial,false,g)
  check(g.rgba_sha256==source.source_rgba_sha256 and g.origin==source.origin and g.footprint==source.footprint,"Same original timber crop/origin/footprint "+str(current_source)+"/"+str(serial))
  check(is_equal_approx(Maps.Forms.HEIGHT_PER_PIXEL,.045),"Existing OriginalMaps timber height frame remains0.045m/pixel")
  var prepared=node.multimesh.mesh==Timber.mesh(serial,g)
  if after()or current_source==43500:check(prepared,"Active map uses source-sized prepared timber "+str(current_source)+"/"+str(serial))
  else:
   var reference=Maps.Forms.mesh(serial,family,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));check(node.multimesh.mesh==reference and family=="prop","Same generic old timber renderer "+str(current_source)+"/"+str(serial))
  renderers.append({"serial":serial,"source_family":family,"prepared":prepared,"bounds":var_to_str(node.multimesh.mesh.get_aabb()),"count":node.multimesh.instance_count,"height_frame":Maps.Forms.HEIGHT_PER_PIXEL})
 observations.append({"actual_timber_renderers":renderers});return result
func review_map(row:Dictionary,sites:Dictionary,hashes:Dictionary):
 if not sites.candidates.is_empty():await super.review_map(row,sites,hashes);return
 # These original entries are already recorded by the regional planter/pier/route audit.
 var entries={33298:Vector2i(314,346),45013:Vector2i(93,54),46005:Vector2i(137,150)}
 var source=int(row.source);check(entries.has(source),"Ownership-only timber map has a recorded original entry")
 if not entries.has(source):return
 var first_check=checks;var first_error=errors;var first_observation=observations.size();var loaded=await load_entry(source,entries[source]);check(loaded,"Recorded original entry loads "+str(source));var protected=protected_state()if loaded else{}
 check(loaded and protected.raw==sites.source_raw_sha256 and protected.walk==sites.source_walk_sha256,"Ownership-only timber source raw/walk remain original "+str(source))
 if after():
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(family_root()+"Before/"+str(source)+"-checkpoint.json"));prior.protected.run_seed=int(prior.protected.run_seed);check(prior.protected==protected,"Ownership-only source/Native/collision/NPC/links/seed match before "+str(source))
 var instances=counts_and_anchors(row)if loaded else{};var changed=Sources.changed(hashes);check(changed.is_empty(),"Ownership-only timber sources stay frozen")
 var record={"source":source,"checks":checks-first_check,"failures":errors-first_error,"chosen":{},"views":[],"captures":[],"protected":protected,"instances":instances,"normal_crossing":{"attempted":false,"reason":"No recorded entry-connected nearby timber review stand. Original access remains intact; no view/crossing signoff."},"observations":observations.slice(first_observation),"source_hashes":hashes,"source_changed":changed,"phase":"canonical"if after()else"before","scope":"Exact original-entry ownership only. Visual and nearby crossing review remain pending; no invented route or landing."}
 var file=FileAccess.open(review_path()+str(source)+"-checkpoint.json",FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close();print("TIMBER_OWNERSHIP_ONLY source=",source," checks=",record.checks," failures=",record.failures)
