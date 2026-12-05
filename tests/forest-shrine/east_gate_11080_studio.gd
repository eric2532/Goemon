extends "res://tests/forest-shrine/east_minokia_arch_gate_studio.gd"
const NewGate=preload("res://scripts/forest/forest_east_gate_11080.gd")
const Timber=preload("res://scripts/forest/forest_east_minokia_timber.gd")
const PAIR="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates/Legacy Gate Pair/Studio/"
func run():
 create_timer(180).timeout.connect(func():push_error("Native11080studio timeout");quit(2));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PAIR));Maps.Art.load_east()
 var old=Timber.mesh(11079,Maps.Art.data().graphics["11079"]);var model=NewGate.mesh(Maps.Art.data().graphics["11080"])
 check(model==NewGate.mesh(Maps.Art.data().graphics["11080"]),"One cached saved11080resource")
 check(closed_edges(model,[0,2,3])==0,"Closed native11080leaf physical section")
 var meshes=[old,model];var parts=[]
 for i in 2:parts.append(Timber.East.transformed_existing(meshes[i],Transform3D(Basis.IDENTITY,Vector3(i*9.,0,0))))
 var combined=Timber.East.combine(parts);var viewport=SubViewport.new();viewport.size=Vector2i(1100,800);viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
 var stage=Node3D.new();viewport.add_child(stage);var world=WorldEnvironment.new();world.environment=Environment.new();world.environment.background_mode=Environment.BG_COLOR;world.environment.background_color=Color("27313a");world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;world.environment.ambient_light_color=Color.WHITE;world.environment.ambient_light_energy=.85;stage.add_child(world)
 var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-50,-35,0);stage.add_child(light);var node=MeshInstance3D.new();node.mesh=combined;stage.add_child(node);var camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;stage.add_child(camera);var paths=[]
 for angle in 2:
  var bounds=combined.get_aabb();var target=bounds.get_center();camera.size=maxf(bounds.size.y,maxf(bounds.size.x,bounds.size.z))*1.2;camera.position=target+(Vector3(-1,.72,1)if angle==0 else Vector3(1,.9,-1)).normalized()*100.;camera.look_at(target);camera.current=true
  for frame in 8:await process_frame
  RenderingServer.force_draw(false)
  for frame in 4:await process_frame
  var path=PAIR+("source-axis.png"if angle==0 else"reverse.png");check(viewport.get_texture().get_image().save_png(path)==OK,"Fresh original-offset gate pair studio "+str(angle));paths.append(path)
 var file=FileAccess.open(PAIR+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"captures":paths,"original_pair_anchor_spacing":9.,"scope":"Private native11079/11080pair at original three-cell spacing; source/reverse and saved closed-leaf geometry only. No actual-map, path, quality or performance acceptance."},"  "));file.close();print("NATIVE11080_STUDIO checks=",checks," failures=",errors);quit(1 if errors else 0)
