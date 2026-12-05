extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Village=preload("res://scripts/forest/forest_east_village_props.gd")
const OUTPUT_STOCKADE="res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Preview/"
const Models=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const Parts=preload("res://scripts/forest/forest_east_ghana_stockade_parts.gd")
const Timber=preload("res://scripts/forest/forest_east_minokia_timber.gd")
var stockade:Mesh
func active()->bool:return "--active"in OS.get_cmdline_user_args()
func family_root()->String:return OUTPUT_STOCKADE
func census_file()->String:return OUTPUT_STOCKADE+"region-placement-census.json"
func sites_file()->String:return OUTPUT_STOCKADE+"region-review-sites.json"
func appearance_ids()->Array:return [11145]
func deterministic_review()->bool:return true
func after()->bool:return active()or "--candidate"in OS.get_cmdline_user_args()
func review_path()->String:return family_root()+("Active/"if active()else "Candidate/"if after()else"Before/")
func candidate(g:Dictionary)->Mesh:
 if active():return Models.mesh(g)
 if stockade==null:stockade=Parts.build(g,Models.data().graphics["11145"])
 return stockade
func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 var mesh=candidate(g)
 if after():return mesh
 var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var shell=Maps.Forms.Street.Harbor.structure();shell.box(mesh.get_aabb())
 return Maps.Forms.Tina.join(old,shell.finish(),Transform3D.IDENTITY)
func family_source_paths()->Array:return ["scripts/forest/forest_tina_street_details.gd","scripts/forest/forest_east_village_props.gd","scripts/forest/forest_tina_building_details.gd","assets/maps/falan/tina/wall-outlines.json","tests/forest-shrine/east_stockade_frame_preview.gd","scripts/forest/forest_east_ghana_stockade_parts.gd","scripts/forest/forest_east_ghana_stockade.gd","tools/prepare_east_ghana_stockade.gd","tools/prepare_east_ghana_stockade.py",Models.ROOT+"data.json",Models.ROOT+"11145.res"]
func load_entry(source:int,entry:Vector2i)->bool:
 var loaded=await super.load_entry(source,entry)
 if loaded and after()and not active():
  var changed=0;var g:Dictionary=Maps.Art.data().graphics["11145"]
  for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   if int(node.get_meta("source_graphic",0))!=11145:continue
   node.multimesh.mesh=candidate(g);changed+=node.multimesh.instance_count
  check(changed==33,"Private11145scene swaps exactly33original Ghana instances")
  check(candidate(g).get_meta("source_round_timber_count",0)==3,"Private candidate reuses the existing three round-log builder")
  observations.append({"private_stockade_preview":true,"source":source,"instances":changed,"production_assets_changed":false,"collision_changed":false,"scope":"Scene-only11145 fit and existing round-log helper. No runtime ownership change; no visual acceptance implied by tests."})
 return loaded
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row)
 if active():
  var counts={};var retained=true
  for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   var serial=int(node.get_meta("source_graphic",0))
   if serial not in Timber.IDS:continue
   counts[str(serial)]=int(counts.get(str(serial),0))+node.multimesh.instance_count
   retained=retained and node.multimesh.mesh==Timber.mesh(serial,Maps.Art.data().graphics[str(serial)])
  var expected:Dictionary=load("res://scripts/forest/forest_east_regional_timber.gd").data().maps["43600"].counts
  var expected_counts={}
  for serial in expected:expected_counts[str(serial)]=int(expected[serial])
  check(retained,"All previously active Ghana timber meshes remain exact")
  check(counts==expected_counts,"All previously active Ghana timber counts remain exact")
  check(Models.mesh(Maps.Art.data().graphics["11145"]).get_meta("source_round_timber_count",0)==3,"Active saved stockade retains three closed logs")
  observations.append({"active_default_stockade":true,"source":43600,"instances":33,"scene_swap":false,"previous_timber_counts":counts,"expected_timber_counts":expected_counts,"timber_meshes_retained":retained,"scope":"Current Main group44; no test replacement. Original protected gameplay state and normal crossing compare to actual before."})
 if not after():
  var original=true;var g:Dictionary=Maps.Art.data().graphics["11145"];var old=Maps.Forms.mesh(11145,Maps.Forms.kind(11145,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(11145))
  for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   if int(node.get_meta("source_graphic",0))==11145:original=original and node.multimesh.mesh==old
  check(original,"Before scene retains the actual unscaled stockade renderer")
 return result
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
