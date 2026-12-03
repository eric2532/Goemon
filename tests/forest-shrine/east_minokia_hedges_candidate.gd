extends "res://tests/forest-shrine/east_minokia_hedges_baseline.gd"
const HEDGE_BEFORE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/Before/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/Candidate/"
func sites()->Array:return []
func private_replacement()->bool:return true
func additional_source_paths()->Array:return super.additional_source_paths()+[HEDGE_BEFORE]
func fixture_scope()->String:return "Private source-sized hedge prototype in the actual Minokia scene. Replace only28existing source hedge visual batches and hide their two old extra generic shrubs. Original anchors/raw/walk/Native/collision/48NPC/travel unchanged. Six literal before-camera replays and both roads. This is early visual review, not production enrollment or whole-map acceptance."
func prepare_candidate(state:Dictionary)->Dictionary:
 var previous=super.prepare_candidate(state);var count=0;var hidden=0
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial in Hedges.IDS:
   if private_replacement():batch.multimesh.mesh=Hedges.mesh(serial,Maps.Art.data().graphics[str(serial)])
   else:check(batch.multimesh.mesh==Hedges.mesh(serial,Maps.Art.data().graphics[str(serial)]),"Default original hedge batch uses its complete saved master")
   count+=batch.multimesh.instance_count
  elif str(batch.name).begins_with("leafy_shrub_"):
   hidden+=batch.multimesh.instance_count
   if private_replacement():batch.hide()
 check(count==28 and hidden==(2 if private_replacement()else 0),"Exact28native hedge visuals without duplicate generic shrubs")
 return {"hedge_instances":count,"private_replacement":private_replacement(),"hidden_old_shrubs":hidden,"preserved_accepted_scenery":previous}
func walk_pilot_road():
 await super.walk_pilot_road()
 var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(HEDGE_BEFORE));check(prior.failures==0 and prior.captures.size()==6,"All three hedge variants have qualified original before pairs")
 for item:Dictionary in prior.captures:
  var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(43500,stand);check(main_walk_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Hedge matched stand retains original source reachability")
  await position_at(at);var pose:Transform3D=str_to_var(item.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
  await capture(item.name,43500,stand,"Private hedge prototype at literal original before camera")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Private hedge retains exact paired eye")
