extends "res://tests/forest-shrine/east_hospital_sign_paired_review.gd"
func sites()->Array:return []
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Shed11083 Actual Owner/"
func additional_source_paths()->Array:return []
func fixture_scope()->String:return "Inspect actual43500PG1graphic11083at135,127 before authoring its repair. No swap, camera, Main, source, collision or Survival edits."
func prepare_candidate(state:Dictionary)->Dictionary:
 var at=Maps.point(43500,Vector2i(135,127));var found=[]
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=11083:continue
  for index in batch.multimesh.instance_count:
   var pose=batch.transform*batch.multimesh.get_instance_transform(index)
   found.append({"batch":str(batch.get_path()),"parent":var_to_str(batch.get_parent().global_transform),"pose":var_to_str(pose),"source_expected":var_to_str(at),"bounds":var_to_str(batch.multimesh.mesh.get_aabb()),"surfaces":batch.multimesh.mesh.get_surface_count(),"kind":Maps.Forms.kind(11083,false,Maps.Art.data().graphics["11083"])})
 check(found.size()==1,"Trace exactly one actual native shed owner")
 check(DisplayServer.get_name()!="headless"and found.size()==1 and str_to_var(found[0].pose).origin.distance_to(Vector3(at.x,0,at.y))<.00001,"Real renderer reads back the original source transform; dummy MultiMesh identity is not placement evidence")
 var cells=state.size.x*state.size.y;var tuples=[]
 for i in cells:
  if state.raw.decode_u16(20+(cells+i)*2)==11083:tuples.append([i%state.size.x,i/state.size.x])
 return {"actual_source_11083":found,"source_tuples":tuples,"origin":var_to_str(state.origin),"model_floor":game.model.falan_floor}
func walk_pilot_road():pass
