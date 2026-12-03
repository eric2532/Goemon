extends "res://tests/forest-shrine/east_scenery_pass_gate_review.gd"
## Fresh normal Explore baseline after regional pier enrollment; retain historical shots.
func _initialize():
 super._initialize();phase="Scenery Pass2026-12-03-Current Approach"
 source_before.merge(Fresh.snapshot(["res://tests/forest-shrine/east_scenery_pass_gate_review.gd"]))
func fixed_capture(label:String,eye:Vector3,target:Vector3,method:String):
 await super.fixed_capture(label,eye,target,method)
 var materials=[]
 for material:ShaderMaterial in game.world.fog_materials:
  if material.shader.resource_path!="res://scripts/forest/wind_meadow_foliage.gdshader":continue
  materials.append({"shader":material.shader.resource_path,"tree":material.get_shader_parameter("tree"),"canopy":material.get_shader_parameter("canopy"),"cutaway":material.get_shader_parameter("canopy_cutaway"),"shader_hero_position":var_to_str(material.get_shader_parameter("hero_position")),"tint":var_to_str(material.get_shader_parameter("foliage_tint"))})
 observations.append({"actual_explore_render_state":{"capture":label,"area":Tour.area(game.model),"floor":game.model.falan_floor,"phase":game.model.phase,"model_hero_position":var_to_str(game.model.hero_position),"player_position":var_to_str(game.player.global_position),"camera":var_to_str(game.camera_rig.camera.global_transform),"rig_yaw":game.camera_rig.yaw,"rig_pitch":game.camera_rig.pitch,"falan_scale":game.model.falan_scale,"wind_materials":materials},"scope":"Diagnostics only; no shader/material/phase/cutaway mutation. No assumption about the cause of prior foliage visibility differences."})
