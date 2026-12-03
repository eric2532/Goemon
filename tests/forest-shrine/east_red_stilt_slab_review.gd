extends "res://tests/forest-shrine/east_stilt_pilot_maps_review.gd"
## Exact current red-roof fallback; the complete candidate appears only in a separate studio.
const Red=preload("res://scripts/forest/forest_east_red_stilt_compound.gd")
const RED_OUTPUT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Red Slab Baseline/"
func review_path()->String:return RED_OUTPUT
func sites()->Array:return [[43500,1233283,Vector2i(68,82),"minokia-red-6882-baseline",Vector2i(68,90),Vector2i(77,88)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial==1233283
func site_mesh(_source:int,serial:int,graphic:Dictionary)->Mesh:
 return Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,graphic),graphic,Maps.Art.solid_texture(int(graphic.page)),false,false)
func additional_source_paths()->Array:return ["scripts/forest/forest_east_stilt_backgrounds.gd","scripts/forest/forest_east_stilt_camera.gd","scripts/forest/forest_east_native_trees.gd","scripts/forest/forest_world.gd","assets/maps/original_crossgate/east/atlas-19.png","assets/maps/original_crossgate/east/solid-19.png"]
func fixture_scope()->String:return "Actual canonical Minokia43500 via central EastRegion travel and original143,114arrival. Two reachable views of native PG1alias33283→1233283at68,82; the renderer remains the unchanged generic Forms prop box. Both original red anchors and all source/navigation/collision/NPC/travel checks are preserved. The separate studio studies a private complete red cottage without assigning it to gameplay. No product edit or publication."
func prepare_candidate(state:Dictionary)->Dictionary:
 var graphic:Dictionary=Maps.Art.data().graphics["1233283"];var family=Maps.Forms.kind(1233283,false,graphic)
 check(family=="prop" and not Maps.Forms.east_fallback_owned(1233283)and not Maps.EastArt.minor_prop_allowed(1233283,graphic),"Exact red graphic uses the generic non-CUT prop fallback, not East minor props")
 var native=33283;var cells=state.size.x*state.size.y;var anchors=[]
 for index in cells:
  if state.raw.decode_u16(20+(cells+index)*2)==native:anchors.append([index%state.size.x,index/state.size.x])
 check(anchors==[[68,82],[50,176]],"Current original PG1 contains exactly the two native33283red anchors")
 var mesh=site_mesh(43500,1233283,graphic);var count=0;var batches=[];var transforms=[]
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=1233283:continue
  check(batch.multimesh.mesh==mesh,"Actual red scene batch shares the exact unchanged Forms fallback mesh")
  count+=batch.multimesh.instance_count;batches.append(str(batch.get_path()))
  for index in batch.multimesh.instance_count:transforms.append(var_to_str(batch.global_transform*batch.multimesh.get_instance_transform(index)))
 check(count==2,"Both exact red roof source placements are active in the current scene")
 var bounds=mesh.get_aabb()
 check(bounds.size.is_equal_approx(Vector3(3,10.215,3)),"Original one-cell footprint becomes a3×10.215×3metre generic source-painted box")
 return {"red_slab_proof":{"source":43500,"source_path":Maps.path_for(43500),"source_plane":"PG1","native_graphic":native,"graphic_alias":1233283,"source_anchors":anchors,"graphic":graphic,"family":family,"renderer":"OriginalMaps → Forms.mesh(serial,prop,g,solid_texture(page19),false,false) → generic skin.box","fallback_mesh_bounds":var_to_str(bounds),"actual_batches":batches,"actual_instance_transforms":transforms,"private_gameplay_mesh_swap":false,"source_height_metres":Maps.Forms.source_height(graphic)}}

func camera_view(id:int,wanted:Vector2i,center:Vector2,height:float,second:bool,target_bounds:AABB)->Dictionary:
 # Bound the unchanged native-walk/physics/framing guards to nine local seeds.
 var tried={};var attempts=[]
 for shift in [Vector2i.ZERO,Vector2i.LEFT*2,Vector2i.RIGHT*2,Vector2i.UP*2,Vector2i.DOWN*2,Vector2i(-2,-2),Vector2i(-2,2),Vector2i(2,-2),Vector2i(2,2)]:
  var stand=walk_cell(id,wanted+shift)
  if tried.has(stand):continue
  tried[stand]=true;var at=Maps.point(id,stand)
  if not camera_component.has(stand)or not game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55):continue
  await position_at(at)
  if game.model.falan_floor!=id:check(false,"Red camera changed original map");return{}
  var toward=(center-at).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);game.camera_rig.pitch=.65 if second else ordinary_pitch();game.camera_rig.reset_follow()
  for index in 18:await physics_frame;game.camera_rig.update_camera(1./60.)
  var camera:Camera3D=game.camera_rig.camera;var target=game.model.world_point(center,height)
  if second:camera.look_at(target);camera.reset_physics_interpolation()
  var ray=PhysicsRayQueryParameters3D.create(camera.global_position,target,1);ray.exclude=game.camera_rig.water_camera.probe.exclude
  var hit=game.world.get_world_3d().direct_space_state.intersect_ray(ray)
  var clear=(hit.is_empty()or target_bounds.grow(.25).has_point(hit.position))and not target_bounds.grow(.35).has_point(camera.global_position)
  var framed=camera.is_position_in_frustum(target);var distance_ok=game.camera_rig.current_distance>game.camera_rig.unobstructed_distance*.8
  attempts.append({"cell":[stand.x,stand.y],"clear":clear,"framed":framed,"distance_ok":distance_ok})
  if not clear or not framed or not distance_ok:continue
  observations.append({"red_camera_attempts":attempts,"second":second})
  return {"cell":stand,"at":at,"pitch":game.camera_rig.pitch,"clear":clear,"framed":framed,"distance_ok":distance_ok,"desired_camera_distance":game.camera_rig.unobstructed_distance,"ray_hit":{}if hit.is_empty()else{"position":var_to_str(hit.position),"collider":str(hit.collider.get_path())},"target_bounds":var_to_str(target_bounds)}
 observations.append({"red_camera_attempts":attempts,"second":second});check(false,"No clear red-slab camera in nine original source seeds");return{}

