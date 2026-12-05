extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const CLIFF_BASE="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/TreeSea Ground Trace/Region/"
func family_root()->String:return CLIFF_BASE
func census_file()->String:return CLIFF_BASE+"region-placement-census.json"
func sites_file()->String:return CLIFF_BASE+"region-review-sites.json"
func appearance_ids()->Array:return range(13720,13756)
func deterministic_review()->bool:return true
func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 return Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)))
func family_source_paths()->Array:
 var paths=["tests/forest-shrine/east_treesea_cliffs_region_review.gd","tools/prepare_east_treesea_review_sites.py","scripts/forest/forest_original_cliffs.gd","assets/maps/falan/east_region/treesea_cliffs/data.json","tools/bake_east_treesea_cliffs.gd"]
 if after():
  paths.append_array(["scripts/forest/forest_east_treesea_cliffs.gd","assets/maps/falan/east_region/treesea_cliffs/bake.json"])
  for source in range(11032,11038):paths.append("assets/maps/falan/east_region/treesea_cliffs/"+str(source)+".scn")
 return paths
func counts_and_anchors(row:Dictionary):
 if not after():return super.counts_and_anchors(row)
 var scene=game.world.map_features.find_child("TreeSeaNativeCliffs",true,false)
 check(scene!=null and int(scene.get_meta("treesea_native_cliffs",0))==current_source,"Current source map uses its prepared native cliff mass")
 if scene==null:return{}
 var expected={};var actual={}
 for p:Dictionary in row.placements:expected[Vector2i(p.cell[0],p.cell[1])]=true
 for cell:Vector2i in scene.get_meta("recovered_cliff_cells"):actual[cell]=true
 check(expected==actual,"Every original cliff cell and footprint remains exact")
 var old=0
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",0))in appearance_ids():old+=node.multimesh.instance_count
 check(old==0,"Old generic cliff boxes are absent from the playable source")
 return {"expected_count":expected.size(),"actual_count":actual.size(),"exact_anchors":expected==actual,"chunks":scene.get_child_count(),"old_boxes":old}
