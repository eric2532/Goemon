extends "res://tests/forest-shrine/east_source100_tree_volume_close.gd"
const Open=preload("res://tests/forest-shrine/east_open_crown_10087_candidate.gd")
func selected_graphics()->Array:return [10087]
func output_path()->String:return Open.ROOT
func candidate_mesh(serial:int)->Mesh:return Open.mesh(serial)
func extra_sources()->Array:return [Open.ROOT+"10087-pointed-leaf.png","res://tests/forest-shrine/east_open_crown_10087_candidate.gd","res://scripts/forest/wind_meadow_foliage.gdshader"]
func candidate_caption(serial:int)->String:return "Native10087 | Source-shaped open crown; intact leaf cards, measured fork paths"
func candidate_metrics(mesh:Mesh)->Dictionary:return {"leaf_cards":mesh.get_meta("native_leaf_cards"),"native_center_projection_error":mesh.get_meta("native_center_projection_error"),"inferred_depth_range":var_to_str(mesh.get_meta("inferred_depth_range")),"source_fork_paths":mesh.get_meta("source_fork_paths")}
