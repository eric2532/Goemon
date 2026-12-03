extends SceneTree
## Real GPU comparison: disabled joins preserve the pre-change sampler exactly.
const DIR="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Footing Source Trace/"
const Art=preload("res://scripts/forest/forest_freyja_art.gd")
var checks=0
var failures=0
var observations=[]
var viewport:SubViewport
var plane:MeshInstance3D
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1;observations.append({"check":label,"passed":ok})
 if not ok:failures+=1;printerr("GROUND_JOIN_CONTRACT_FAIL ",label)
func paint(include:String)->ShaderMaterial:
 var shader=Shader.new();shader.code='''shader_type spatial;
render_mode unshaded;
uniform vec2 source_origin=vec2(1410.0,570.0);
uniform bool water_sample=false;
'''+include+'''
void fragment(){vec4 native=freyja_surface(source_origin+UV*30.0,water_sample);ALBEDO=native.rgb*native.a;}
'''
 var m=ShaderMaterial.new();m.shader=shader;m.set_shader_parameter("use_freyja_surface",true);m.set_shader_parameter("freyja_frame",Vector4(0,0,1,0));m.set_shader_parameter("freyja_grass_tile",Vector4(0,2./255.,0,1));m.set_shader_parameter("freyja_ground_index",load("res://assets/maps/falan/freyja_ground_index.png"));m.set_shader_parameter("freyja_ground_atlas",Art.ground_tiles(load("res://assets/maps/falan/freyja_ground_atlas.png")));return m
func draw(m:ShaderMaterial,name_:String)->Image:
 plane.material_override=m
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 var image=viewport.get_texture().get_image();image.save_png(DIR+name_+".png");return image
func run():
 root.size=Vector2i(256,256);root.title="Cross Gate · Native ground join contract"
 viewport=SubViewport.new();viewport.size=Vector2i(256,256);viewport.world_3d=World3D.new();viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
 var camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2;camera.position=Vector3(0,0,2);camera.current=true;viewport.add_child(camera)
 plane=MeshInstance3D.new();var mesh=QuadMesh.new();mesh.size=Vector2(2,2);plane.mesh=mesh;viewport.add_child(plane)
 var old=paint(FileAccess.get_file_as_string(DIR+"original-freyja_surface.gdshaderinc"))
 var current=paint(FileAccess.get_file_as_string(DIR+"private-native-ground-join.gdshaderinc"))
 var before=await draw(old,"native-sampler-before");var disabled=await draw(current,"native-sampler-disabled")
 check(before.get_data()==disabled.get_data(),"Join default0 preserves the pre-change land sampler byte for byte")
 current.set_shader_parameter("freyja_land_seam",.06)
 var enabled=await draw(current,"native-sampler-enabled")
 check(enabled.get_data()!=disabled.get_data(),"Enabled18cm fringe changes the recovered tile joins")
 var unchanged=true;var changed=0;var interior=0
 for y in 256:
  for x in 256:
   var local=Vector2((x+.5)/256.,(y+.5)/256.)*10.
   var fx=fposmod(local.x+.5,1.);var fy=fposmod(local.y+.5,1.)
   if minf(minf(fx,1-fx),minf(fy,1-fy))>.065:
    interior+=1
    if enabled.get_pixel(x,y)!=disabled.get_pixel(x,y):unchanged=false;changed+=1
 check(unchanged,"All sampled tile interiors outside the join fringe remain byte-identical")
 old.set_shader_parameter("water_sample",true);current.set_shader_parameter("water_sample",true)
 old.set_shader_parameter("source_origin",Vector2(1200,750));current.set_shader_parameter("source_origin",Vector2(1200,750))
 var old_water=await draw(old,"native-water-before");var current_water=await draw(current,"native-water-enabled")
 check(old_water.get_data()==current_water.get_data(),"Water sampling remains byte-identical with joins enabled")
 var file=FileAccess.open(DIR+"ground-join-contract.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures,"observations":observations,"interior_pixels":interior,"changed_interior_pixels":changed,"scope":"Small real-renderer sampler comparison. Default0 also used by Survival; no game travel, layout, foliage or FPS claim."},"  "));file.close()
 print("EAST_NATIVE_GROUND_JOIN_CONTRACT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
