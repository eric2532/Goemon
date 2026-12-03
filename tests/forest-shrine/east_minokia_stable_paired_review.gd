extends "res://tests/forest-shrine/east_hospital_sign_paired_review.gd"
const Stable=preload("res://scripts/forest/forest_east_minokia_stable.gd")
func sign_serial()->int:return 11082
func sign_cell()->Vector2i:return Vector2i(135,110)
func road_start()->Vector2i:return Vector2i(139,114)
func road_end()->Vector2i:return Vector2i(143,114)
func second_stand()->Vector2i:return Vector2i(131,114)
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Paired/"
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_east_minokia_stable.gd","scripts/forest/forest_east_region_art.gd","assets/maps/falan/east_region/landmarks/profiles.json"]
func fixture_scope()->String:return "Private source11082at135,110 stable repair. Existing shelter and original pixels retained; ridge pairs corrected to long end sections, bucket/horse details placed in the original front stall plane. Only this exact mesh is swapped; raw/walk, Native/collision/NPC/travel, accepted Blue/Gold/Red and other props preserved. Matched two source-reachable eyes, normal road crossing; no Main hook."
func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,_second:bool,bounds:AABB)->Dictionary:
 return await super.camera_view(id,wanted,center,height,true,bounds)
func prepare_candidate(_state:Dictionary)->Dictionary:
 var g:Dictionary=Maps.Art.data().graphics["11082"];bar_mesh=Stable.mesh(g);var old=Stable.East.mesh(43500,11082,g)
 check(bar_mesh.get_meta("owner_y_conversions",0)==1 and bar_mesh.get_meta("ridge_axis",0)==1,"Stable has one owner height conversion and its long-axis ridge")
 var source_core=Stable.build(g,Stable.East.data().graphics["11082"])
 var points:Array=source_core.get_meta("unscaled_detail_points");var max_height=0.;var min_height=INF;var projection_error=0.;var plane:Vector2=source_core.get_meta("detail_source_plane")
 for p:Vector3 in points:
  max_height=maxf(max_height,p.y*Stable.East.OWNER_Y_SCALE);min_height=minf(min_height,p.y*Stable.East.OWNER_Y_SCALE)
  var x=(p.x+p.z)*32./3.;var ground=(p.z-p.x)*8.;projection_error=maxf(projection_error,absf(ground-(plane.x*x+plane.y)))
 check(min_height>-.3 and max_height<4.91,"Source detail registration stays below original4.905m eaves; separate objects replace the old panels")
 check(projection_error<.001,"All source detail corners lie on the observed long front stall plane")
 check(bar_mesh.get_aabb().end.y<old.get_aabb().end.y and bar_mesh.get_meta("source_rgba_sha256")==g.rgba_sha256,"Ridge height is corrected without changing the native image")
 var at=Maps.point(43500,sign_cell());var local=bar_mesh.get_aabb().merge(old.get_aabb());local.position+=Vector3(at.x,0,at.y);target_bounds=AABB(local.position*game.model.falan_scale,local.size*game.model.falan_scale);candidates_ready=errors==0
 return {"source_graphic":11082,"source_cell":[135,110],"original_bounds":var_to_str(old.get_aabb()),"corrected_bounds":var_to_str(bar_mesh.get_aabb()),"detail_height_range":[min_height,max_height],"maximum_stall_plane_error":projection_error,"native_rgba_sha256":g.rgba_sha256}
