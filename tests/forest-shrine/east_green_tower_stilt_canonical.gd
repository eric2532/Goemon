extends "res://tests/forest-shrine/east_green_tower_stilt_baseline.gd"
const GreenOwner=preload("res://scripts/forest/forest_east_green_tower_backgrounds.gd")
const GREEN_PAIRED="res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Green Tower/Before Depth/review.json"
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Green Tower/Canonical/"
func sites()->Array:return []
func additional_source_paths()->Array:return super.additional_source_paths()+[GREEN_PAIRED,Green.ROOT+"pool-water.json"]
func fixture_scope()->String:return "Default43500three original northern green-tower compounds at44,82/90,82/90,143; exact source anchors,171structural BG tuples and313closed water cells. Replay all six original reachable before eyes without private replacements; preserve source/walk/Native/collision/48NPC/travel and accepted scenery. Test all three original room entries and returns through normal input. Southern58,191different layout stays generic and unchanged. Hidden depth is inferred; material/detail polish remains separate."
func prepare_candidate(state:Dictionary)->Dictionary:
 var previous=super.prepare_candidate(state);var owner=GreenOwner.new(state);var proof:Dictionary=game.world.map_features.get_meta("minokia_green_tower_compounds",{});var expected={};var observed={};var southern=0
 check(proof.get("houses",0)==3 and proof.get("changed_bg_tuples",0)==171 and proof.get("native_water_cells",0)==313,"Default owner activates exactly the three original matching northern compounds")
 check(proof.get("original_bg_triangles",0)==342 and proof.get("original_water_triangles",0)==626 and proof.get("no_gpu_ground_readback",false),"Production shares original CPU floor arrays with exact triangle counts")
 for cell:Vector2i in owner.houses:
  var at=Maps.point(43500,cell);expected[var_to_str(Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y)))]=true
 var south=Maps.point(43500,Vector2i(58,191))
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=1233287:continue
  for index in batch.multimesh.instance_count:
   var pose=batch.transform*batch.multimesh.get_instance_transform(index);var key=var_to_str(pose)
   if expected.has(key):observed[key]=true;check(batch.multimesh.mesh==Green.mesh(),"Northern source shares its own cached measured variant")
   elif pose.is_equal_approx(Transform3D(Basis.IDENTITY,Vector3(south.x,0,south.y))):southern+=1;check(batch.multimesh.mesh!=Green.mesh(),"Different southern source keeps its existing renderer")
   else:check(false,"Unexpected green-tower instance outside original four anchors")
 check(observed==expected and southern==1,"All four original positions remain exact, three repaired and southern untouched")
 return {"canonical_green_tower_owner":proof,"source_transforms":observed.keys(),"southern_source_unchanged":true,"private_swaps":false,"preserved_blue_gold":previous}
func walk_pilot_road():
 await super.walk_pilot_road()
 var baseline:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(GREEN_PAIRED));check(baseline.failures==0 and baseline.captures.size()==6,"All three original northern houses have complete paired-camera baselines")
 for item:Dictionary in baseline.captures:
  var stand=Vector2i(item.cell[0],item.cell[1]);var at=Maps.point(43500,stand)
  check(camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Matched northern cottage eye remains original-source reachable")
  await position_at(at);var pose:Transform3D=str_to_var(item.camera);game.camera_rig.camera.global_transform=pose;game.camera_rig.camera.reset_physics_interpolation();await capture(item.name,43500,stand,"Default green-tower compound; exact original before eye; no private replacement")
  check(game.camera_rig.camera.global_transform.is_equal_approx(pose),"Default northern cottage capture retains exact paired pose")
 await doorway(Vector2i(45,87),43510)
 await doorway(Vector2i(91,87),43530)
 await doorway(Vector2i(91,148),43571)
