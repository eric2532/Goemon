extends "res://tests/forest-shrine/east_minokia_vane_base_before.gd"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Stepped Bases/Canonical/"
func fixture_scope()->String:return "Default seven Minokia posts with source-matched square plinths, separate stone/metal/native paint and corrected10718arrow split.12literal reachable before eyes; source transforms/Native/collision/48NPC/travel and normal roads. No private replacement; whole village remains unfinished."
func additional_source_paths()->Array:return super.additional_source_paths()+["tools/prepare_east_minokia_lamp.gd","tools/prepare_east_vane_bases.gd","tools/prepare_east_vane_base_source.py","assets/maps/falan/east_region/native_signs/vane-base.json","assets/maps/falan/east_region/native_signs/vane-base-front.png","tests/forest-shrine/east_minokia_vane_base_review.gd","build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Vane Stepped Bases/preflight.json"]
func prepare_candidate(state:Dictionary)->Dictionary:
 var preserved=super.prepare_candidate(state)
 for serial in Vanes.IDS:check(Vanes.mesh(serial,Maps.Art.data().graphics[str(serial)]).get_meta("minokia_vane_square_base",false),"Default vane%d loads the source square plinth"%serial)
 return preserved
func walk_pilot_road():
 await super.walk_pilot_road()
 for road in [[Vector2i(115,112),Vector2i(119,112)],[Vector2i(43,112),Vector2i(49,112)],[Vector2i(34,151),Vector2i(34,154)]]:
  var start=Maps.point(43500,road[0]);var goal=Maps.point(43500,road[1]);var clear=true
  for step in 25:
   var at=start.lerp(goal,float(step)/24.);clear=clear and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55)
  check(clear and main_walk_component.has(road[0])and main_walk_component.has(road[1]),"Additional post road uses original connected/collision-clear terrain "+str(road))
  if not clear:continue
  await position_at(start);var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
  for frame in 540:
   await physics_frame
   if map_position().distance_to(goal)<.6:break
  Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
  check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>start.distance_to(goal)-1.,"Normal input crosses the additional original post road "+str(road))
