extends "res://tests/forest-shrine/east_blue_stilt_maps_review.gd"
const BlueOwner=preload("res://scripts/forest/forest_east_blue_stilt_backgrounds.gd")
const PAIRED="res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Blue Paired 2026-12-03/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Blue Canonical/"
func sites()->Array:return [
 [43500,1233286,Vector2i(108,124),"blue-108124",Vector2i(102,132),Vector2i(114,132)],
 [43500,1233286,Vector2i(48,143),"blue-48143",Vector2i(54,151),Vector2i(36,151)]]
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_east_blue_stilt_compound.gd","scripts/forest/forest_east_blue_stilt_backgrounds.gd",BlueOwner.ROOT+"pool-water.json",PAIRED]
func fixture_scope()->String:return "Canonical default43500 blue family: four original roofs,166original BG cells and332closed BGwater cells, with southern outer water unchanged. Exact paired pilot poses and two eyes for each other town-adjacent house; disconnected southern source verified only by active batch. Original fixed44,145→43520 and104,126→43573entry/returns through normal input. Source/Native/collision/48NPC/links unchanged; accepted Gold/Red/lamps/signs retained. No private swaps. Rear joins and helmet depth remain unfinished."
func prepare_candidate(state:Dictionary)->Dictionary:
 var gold=super.prepare_candidate(state);var owner=BlueOwner.new(state);var proof:Dictionary=game.world.map_features.get_meta("minokia_blue_compounds",{})
 check(proof.get("houses",0)==4 and proof.get("changed_bg_tuples",0)==166 and proof.get("native_water_cells",0)==332,"Default owner activates exactly four original blue compounds and three separately bounded pools")
 check(proof.get("original_bg_triangles",0)==332 and proof.get("original_water_triangles",0)==664 and proof.get("no_gpu_ground_readback",false),"Production uses original CPU triangle arrays without reading uploaded ground")
 var expected=[];var observed=[]
 for cell:Vector2i in owner.houses:
  var at=Maps.point(43500,cell);expected.append(var_to_str(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))))
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=1233286:continue
  check(batch.multimesh.mesh==BlueOwner.Cottages.mesh(),"Default blue batch shares the approved immutable model")
  for index in batch.multimesh.instance_count:observed.append(var_to_str(batch.transform*batch.multimesh.get_instance_transform(index)))
 expected.sort();observed.sort();check(observed==expected and observed.size()==4,"All four original blue transforms match exactly, including disconnected61,177")
 return {"canonical_blue_owner":proof,"preserved_gold":gold,"exact_blue_source_transforms":observed,"private_swaps":false}
func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,_second:bool,bounds:AABB)->Dictionary:
 return await super.camera_view(id,wanted,center,height,true,bounds)
func walk_pilot_road():
 await super.walk_pilot_road()
 var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PAIRED));check(prior.failures==0 and prior.captures.size()==4,"Pilot paired baseline is complete")
 for item:Dictionary in prior.captures:
  if not str(item.name).begins_with("before-"):continue
  var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(43500,stand)
  check(camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Canonical pilot retains original reachable matched stand")
  await position_at(at);var pose:Transform3D=str_to_var(item.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
  await capture("pilot-"+str(item.name).trim_prefix("before-"),43500,stand,"Active blue owner, exact private before camera; no scene replacement")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Canonical pilot draw retains its matched transform")
 await doorway(Vector2i(44,145),43520)
 await doorway(Vector2i(104,126),43573)
func drive(start:Vector2,goal:Vector2,source:int):
 await position_at(start);var toward=(goal-map_position()).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);Input.action_press("move_forward")
 for index in 480:
  await physics_frame
  if game.model.falan_floor!=source:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 for index in 240:
  await physics_frame
  if not game.transitioning:break
func approach(state:Dictionary,cell:Vector2i)->Vector2i:
 for offset in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
  if Maps.open(state.bits,state.size,cell+offset)and Maps.open(state.bits,state.size,cell+offset*2):return cell+offset*2
 return cell
func doorway(cell:Vector2i,room:int):
 if game.model.falan_floor!=43500:return
 var state=Maps.state(43500,game.model.seed_value);var links_before=Maps.links(43500,game.model.seed_value).duplicate(true);var start=approach(state,cell)
 check(start!=cell,"Original blue doorway has an unchanged walkable approach"+str(cell))
 await drive(Maps.point(43500,start),Maps.point(43500,cell),43500)
 check(Maps.source_id(game.model.falan_floor)==room,"Normal input enters original blue room"+str(room))
 if Maps.source_id(game.model.falan_floor)!=room:return
 var inside=Maps.state(room,game.model.seed_value);var exits=Maps.links(room,game.model.seed_value);var returning={}
 for link:Dictionary in exits:
  if Maps.source_id(int(link.get("floor",-1)))==43500:returning=link;break
 check(not returning.is_empty(),"Original blue room retains its town return")
 if returning.is_empty():return
 var at:Vector2=returning.at;var exit_cell=Vector2i(roundi((at.x-inside.origin.x)/3.),roundi((at.y-inside.origin.y)/3.));var begin=approach(inside,exit_cell)
 await drive(Maps.point(room,begin),at,room)
 check(game.model.falan_floor==43500,"Normal input returns through unchanged blue room exit"+str(room))
 if game.model.falan_floor==43500:check(Maps.links(43500,game.model.seed_value)==links_before,"Original town links remain identical after blue room entry and return")
 observations.append({"original_entry_and_return":{"town_cell":[cell.x,cell.y],"room":room,"returned":game.model.falan_floor==43500}})
