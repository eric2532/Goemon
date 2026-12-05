extends "res://tests/forest-shrine/east_stockade_shapes_review.gd"
const CLOSE_ROOT="res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/Close/"
func after()->bool:return true
func family_root()->String:return CLOSE_ROOT+str(variant)+"/"
func family_source_paths()->Array:return super.family_source_paths()+["tests/forest-shrine/east_stockade_shapes_review.gd"]
func review_map(row:Dictionary,_sites:Dictionary,hashes:Dictionary):
 var source=43600;var first_check=checks;var first_error=errors;var first_capture=captures.size();var first_obs=observations.size()
 var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OUTPUT_SHAPES+str(variant)+"/Canonical/43600-checkpoint.json"));prior.protected.run_seed=int(prior.protected.run_seed)
 var chosen:Dictionary=prior.chosen;check(await load_entry(source,Vector2i(chosen.entry_safe_cell[0],chosen.entry_safe_cell[1])),"Close review loads same original entry "+str(variant));var protected=protected_state();check(protected==prior.protected,"Close review retains the original complete gameplay payload "+str(variant))
 var g:Dictionary=Maps.Art.data().graphics[str(variant)];var mesh=Models.mesh(g,variant);var at=Maps.point(current_id,Vector2i(chosen.cell[0],chosen.cell[1]));var bounds=AABB(game.model.world_point(at)+mesh.get_aabb().position*game.model.falan_scale,mesh.get_aabb().size*game.model.falan_scale)
 var a=await camera_choice(Vector2i(chosen.normal_seed[0],chosen.normal_seed[1]),bounds,false);var b=await camera_choice(Vector2i(chosen.second_seed[0],chosen.second_seed[1]),bounds,true);check(a.has("camera")and b.has("camera"),"Two current source-sized close views "+str(variant))
 if a.has("camera")and b.has("camera"):
  await capture_view("43600-normal",a);await capture_view("43600-second",b)
 var crossing=await normal_crossing();var instances=counts_and_anchors(row);check(protected_state()==protected,"Close review changes no gameplay ownership "+str(variant));var changed=Sources.changed(hashes);check(changed.is_empty(),"Close review source files stay frozen")
 var record={"variant":variant,"source":source,"checks":checks-first_check,"failures":errors-first_error,"chosen":chosen,"views":[a,b],"captures":captures.slice(first_capture),"protected":protected,"normal_crossing":crossing,"instances":instances,"observations":observations.slice(first_obs),"source_hashes":hashes,"source_changed":changed,"scope":"Supplemental current-map views framed to actual repaired bounds. Same audited entry/roads and unmodified camera/collision. Not a matched old-renderer pair; original full-height matched evidence remains separate."};var f=FileAccess.open(review_path()+"43600-checkpoint.json",FileAccess.WRITE);f.store_string(JSON.stringify(record,"  "));f.close();print("STOCKADE_CLOSE variant=",variant," checks=",record.checks," failures=",record.failures," captures=",record.captures.size())
func run():
 var paths=review_source_paths()+[census_file(),sites_file(),"tests/forest-shrine/east_reused_planters_region_review.gd","scripts/forest/forest_east_region.gd","scripts/forest/forest_explore_routes.gd","scripts/forest/crowd/army_runtime.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib","assets/maps/falan/east_region/routes.json","assets/maps/falan/east_region/population.json"]+family_source_paths();var hashes=Sources.snapshot(paths)
 var census:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(census_file()));root.size=Vector2i(1440,900);root.title="Cross Gate · Stockade depth review"
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-stockade-close-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var original_smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=original_smoke;game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 check(game.model.seed_value==90824,"Close review records the deterministic original run seed")
 for row:Dictionary in census.maps:
  variant=int(row.variant);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(review_path()));await review_map(row,{},hashes)
 var folder=CLOSE_ROOT+"Canonical/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder));var file=FileAccess.open(folder+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"captures":captures,"observations":observations,"source_hashes":hashes,"source_changed":Sources.changed(hashes)},"  "));file.close();print("STOCKADE_CLOSE_REVIEW checks=",checks," failures=",errors," captures=",captures.size());await finish()
