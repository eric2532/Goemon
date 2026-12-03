extends "res://tests/forest-shrine/east_reused_planters_region_review.gd"
const BASE_GATE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Gateway10047 Source/"
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
var review_serial=10047
func candidate()->bool:return "--candidate"in OS.get_cmdline_user_args()
func family_root()->String:return BASE_GATE+"Region/"
func review_path()->String:return family_root()+("Candidate/"if candidate()else"Canonical/"if after()else"Before/")
func census_file()->String:return BASE_GATE+"region-placement-census.json"
func sites_file()->String:return BASE_GATE+"region-review-sites.json"
func appearance_ids()->Array:return [10047,10048]
func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 review_serial=serial
 return load("res://scripts/forest/forest_east_native_gateways.gd").mesh(serial,g)
func load_entry(source:int,entry:Vector2i)->bool:
 var loaded=await super.load_entry(source,entry)
 if loaded and candidate():
  for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   var serial=int(node.get_meta("source_graphic",0))
   if serial in appearance_ids():node.multimesh.mesh=prepared_mesh(serial,Maps.Art.data().graphics[str(serial)])
 return loaded
func deterministic_review()->bool:return true
func camera_choice(seed:Vector2i,bounds:AABB,second:bool)->Dictionary:
 # Frame the reconstructed complete gateway. The incorrect old X slab may extend outside this matched view.
 var gate=load("res://scripts/forest/forest_east_native_gateways.gd");var own_bounds: AABB=gate.mesh(review_serial,Maps.Art.data().graphics[str(review_serial)]).get_aabb()
 var anchor=bounds.position-own_bounds.position*game.model.falan_scale;var other=10048 if review_serial==10047 else 10047
 var other_bounds:AABB=gate.mesh(other,Maps.Art.data().graphics[str(other)]).get_aabb()
 var pair=bounds.merge(AABB(anchor+(other_bounds.position+Vector3(0,0,-15 if review_serial==10047 else 15))*game.model.falan_scale,other_bounds.size*game.model.falan_scale))
 return await super.camera_choice(seed,pair,second)
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row)
 if current_source==44000 and after():
  var ceiling=game.world.map_features.find_child("SolidCaveCeiling",true,false)as MeshInstance3D
  var body=game.world.map_features.find_child("SolidCaveCeilingCollision",true,false)as StaticBody3D
  check(ceiling!=null and body!=null and body.collision_layer==1,"Original volcano roof owner and active collision remain present")
  if ceiling!=null:
   var roof_bounds:AABB=ceiling.global_transform*ceiling.mesh.get_aabb();var gate_top=-INF
   for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
    if int(node.get_meta("source_graphic",0))!=10047:continue
    for i in node.multimesh.instance_count:
     var bounds:AABB=(node.global_transform*node.multimesh.get_instance_transform(i))*node.multimesh.mesh.get_aabb();gate_top=maxf(gate_top,bounds.end.y)
   check(roof_bounds.position.y-gate_top>1.49*game.model.falan_scale,"Actual rendered volcano ceiling clears the original gateway by1.5m")
   observations.append({"volcano_ceiling_source_height":Maps.ceiling_height(current_id),"actual_roof_world_bounds":var_to_str(roof_bounds),"actual_gateway_world_top":gate_top,"world_clearance":roof_bounds.position.y-gate_top,"original_ceiling_collision_present":body!=null})
 for serial in appearance_ids():
  var records=[]
  for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   if int(node.get_meta("source_graphic",0))!=serial:continue
   var poses=[]
   for i in node.multimesh.instance_count:poses.append(var_to_str(node.transform*node.multimesh.get_instance_transform(i)))
   records.append({"node":str(node.get_path()),"mesh_bounds":var_to_str(node.multimesh.mesh.get_aabb()),"native_ice_contour":node.multimesh.mesh.get_meta("native_ice_contour",0),"poses":poses})
  observations.append({"source_graphic":serial,"actual_renderer_batches":records})
 return result
func family_source_paths()->Array:
 var paths=["scripts/forest/forest_original_map_solids.gd","assets/maps/falan/university_region/ice_walls.json","tests/forest-shrine/east_native_gateway_review.gd","scripts/forest/forest_east_native_gateways.gd","scripts/forest/forest_falan_interior.gd","scripts/forest/forest_east_fallback_families.gd","scripts/forest/forest_falan_building_shapes.gd","tools/prepare_east_native_gateways.py"]
 for name in ["data.json","surfaces.png","10047.png","10048.png"]:paths.append("assets/maps/falan/east_region/native_gateways/"+name)
 return paths
