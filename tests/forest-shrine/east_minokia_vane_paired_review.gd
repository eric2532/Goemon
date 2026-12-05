extends "res://tests/forest-shrine/east_hospital_sign_paired_review.gd"
const Vanes=preload("res://scripts/forest/forest_east_minokia_weather_vanes.gd")
func sign_serial()->int:return 10721
func sign_cell()->Vector2i:return Vector2i(132,115)
func road_start()->Vector2i:return Vector2i(133,114)
func road_end()->Vector2i:return Vector2i(137,114)
func second_stand()->Vector2i:return Vector2i(136,118)
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vanes Paired/"
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["scripts/forest/forest_east_minokia_weather_vanes.gd",Vanes.DATA,"tools/prepare_east_minokia_lamp.gd"]
 for serial in Vanes.IDS:paths.append(Vanes.ROOT+str(serial)+"-post.res")
 return paths
func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,_second:bool,bounds:AABB)->Dictionary:
 return await super.camera_view(id,wanted,center,height,true,bounds)
func fixture_scope()->String:return "Private native10721at132,115 replacement only; existing measured weather vane resource reuses original cut metal outline and rounded shaft/base. All four source master hashes checked. Original raw/walk, Native/collision/48NPC/travel and accepted scenery retained. Matched two reachable eyes and ordinary adjacent-road input. No Main registration or global cache replacement."
func prepare_candidate(_state:Dictionary)->Dictionary:
 for serial in Vanes.IDS:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var mesh=Vanes.mesh(serial,g)
  check(mesh==Vanes.mesh(serial,g)and mesh.get_surface_count()==4 and mesh.get_meta("minokia_vane_square_base",false),"Vane"+str(serial)+"loads its cached metal, native paint and separate source plinth")
  check(mesh.get_meta("source_rgba_sha256","")==g.rgba_sha256 and absf(mesh.get_aabb().position.y)<.02,"Vane"+str(serial)+"retains its source image and grounded base")
 bar_mesh=Vanes.mesh(sign_serial(),Maps.Art.data().graphics[str(sign_serial())]);var at=Maps.point(43500,sign_cell());var g:Dictionary=Maps.Art.data().graphics[str(sign_serial())]
 var local=bar_mesh.get_aabb().merge(Maps.Forms.mesh(sign_serial(),"prop",g,Maps.Art.solid_texture(int(g.page))).get_aabb());local.position+=Vector3(at.x,0,at.y);target_bounds=AABB(local.position*game.model.falan_scale,local.size*game.model.falan_scale);candidates_ready=errors==0
 return {"native_vane":sign_serial(),"source_cell":[132,115],"candidate_bounds":var_to_str(bar_mesh.get_aabb()),"runtime_primitive_build":false,"original_rgba_sha256":g.rgba_sha256}
