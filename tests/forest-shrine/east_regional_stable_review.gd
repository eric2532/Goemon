extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const Stable=preload("res://scripts/forest/forest_east_minokia_stable.gd")
const FAMILY="res://build/Other Files/Asset Toolkit/East Gate Region/Alyut Stable/Regional43000/"
func family_root()->String:return FAMILY
func census_file()->String:return FAMILY+"region-placement-census.json"
func sites_file()->String:return FAMILY+"region-review-sites.json"
func appearance_ids()->Array:return [11082]
func deterministic_review()->bool:return true
func prepared_mesh(_serial:int,g:Dictionary)->Mesh:
 var model=Stable.mesh(g)
 if after():return model
 var old=Maps.EastArt.mesh(43000,11082,g);var shell=Maps.Forms.Street.Harbor.structure();shell.box(model.get_aabb())
 return Maps.Forms.Tina.join(old,shell.finish(),Transform3D.IDENTITY)
func family_source_paths()->Array:
 return ["scripts/forest/forest_east_minokia_stable.gd","scripts/forest/forest_east_minokia_stalls.gd","scripts/forest/forest_east_region_art.gd","assets/maps/falan/east_region/stable_stalls/source.json","assets/maps/falan/east_region/stable_stalls/surfaces.png","assets/maps/falan/east_region/landmarks/profiles.json","tools/prepare_east_stable_regional_sites.py"]
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row)
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",0))!=11082:continue
  var g:Dictionary=Maps.Art.data().graphics["11082"]
  check(node.multimesh.mesh==(Stable.mesh(g)if after()else Maps.EastArt.mesh(43000,11082,g)),"Actual43000stable uses original profile before and repaired cached model after")
  observations.append({"source":43000,"serial":11082,"actual_bounds":var_to_str(node.multimesh.mesh.get_aabb()),"repaired_stable":after()})
 return result
