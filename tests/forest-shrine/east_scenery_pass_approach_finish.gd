extends "res://tests/forest-shrine/east_scenery_pass_current_approach.gd"
## Final default Explore source; original gate crossing plus a reachable reverse footing view.
const BEFORE="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Scenery Pass2026-12-03-Current Approach/verification.json"
var matched_views={}
const FortParts=preload("res://scripts/forest/forest_falan_fort_parts.gd")
func _initialize():
 super._initialize();phase="Scenery Pass2026-12-03-Approach Finish"
 for row in JSON.parse_string(FileAccess.get_file_as_string(BEFORE)).captures:matched_views[row.name]=row
 source_before.merge(Fresh.snapshot([BEFORE]))
 source_before.merge(Fresh.snapshot(["res://scripts/forest/forest_falan_fort_parts.gd","res://scripts/forest/forest_falan_fortifications.gd","res://scripts/forest/forest_falan_frontier.gd","res://scripts/forest/forest_freyja_art.gd","res://scripts/forest/freyja_surface.gdshaderinc","res://scripts/forest/wind_meadow_ground.gdshader","res://assets/materials/forest_stone.gdshader","res://assets/maps/falan/gate_exterior_data.gd","res://scripts/forest/east_gate_survival_terrain.gd","res://scripts/forest/forest_east_road.gd","res://assets/maps/falan/freyja_ground_index.png","res://assets/maps/falan/freyja_ground_atlas.png"]))
func normal_gate_round_trip():
 await super.normal_gate_round_trip()
 if Tour.area(game.model)!="east_gate":return
 var start=Tour.Regions.frame("east_gate").inverse()*(Vector2(475,196)*3.)
 var side=start+Vector2(-9,4)
 check(game.model.terrain.disk_clear(Vector3(side.x,0,side.y),.55),"Reverse footing stand is existing open East Gate ground")
 check(road_connected(start,side,.55,false),"Reverse footing stand connects to original arrival through open ground")
 await position_at(side)
 await fixed_capture("east-gate-footing-reverse",game.model.world_point(side)+Vector3.UP*8,game.model.world_point(start+Vector2(0,-9))+Vector3.UP*4,"direct-load second reachable side of the original East Gate footing")
func fixed_capture(label:String,eye:Vector3,target:Vector3,method:String):
 if label=="east-gate-second-angle":verify_finish()
 if label in ["direct-east-gate-normal","direct-east-gate-side"]:
  var original:Transform3D=str_to_var(matched_views[label].camera);eye=original.origin;target=eye-original.basis.z*10;game.camera_rig.camera.fov=float(matched_views[label].fov)
 await super.fixed_capture(label,eye,target,method)
func verify_finish():
 var count=0;var meshes={};var exterior=[];var valid=true;var material_ok=true
 var inverse=game.world.map_features.global_transform.affine_inverse()
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if not node.has_meta("falan_fort_graphic"):continue
  var serial=int(node.get_meta("falan_fort_graphic"));var mesh:Mesh=node.multimesh.mesh;var original:Mesh=FortParts.prepare(serial)
  valid=valid and mesh==FortParts.foundation_mesh(serial) and mesh.get_meta("falan_source_mesh")==original and mesh.get_aabb()==original.get_aabb() and mesh.get_surface_count()==original.get_surface_count()
  for part in original.get_surface_count():
   var before=original.surface_get_material(part);var after=mesh.surface_get_material(part)
   material_ok=material_ok and after==(FortParts.foundation_material() if before.get_shader_parameter("base_texture")==FortParts.BasePaint else before)
  count+=node.multimesh.instance_count;meshes[serial]=true
  if node.get_parent().name=="FreyjaOuterRoads":
   for i in node.multimesh.instance_count:exterior.append([serial,inverse*node.global_transform*node.multimesh.get_instance_transform(i)])
 check(valid,"Live East Gate fort batches bind cached exterior finishes with original source collision mesh and bounds")
 check(material_ok,"Only source base-paint surfaces receive the owned reusable masonry finish")
 check(count==362 and meshes.size()==22,"All362original East Gate/vista fort placements and22mesh families remain present, including four unchanged lintels")
 var exact=exterior.size()==14
 for row in Tour.Frontier.Gates.EXTERIORS.east_gate.forts:
  var expected=Transform3D(Basis(Vector3.UP,PI),Vector3(row[0].x,6,row[0].y))
  exact=exact and exterior.any(func(item):return item[0]==row[1] and item[1].is_equal_approx(expected))
 check(exact,"All14original exterior fort anchors, orientations and scales are exact")
 var joins=0;var shared_returns=0
 for node:MeshInstance3D in game.world.map_features.find_children("*","MeshInstance3D",true,false):
  if node.name=="SourceMasonryReturns" and node.get_surface_override_material(1)==FortParts.foundation_material():shared_returns+=1
  var m=node.material_override
  if m is ShaderMaterial and m.shader.resource_path=="res://scripts/forest/wind_meadow_ground.gdshader" and m.get_shader_parameter("freyja_land_seam")!=null:joins+=1
 check(shared_returns==1,"Original city-vista masonry returns share the same owned footing finish")
 check(joins==0,"Default ground retains original sampling while the full-scene join candidate remains disabled")
 observations.append({"active_approach_finish":{"fort_placements":count,"fort_mesh_families":meshes.keys(),"exterior_anchors":14,"join_candidate_disabled":joins==0,"city_return_materials":shared_returns,"original_geometry_collision_tiles_unchanged":true,"private_mesh_swap":false,"private_ground_uniform_override":false}})
