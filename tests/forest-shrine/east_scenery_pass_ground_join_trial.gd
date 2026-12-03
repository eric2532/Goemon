extends "res://tests/forest-shrine/east_scenery_pass_current_approach.gd"
## Private 18cm join fringe; no source tile, road, terrain or collision edits.
func _initialize():
 super._initialize();phase="Scenery Pass2026-12-03-Ground Join Trial"
 source_before.merge(Fresh.snapshot(["res://scripts/forest/forest_falan_fort_parts.gd","res://scripts/forest/forest_falan_fortifications.gd","res://scripts/forest/forest_falan_frontier.gd","res://scripts/forest/freyja_surface.gdshaderinc","res://scripts/forest/wind_meadow_ground.gdshader","res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Footing Source Trace/private-native-ground-join.gdshaderinc"]))
func fixed_capture(label:String,eye:Vector3,target:Vector3,method:String):
 await super.fixed_capture(label,eye,target,method)
 if label not in ["east-gate-second-angle","direct-east-gate-side"]:return
 var paints={}
 var shader=Shader.new();shader.code=FileAccess.get_file_as_string("res://scripts/forest/wind_meadow_ground.gdshader").replace('#include "res://scripts/forest/freyja_surface.gdshaderinc"',FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Footing Source Trace/private-native-ground-join.gdshaderinc"))
 for node:MeshInstance3D in game.world.map_features.find_children("*","MeshInstance3D",true,false):
  var paint=node.material_override
  if paint is ShaderMaterial and paint.shader.resource_path=="res://scripts/forest/wind_meadow_ground.gdshader" and not paints.has(node):
   paints[node]=paint;var candidate:ShaderMaterial=paint.duplicate();candidate.shader=shader;candidate.set_shader_parameter("freyja_land_seam",.06);node.material_override=candidate
 await super.fixed_capture(label+"-joined",eye,target,method+"; private18cm native floor join comparison")
 for node in paints:node.material_override=paints[node]
 observations.append({"private_native_join":{"capture":label,"fringe_meters":.18,"default_active":false,"default_materials_restored":true,"geometry_collision_heights_tiles_unchanged":true}})
