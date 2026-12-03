extends "res://tests/forest-shrine/east_blue_stilt_maps_review.gd"
const Vanes=preload("res://scripts/forest/forest_east_minokia_weather_vanes.gd")
var main_walk_component:Dictionary={}
const PAIR="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vanes Paired/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vanes Canonical/"
func sites()->Array:return [
 [43500,10718,Vector2i(117,114),"vane-10718",Vector2i(117,118),Vector2i(114,114)],
 [43500,10719,Vector2i(34,155),"vane-10719",Vector2i(34,151),Vector2i(38,155)],
 [43500,10720,Vector2i(45,115),"vane-10720",Vector2i(43,112),Vector2i(49,112)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial in Vanes.IDS
func site_mesh(_source:int,serial:int,g:Dictionary)->Mesh:return Vanes.mesh(serial,g)
func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,_second:bool,bounds:AABB)->Dictionary:
 return await super.camera_view(id,wanted,center,height,true,bounds)
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["scripts/forest/forest_east_minokia_weather_vanes.gd",Vanes.DATA,PAIR]
 for serial in Vanes.IDS:paths.append(Vanes.ROOT+str(serial)+"-post.res")
 return paths
func fixture_scope()->String:return "Default43500 seven original weather vanes10718..10721, exact source counts/transforms and immutable prepared models. Original Native/collision/48NPC/travel, normal town-road input and accepted stable/cottages/lamps/signs/curbs retained. Two matched10721eyes plus two reachable views of each other drawing; no private replacements or other-map/Survival change."
func prepare_candidate(state:Dictionary)->Dictionary:
 main_walk_component=camera_component.duplicate()
 var gold=super.prepare_candidate(state);var counts={10718:1,10719:1,10720:2,10721:3};var expected={};var actual={};var cells=state.size.x*state.size.y
 for serial in counts:expected[serial]=[];actual[serial]=[]
 for index in cells:
  var serial=state.raw.decode_u16(20+(cells+index)*2)
  if not counts.has(serial):continue
  var at=Maps.point(43500,Vector2i(index%state.size.x,index/state.size.x));expected[serial].append(var_to_str(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))))
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if not counts.has(serial):continue
  check(batch.multimesh.mesh==Vanes.mesh(serial,Maps.Art.data().graphics[str(serial)]),"Canonical vane"+str(serial)+"uses its cached source-matched prepared model")
  for index in batch.multimesh.instance_count:actual[serial].append(var_to_str(batch.transform*batch.multimesh.get_instance_transform(index)))
 for serial in counts:
  expected[serial].sort();actual[serial].sort();check(actual[serial]==expected[serial]and actual[serial].size()==counts[serial],"All original vane"+str(serial)+"counts and transforms remain exact")
 return {"canonical_vanes":counts,"source_transforms":actual,"private_swaps":false,"preserved_gold":gold}
func walk_pilot_road():
 var start=Maps.point(43500,Vector2i(133,114));var goal=Maps.point(43500,Vector2i(137,114));await position_at(start);var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 360:
  await physics_frame
  if map_position().distance_to(goal)<.6:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>10.5,"Canonical normal movement crosses unchanged road beside the vane posts")
 var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PAIR));check(prior.failures==0 and prior.captures.size()==4,"Original vane paired cameras remain complete")
 for item:Dictionary in prior.captures:
  if not str(item.name).begins_with("before-"):continue
  var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(43500,stand)
  check(camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Matched vane eye remains source-reachable under original collision")
  await position_at(at);var pose:Transform3D=str_to_var(item.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
  await capture("vane-10721-"+str(item.name).trim_prefix("before-"),43500,stand,"Active default vanes; exact private before eye; no scene replacement")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Canonical vane capture retains its paired transform")

func capture(label:String,source:int,stand:Vector2i,method:String):
 check(main_walk_component.has(stand),"Vane view belongs to the original3604-cell arrival walk component")
 if not main_walk_component.has(stand):return
 await super.capture(label,source,stand,method)
