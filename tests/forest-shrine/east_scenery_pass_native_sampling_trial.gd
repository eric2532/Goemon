extends "res://tests/forest-shrine/east_scenery_pass_current_approach.gd"
## Isolate native tile color from lighting and terrain blending; private materials only.
func _initialize():
 super._initialize();phase="Scenery Pass2026-12-03-Native Sampling Trial"
 source_before.merge(Fresh.snapshot(["res://scripts/forest/forest_falan_fort_parts.gd","res://scripts/forest/forest_falan_fortifications.gd","res://scripts/forest/forest_falan_frontier.gd","res://scripts/forest/freyja_surface.gdshaderinc","res://scripts/forest/wind_meadow_ground.gdshader"]))
func fixed_capture(label:String,eye:Vector3,target:Vector3,method:String):
 await super.fixed_capture(label,eye,target,method)
 if label!="direct-east-gate-side":return
 var saved={};var materials={}
 for node:MeshInstance3D in game.world.map_features.find_children("*","MeshInstance3D",true,false):
  var paint=node.material_override
  if paint is ShaderMaterial and paint.shader.resource_path=="res://scripts/forest/wind_meadow_ground.gdshader":saved[node]=paint
 var unlit=Shader.new();unlit.code=FileAccess.get_file_as_string("res://scripts/forest/wind_meadow_ground.gdshader").replace("shader_type spatial;","shader_type spatial;\nrender_mode unshaded;")
 for node in saved:
  var paint:ShaderMaterial=saved[node]
  if not materials.has(paint):var copy:ShaderMaterial=paint.duplicate();copy.shader=unlit;materials[paint]=copy
  node.material_override=materials[paint]
 await super.fixed_capture(label+"-unlit",eye,target,method+"; private lighting isolation, original native sampling/blending preserved")
 var tile=Shader.new();tile.code='''shader_type spatial;
render_mode unshaded;
uniform float map_scale=1.0;
#include "res://scripts/forest/freyja_surface.gdshaderinc"
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 point=world.xz/map_scale;
 if(adjoining_city_clipped(point))discard;
 point=(map_frame*vec4(point.x,0.0,point.y,1.0)).xz;
 vec4 native=freyja_surface(point,false);
 if(native.a<.5)discard;
 ALBEDO=native.rgb;
}'''
 materials.clear()
 for node in saved:
  var paint:ShaderMaterial=saved[node]
  if not materials.has(paint):var copy:ShaderMaterial=paint.duplicate();copy.shader=tile;materials[paint]=copy
  node.material_override=materials[paint]
 await super.fixed_capture(label+"-native-only",eye,target,method+"; private exact recovered tile sampling, no lighting or procedural blend")
 for node in saved:node.material_override=saved[node]
 observations.append({"private_native_sampling":{"default_materials_restored":true,"geometry_collision_heights_unchanged":true,"default_active":false}})
