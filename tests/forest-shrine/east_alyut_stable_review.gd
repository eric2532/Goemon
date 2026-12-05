extends "res://tests/forest-shrine/east_legacy_arch_gate_review.gd"
const Stable=preload("res://scripts/forest/forest_east_minokia_stable.gd")
const Native=preload("res://scripts/forest/forest_original_map_art.gd")
func family_root()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Alyut Stable/"
func duplicate_gate_box(_node:MultiMeshInstance3D,_pose:Transform3D)->bool:return false
func expected_duplicate_gate_boxes()->int:return 0
func pieces()->Array:return [[11082,Vector2i(58,46)]]
func preferred_gate_views()->Array:return [Vector2i(57,43),Vector2i(52,43)]
func original_road_pair()->Array:return [Vector2i(66,43),Vector2i(66,41)]
func gate_model(_serial:int,g:Dictionary)->Mesh:
 var source:Dictionary=Native.data().graphics["11082"]
 check(g.rgba_sha256==source.rgba_sha256 and Vector2(g.origin[0],g.origin[1])==Vector2(source.origin[0],source.origin[1])and Vector2(g.footprint[0],g.footprint[1])==Vector2(3,8),"Alyut stable retains original native RGBA/origin/3x8frame")
 var model=Stable.mesh(source)
 check(model.get_meta("source_rgba_sha256")==g.rgba_sha256 and model.get_meta("stable_reverse_roof_native",false)and model.get_meta("owner_y_conversions",0)==1,"Existing stable keeps its source-specific roof and one height conversion")
 return model
func review_village(area:String,source:int):
 if area!="alyut":return
 await super.review_village(area,source)
func extra_gate_source_paths()->Array:
 return ["tests/forest-shrine/east_legacy_arch_gate_review.gd","scripts/forest/forest_east_minokia_stable.gd","scripts/forest/forest_east_minokia_stalls.gd","scripts/forest/forest_east_region_art.gd","assets/maps/falan/east_region/stable_stalls/source.json","assets/maps/falan/east_region/stable_stalls/surfaces.png","assets/maps/falan/east_region/landmarks/profiles.json"]
