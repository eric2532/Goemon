extends "res://tests/forest-shrine/east_10074_forest_runtime_review.gd"
## Short live no-substitution pair; no additional focus-only performance loop.
const Contracts=preload("res://tests/forest-shrine/east_branch_grid_production_contracts.gd")
func review_path()->String:return Rounded.ROOT+"Transparent Branch Grid Study/Canonical Production/"
func review_source_paths()->Array:
 var result=super.review_source_paths()+["tests/forest-shrine/east_branch_grid_canonical_review.gd","tests/forest-shrine/east_branch_grid_production_contracts.gd",NativeTrees.Traced.BRANCH_GRID_CACHE]
 var cache:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(NativeTrees.Traced.BRANCH_GRID_CACHE))
 for path:String in cache.records:result.append(path);result.append(path+".import")
 return result
func measure_forest(_angle:int,_stand:Vector2i,_density:Dictionary,_art_phase:String="canonical"):pass
func measure_old10074_reference(_angle:int,_stand:Vector2i,_density:Dictionary):pass
func tree_density(id:int)->Dictionary:
 var result=super.tree_density(id);var instances=0;var sources={};var samplers={}
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if not node.multimesh.mesh.has_meta("east_branch_grid_compacted"):continue
  instances+=node.multimesh.instance_count;sources[str(int(node.get_meta("source_graphic")))]=true
  var serial=str(int(node.get_meta("source_graphic")))
  if not samplers.has(serial):samplers[serial]=Contracts.sampler_state(node.multimesh.mesh.surface_get_material(2))
 check(instances==965 and sources.size()==19,"All965source trees use the reviewed19-family grid in the live canonical owner without substitution")
 check(samplers.values().all(func(state):return state.correct),"Actual Metal native branch samplers retain original UV scale/offset/atlas/projection defaults")
 observations.append({"canonical_grid":{"instances":instances,"families":sources.size(),"samplers":samplers,"no_substitution":true,"no_performance_sample":true}})
 return result
