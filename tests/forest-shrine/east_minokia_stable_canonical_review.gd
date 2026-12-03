extends "res://tests/forest-shrine/east_blue_stilt_maps_review.gd"
const Stable=preload("res://scripts/forest/forest_east_minokia_stable.gd")
const PAIR="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Paired/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Canonical/"
func sites()->Array:return [[43500,11082,Vector2i(135,110),"stable-front",Vector2i(132,105),Vector2i(132,108)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial==11082
func site_mesh(_source:int,_serial:int,g:Dictionary)->Mesh:return Stable.mesh(g)
func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,_second:bool,bounds:AABB)->Dictionary:
 return await super.camera_view(id,wanted,center,height,true,bounds)
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_east_minokia_stable.gd","scripts/forest/forest_east_region_art.gd","assets/maps/falan/east_region/landmarks/profiles.json",PAIR]
func fixture_scope()->String:return "Default43500stable11082 at135,110, no private scene replacement. Original long-axis ridge and clipped native bucket/horse panels on the observed front plane. Exact accepted before poses replayed from two original reachable stands; normal139,114→143,114road input. Whole source/Native/collision/48NPC/travel and accepted Blue/Gold/Red/lamps/signs/curbs retained. Other-map11082 owners unchanged."
func prepare_candidate(state:Dictionary)->Dictionary:
 var gold=super.prepare_candidate(state);var g:Dictionary=Maps.Art.data().graphics["11082"];var expected=Stable.mesh(g);var at=Maps.point(43500,Vector2i(135,110));var count_=0
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=11082:continue
  check(batch.multimesh.mesh==expected,"Canonical stable uses its cached source-specific repair")
  for index in batch.multimesh.instance_count:
   count_+=1;check((batch.transform*batch.multimesh.get_instance_transform(index)).is_equal_approx(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))),"Original stable source position, scale and orientation remain exact")
 check(count_==1,"Exactly the original single Minokia stable is present")
 var normals:PackedVector3Array=expected.get_meta("east_cpu_arrays")[2][Mesh.ARRAY_NORMAL];var down=0;var up=0
 for normal:Vector3 in normals:
  if normal.y<-.3:down+=1
  if normal.y>.3:up+=1
 check(down==0 and up>0,"Observed native roof faces upward instead of disappearing from reachable upper views")
 var foundation:Array=expected.get_meta("east_cpu_arrays")[int(expected.get_meta("foundation_surface",5))];var top_vertices=0;var top_height=true
 for index in foundation[Mesh.ARRAY_VERTEX].size():
  if foundation[Mesh.ARRAY_NORMAL][index].y>.9:
   top_vertices+=1;top_height=top_height and absf(foundation[Mesh.ARRAY_VERTEX][index].y-.025)<.00001
 check(top_vertices==6 and top_height,"Original stall footprint has a complete upward paving floor at source ground height")
 check(absf(expected.get_aabb().position.y+2.12)<.001,"Original posts continue to the underlying water instead of leaving a floating floor")
 var blue:Dictionary=game.world.map_features.get_meta("minokia_blue_compounds",{});check(blue.get("houses",0)==4 and blue.get("changed_bg_tuples",0)==166 and blue.get("native_water_cells",0)==332,"Accepted four blue compounds and three pools remain active")
 return {"canonical_stable":true,"source_graphic":11082,"source_cell":[135,110],"unchanged_source_instances":count_,"private_swaps":false,"preserved_gold":gold,"preserved_blue":blue}
func walk_pilot_road():
 var start=Maps.point(43500,Vector2i(139,114));var goal=Maps.point(43500,Vector2i(143,114));await position_at(start);var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Canonical normal input crosses the original road beside the stable")
 var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PAIR));check(prior.failures==0 and prior.captures.size()==4,"Original stable before eyes remain available; earlier after roof was visually rejected")
 for item:Dictionary in prior.captures:
  if not str(item.name).begins_with("before-"):continue
  var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(43500,stand)
  check(camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Canonical matched stable stand remains source-reachable with original collision")
  await position_at(at);var pose:Transform3D=str_to_var(item.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
  await capture("stable-"+str(item.name).trim_prefix("before-"),43500,stand,"Active default stable; exact accepted before eye; no private replacement")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Canonical stable capture retains its exact matched pose")
