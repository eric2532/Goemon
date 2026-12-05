extends "res://tests/forest-shrine/east_landmark_review.gd"
const Timber=preload("res://scripts/forest/forest_east_minokia_timber.gd")
const STUDIO="res://build/Other Files/Asset Toolkit/East Gate Region/Minokia Timber/Studio/"
func run():
 create_timer(180).timeout.connect(func():push_error("Minokia timber studio timeout");quit(2));root.size=Vector2i(1200,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STUDIO));Maps.state(43500)
 var parts=[];var records=[]
 for p:Dictionary in Timber.data().placements:
  var serial=int(p.serial);var g:Dictionary=Maps.Art.data().graphics[str(serial)];var mesh=Timber.mesh(serial,g);check(mesh==Timber.mesh(serial,g),"Immutable prepared model "+str(serial));parts.append(Timber.East.transformed_existing(mesh,Transform3D(Basis.IDENTITY,Vector3((p.cell[0]-17)*3.,0,(p.cell[1]-115)*3.))));records.append({"serial":serial,"bounds":str(mesh.get_aabb()),"native_cut_centers":mesh.get_meta("native_cut_centers",[])})
 var model=Timber.East.combine(parts);var viewport=SubViewport.new();viewport.size=Vector2i(1100,800);viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport);var stage=Node3D.new();viewport.add_child(stage)
 var world=WorldEnvironment.new();var environment=Environment.new();environment.background_mode=Environment.BG_COLOR;environment.background_color=Color("27313a");environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_color=Color.WHITE;environment.ambient_light_energy=.85;world.environment=environment;stage.add_child(world)
 var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-50,-35,0);stage.add_child(light);var node=MeshInstance3D.new();node.mesh=model;stage.add_child(node);var camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;stage.add_child(camera);var paths=[]
 for angle in 2:
  var bounds=model.get_aabb();var target=bounds.get_center();camera.size=maxf(bounds.size.y,maxf(bounds.size.x,bounds.size.z))*1.2;camera.position=target+(Vector3(-1,.72,1)if angle==0 else Vector3(1,.9,-1)).normalized()*100.;camera.look_at(target);camera.current=true
  for frame in 8:await process_frame
  RenderingServer.force_draw(false)
  for frame in 4:await process_frame
  var path=STUDIO+("source-axis.png"if angle==0 else"reverse.png");check(viewport.get_texture().get_image().save_png(path)==OK,"Fresh source/reverse studio image "+str(angle));paths.append(path)
 var file=FileAccess.open(STUDIO+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"assets":records,"captures":paths,"scope":"Private three-part composition at original relative cell offsets. Two rendered angles and resource reuse only; actual map/collision/crossing evidence remains required."},"  "));file.close();print("MINOKIA_TIMBER_STUDIO checks=",checks," failures=",errors);quit(1 if errors else 0)
