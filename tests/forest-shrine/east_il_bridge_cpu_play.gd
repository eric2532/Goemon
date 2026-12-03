extends "res://tests/forest-shrine/east_bridge_connected_test.gd"
## Current default Explore bridge; existing normal input crossing, preserved native owner.
const Fresh=preload("res://tests/forest-shrine/east_review_sources.gd")
const REVIEW="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Il Bridge CPU Collision/Actual/"
var checks=0
var observations=[]
var captures=[]
var source_before={}
func _initialize():
 source_before=Fresh.snapshot([get_script().resource_path,"res://tests/forest-shrine/east_bridge_connected_test.gd","res://tests/forest-shrine/freyja_villages_habaru_test.gd","res://scripts/forest/forest_freyja_art.gd","res://scripts/forest/forest_east_host_il_bridge_owner.gd","res://scripts/forest/forest_freyja_terrain.gd","res://scripts/forest/forest_east_road.gd","res://scripts/forest/forest_falan_tour.gd","res://scripts/forest/forest_world.gd","res://scripts/forest/forest_game.gd","res://scripts/geo.gd"])
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVIEW))
 super._initialize()
func check(ok:bool,message:String):
 checks+=1;observations.append({"check":message,"passed":ok});super.check(ok,message)
func check_east_il_road():
 game.player.set_auto_attack(false)
 await super.check_east_il_road()
 check(Tour.Regions.private_source_context==null,"Normal bridge crossing keeps private source host disabled")
 var bridge=game.world.find_child("ArchivedGrassDeck",true,false)
 check(bridge!=null and bridge.mesh.has_meta("source_surface_arrays"),"Live default bridge retains original CPU deck triangles")
func shot(name_:String,eye:Vector3,target:Vector3,fov:float,refresh_army:bool=false):
 game.ui.hide();game.set_process(false)
 var camera:Camera3D=game.camera_rig.camera;camera.projection=Camera3D.PROJECTION_PERSPECTIVE;camera.global_position=eye;camera.look_at(target);camera.fov=fov;camera.reset_physics_interpolation()
 if refresh_army:game.crowd.present_army(game.army_runtime.render_snapshot(),[])
 for i in 10:await process_frame
 await RenderingServer.frame_post_draw
 var filename=name_.get_file()+".png"
 check(root.get_texture().get_image().save_png(REVIEW+filename)==OK,"Captured current bridge through the normal connected owner")
 captures.append({"name":filename,"camera":var_to_str(camera.global_transform),"fov":fov,"map_position":var_to_str(map_position()),"normal_input_crossing":true})
 game.set_process(true);game.ui.show()
func finish():
 var changed=Fresh.changed(source_before);check(changed.is_empty(),"Bridge source dependencies stayed unchanged during replay")
 var f=FileAccess.open(REVIEW+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":errors,"observations":observations,"captures":captures,"source_hashes":source_before,"source_changed":changed,"scope":"Current normal Explore bridge input crossing and return, unchanged world/army/handles and reachable Il bank. Short background frame samples printed by the inherited fixture are diagnostic, not foreground smoothness evidence. Autoattack off and diagnostic invincibility; no artificial enemy, geometry or collision reduction."},"  "));f.close()
 print("EAST_IL_BRIDGE_CPU_PLAY checks=",checks," failures=",errors)
 await super.finish()
