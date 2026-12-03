extends "res://tests/forest-shrine/east_carved_54_region_review.gd"
## Current Explore dispatch in all five affected maps, without candidate swaps.
var geometry_recorded=false
func review_path()->String:return OUT54+"Canonical/"
func fixture_sites()->Array:return comparison_sites()
func use_candidates()->bool:return false
func fixture_source_paths()->Array:return super.fixture_source_paths()+["tests/forest-shrine/east_carved_54_region_review.gd"]
func fixture_scope()->String:return "Canonical1230054group25: all119originalPG1placements in five maps, default owner identity and exact scene counts, no fixture mesh swap or private context. Original walk/links and published51are preserved. Gameplay/camera review and short static frame samples only; other carved forms, whole rooms and whole-region smoothness remain unfinished."
func verify_batches(source:int):
 var actual={}
 for batch:MultiMeshInstance3D in game.world.find_children("RecoveredShalenaSolid_*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial==1230051:
   check(batch.multimesh.mesh==Piers.Base.mesh(serial,Maps.Art.data().graphics[str(serial)]),"Published51keeps its original complete master "+str(source));continue
  if serial!=1230054:continue
  var key=str(serial);actual[key]=int(actual.get(key,0))+batch.multimesh.instance_count
  check(batch.multimesh.mesh==Piers.mesh(serial,Maps.Art.data().graphics[key]),"Canonical54dispatch uses the reviewed immutable mesh "+str(source))
  if not geometry_recorded:
   var reviewed:Mesh=batch.multimesh.mesh;var vertices=0;var triangles=0
   for arrays:Array in reviewed.get_meta("east_cpu_arrays"):
    var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var indices:Variant=arrays[Mesh.ARRAY_INDEX]
    vertices+=points.size();triangles+=(indices.size()if indices is PackedInt32Array and not indices.is_empty()else points.size())/3
   observations.append({"shared_mesh_source":1230054,"surfaces":reviewed.get_surface_count(),"vertices":vertices,"triangles":triangles,"scope":"One immutable prepared mesh; original instances share it. No per-instance geometry copies or combat-time preparation."});geometry_recorded=true
 check(actual==census[str(source)],"Canonical54retains all original placements "+str(source))
 check(game.FalanTour.Regions.private_source_context==null and not swapped,"Canonical54uses no fixture swap or private source context")
 observations.append({"canonical_owner":1230054,"source":source,"actual_scene_counts":actual,"fixture_mesh_swap":false})
