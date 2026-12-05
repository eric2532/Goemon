extends "res://tests/forest-shrine/east_regional_arch_gates_cached_review.gd"
const Stable=preload("res://scripts/forest/forest_east_minokia_stable.gd")
func review_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Alyut Stable/Ground Refresh/Cached Continental/"
func family_source_paths()->Array:
 return super.family_source_paths()+["tests/forest-shrine/east_regional_arch_gates_cached_review.gd","scripts/forest/forest_east_minokia_stable.gd"]
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row)
 if current_source!=43000:return result
 var count_=0;var exact=true;var shared=true;var state=Maps.state(current_id)
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(node.get_meta("source_graphic",0))!=11082:continue
  shared=shared and node.multimesh.mesh==Stable.mesh(Maps.Art.data().graphics["11082"])
  for i in node.multimesh.instance_count:
   var pose=node.transform*node.multimesh.get_instance_transform(i);var cell=Vector2i(((Vector2(pose.origin.x,pose.origin.z)-state.origin)/3.).round())
   exact=exact and cell==Vector2i(502,838)and pose.basis.is_equal_approx(Basis.IDENTITY);count_+=1
 check(count_==1 and exact and shared,"Actual cached43000map keeps its one repaired stable at original502,838")
 return result
