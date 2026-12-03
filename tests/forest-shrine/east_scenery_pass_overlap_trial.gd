extends "res://tests/forest-shrine/east_scenery_pass_current_approach.gd"
## Isolate the joined city surface without touching collision or recovered terrain.
func _initialize():
 super._initialize();phase="Scenery Pass2026-12-03-Overlap Trial"
 source_before.merge(Fresh.snapshot(["res://scripts/forest/forest_falan_frontier.gd","res://scripts/forest/freyja_surface.gdshaderinc","res://scripts/forest/wind_meadow_ground.gdshader"]))
func fixed_capture(label:String,eye:Vector3,target:Vector3,method:String):
 await super.fixed_capture(label,eye,target,method)
 if label!="direct-east-gate-side":return
 var city=game.world.map_features.find_child("CompleteFalanGround",true,false)
 check(city is MeshInstance3D,"Private overlap trial identifies joined city ground")
 if city==null:return
 city.hide()
 await super.fixed_capture(label+"-no-city-ground",eye,target,method+"; private joined city visual hidden, collision unchanged")
 city.show()
 var original:ShaderMaterial=city.material_override
 var source=original.shader.code
 source=source.replace('#include "res://scripts/forest/freyja_surface.gdshaderinc"',FileAccess.get_file_as_string("res://scripts/forest/freyja_surface.gdshaderinc"))
 source=source.replace("textureGrad(atlas_texture,uv,dFdx(axes)*31.0/32.0,dFdy(axes)*31.0/32.0)","textureLod(atlas_texture,uv,0.0)")
 var shader=Shader.new();shader.code=source
 var changed={}
 for node:MeshInstance3D in game.world.map_features.find_children("*","MeshInstance3D",true,false):
  var paint=node.material_override
  if paint is ShaderMaterial and paint.shader.resource_path=="res://scripts/forest/wind_meadow_ground.gdshader":
   var candidate:ShaderMaterial=paint.duplicate();candidate.shader=shader;changed[node]=paint;node.material_override=candidate
 await super.fixed_capture(label+"-native-lod0",eye,target,method+"; private native ground mip-gradient isolation, all geometry retained")
 for node in changed:node.material_override=changed[node]
 observations.append({"private_overlap_trial":{"city_visual_restored":city.visible,"lod0_default_active":false,"collision_heights_layout_changed":false}})
