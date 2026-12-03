extends SceneTree
const Cottages=preload("res://scripts/forest/forest_east_stilt_compounds.gd")
const Sources=preload("res://tests/forest-shrine/east_review_sources.gd")
func _initialize():call_deferred("run")
func run():
 var paths=[get_script().resource_path,"scripts/forest/forest_east_stilt_compounds.gd","scripts/forest/forest_east_region_art.gd","scripts/forest/forest_coastal_mesh.gd","scripts/forest/forest_falan_building_shapes.gd","assets/maps/falan/east_region/stilt_compounds/data.json","assets/maps/falan/east_region/stilt_compounds/1233284-front.png","assets/maps/falan/east_region/stilt_compounds/1233284-surfaces.png"]
 var hashes=Sources.snapshot(paths);var mesh=Cottages.mesh(1233284);var arrays:Array=mesh.get_meta("east_cpu_arrays");var triangles=0;var vertices=0;var materials={};var textures={};var rows=[]
 for surface in mesh.get_surface_count():
  var source:Array=arrays[surface];var count_:int=source[Mesh.ARRAY_VERTEX].size();vertices+=count_;var ids:Variant=source[Mesh.ARRAY_INDEX];var draw_count:int=ids.size()if ids is PackedInt32Array and not ids.is_empty()else count_;triangles+=draw_count/3
  var paint:ShaderMaterial=mesh.surface_get_material(surface);materials[paint.get_instance_id()]=true;var texture:Texture2D=paint.get_shader_parameter("base_texture");textures[texture.get_instance_id()]={"path":texture.resource_path,"size":var_to_str(texture.get_size())}
  rows.append({"surface":surface,"vertices":count_,"triangles":draw_count/3,"texture":texture.resource_path,"material_identity":paint.get_instance_id()})
 var changed=Sources.changed(hashes);var shared=mesh==Cottages.mesh(1233284);var failures=int(not shared)+int(not changed.is_empty())
 var record={"checks":2,"failures":failures,"shared_mesh_reused":shared,"vertices":vertices,"triangles":triangles,"surfaces":mesh.get_surface_count(),"distinct_materials":materials.size(),"distinct_base_textures":textures.values(),"surface_costs":rows,"source_hashes":hashes,"source_changed_during_run":changed,"scope":"Immutable prepared cottage cost only; four source placements share this mesh. BG owner adds two meshes of336triangles each, with separate retained/inferred-water materials. No rendered performance claim."}
 var path="res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Gold Canonical/immutable-costs.json";var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close();print("EAST_STILT_GOLD_COST checks=2 failures=",failures," triangles=",triangles," surfaces=",mesh.get_surface_count()," materials=",materials.size());quit(failures)
