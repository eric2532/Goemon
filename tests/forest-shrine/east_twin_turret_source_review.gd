extends "res://tests/forest-shrine/east_landmark_review.gd"
const Cottages=preload("res://scripts/forest/forest_east_twin_turret_stilt.gd")
const Owner=preload("res://scripts/forest/forest_east_twin_turret_backgrounds.gd")
const TWIN_OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Twin Turret/Studio/"
func run():
 create_timer(240).timeout.connect(func():push_error("Twin turret source review timeout");quit(2))
 var matte="--matte"in OS.get_cmdline_user_args();var solid_only="--solid-only"in OS.get_cmdline_user_args();var output=TWIN_OUT+("Matte/"if matte else"Solid Only/"if solid_only else"")
 root.size=Vector2i(1200,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output));Maps.state(43500)
 var spec=Cottages.data();var mesh=Cottages.mesh();var paths=["scripts/forest/forest_east_twin_turret_stilt.gd","scripts/forest/forest_east_twin_turret_backgrounds.gd","tools/prepare_east_twin_turret_stilt.py"]
 for name in DirAccess.get_files_at(Cottages.ROOT):
  if name.get_extension()in["json","png"]:paths.append(Cottages.ROOT+name)
 var before=Sources.snapshot(paths)
 check(mesh==Cottages.mesh(),"One cached complete twin-turret model")
 check(mesh.get_meta("owner_y_conversions")==1 and mesh.get_meta("closed_tower_modules")==8,"One owner conversion for reused main house and eight closed tower modules")
 check(mesh.get_meta("source_cell")==Vector2i(67,115),"Only the complete original source compound")
 var owner=Owner.new(Maps.state(43500));var disjoint=true
 for script in ["forest_east_stilt_backgrounds.gd","forest_east_red_stilt_backgrounds.gd","forest_east_blue_stilt_backgrounds.gd","forest_east_green_tower_backgrounds.gd"]:
  var other=load("res://scripts/forest/"+script).new(Maps.state(43500))
  for cell:Vector2i in owner.backgrounds.keys()+owner.water.keys():disjoint=disjoint and not other.owns_background(cell,int(owner.backgrounds.get(cell,owner.water.get(cell,{})).graphic))
 check(disjoint,"New retained BG and pool ownership does not overlap accepted cottage owners")
 check(owner.houses.size()==1 and owner.backgrounds.size()==53 and owner.water.size()==97 and not owner.owns_roof(Vector2i(37,186),1233285),"One complete compound only; incomplete southern copy stays original")
 check(spec.modules.all(func(part):return int(part.level_pixels)>=75),"Both source turret floors adjoin the original75pixel loft")
 var continuous=true;var roof_vertices=0
 for slot in mesh.get_surface_count():
  var material:ShaderMaterial=mesh.surface_get_material(slot)
  if material.get_shader_parameter("atlas_tile_pixels")!=128.:continue
  var arrays:Array=mesh.get_meta("east_cpu_arrays")[slot];var pitch=Vector2(spec.side_roof_pitch[0],spec.side_roof_pitch[1])if material.get_shader_parameter("base_texture")==Cottages.SIDES else Vector2(4.78,3.24)
  for i in arrays[Mesh.ARRAY_VERTEX].size():
   if arrays[Mesh.ARRAY_TEX_UV2][i]!=Cottages.East.Surfaces.TILES.leaf_roof_red:continue
   var p:Vector3=arrays[Mesh.ARRAY_VERTEX][i];continuous=continuous and arrays[Mesh.ARRAY_TEX_UV][i].distance_to(Vector2(p.x,p.z)/pitch)<.00001;roof_vertices+=1
 check(continuous and roof_vertices>1000,"Roof coordinates stay continuous through crown and cap without angular UV pinching")
 var triangles=0;var finite=true
 for arrays:Array in mesh.get_meta("east_cpu_arrays"):
  triangles+=arrays[Mesh.ARRAY_VERTEX].size()/3
  for p:Vector3 in arrays[Mesh.ARRAY_VERTEX]:finite=finite and p.is_finite()
 check(finite and triangles>1000,"Finite solid main body, roof, stairs, supports and towers")
 var viewport=SubViewport.new();viewport.size=Vector2i(800,800);viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
 var stage=Node3D.new();viewport.add_child(stage);var world=WorldEnvironment.new();var environment=Environment.new();environment.background_mode=Environment.BG_COLOR;environment.background_color=Color("27313a");environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_color=Color.WHITE;environment.ambient_light_energy=.85;world.environment=environment;stage.add_child(world)
 var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-50,-35,0);stage.add_child(light)
 var node=MeshInstance3D.new();node.mesh=mesh;stage.add_child(node);var camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;stage.add_child(camera);var captures=[]
 if matte:node.material_override=Geo.mat("aaa99b")
 if solid_only:
  var solids=ArrayMesh.new()
  for slot in mesh.get_surface_count():
   var material:ShaderMaterial=mesh.surface_get_material(slot)
   if material.get_shader_parameter("atlas_tile_pixels")!=128.:continue
   solids.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.get_meta("east_cpu_arrays")[slot]);solids.surface_set_material(solids.get_surface_count()-1,material)
  node.mesh=solids
 for angle in 2:
  var target:Vector3
  if angle==0:
   node.scale.y=1./Cottages.East.OWNER_Y_SCALE;var across=(float(spec.size[0])*.5+float(spec.origin[0]))/(2.*Landmarks.Fit.HORIZONTAL)
   target=Vector3(across,(-float(spec.origin[1])-float(spec.size[1])*.5)/Landmarks.Fit.VERTICAL,across);camera.size=float(spec.size[1])/(sqrt(2.)*Landmarks.Fit.HORIZONTAL)*1.14
  else:node.scale.y=1.;target=mesh.get_aabb().get_center();camera.size=mesh.get_aabb().size.length()*1.12
  camera.position=target+(Vector3(-1,1.603567,1)if angle==0 else Vector3(1,1.15,-1)).normalized()*120.;camera.look_at(target);camera.current=true
  for i in 8:await process_frame
  RenderingServer.force_draw(false)
  for i in 4:await process_frame
  var path=output+("source-axis.png"if angle==0 else"reverse.png");check(viewport.get_texture().get_image().save_png(path)==OK,"Captured twin-turret source/reverse "+str(angle));captures.append(path)
 var changed=Sources.changed(before);check(changed.is_empty(),"Prepared source inputs stayed unchanged")
 var materials=[]
 for slot in mini(4,mesh.get_surface_count()):
  var material:ShaderMaterial=mesh.surface_get_material(slot);var arrays:Array=mesh.get_meta("east_cpu_arrays")[slot]
  materials.append({"slot":slot,"texture":material.get_shader_parameter("base_texture").resource_path,"tile_pixels":material.get_shader_parameter("atlas_tile_pixels"),"vertices":arrays[Mesh.ARRAY_VERTEX].size(),"index_count":arrays[Mesh.ARRAY_INDEX].size()if arrays[Mesh.ARRAY_INDEX]!=null else 0})
 var file=FileAccess.open(output+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"triangles":triangles,"bounds":str(mesh.get_aabb()),"source_hashes":before,"source_changed_during_run":changed,"captures":captures,"matte":matte,"solid_only":solid_only,"materials":materials,"scope":"Private source-axis/reverse studio only. Actual map, source BG replacement, original entrance and normal road still required."},"  "));file.close();print("TWIN_TURRET_STUDIO checks=",checks," failures=",errors);quit(1 if errors else 0)
