extends "res://tests/forest-shrine/east_embedded_carved_piers_maps_review.gd"
## Matched direct-map views of the constrained embedded-wall profile correction.
const OUTPUT="res://build/Other Files/Asset Toolkit/East Gate Region/Mouse Room Piers/Embedded Wall Profiles 2026-12-02/"
var view_phase=""
var site_index=0
func review_path()->String:return OUTPUT+(""if view_phase.is_empty()else view_phase+"/")
func source_census_path()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Mouse Room Piers/Embedded Four Private Actual/native-placements.json"
func use_candidates()->bool:return view_phase=="After"
func comparison_sites()->Array:return super.fixture_sites()
func fixture_sites()->Array:
 var original=comparison_sites()
 return original if "--before"in OS.get_cmdline_user_args()else original+original
func landmark(site:Array):
 view_phase="Before"if site_index<comparison_sites().size()else"After"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(review_path()))
 var first_capture=captures.size()
 await super.landmark(site)
 for index in range(first_capture,captures.size()):captures[index]["phase"]=view_phase
 site_index+=1
func fixture_source_paths()->Array:
 return super.fixture_source_paths()+["tests/forest-shrine/east_embedded_carved_piers_maps_review.gd","assets/maps/falan/east_region/carved_pier_study/inferred-profiles.json","assets/maps/falan/east_region/carved_pier_study/inferred-1230054-front-v1.png","assets/maps/falan/east_region/carved_pier_study/inferred-1230054-front-provenance-v1.json"]
func fixture_scope()->String:return "Matched canonical no-swap Before and private After, in separate image folders in the same source33608scene. Only original four embedded wall variants are swapped after the baseline. Complete source census, walk, links and Native payload stay unchanged; published51and every physical/travel owner are preserved. No canonical four-variant hook or whole-room acceptance."
func verify_batches(source:int):
 if use_candidates():
  super.verify_batches(source);return
 var actual={}
 for batch:MultiMeshInstance3D in game.world.find_children("RecoveredShalenaSolid_*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if not site_owned(source,serial):continue
  var key=str(serial);actual[key]=int(actual.get(key,0))+batch.multimesh.instance_count
  check(not batch.multimesh.mesh.has_meta("private_embedded_pier"),"Canonical baseline has no private embedded-wall mesh "+key)
 check(actual==census[str(source)],"Canonical baseline retains every original wall placement")
 observations.append({"canonical_baseline":true,"fixture_mesh_swap":false,"source":source,"actual_scene_counts":actual})
