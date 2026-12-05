extends "res://tests/forest-shrine/east_minokia_crate_baseline.gd"
const Timber=preload("res://scripts/forest/forest_east_minokia_timber.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Timber/Before/"
func sites()->Array:return [[43500,11079,Vector2i(17,115),"west-timber",Vector2i(19,116),Vector2i(18,110)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial in Timber.IDS
func site_mesh(_source:int,_serial:int,_g:Dictionary)->Mesh:
 var parts=[]
 for p:Dictionary in Timber.data().placements:
  var serial=int(p.serial);var g:Dictionary=Maps.Art.data().graphics[str(serial)];var old=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));var skin=Timber.East.structure();skin.box(old.get_aabb());var model=Timber.East.combine([Timber.mesh(serial,g),skin.finish()]);parts.append(Timber.East.transformed_existing(model,Transform3D(Basis.IDENTITY,Vector3((p.cell[0]-17)*3.,0,(p.cell[1]-115)*3.))))
 return Timber.East.combine(parts)
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["scripts/forest/forest_east_minokia_timber.gd","tools/prepare_east_minokia_timber.py"]
 for name in DirAccess.get_files_at(Timber.ROOT):
  if name.get_extension()in["json","png","res"]:paths.append(Timber.ROOT+name)
 return paths
func prepare_candidate(state:Dictionary)->Dictionary:
 main_walk_component=camera_component.duplicate();check(main_walk_component.size()==3604,"Original arrival-connected roads remain intact");Timber.validate(state);var traces=[];var seen=[];var crates=0
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial in Crates.IDS:
   check(batch.multimesh.mesh==Crates.mesh(serial,Maps.Art.data().graphics[str(serial)]),"Keep active crate master "+str(serial));crates+=batch.multimesh.instance_count
  if serial not in Timber.IDS:continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var family=Maps.Forms.kind(serial,false,g);var old=Maps.Forms.mesh(serial,family,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial));check(batch.multimesh.mesh==old,"Actual old timber renderer "+str(serial)+"/"+family)
  for i in batch.multimesh.instance_count:seen.append(serial)
  traces.append({"serial":serial,"family":family,"bounds":str(old.get_aabb()),"source_origin":g.origin,"source_rgba_sha256":g.rgba_sha256,"source_rect":g.rect,"layer":"PG1"})
 seen.sort();check(seen==[11079,11147,11148],"Exactly three original timber placements retain old renderer");check(crates==5,"Keep all five active original crates")
 for row in [["minokia_gold_compounds",4],["minokia_blue_compounds",4],["minokia_green_tower_compounds",3],["minokia_twin_turret_compound",1]]:check(game.world.map_features.get_meta(row[0],{}).get("houses",0)==row[1],"Keep accepted cottage owner "+row[0])
 return {"timber_old_renderer":traces,"candidate_bounds_only":true,"scene_swapped":false}
func fixture_scope()->String:return "Original43500three west-quay timber props before repair, with actual renderer/source PG1 trace and proposed comparison bounds only. Original connected road cameras, normal19,116to24,116quay crossing, source/Native/collision/NPC/travel and all prior crate/cottage owners preserved. No production swap, Survival/export or foreground performance claim."

func camera_view(id:int,_wanted:Vector2i,center:Vector2,_height:float,second:bool,bounds:AABB)->Dictionary:
 var attempts=[];var target=bounds.get_center();var stands=[Vector2i(19,116),Vector2i(19,115),Vector2i(20,115),Vector2i(18,110),Vector2i(18,109),Vector2i(25,109),Vector2i(26,109),Vector2i(22,116),Vector2i(26,113),Vector2i(24,116)]
 for stand:Vector2i in stands:
  var at=Maps.point(id,stand)
  if not main_walk_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at);var toward=(center-at).normalized()
  for pitch in [.65,1.0,.35,1.1,1.15,.2]:
   for orbit in [0.,.45,-.45,.9,-.9,1.4,-1.4,PI]:
    game.camera_rig.yaw=atan2(-toward.x,-toward.y)+orbit;game.camera_rig.pitch=pitch;game.camera_rig.reset_follow()
    for frame in 12:await physics_frame;game.camera_rig.update_camera(1./60.)
    var camera:Camera3D=game.camera_rig.camera;camera.look_at(target);camera.reset_physics_interpolation();var full=true
    for corner in 8:full=full and camera.is_position_in_frustum(bounds.get_endpoint(corner))
    var query=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);query.exclude=game.camera_rig.water_camera.probe.exclude;var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query);var clear=hit.is_empty()or bounds.grow(.25).has_point(hit.position);var distant=game.camera_rig.current_distance>game.camera_rig.unobstructed_distance*.8;var angle=0.
    if second:
     var a=Vector2(first_west_eye.x-target.x,first_west_eye.z-target.z).normalized();var b=Vector2(camera.global_position.x-target.x,camera.global_position.z-target.z).normalized();angle=rad_to_deg(acos(clampf(a.dot(b),-1.,1.)))
    attempts.append({"cell":[stand.x,stand.y],"pitch":pitch,"orbit":orbit,"framed":full,"clear":clear,"distance_ok":distant,"angle":angle,"hit":hit_record(hit,id)})
    if full and clear and distant and(not second or angle>=15.):
     if not second:first_west_eye=camera.global_position
     observations.append({"timber_camera":{"cell":[stand.x,stand.y],"pitch":pitch,"orbit":orbit,"angle":angle,"full_bounds":true,"clear_ray":true,"ordinary_camera_distance":true},"ray_attempts":attempts})
     return {"cell":stand,"at":at,"framed":true,"clear":true,"distance_ok":true,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{},"target_bounds":bounds}
 observations.append({"timber_failed_ray_attempts":attempts,"second":second})
 # Retain an honest blocked diagnostic from the final reachable stand, without a clear-view claim.
 if not attempts.is_empty():await capture("timber-blocked-diagnostic",43500,Vector2i(attempts[-1].cell[0],attempts[-1].cell[1]),"Blocked original-camera diagnostic; not a passed visual review")
 return{}