func fresh_draw()->bool:
 var drawn=[false];var fresh=func():drawn[0]=true
 RenderingServer.frame_post_draw.connect(fresh,CONNECT_ONE_SHOT);RenderingServer.force_draw(false)
 for index in 30:
  if drawn[0]:break
  await process_frame
 if RenderingServer.frame_post_draw.is_connected(fresh):RenderingServer.frame_post_draw.disconnect(fresh)
 return drawn[0]
func capture(label:String,source:int,stand:Vector2i,method:String):
 if DisplayServer.get_name()=="headless":return
 game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();game.ui.hide();game.set_process(false);root.show();root.grab_focus()
 for index in 6:await process_frame
 var drawn=await fresh_draw();check(drawn,"Explicit draw completes a fresh frame "+label)
 if drawn:
  var shot=root.get_texture().get_image();check(shot!=null and not shot.is_empty()and shot.save_png(review_path()+label+".png")==OK,"Rendered "+label)
  captures.append({"name":label,"source":source,"cell":[stand.x,stand.y],"method":method,"camera":var_to_str(game.camera_rig.camera.global_transform),"projection":game.camera_rig.camera.projection,"capture_strategy":"Connect-first force_draw(false), bounded30frames"})
 game.set_process(true);game.ui.show();print("EAST_RED_SLAB_CAPTURE ",label)

func finish():
 if game!=null and game.model.falan_floor==43500:await red_studio()
 await super.finish()
func red_studio():
 var first=checks;var first_error=errors
 var paths=[get_script().resource_path,"scripts/forest/forest_east_red_stilt_compound.gd","scripts/forest/forest_east_stilt_compounds.gd","scripts/forest/forest_east_region_art.gd","scripts/forest/forest_coastal_mesh.gd","scripts/forest/forest_falan_building_shapes.gd",Red.ROOT+"data.json",Red.ROOT+"1233283-front.png",Red.ROOT+"1233283-native.png",Red.ROOT+"1233283-surfaces.png"]
 var before=Sources.snapshot(paths);var spec:Dictionary=Red.data().graphics["1233283"];var mesh=Red.mesh();var triangles=0;var finite=true
 for arrays:Array in mesh.get_meta("east_cpu_arrays"):
  triangles+=(arrays[Mesh.ARRAY_INDEX].size()if arrays[Mesh.ARRAY_INDEX]is PackedInt32Array and not arrays[Mesh.ARRAY_INDEX].is_empty()else arrays[Mesh.ARRAY_VERTEX].size())/3
  for vertex:Vector3 in arrays[Mesh.ARRAY_VERTEX]:finite=finite and vertex.is_finite()
 check(finite and triangles>100,"Private complete red cottage arrays are finite and cached")
 var viewport=SubViewport.new();viewport.size=Vector2i(900,900);viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
 var stage=Node3D.new();viewport.add_child(stage);var world=WorldEnvironment.new();var environment=Environment.new();environment.background_mode=Environment.BG_COLOR;environment.background_color=Color("27313a");environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_color=Color.WHITE;environment.ambient_light_energy=.85;world.environment=environment;stage.add_child(world)
 var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-50,-35,0);stage.add_child(light)
 var node=MeshInstance3D.new();node.mesh=mesh;stage.add_child(node);var camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;stage.add_child(camera);var studio_captures=[]
 for angle in 2:
  var target:Vector3
  if angle==0:
   node.scale.y=1./Red.East.OWNER_Y_SCALE
   var across=(float(spec.size[0])*.5+float(spec.origin[0]))/(2.*Landmarks.Fit.HORIZONTAL)
   target=Vector3(across,(-float(spec.origin[1])-float(spec.size[1])*.5)/Landmarks.Fit.VERTICAL,across);camera.size=float(spec.size[1])/(sqrt(2.)*Landmarks.Fit.HORIZONTAL)*1.14
  else:node.scale.y=1.;target=mesh.get_aabb().get_center();camera.size=mesh.get_aabb().size.length()*1.12
  camera.position=target+(Vector3(-1,1.603567,1)if angle==0 else Vector3(1,1.15,-1)).normalized()*120.;camera.look_at(target);camera.current=true
  for index in 8:await process_frame
  var drawn=await fresh_draw();check(drawn,"Private red studio completes fresh frame "+str(angle))
  if drawn:
   var path=RED_OUTPUT+("1233283-private-source-axis.png"if angle==0 else"1233283-private-reverse.png")
   check(viewport.get_texture().get_image().save_png(path)==OK,"Captured private red cottage "+str(angle));studio_captures.append(path)
 var changed=Sources.changed(before);check(changed.is_empty(),"Private red gallery sources remain frozen")
 var file=FileAccess.open(RED_OUTPUT+"private-source-review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks-first,"failures":errors-first_error,"triangles":triangles,"bounds":var_to_str(mesh.get_aabb()),"captures":studio_captures,"source_hashes":before,"source_changed":changed,"scope":"Private red model in an isolated own-world SubViewport only, source-axis and reverse. No gameplay scene assignment or runtime activation; visual judgment separate."},"  "));file.close();viewport.queue_free()
 print("EAST_RED_PRIVATE_STUDIO checks=",checks-first," failures=",errors-first_error)
