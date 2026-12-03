extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Boards=preload("res://scripts/forest/forest_east_native_noticeboards.gd")
const BOARD_BASE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Noticeboards/"
func family_root()->String:return BOARD_BASE+"Region/"
func census_file()->String:return BOARD_BASE+"region-placement-census.json"
func sites_file()->String:return BOARD_BASE+"region-review-sites.json"
func appearance_ids()->Array:return Boards.IDS
func prepared_mesh(serial:int,g:Dictionary)->Mesh:return Boards.mesh(serial,g)
func deterministic_review()->bool:return true
func candidate()->bool:return "--candidate"in OS.get_cmdline_user_args()
func review_path()->String:return family_root()+("Candidate/"if candidate()else"Canonical/"if after()else"Before/")
func load_entry(source:int,entry:Vector2i)->bool:
 var loaded=await super.load_entry(source,entry)
 if loaded and candidate():
  for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   var serial=int(node.get_meta("source_graphic",0))
   if serial in appearance_ids():node.multimesh.mesh=prepared_mesh(serial,Maps.Art.data().graphics[str(serial)])
 return loaded
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row);var records=[]
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial in appearance_ids():records.append({"source_graphic":serial,"node":str(node.get_path()),"actual_bounds":var_to_str(node.multimesh.mesh.get_aabb()),"surfaces":node.multimesh.mesh.get_surface_count(),"default_native_noticeboard":int(node.multimesh.mesh.get_meta("native_noticeboard",0))})
 observations.append({"actual_board_renderer":records});return result
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_east_native_noticeboards.gd","tools/prepare_east_native_noticeboards.gd","tools/prepare_east_native_noticeboards.py",Boards.ROOT+"data.json","assets/maps/falan/city_street_surfaces.png","assets/maps/falan/city_street_surfaces.json","scripts/forest/forest_falan_street_details.gd","scripts/forest/forest_falan_proportions.gd"]
 for serial in Boards.IDS:paths.append(Boards.ROOT+str(serial)+".res")
 return paths
