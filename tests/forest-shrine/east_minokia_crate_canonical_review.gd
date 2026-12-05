extends "res://tests/forest-shrine/east_minokia_crate_baseline.gd"
const CRATE_BEFORE="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Crates/Before Failed91-1/review.json"
var camera_index=0
var matched:Dictionary={}
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Crates/Canonical/"
func sites()->Array:return super.sites().slice(1)
func additional_source_paths()->Array:return super.additional_source_paths()+[CRATE_BEFORE]
func prepare_candidate(state:Dictionary)->Dictionary:
 main_walk_component=camera_component.duplicate();check(main_walk_component.size()==3604,"Original arrival component remains intact");Crates.validate(state)
 var expected=[];var actual=[];var old_renderers=[]
 for serial in Crates.IDS:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var family=Maps.Forms.kind(serial,false,g);var old=Maps.Forms.mesh(serial,family,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var surfaces=[]
  for slot in old.get_surface_count():
   var material=old.surface_get_material(slot);var row={"material_class":material.get_class(),"shader":material.shader.resource_path if material is ShaderMaterial else ""}
   if material is ShaderMaterial:
    var texture=material.get_shader_parameter("base_texture");row.base_texture=texture.resource_path if texture is Texture2D else "none";row.base_color=var_to_str(material.get_shader_parameter("base_color"))
    var arrays=old.surface_get_arrays(slot);var uv=arrays[Mesh.ARRAY_TEX_UV]
    if uv is PackedVector2Array and not uv.is_empty():
     var uv_bounds=Rect2(uv[0],Vector2.ZERO)
     for p:Vector2 in uv:uv_bounds=uv_bounds.expand(p)
     row.uv_bounds=var_to_str(uv_bounds)
   surfaces.append(row)
  var key=[serial,family];var stored=Maps.Forms.meshes.get(key);Maps.Forms.meshes.erase(key)
  var fresh=Maps.Forms.mesh(serial,family,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var fresh_textures=[]
  for slot in fresh.get_surface_count():
   var material=fresh.surface_get_material(slot);var texture=material.get_shader_parameter("base_texture")if material is ShaderMaterial else null;fresh_textures.append(texture.resource_path if texture is Texture2D else "none")
  if stored!=null:Maps.Forms.meshes[key]=stored
  else:Maps.Forms.meshes.erase(key)
  old_renderers.append({"serial":serial,"family":family,"source_cut_override":g.get("cut",[]),"source_origin":g.origin,"source_rect":g.rect,"source_rgba_sha256":g.rgba_sha256,"old_bounds":str(old.get_aabb()),"prepared_bounds":str(Crates.mesh(serial,g).get_aabb()),"old_surfaces":surfaces,"fresh_same_source_bounds":str(fresh.get_aabb()),"fresh_same_source_textures":fresh_textures,"cached_matches_fresh_bounds":old.get_aabb().is_equal_approx(fresh.get_aabb()),"original_cache_entry_restored":Maps.Forms.meshes.get(key)==stored})
 for p:Dictionary in Crates.data().placements:
  var at=Maps.point(43500,Vector2i(p.cell[0],p.cell[1]));expected.append(str(int(p.serial))+":"+var_to_str(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))))
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial not in Crates.IDS:continue
  check(batch.multimesh.mesh==Crates.mesh(serial,Maps.Art.data().graphics[str(serial)]),"Default crate batch uses cached prepared resource "+str(serial))
  for i in batch.multimesh.instance_count:actual.append(str(serial)+":"+var_to_str(batch.transform*batch.multimesh.get_instance_transform(i)))
 actual.sort();expected.sort();check(actual==expected and actual.size()==5,"All five original crate transforms occur exactly once")
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CRATE_BEFORE));var original:Dictionary=before.observations.filter(func(row):return row.has("native_navigation_sha256"))[0]
 check(digest(var_to_bytes(Runtime.navigation_data(game.model)))==original.native_navigation_sha256 and digest(var_to_bytes(game.model.scenery_obstacles))==original.scenery_obstacles_sha256 and digest(var_to_bytes(Maps.links(43500,game.model.seed_value)))==original.links_sha256,"Complete original Native/collision/travel match before")
 check(npc_ids()==original.scene_npc_ids,"All original NPC identities match before")
 for row in [["minokia_gold_compounds",4],["minokia_blue_compounds",4],["minokia_green_tower_compounds",3],["minokia_twin_turret_compound",1]]:check(game.world.map_features.get_meta(row[0],{}).get("houses",0)==row[1],"Keep accepted cottage owner "+row[0])
 return {"canonical_crates":actual,"old_renderer_diagnostic":old_renderers,"scene_swapped":false,"before_checks":before.checks,"before_failures":before.failures}
