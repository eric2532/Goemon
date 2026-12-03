extends "res://tests/forest-shrine/east_native_trees_actual_review.gd"
## Same direct-map camera before/after; only this scene's shared tree mesh changes.
const Rounded=preload("res://tests/forest-shrine/east_source100_rounded_leaf_candidate.gd")
func review_path()->String:return Rounded.ROOT+"Actual31913/"
func sites()->Array:return [[31913,10074,Vector2i(29,26),"native-green-broadleaf",Vector2i(29,30),Vector2i(25,30)]]
func site_mesh(_source:int,serial:int,_g:Dictionary)->Mesh:return Rounded.mesh(serial)
func candidate_swap()->bool:return true
func sample_frames(_label:String,_source:int,_phase:String):pass
func review_source_paths()->Array:return super.review_source_paths()+["tests/forest-shrine/east_source100_rounded_leaf_candidate.gd","tests/forest-shrine/east_source100_whole_canopy_candidate.gd",Rounded.ROOT+"native-rounded-leaf.png",Rounded.ROOT+"source.json","scripts/forest/wind_meadow_foliage.gdshader","assets/models/environments/wind_meadow/crossgate_flora/cg_woodland.glb",NativeTrees.ROOT+"10074-branches.png",NativeTrees.ROOT+"10074-foliage.png","scripts/forest/crowd/army_runtime.gd","scripts/forest/crowd/army_kit_data.gd","scripts/forest/crowd/east_region_sprites.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib","assets/characters/crossgate/east_region/motions.json","assets/characters/crossgate/east_region/species.json"]
func capture(label:String,source:int,stand:Vector2i,method:String):
 if not candidate_swap():
  await sample_frames(label,source,"canonical")
  await super.capture(label+"-canonical",source,stand,method+"; production owner, no mesh replacement")
  return
 var nav=var_to_bytes(game.army_runtime.navigation_data(game.model,true));var links=var_to_bytes(game.model.get_meta("falan_links",[]));var original=[];var fog_before=game.world.fog_materials.duplicate();var owned_count=game.world.map_features.get_meta("recovered_canopy_owned_meshes",0)
 await sample_frames(label,source,"before")
 await super.capture(label+"-before",source,stand,method+"; current canonical tree")
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",-1))!=10074 or not node.multimesh.mesh.get_meta("east_native_tree_fit",false):continue
  original.append([node,node.multimesh]);var private_multimesh:MultiMesh=node.multimesh.duplicate();private_multimesh.mesh=Rounded.mesh(10074);node.multimesh=private_multimesh
 check(not original.is_empty(),"Direct source map includes original10074 placements "+str(source))
 preload("res://scripts/forest/forest_wind_meadow_art.gd").register_recovered_canopies(game.world,game.world.map_features)
 for material:ShaderMaterial in game.world.fog_materials:
  material.set_shader_parameter("hero_position",Vector2(game.model.hero_position.x,game.model.hero_position.z));material.set_shader_parameter("canopy_cutaway",game.model.phase=="wave")
 await sample_frames(label,source,"after")
 await super.capture(label+"-after",source,stand,method+"; private whole-canopy rounded-leaf material, identical camera")
 check(nav==var_to_bytes(game.army_runtime.navigation_data(game.model,true)),"Tree preview preserves complete Native navigation")
 check(links==var_to_bytes(game.model.get_meta("falan_links",[])),"Tree preview preserves original travel links")
 for row in original:row[0].multimesh=row[1]
 game.world.fog_materials=fog_before;game.world.map_features.set_meta("recovered_canopy_owned_meshes",owned_count)
