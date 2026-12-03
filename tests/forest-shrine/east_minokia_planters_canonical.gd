extends "res://tests/forest-shrine/east_minokia_planters_baseline.gd"
const PLANTER_BEFORE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/Before/review.json"
const PLANTER_CONTRACT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/source-contracts.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/Canonical/"
func sites()->Array:return []
func additional_source_paths()->Array:return super.additional_source_paths()+[PLANTER_BEFORE,PLANTER_CONTRACT]
func fixture_scope()->String:return "Default Minokia72native low brick beds share three unchanged Falan masters. Replay all six original full-bounds reachable before eyes without private replacement. Preserve original arrival component, raw/walk/Native/collision/48NPC/travel and both normal planter-side road crossings. Tall hedge family remains separate unfinished work."
func prepare_candidate(state:Dictionary)->Dictionary:
 var previous=super.prepare_candidate(state);var expected={};var observed={};var cells:int=state.size.x*state.size.y
 for index in cells:
  var serial:int=state.raw.decode_u16(20+(cells+index)*2)
  if serial in Planters.IDS:expected["%d:%d,%d"%[serial,index%state.size.x,index/state.size.x]]=1
 var generic_shrubs=0
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial not in Planters.IDS:
   if str(batch.name).begins_with("leafy_shrub_"):generic_shrubs+=batch.multimesh.instance_count
   continue
  check(batch.multimesh.mesh==Planters.mesh(serial,Maps.Art.data().graphics[str(serial)]),"Active bed shares exact saved masonry/soil/leaf master "+str(serial))
  for index in batch.multimesh.instance_count:
   var pose=batch.transform*batch.multimesh.get_instance_transform(index);var cell=Vector2i(((Vector2(pose.origin.x,pose.origin.z)-state.origin)/3.).round());var key="%d:%d,%d"%[serial,cell.x,cell.y]
   observed[key]=int(observed.get(key,0))+1;check(pose.basis.is_equal_approx(Basis.IDENTITY),"Native planter retains original identity basis")
 check(expected.size()==72 and expected==observed,"Every original Minokia low bed retains its graphic/count/source anchor")
 check(generic_shrubs==2,"Low beds do not also receive72duplicate generic shrub lids; the two untouched tall ends remain")
 return {"canonical_native_planters":observed.size(),"original_anchors":expected==observed,"generic_shrubs":generic_shrubs,"private_swaps":false,"accepted_scenery":previous}
func walk_pilot_road():
 await super.walk_pilot_road()
 var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PLANTER_BEFORE));check(prior.failures==0 and prior.captures.size()==6,"Three original bed families retain both qualified before angles")
 for item:Dictionary in prior.captures:
  var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(43500,stand)
  check(main_walk_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Exact planter before stand remains reachable")
  await position_at(at);var pose:Transform3D=str_to_var(item.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation()
  await capture(item.name,43500,stand,"Default source-owned planter; literal original before pose; no private replacement")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Planter capture preserves literal paired camera")