func camera_view(id:int,_wanted:Vector2i,_center:Vector2,_height:float,_second:bool,bounds:AABB)->Dictionary:
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CRATE_BEFORE));var usable=before.captures.filter(func(item):return not str(item.name).contains("diagnostic"));matched=usable[camera_index];camera_index+=1
 var stand=Vector2i(matched.cell[0],matched.cell[1]);var at=Maps.point(id,stand);await position_at(at)
 var camera:Camera3D=game.camera_rig.camera;camera.global_transform=str_to_var(matched.camera);camera.reset_physics_interpolation();var framed=true
 for c in 8:framed=framed and camera.is_position_in_frustum(bounds.get_endpoint(c))
 var query=PhysicsRayQueryParameters3D.create(camera.global_position,bounds.get_center(),1);query.exclude=game.camera_rig.water_camera.probe.exclude;var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=hit.is_empty()or bounds.grow(.25).has_point(hit.position)
 check(main_walk_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Matched stand remains on original arrival road")
 return {"cell":stand,"at":at,"framed":framed,"clear":clear,"distance_ok":true,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{},"target_bounds":bounds}
func capture(label:String,source:int,stand:Vector2i,method:String):
 await super.capture(label,source,stand,"Default active crates; literal before camera and original road stand")
 var pose:Transform3D=str_to_var(matched.camera);var actual:Transform3D=game.camera_rig.camera.global_transform;var delta=actual.origin.distance_to(pose.origin)
 for axis in 3:
  for coordinate in 3:delta=maxf(delta,absf(actual.basis[axis][coordinate]-pose.basis[axis][coordinate]))
 check(delta<=.000001 and stand==Vector2i(matched.cell[0],matched.cell[1]),"Before camera/cell match within1e-6assignment precision "+label)
 observations.append({"matched_camera":label,"maximum_pose_delta":delta,"literal_camera_string_equal":var_to_str(actual)==matched.camera,"exact_cell":stand==Vector2i(matched.cell[0],matched.cell[1])})
func walk_pilot_road():
 await super.walk_pilot_road()
 var site=super.sites()[0];var g:Dictionary=Maps.Art.data().graphics["11016"];var bounds=site_mesh(43500,11016,g).get_aabb();var at=Maps.point(43500,site[2]);var world_bounds=AABB(game.model.world_point(at)+bounds.position*game.model.falan_scale,bounds.size*game.model.falan_scale)
 var view=await camera_view(43500,site[4],Vector2.ZERO,0,false,world_bounds)
 check(view.framed and view.clear,"Recorded shipping-cluster before eye remains fully framed and clear")
 await capture("shipping-cluster-normal",43500,view.cell,"One valid original shipping-cluster before eye; second cluster view remains unresolved")
 observations.append({"shipping_cluster_second_eye_pending":true,"matched_before_valid_views":5,"historical_before_failures":1,"no_blocked_diagnostic_replayed":true})
func fixture_scope()->String:return "Default43500five source-sized physical crates, no scene swaps. Five literal valid before cameras/cells: one shipping-cluster eye plus source/reverse north and south crate eyes. Second shipping-cluster eye remains explicitly pending. Normal19,116to24,116quay crossing, original source/walk/Native/collision/48NPC/travel and accepted cottages intact. No Survival/export/foreground performance claim."
