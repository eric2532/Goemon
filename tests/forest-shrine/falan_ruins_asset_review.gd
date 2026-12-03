extends SceneTree
## Isolated source-angle silhouette and two volume views; actual game captures are separate.
const Hybrid=preload("res://scripts/forest/forest_falan_ruins_hybrid.gd")
const OUT="res://build/Other Files/Asset Toolkit/Falan Ruins/Hybrid/"
func _initialize():run.call_deferred()
func run():
 root.size=Vector2i(1440,900)
 var viewport=SubViewport.new();viewport.size=Vector2i(624,1600);viewport.own_world_3d=true;viewport.transparent_bg=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
 var scene=Node3D.new();viewport.add_child(scene)
 Hybrid.build(scene,59510,Vector2.ZERO)
 var camera=Camera3D.new();scene.add_child(camera);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=400./(sqrt(2.)*32./3.);camera.far=2000
 var centre=Vector3(4018.*3./64.+1480./16.,0,4018.*3./64.-1480./16.)
 var environment=WorldEnvironment.new();var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color(0,0,0,0);env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color.WHITE;env.ambient_light_energy=1.;environment.environment=env;scene.add_child(environment)
 for view in ["source","normal","second"]:
  var yaw=-PI/4. if view!="normal" else 0.;var pitch=asin(.75) if view=="source" else .45
  var target=centre if view=="source" else Vector3(4028.*3./64.+1340./16.,11.,4028.*3./64.-1340./16.)
  camera.size=400./(sqrt(2.)*32./3.) if view=="source" else 32.
  camera.position=target+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*200;camera.look_at(target)
  for i in 4:await process_frame
  await RenderingServer.frame_post_draw
  viewport.get_texture().get_image().save_png(OUT+"turret-"+view+".png")
 print("RUINS_ASSET_VIEWS 3")
 quit()
