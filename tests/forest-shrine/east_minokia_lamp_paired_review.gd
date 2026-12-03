extends "res://tests/forest-shrine/east_hospital_sign_paired_review.gd"
const Posts=preload("res://scripts/forest/forest_east_architecture_posts.gd")
const LAMP_ROOT="res://assets/maps/falan/east_region/classic_architecture/posts/"
func sign_serial()->int:return 10424
func sign_cell()->Vector2i:return Vector2i(75,74)
func road_start()->Vector2i:return Vector2i(76,76)
func road_end()->Vector2i:return Vector2i(80,76)
func second_stand()->Vector2i:return Vector2i(73,76)
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Lamp Paired/"
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_east_architecture_posts.gd","scripts/forest/forest_falan_lamps.gd",LAMP_ROOT+"data.json",LAMP_ROOT+"10424-front.png",LAMP_ROOT+"10424-surfaces.png"]
func fixture_scope()->String:return "Private Minokia10424double street lamp at75,74: native crop intact, generic box cause, existing complete measured Falan lamp master reused. Two matched reachable views and normal original-road input. No production dispatch, source layout, collision, NPC or Survival changes."
func prepare_candidate(_state:Dictionary)->Dictionary:
 var g:Dictionary=Maps.Art.data().graphics["10424"];var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(LAMP_ROOT+"data.json")).graphics["10424"]
 check(data.source_rgba_sha256==g.rgba_sha256 and Vector2(data.origin[0],data.origin[1])==Vector2(g.origin[0],g.origin[1]),"Existing lamp master preserves original10424source crop and anchor")
 bar_mesh=Posts.mesh(data,load(LAMP_ROOT+"10424-front.png"),load(LAMP_ROOT+"10424-surfaces.png"))
 check(bar_mesh!=null and bar_mesh.get_surface_count()==4,"Lamp reuses the complete stone/metal/glass master and native front paint")
 var at=Maps.point(43500,sign_cell());var local=bar_mesh.get_aabb().merge(Maps.Forms.mesh(10424,"prop",g,Maps.Art.solid_texture(int(g.page))).get_aabb());local.position+=Vector3(at.x,0,at.y)
 target_bounds=AABB(local.position*game.model.falan_scale,local.size*game.model.falan_scale);candidates_ready=errors==0
 return {"source_graphic":10424,"source_cell":[75,74],"source_rgba_sha256":g.rgba_sha256,"reused_master":"FalanLamps.shape10424 with existing measured source fit","candidate_bounds":var_to_str(bar_mesh.get_aabb())}
