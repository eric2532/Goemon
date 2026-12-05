extends SceneTree
const Models=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
func _initialize():run.call_deferred()
func run():
 var assets=[];var materials={};var textures={};var total=0
 for serial in [11140,11142,11143,11145,11146]:
  var mesh=Models.mesh(Art.data().graphics[str(serial)],serial)
  var surfaces=[];var triangles=0;var local_materials={}
  for slot in mesh.get_surface_count():
   var a=mesh.surface_get_arrays(slot);var indices=a[Mesh.ARRAY_INDEX];var count_=a[Mesh.ARRAY_VERTEX].size()if indices==null or indices.is_empty()else indices.size();triangles+=count_/3
   var material:Material=mesh.surface_get_material(slot);materials[str(material.get_instance_id())]=true;local_materials[str(material.get_instance_id())]=true;var found=[]
   if material is ShaderMaterial:
    for param in material.shader.get_shader_uniform_list():
     var value=material.get_shader_parameter(param.name)
     if value is Texture2D:textures[value.resource_path]=[value.get_width(),value.get_height()];found.append(value.resource_path)
   surfaces.append({"slot":slot,"triangles":count_/3,"material_class":material.get_class(),"textures":found})
  total+=triangles;assets.append({"serial":serial,"mesh_parts":1,"triangles":triangles,"surfaces":surfaces,"materials":local_materials.size(),"log_count":mesh.get_meta("source_round_timber_count")})
 var f=FileAccess.open("res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/Asset Audit/prepared-mesh-inventory.json",FileAccess.WRITE);f.store_string(JSON.stringify({"assets":assets,"total_master_triangles":total,"materials":materials.size(),"textures":textures,"source":43600,"instances":48,"mode":"Explore only","runtime_owner":"OriginalMaps group44","scope":"Direct saved Godot ArrayMesh inventory. General GLB audit counted0for this.resdirectory; no GLB coverage claim."},"  "));f.close();print("STOCKADE_SHAPES_INVENTORY masters=5 triangles=",total," materials=",materials.size()," textures=",textures.size());quit()
