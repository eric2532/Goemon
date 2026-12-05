extends "res://tests/forest-shrine/east_twin_turret_baseline.gd"
const ArchGates=preload("res://scripts/forest/forest_east_minokia_arch_gates.gd")
var passage:Mesh
func camera_pitches()->Array:return [.35,.5,.2,.65,.9,1.1]
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Canal Props/Before/"
func sites()->Array:return [
 [43500,11332,Vector2i(66,120),"cottage-arch",Vector2i(68,124),Vector2i(68,124)],
 [43500,11075,Vector2i(17,114),"west-open-gate",Vector2i(26,109),Vector2i(26,111)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial in ArchGates.IDS
func site_mesh(_source:int,serial:int,g:Dictionary)->Mesh:
 if serial!=11332:return comparison_bounds(serial,g)
 if passage!=null:return passage
 var parts=[]
 for item:Dictionary in ArchGates.data().placements:
  if Vector2i(item.cell[0],item.cell[1])==Vector2i(17,114):continue
  var model=comparison_bounds(int(item.serial),Maps.Art.data().graphics[str(int(item.serial))]);parts.append(ArchGates.East.transformed_existing(model,Transform3D(Basis.IDENTITY,Vector3((item.cell[0]-66)*3.,0,(item.cell[1]-120)*3.))))
 passage=ArchGates.East.combine(parts);return passage
func comparison_bounds(serial:int,g:Dictionary)->Mesh:
 # Frame both original and proposed silhouettes; the old wide box is itself the before target.
 var family=Maps.Forms.kind(serial,false,g);var original=Maps.Forms.mesh(serial,family,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial))
 var bounds=ArchGates.East.structure();bounds.box(original.get_aabb())
 return ArchGates.East.combine([ArchGates.mesh(serial,g),bounds.finish()])
func additional_source_paths()->Array:
 var paths=super.additional_source_paths()+["scripts/forest/forest_east_minokia_arch_gates.gd","scripts/forest/forest_east_il_gate_parts.gd","tools/prepare_east_minokia_arch_gates.py","tools/prepare_east_minokia_arch_gates.gd","tests/forest-shrine/east_minokia_arch_gate_baseline.gd"]
 for name:String in DirAccess.get_files_at(ArchGates.ROOT):
  if name.get_extension()in["json","png","res"]:paths.append(ArchGates.ROOT+name)
 return paths
func prepare_candidate(state:Dictionary)->Dictionary:
 var preserved=super.prepare_candidate(state);ArchGates.validate(state);var seen=[];var renderers=[]
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial not in ArchGates.IDS:continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var family=Maps.Forms.kind(serial,false,g)
  var reference=Maps.Forms.mesh(serial,family,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial))
  check(batch.multimesh.mesh==reference,"Actual before batch is produced by OriginalMapSolids "+str(serial)+"/"+family)
  renderers.append({"serial":serial,"layer":"PG1","renderer":"forest_original_map_solids.gd::mesh","family":family,"bounds":str(batch.multimesh.mesh.get_aabb()),"original_rgba_sha256":g.rgba_sha256})
  for index in batch.multimesh.instance_count:seen.append(serial)
 seen.sort();check(seen==[11075,11075,11076,11331,11332],"All five original arch/gate placements retain current before renderer")
 return {"preserved_cottages":preserved,"arch_gate_source_trace":renderers,"proposed_mesh_supplies_bounds_only":true}
func walk_segment(start_cell:Vector2i,end_cell:Vector2i):
 var start=Maps.point(43500,start_cell);var goal=Maps.point(43500,end_cell);check(main_walk_component.has(start_cell)and main_walk_component.has(end_cell),"Existing passage endpoints share original arrival component")
 await position_at(start);var direction=(goal-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for frame in 480:
  await physics_frame
  if map_position().distance_to(goal)<.6 or game.model.falan_floor!=43500:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500 and(map_position()-start).dot(direction)>start.distance_to(goal)-.8 and absf((map_position()-start).cross(direction))<.6,"Normal input crosses original arch/gate road "+str(start_cell)+"→"+str(end_cell))
 observations.append({"normal_arch_gate_road":{"start":[start_cell.x,start_cell.y],"end":[end_cell.x,end_cell.y]}})
func walk_pilot_road():
 await walk_segment(Vector2i(68,124),Vector2i(68,119));await walk_segment(Vector2i(68,119),Vector2i(68,124));await walk_segment(Vector2i(19,116),Vector2i(24,116));await doorway(Vector2i(68,118),43540)
func fixture_scope()->String:return "Default original43500before arch/gate enrollment; source/layer/actual renderer trace for all five placements. Candidate bounds only, no scene swaps. Two arrival-connected views each for full four-part cottage passage and west leaf. Native west16,114/18,114pockets stay disconnected; view from original road, no invented passage. Existing68,124↔68,119and19,116→24,116normal roads plus43540entry/return; retain source/walk/Native/collision/NPC/travel."
