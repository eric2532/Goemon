extends SceneTree
const Models=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
func _initialize():run.call_deferred()
func run():
 var mesh:Mesh=Models.mesh(Art.data().graphics["11145"]);var materials={};var textures={};var surfaces=[];var triangles=0
 for slot in mesh.get_surface_count():
  var a:Array=mesh.surface_get_arrays(slot);var indices=a[Mesh.ARRAY_INDEX];var count_=a[Mesh.ARRAY_VERTEX].size()if indices==null or indices.is_empty()else indices.size();triangles+=count_/3
  var material:Material=mesh.surface_get_material(slot);materials[str(material.get_instance_id())]=true;var found=[]
  if material is ShaderMaterial:
   for param in material.shader.get_shader_uniform_list():
    var value=material.get_shader_parameter(param.name)
    if value is Texture2D:textures[value.resource_path]=[value.get_width(),value.get_height()];found.append(value.resource_path)
  surfaces.append({"slot":slot,"triangles":count_/3,"material_class":material.get_class(),"textures":found})
 var output={"mesh_parts":1,"surfaces":surfaces,"materials":materials.size(),"textures":textures,"triangles":triangles,"instances":33,"source":43600,"serial":11145,"mode":"Explore only","runtime_owner":"OriginalMaps group44","scope":"Focused saved ArrayMesh inventory. General GLB auditor reported0because this resource is.res; no GLB coverage claim."}
 var f=FileAccess.open("res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Preview/Asset Audit/prepared-mesh-inventory.json",FileAccess.WRITE);f.store_string(JSON.stringify(output,"  "));f.close();print("GHANA_STOCKADE_INVENTORY ",JSON.stringify(output));quit()
