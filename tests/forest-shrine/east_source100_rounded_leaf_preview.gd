extends "res://tests/forest-shrine/east_source100_tree_volume_close.gd"
const Rounded=preload("res://tests/forest-shrine/east_source100_rounded_leaf_candidate.gd")
func selected_graphics()->Array:return [10074]
func output_path()->String:return Rounded.ROOT
func candidate_mesh(serial:int)->Mesh:return Rounded.mesh(serial)
func candidate_caption(serial:int)->String:return "Native10074 | Whole canopy in native0..235crown span; rounded leaves, inferred inner limbs"
func extra_sources()->Array:return ["res://tests/forest-shrine/east_source100_rounded_leaf_candidate.gd",Rounded.ROOT+"native-rounded-leaf.png","res://scripts/forest/wind_meadow_foliage.gdshader"]
func candidate_metrics(mesh:Mesh)->Dictionary:return {"original_wood_unchanged":true,"canopy_uv_index_xz_preserved":true,"native_crown_y_fit":mesh.get_meta("native_crown_y_fit"),"native_crown_span":var_to_str(mesh.get_meta("native_crown_span")),"inferred_inner_branches":3,"inferred_rounded_alpha":true,"native_paint_contrast":.3,"calm_scenery":false,"native_palette":Rounded.Whole.Native.data().graphics["10074"].native_leaf_mean_linear,"tint":var_to_str(mesh.get_meta("native_leaf_tint"))}
