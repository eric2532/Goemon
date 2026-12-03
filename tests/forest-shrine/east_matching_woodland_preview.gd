extends "res://tests/forest-shrine/east_source100_tree_volume_close.gd"
const Matching=preload("res://tests/forest-shrine/east_matching_woodland_candidate.gd")
func selected_graphics()->Array:return [10085]
func output_path()->String:return Matching.ROOT
func candidate_mesh(serial:int)->Mesh:return Matching.mesh(serial)
func extra_sources()->Array:return ["res://tests/forest-shrine/east_matching_woodland_candidate.gd",Matching.ROOT+"10085-rounded-leaf.png",Matching.ROOT+"10085-branches.png","res://assets/models/environments/wind_meadow/crossgate_flora/cg_woodland.glb"]
func candidate_caption(_serial:int)->String:return "Native10085 | Its exact-source whole canopy, original axes/depth, native fork structure"
func candidate_metrics(mesh:Mesh)->Dictionary:return {"exact_master_source":mesh.get_meta("exact_master_source"),"vertices_uv_indices_reused":mesh.get_meta("master_vertices_uv_indices_reused"),"native_fork_paths":mesh.get_meta("native_fork_paths"),"source_coordinate_pose":var_to_str(mesh.get_meta("source_coordinate_pose"))}
