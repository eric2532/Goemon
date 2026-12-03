extends "res://tests/forest-shrine/east_hospital_sign_paired_review.gd"
const Shed=preload("res://scripts/forest/forest_east_minokia_shed.gd")
const OLD_STABLE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Stable Before Shared Builder.gd"
func sign_serial()->int:return 11083
func sign_cell()->Vector2i:return Vector2i(135,127)
func road_start()->Vector2i:return Vector2i(131,124)
func road_end()->Vector2i:return Vector2i(131,128)
func second_stand()->Vector2i:return Vector2i(132,116)
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Shed11083 Paired/"
func additional_source_paths()->Array:return super.additional_source_paths()+["scripts/forest/forest_east_minokia_shed.gd","scripts/forest/forest_east_minokia_stable.gd","scripts/forest/forest_east_region_art.gd",OLD_STABLE]
func fixture_scope()->String:return "Private one-instance11083 livestock shed comparison at original135,127. Reuse stable shell, its measured native open front and plaster end, with four solid raised slat panels forming two roof vents. Two matched reachable eyes and normal west road. Source/walk/Native/collision/48NPC/travel unchanged; compare accepted stable arrays exactly after shared-builder extraction. No Main registration."
func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,_second:bool,bounds:AABB)->Dictionary:return await super.camera_view(id,wanted,center,height,true,bounds)
func prepare_candidate(_state:Dictionary)->Dictionary:
 var old_script=GDScript.new();old_script.source_code=FileAccess.get_file_as_string(OLD_STABLE);check(old_script.reload()==OK,"Archived accepted stable compiles for exact geometry preservation")
 var stable_g:Dictionary=Maps.Art.data().graphics["11082"];var old_stable:Mesh=old_script.mesh(stable_g);var now_stable=Shed.Stable.build(stable_g,Shed.East.data().graphics["11082"])
 check(var_to_bytes(old_stable.get_meta("east_cpu_arrays"))==var_to_bytes(now_stable.get_meta("east_cpu_arrays")),"Shared shell builder keeps every original stable array bit-identical before its separate stall-detail finish")
 var g:Dictionary=Maps.Art.data().graphics["11083"];var old:Mesh;var at=Maps.point(43500,sign_cell())
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=11083:continue
  for index in batch.multimesh.instance_count:
   if(batch.transform*batch.multimesh.get_instance_transform(index)).origin.distance_to(Vector3(at.x,0,at.y))<.00001:old=batch.multimesh.mesh;observations.append({"actual_source_owner":str(batch.name),"kind":Maps.Forms.kind(11083,false,g),"bounds":var_to_str(old.get_aabb())})
 check(old!=null,"Trace original source shed instance in the real renderer before replacing it")
 if old==null:return {"error":"No original source shed"}
 bar_mesh=Shed.mesh(g)
 check(bar_mesh!=null and bar_mesh.get_meta("minokia_livestock_shed",0)==11083 and bar_mesh.get_meta("raised_vent_panels",[]).size()==4,"Shed reuses original drawing with two solid slatted roof vents")
 if bar_mesh==null:return {"error":"Shed geometry preparation failed; no private replacement"}
 check(bar_mesh.get_aabb().position.y>= -2.121 and bar_mesh.get_aabb().end.y<10. and bar_mesh.get_aabb().size.x<15. and bar_mesh.get_aabb().size.z<36.,"Roof covers stay at measured shelter scale without runaway projection or submerged extensions")
 var local=bar_mesh.get_aabb().merge(old.get_aabb());local.position+=Vector3(at.x,0,at.y);target_bounds=AABB(local.position*game.model.falan_scale,local.size*game.model.falan_scale);candidates_ready=errors==0
 return {"source_graphic":11083,"source_cell":[135,127],"native_rgba_sha256":g.rgba_sha256,"old_bounds":var_to_str(old.get_aabb()),"candidate_bounds":var_to_str(bar_mesh.get_aabb()),"stable_arrays_preserved":true}
