extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Topiary=preload("res://scripts/forest/forest_east_native_topiary.gd")
const TOPIARY_BASE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Tiered Topiary/"
func family_root()->String:return TOPIARY_BASE+"Region/"
func census_file()->String:return TOPIARY_BASE+"region-placement-census.json"
func sites_file()->String:return TOPIARY_BASE+"region-review-sites.json"
func appearance_ids()->Array:return Topiary.IDS
func prepared_mesh(serial:int,g:Dictionary)->Mesh:return Topiary.mesh(serial,g)
func deterministic_review()->bool:return true
func candidate()->bool:return "--candidate"in OS.get_cmdline_user_args()
func review_path()->String:return family_root()+("Candidate/"if candidate()else"Canonical/"if after()else"Before/")
func load_entry(source:int,entry:Vector2i)->bool:
 var loaded=await super.load_entry(source,entry)
 if loaded and candidate():
  for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   if int(node.get_meta("source_graphic",0))==10464:node.multimesh.mesh=prepared_mesh(10464,Maps.Art.data().graphics["10464"])
 return loaded
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row);var records=[]
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",0))==10464:records.append({"node":str(node.get_path()),"actual_bounds":var_to_str(node.multimesh.mesh.get_aabb()),"surfaces":node.multimesh.mesh.get_surface_count(),"native_topiary":int(node.multimesh.mesh.get_meta("native_topiary",0)),"source_kind":Maps.Forms.kind(10464,false,Maps.Art.data().graphics["10464"])})
 observations.append({"actual_topiary_renderer":records});return result
func family_source_paths()->Array:return ["scripts/forest/forest_east_native_topiary.gd","tools/prepare_east_native_topiary.gd","tools/prepare_east_native_topiary.py",Topiary.ROOT+"10464.res",Topiary.ROOT+"data.json",Topiary.ROOT+"10464-native.png"]
