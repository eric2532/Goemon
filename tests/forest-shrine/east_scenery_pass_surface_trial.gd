extends "res://tests/forest-shrine/east_scenery_pass_current_approach.gd"
## Private material-only experiments; keep default resources and physics untouched.
const Fort=preload("res://scripts/forest/forest_stone_fort.gd")
const Parts=preload("res://scripts/forest/forest_falan_fort_parts.gd")
func _initialize():
 super._initialize();phase="Scenery Pass2026-12-03-Surface Trial"
 source_before.merge(Fresh.snapshot(["res://scripts/forest/forest_falan_fort_parts.gd","res://scripts/forest/forest_east_road.gd","res://scripts/forest/forest_freyja_art.gd","res://scripts/forest/freyja_surface.gdshaderinc","res://scripts/forest/wind_meadow_ground.gdshader","res://assets/materials/forest_stone.gdshader"]))
func fixed_capture(label:String,eye:Vector3,target:Vector3,method:String):
 await super.fixed_capture(label,eye,target,method)
 if label=="east-gate-second-angle":
  var originals={};var candidates={};var placements=0
  var material:ShaderMaterial=Fort.material(Color("8b8970")).duplicate()
  material.set_shader_parameter("masonry_tile",Vector2(.82,.34));material.set_shader_parameter("weathered_masonry",true)
  for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
   if not node.has_meta("falan_fort_graphic"):continue
   var old:Mesh=node.multimesh.mesh
   if not candidates.has(old):
    var candidate:Mesh=old.duplicate();var changed=0
    for part in old.get_surface_count():
     var paint=old.surface_get_material(part)
     if paint is ShaderMaterial and paint.get_shader_parameter("base_texture")==Parts.BasePaint:
      candidate.surface_set_material(part,material);changed+=1
    if changed==0:continue
    candidates[old]=candidate
   originals[node]=old;node.multimesh.mesh=candidates[old];placements+=node.multimesh.instance_count
  check(placements>0,"Private footing trial changes existing fort base materials only")
  await super.fixed_capture(label+"-masonry",eye,target,method+"; private material-only footing comparison")
  for node in originals:node.multimesh.mesh=originals[node]
  observations.append({"private_foundation_trial":{"placements":placements,"shared_mesh_candidates":candidates.size(),"geometry_or_collision_changed":false,"default_active":false}})
 if label!="direct-east-gate-side":return
 var grounds=[]
 for node:MeshInstance3D in game.world.map_features.find_children("*","MeshInstance3D",true,false):
  var material=node.material_override
  if material is ShaderMaterial and material.shader.resource_path=="res://scripts/forest/wind_meadow_ground.gdshader":grounds.append(node)
 var casting={}
 for node in grounds:casting[node]=node.cast_shadow;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 await super.fixed_capture(label+"-no-ground-cast",eye,target,method+"; private terrain self-shadow test, all foliage retained")
 for node in casting:node.cast_shadow=casting[node]
 var archived={}
 for node in grounds:
  var mat:ShaderMaterial=node.material_override
  if archived.has(mat):continue
  archived[mat]=mat.get_shader_parameter("use_freyja_surface");mat.set_shader_parameter("use_freyja_surface",false)
 await super.fixed_capture(label+"-procedural",eye,target,method+"; private recovered-ground texture toggle, geometry/shadows unchanged")
 for mat in archived:mat.set_shader_parameter("use_freyja_surface",archived[mat])
 observations.append({"private_ground_trial":{"ground_nodes":grounds.map(func(n):return str(n.get_path())),"default_active":false,"ground_heights_collision_layout_changed":false}})
