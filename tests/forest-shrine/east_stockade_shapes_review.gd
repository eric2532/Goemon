extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Models=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const Parts=preload("res://scripts/forest/forest_east_ghana_stockade_parts.gd")
const Timber=preload("res://scripts/forest/forest_east_minokia_timber.gd")
const OUTPUT_SHAPES="res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/"
var variant=0
func family_root()->String:return OUTPUT_SHAPES+str(variant)+"/"
func census_file()->String:return OUTPUT_SHAPES+"region-placement-census.json"
func sites_file()->String:return OUTPUT_SHAPES+"region-review-sites.json"
func appearance_ids()->Array:return [variant]
func deterministic_review()->bool:return true
func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 var complete=Models.mesh(g,serial)
 if after():return complete
 var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var shell=Maps.Forms.Street.Harbor.structure();shell.box(complete.get_aabb())
 return Maps.Forms.Tina.join(old,shell.finish(),Transform3D.IDENTITY)
func family_source_paths()->Array:
 return [get_script().resource_path,"scripts/forest/forest_tina_street_details.gd","scripts/forest/forest_east_village_props.gd","scripts/forest/forest_tina_building_details.gd","assets/maps/falan/tina/wall-outlines.json","scripts/forest/forest_east_ghana_stockade_parts.gd","scripts/forest/forest_east_ghana_stockade.gd","tools/prepare_east_stockade_shapes.gd","tools/prepare_east_stockade_shapes.py",Models.ROOT+"shapes.json",Models.ROOT+"11140.res",Models.ROOT+"11142.res",Models.ROOT+"11143.res",Models.ROOT+"11146.res"]
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row);var retained=true;var prior_counts={}
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial==variant and not after():
   var g:Dictionary=Maps.Art.data().graphics[str(serial)];var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));check(node.multimesh.mesh==old,"Before retains actual unscaled Street renderer "+str(serial))
  if serial not in Timber.IDS and serial!=11145:continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var expected=Models.mesh(g)if serial==11145 else Timber.mesh(serial,g);retained=retained and node.multimesh.mesh==expected;prior_counts[str(serial)]=int(prior_counts.get(str(serial),0))+node.multimesh.instance_count
 check(retained and prior_counts=={"11145":33,"11147":2,"11148":4},"Previously active Ghana stockade/timber masters and counts remain exact")
 observations.append({"shape_case":variant,"active":after(),"scene_swap":false,"retained_prior_counts":prior_counts,"scope":"Original43600source map. Before uses existing renderer; canonical uses default Main. Each distinct shape has independent camera and crossing evidence."});return result
func camera_choice(seed:Vector2i,bounds:AABB,second:bool)->Dictionary:
 var result=await super.camera_choice(seed,bounds,second)
 if result.has("camera"):result.target_bounds=var_to_str(bounds)
 return result
func capture_view(name:String,view:Dictionary):
 await super.capture_view(name,view)
 if not captures.is_empty()and captures[-1].name==name and view.has("target_bounds"):
  var bounds:AABB=str_to_var(view.target_bounds);var camera:Camera3D=game.camera_rig.camera;var pixels=Rect2(camera.unproject_position(bounds.get_endpoint(0)),Vector2.ZERO)
  for i in range(1,8):pixels=pixels.expand(camera.unproject_position(bounds.get_endpoint(i)))
  captures[-1].target_screen_bounds=[pixels.position.x,pixels.position.y,pixels.size.x,pixels.size.y];captures[-1].variant=variant
func run():
 var paths=review_source_paths()+[census_file(),sites_file(),"tests/forest-shrine/east_reused_planters_region_review.gd","scripts/forest/forest_east_region.gd","scripts/forest/forest_explore_routes.gd","scripts/forest/crowd/army_runtime.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib","assets/maps/falan/east_region/routes.json","assets/maps/falan/east_region/population.json"]+family_source_paths();var hashes=Sources.snapshot(paths)
 var census:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(census_file()));var plans:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(sites_file()))
 root.size=Vector2i(1440,900);root.title="Cross Gate · Stockade shape review"
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-stockade-shapes-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var original_smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=original_smoke;game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 check(game.model.seed_value==90824,"Stockade review records the deterministic original run seed")
 var rows=[]
 for row:Dictionary in census.maps:
  variant=int(row.variant);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(review_path()));var plan:Dictionary=plans.maps.filter(func(p):return int(p.variant)==variant)[0]
  await review_map(row,plan,hashes);var checkpoint=review_path()+"43600-checkpoint.json";rows.append({"variant":variant,"checkpoint":checkpoint})
 var folder=OUTPUT_SHAPES+("Canonical/"if after()else"Before/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder));var file=FileAccess.open(folder+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"captures":captures,"cases":rows,"observations":observations,"source_hashes":hashes,"source_changed":Sources.changed(hashes)},"  "));file.close();print("STOCKADE_SHAPES_REVIEW checks=",checks," failures=",errors," captures=",captures.size());await finish()
