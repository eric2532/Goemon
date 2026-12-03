extends SceneTree
## Isolated measurement of the existing setup owner, with original art untouched.
const Hound=preload("res://scripts/forest/crowd/hound_sprites.gd")
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const PROBE_OUT="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/page-setup-metal-timing.json"
var timings=[]
var checks=0
var failures=0
var sprite:MultiMeshInstance3D
var derived:ShaderMaterial
var stable_resources={}
func _initialize():run.call_deferred()
func frames(count_:int):
 for i in count_:await process_frame
func check(ok:bool,message:String):
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",message)

func measure_setup(label_:String,key_:String):
 var source=Pets.motions();var skin=Pets.skin(key_)
 var pages:Array=source.skin_pages[skin].duplicate()
 var mesh:QuadMesh=Hound.meshes[Pets.ROOT]
 var before=mesh.get_meta("prepared_pages",[]).duplicate()
 print("PAGE_SETUP_START ",label_," pages=",pages," previous=",before)
 var started=Time.get_ticks_usec()
 Hound.prepare_pages(Pets.ROOT,source,pages)
 var wall_ms=(Time.get_ticks_usec()-started)/1000.0
 print("PAGE_SETUP_END ",label_," wall_ms=",wall_ms)
 var frame_texture:Texture2D=mesh.material.get_shader_parameter("frames")
 var pixel_texture:Texture2DArray=mesh.material.get_shader_parameter("pixels")
 var page_texture:ImageTexture=mesh.material.get_shader_parameter("page_indices")
 var mapping=page_texture.get_image()
 check(mesh.material.get_shader_parameter("remap_pages")and mapping.get_format()==Image.FORMAT_RF and mapping.get_width()==int(source.pages),"Lazy bank has one original-page RF lookup")
 for page in int(source.pages):
  var selected=pages.find(float(page))
  check(mapping.get_pixel(page,0).r==float(selected+1 if selected>=0 else 0),"Every original page maps to its selected slice or transparent slice")
 for parameter in ["frames","pixels","page_indices"]:
  var texture:Texture=mesh.material.get_shader_parameter(parameter)
  check(texture.get_instance_id()==stable_resources[parameter][0] and texture.get_rid().get_id()==stable_resources[parameter][1],"Page changes preserve "+parameter+" resource and RID")
  check(derived.get_shader_parameter(parameter)==texture,"Derived material shares updated "+parameter+" resource")
 check(pixel_texture.get_layers()==pages.size()+1,"Shared pixel array has transparent slice plus selected original pages")
 var row={"case":label_,"key":key_,"selected_pages":pages,"previous_pages":before,"call_wall_ms":wall_ms,"cached_equal":before==pages,"frames_resource_id":frame_texture.get_instance_id(),"frames_rid":frame_texture.get_rid().get_id(),"pixels_resource_id":pixel_texture.get_instance_id(),"pixels_rid":pixel_texture.get_rid().get_id(),"texture_memory":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)}
 timings.append(row)
 sprite.multimesh.set_instance_custom_data(0,Color(skin,0,0,0));sprite.visible=true
 # A static isolated scene can stop requesting draws; force the submitted
 # material once instead of awaiting a second frame_post_draw indefinitely.
 RenderingServer.force_draw(false)
 await frames(3)

func run():
 create_timer(600).timeout.connect(func():printerr("PAGE_SETUP_PROBE_TIMEOUT");quit(1))
 root.size=Vector2i(1280,800)
 var scene=Node3D.new();root.add_child(scene);current_scene=scene
 var camera=Camera3D.new();scene.add_child(camera);camera.position=Vector3(0,5,16);camera.look_at(Vector3(0,2,0));camera.current=true
 var environment=WorldEnvironment.new();scene.add_child(environment);environment.environment=Environment.new();environment.environment.background_mode=Environment.BG_COLOR;environment.environment.background_color=Color(.13,.16,.18);environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.environment.ambient_light_color=Color.WHITE;environment.environment.ambient_light_energy=1.0
 await frames(4)
 sprite=MultiMeshInstance3D.new();sprite.visible=false;scene.add_child(sprite)
 sprite.multimesh=MultiMesh.new();sprite.multimesh.transform_format=MultiMesh.TRANSFORM_3D;sprite.multimesh.use_custom_data=true;sprite.multimesh.mesh=Hound.make_mesh(Pets.ROOT,Pets.motions());sprite.multimesh.instance_count=1;sprite.multimesh.set_instance_transform(0,Transform3D.IDENTITY)
 var material:ShaderMaterial=sprite.multimesh.mesh.material
 derived=material.duplicate();derived.shader=preload("res://assets/materials/hound_afterimage.gdshader")
 for parameter in ["frames","pixels","page_indices"]:
  var texture:Texture=material.get_shader_parameter(parameter)
  stable_resources[parameter]=[texture.get_instance_id(),texture.get_rid().get_id()]
 check(DisplayServer.get_name()!="headless","Setup measurement uses actual rendered Metal")
 await measure_setup("initial-ex971","ex:971")
 await measure_setup("same-ex971-cached","ex:971")
 await measure_setup("switch-small-mouse","original:2812")
 await measure_setup("mouse-back-to-ex971","ex:971")
 var source=Pets.motions()
 var table=FileAccess.get_file_as_bytes(Pets.ROOT+"frames.bin")
 check(material.get_shader_parameter("frames").get_image().get_data()==table,"The complete original frame lookup remains byte-identical")
 var report={"renderer":RenderingServer.get_video_adapter_name(),"backend":RenderingServer.get_current_rendering_method(),"checks":checks,"failures":failures,"skin_count":Pets.COUNT,"source_frame_references":source.frame_count,"source_table_bytes":table.size(),"source_table_width":source.table_width,"source_table_height":table.size()/(int(source.table_width)*16),"source_page_count":source.pages,"changed_page_map_bytes":int(source.pages)*4,"measurements":timings,"scope":"Wall time of existing setup calls in isolated rendered fixture; concurrent offline source indexing may affect elapsed time. No FPS claim or production modification."}
 FileAccess.open(PROBE_OUT,FileAccess.WRITE).store_string(JSON.stringify(report,"  ")+"\n")
 scene.queue_free();current_scene=null;await frames(5)
 print("PAGE_SETUP_PROBE_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
