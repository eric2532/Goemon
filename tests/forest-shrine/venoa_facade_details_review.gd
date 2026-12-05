extends "res://tests/forest-shrine/venoa_tree_depth_survey.gd"
func run():
 var serial=11279
 for candidate in [11276,11280,11283]:
  if OS.get_cmdline_user_args().has("--"+str(candidate)):serial=candidate
 var active=OS.get_cmdline_user_args().has("--require-active")
 var Finish=load("res://scripts/forest/forest_venoa_facade_details.gd")
 if Finish==null or not Finish.can_instantiate():printerr("Invalid facade recipe");quit(1);return
 var mesh:Mesh=Finish.mesh(serial)
 if mesh==null:printerr("Facade assembly failed");quit(1);return
 if OS.get_cmdline_user_args().has("--registration-only"):
  registration_probe(mesh);return
 if OS.get_cmdline_user_args().has("--shape-only"):
  geometry_checks(mesh)
  if serial==11283:
   var actual=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(Finish.House.prepare(11283));var diagnostic=porch_checks(actual,mesh);var inventory=[]
   var frozen=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/BlueCGVillageBuilding_11283.res"))
   for item in [["before",frozen],["active",actual]]:
    var surfaces=[]
    for slot in item[1].get_surface_count():
     var arrays=item[1].surface_get_arrays(slot);var indices=arrays[Mesh.ARRAY_INDEX];var count=indices.size() if indices!=null and indices.size()>0 else arrays[Mesh.ARRAY_VERTEX].size();var material:ShaderMaterial=item[1].surface_get_material(slot)
     surfaces.append({"triangles":count/3,"vertices":arrays[Mesh.ARRAY_VERTEX].size(),"texture":material.get_shader_parameter("base_texture").resource_path})
    inventory.append({"state":item[0],"surfaces":surfaces})
   var file=FileAccess.open("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Remaining Facades/geometry-inventory.json",FileAccess.WRITE);file.store_string(JSON.stringify({"inventory":inventory,"diagnostic":diagnostic,"scope":"Headless geometry inventory, not FPS evidence. Final Metal matched views and frozen-scene checks are recorded separately."},"  "));file.close()
  if serial==11280:eave_checks(load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(Finish.House.prepare(11280)),mesh)
  print("VENOA_FACADE_SHAPE checks=",checks," failures=",failures," bounds=",mesh.get_aabb());quit(1 if failures else 0);return
 OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Remaining Facades/"+str(serial)+(" Active/" if active else " Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));root.size=Vector2i(1440,900)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/venoa-facade-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var layout=Tour.Regions.layout("venoa");layout.seed=90824;Tour.travel(game,layout,{"arrival":Tour.Regions.entry_point("venoa"),"yaw":PI*.5,"velocity":Vector3.ZERO})
 for i in 12:await physics_frame
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting();paused=true;game.paused=true
 var building:MeshInstance3D=game.world.map_features.find_child("BlueCGVillageBuilding_"+str(serial),true,false);var original=building.mesh;var placement=building.global_transform;var physics=var_to_bytes(physical_records());var snapshots=[];var unrelated=[];var detail_count=0;var window_count=0;var door_count=0;var relief_count=0
 for node in game.world.map_features.find_children("*","GeometryInstance3D",true,false):
  if (node is MeshInstance3D or node is MultiMeshInstance3D) and node.name!="NativeFacadeDetails":
   snapshots.append([node,scene_record(node)])
   if not str(node.name).begins_with("BlueCGVillageBuilding_") and not str(node.name).begins_with("NativeVenoaWall_"):unrelated.append(scene_record(node))
  elif node is MeshInstance3D and node.name=="NativeFacadeDetails":
   detail_count+=1
   for spec in node.mesh.get_meta("source_frames"):
    if spec.window:window_count+=1
    elif spec.kind=="relief":relief_count+=1
    else:door_count+=1
 if active:
  check(detail_count==6 and window_count==20 and door_count==4 and relief_count==0,"Default playable owner attaches20windows/4doors across6original houses")
  unrelated.sort_custom(func(a,b):return bytes_hash(var_to_bytes(a))<bytes_hash(var_to_bytes(b)))
  var before="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/"
  check(unrelated.size()==1317 and var_to_bytes(unrelated)==FileAccess.get_file_as_bytes(before+"other-scenery.bin"),"All1317unrelated scenery records retain their pre-facade frozen baseline")
  check(physics==FileAccess.get_file_as_bytes(before+"physics.bin"),"All original static collision retains its pre-facade frozen baseline")
 if active:
  for id in [11276,11279,11280]:
   var frozen:Mesh=load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Remaining Facades/Before/"+str(id)+".res");var current:Mesh=Finish.mesh(id)
   check(frozen.get_surface_count()==current.get_surface_count(),"Accepted facade surface count retained")
   for slot in current.get_surface_count():
    var a=frozen.surface_get_arrays(slot);var b=current.surface_get_arrays(slot)
    for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:check(var_to_bytes(a[channel])==var_to_bytes(b[channel]),"Every accepted detail position/UV/colour/topology remains exact")
    var error=0.
    for i in a[Mesh.ARRAY_NORMAL].size():error=maxf(error,a[Mesh.ARRAY_NORMAL][i].distance_to(b[Mesh.ARRAY_NORMAL][i]))
    check(error<.00007 and material_signature(frozen.surface_get_material(slot),true)==material_signature(current.surface_get_material(slot),true),"Accepted detail normals/effective materials remain unchanged")
 if not active:Finish.apply(game.world.map_features)
 if OS.get_cmdline_user_args().has("--freeze-existing-details"):
  var folder="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Remaining Facades/Before/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder));var saved={}
  for node in game.world.map_features.find_children("NativeFacadeDetails","MeshInstance3D",true,false):
   var id=int(node.mesh.get_meta("original_graphic"))
   if saved.has(id):continue
   var path=folder+str(id)+".res";assert(not FileAccess.file_exists(path),"Keep frozen facade baselines");check(ResourceSaver.save(node.mesh,path)==OK,"Freeze accepted runtime detail mesh");saved[id]=true
  check(saved.size()==3,"Freeze all three accepted source detail recipes");print("VENOA_FACADE_FROZEN checks=",checks," failures=",failures);quit(1 if failures else 0);return
 var details:MeshInstance3D=building.get_node("NativeFacadeDetails");check(details.mesh==mesh and details.transform==Transform3D.IDENTITY,"Source details attach to original house without moving its root")
 geometry_checks(mesh)
 var box=original.get_aabb();var details_box=mesh.get_aabb();var allowance=Vector3.ZERO
 check(details_box.position.x>=box.position.x-allowance.x-.001 and details_box.position.z>=box.position.z-allowance.z-.001 and details_box.end.x<=box.end.x+allowance.x+.001 and details_box.end.z<=box.end.z+allowance.z+.001 and details_box.end.y<=box.end.y and details_box.position.y>=-.6,"Trim remains within house envelope or source-backed gable sill projection; source jamb ends may be buried")
 var old_house=original;var eave_report={}
 if serial==11283:
  eave_report=porch_checks(original,mesh)
  old_house=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/BlueCGVillageBuilding_11283.res"))
 if serial==11280:
  eave_report=eave_checks(original,mesh)
  old_house=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/BlueCGVillageBuilding_11280.res"))
 if serial==11276:
  old_house=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/BlueCGVillageBuilding_11276.res"))
  check(old_house.get_aabb().is_equal_approx(original.get_aabb()),"Wall UV correction retains original house silhouette/bounds")
  var changed_uvs=0
  for slot in original.get_surface_count():
   var a=old_house.surface_get_arrays(slot);var b=original.surface_get_arrays(slot)
   for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:check(var_to_bytes(a[channel])==var_to_bytes(b[channel]),"11276projection repair preserves original geometry/topology/other attributes")
   for i in a[Mesh.ARRAY_TEX_UV].size():
    if a[Mesh.ARRAY_TEX_UV][i].distance_to(b[Mesh.ARRAY_TEX_UV][i])>.00001:changed_uvs+=1
  check(changed_uvs>0,"Actual11276wall/porch UVs corrected rather than moving the new frames")
 var views=[];var entry=game.model.world_point(Tour.Regions.entry_point("venoa"),.15)
 var view_specs=[[0,Vector2(10,8)],[2,Vector2(12,-8)],[2,Vector2(14,-2)]] if serial==11283 else [[1,Vector2(1,12)],[1,Vector2(1,-12)],[2,Vector2(6,-5)]] if serial==11280 else [[1,Vector2(10,8)],[1,Vector2(12,-7)],[1,Vector2(6,5)]]
 for view in view_specs:
  var offset:Vector2=view[1];var frame:Dictionary=mesh.get_meta("source_frames")[mini(int(view[0]),mesh.get_meta("source_frames").size()-1)];var normal:Vector3=building.global_basis*frame.normal;normal=normal.normalized();var tangent=Vector3.UP.cross(normal);var target=Vector3.ZERO
  for p:Vector3 in frame.back:target+=building.global_transform*p
  target/=frame.back.size()
  var wanted_world=target+normal*offset.x+tangent*offset.y;var wanted=Vector2(wanted_world.x,wanted_world.z)/game.model.falan_scale;var candidates=[];var found=false;var point=wanted
  for z in range(-4,5):
   for x in range(-4,5):candidates.append((wanted/3.).round()*3.+Vector2(x,z)*3.)
  candidates.sort_custom(func(a,b):return a.distance_squared_to(wanted)<b.distance_squared_to(wanted))
  for candidate:Vector2 in candidates:
   var p=game.model.world_point(candidate,.15)
   if game.army_runtime.native.can_reach(p,p,.35) and game.army_runtime.native.can_reach(entry,p,.35):point=candidate;found=true;break
  check(found,"Facade view reachable from original entry by native query");views.append({"point":var_to_str(point),"wanted":var_to_str(wanted),"found":found})
  if not found:continue
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  var toward=Vector2(target.x,target.z)/game.model.falan_scale+Vector2(tangent.x,tangent.z)*3.;var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="facade-angle%d"%(frames.size()/2+1)
  building.mesh=old_house;details.hide();await normal_shot(label+"-before",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during before frame");building.mesh=original;details.show();await normal_shot(label+"-after",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during after frame")
  check(frames[-2].camera==frames[-1].camera and frames[-2].player==frames[-1].player,"Literal normal-camera/player facade match")
 for row in snapshots:check(scene_record(row[0])==row[1],"All original scenery geometry/materials/roots/buffers unchanged")
 check(building.mesh==original and building.global_transform==placement,"Accepted native house and source placement unchanged")
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"active":active,"graphic":serial,"original_scene_records":snapshots.size(),"eave_correction":eave_report,"views":views,"captures":frames,"bounds":var_to_str(mesh.get_aabb()),"scope":"Source-measured window/door frame and sill additions; graphic recorded explicitly.11283roof/porch correction has independent frozen-original/source-pixel checks. Original layout/physics/all unrelated scenery retained;11280roof depth/wall eave join is source-corrected where reported. Native source attachment pixels exact, inferred12cmwindow/18cmstone door depth. Activation status recorded explicitly; no normal-input/FPS or whole-map acceptance."},"  "));f.close();print("VENOA_FACADE checks=",checks," failures=",failures);quit(1 if failures else 0)
func geometry_checks(mesh:Mesh):
 var Finish=load("res://scripts/forest/forest_venoa_facade_details.gd");var House=Finish.House;var serial=int(mesh.get_meta("original_graphic"));var origin=House.v(House.Data.FORMS[serial].origin);var edges={};var triangles=0
 for row in mesh.get_meta("source_attachments"):check(House.project(row[1],origin).distance_to(row[0])<.0001,"Frame attachment matches original source pixel, including the buried jamb ends")
 for slot in mesh.get_surface_count():
  var arrays=mesh.surface_get_arrays(slot);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];triangles+=points.size()/3
  for i in range(0,points.size(),3):
   if (points[i+1]-points[i]).cross(points[i+2]-points[i]).length_squared()<.0000000001:continue
   for j in 3:
    var a=var_to_str((points[i+j]*10000).round());var b=var_to_str((points[i+(j+1)%3]*10000).round());var key=a+"|"+b if a<b else b+"|"+a;edges[key]=int(edges.get(key,0))+1
 var closed=true
 for count_ in edges.values():closed=closed and count_%2==0
 check(closed,"Frames/sills are closed volumes rather than front-facing strips");check(mesh.get_meta("source_frames").size()==Finish.FRAMES[serial].size()+House.Data.FORMS[serial].get("doorways",[]).size() and mesh.get_surface_count()==(3 if serial in [11279,11286] else 2),"Original source frame count and distinct window/door materials")
 print("FACADE_GEOMETRY triangles=",triangles," surfaces=",mesh.get_surface_count())

func registration_records(details:Mesh,native:Mesh,slot:int=0)->Array:
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var serial=int(details.get_meta("original_graphic"));var arrays=native.surface_get_arrays(slot);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array();var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var r:Array=House.Data.FORMS[serial].rect;var records=[]
 for row in details.get_meta("source_attachments"):
  var p:Vector3=row[1];var samples=[]
  for i in range(0,indices.size() if indices.size()>0 else points.size(),3):
   var ids=[indices[i],indices[i+1],indices[i+2]] if indices.size()>0 else [i,i+1,i+2];var a:Vector3=points[ids[0]];var b:Vector3=points[ids[1]];var c:Vector3=points[ids[2]];var e=b-a;var f=c-a;var n=e.cross(f)
   if n.length_squared()<.00000001 or absf((p-a).dot(n.normalized()))>.002:continue
   var v=p-a;var den=e.dot(e)*f.dot(f)-pow(e.dot(f),2.)
   if absf(den)<.00000001:continue
   var u=(v.dot(e)*f.dot(f)-v.dot(f)*e.dot(f))/den;var w=(v.dot(f)*e.dot(e)-v.dot(e)*e.dot(f))/den
   if minf(u,minf(w,1.-u-w))<-.001:continue
   var pixel=(uv[ids[0]]*(1.-u-w)+uv[ids[1]]*u+uv[ids[2]]*w)*House.Data.ATLAS.get_size()-Vector2(r[0],r[1]);samples.append({"pixel":var_to_str(pixel),"error":pixel.distance_to(row[0])})
  records.append({"original_pixel":var_to_str(row[0]),"attachment":var_to_str(p),"samples":samples})
 return records

func registration_probe(details:Mesh):
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var serial=int(details.get_meta("original_graphic"));var native=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(House.prepare(serial));var records=registration_records(details,native)
 var folder="Remaining Facades/"
 var path="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/"+folder+"registration-"+str(serial)+".json";var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(records,"  "));file.close();print("REGISTRATION recorded=",records.size());quit()

func eave_checks(actual:Mesh,details:Mesh)->Dictionary:
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var old=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/BlueCGVillageBuilding_11280.res"));var row:Dictionary=House.Data.FORMS[11280];var origin=House.v(row.origin);var feet=[]
 for pixel in row.floor:feet.append(House.at_height(House.v(pixel),0.,origin))
 feet.append(feet[0]+feet[2]-feet[1]);var left:Vector3=feet[1]-feet[0];var outward=Vector3(-left.z,0,left.x).normalized();var profile:Array=actual.get_meta("native_roof_points");var prior:Array=old.get_meta("native_roof_points");var back_profile:Array=actual.get_meta("native_back_roof_points");var rear:Vector3=actual.get_meta("native_roof_rear");var old_rear:Vector3=old.get_meta("native_roof_rear");var source_delta=House.v(row.rear)-House.v(row.roof[row.peak]);var maximum=0.
 for i in profile.size():
  var pixel=House.v(row.roof[i]);maximum=maxf(maximum,House.project(profile[i],origin).distance_to(pixel));maximum=maxf(maximum,House.project(back_profile[i],origin).distance_to(House.v(row.back_roof[i])))
 check(maximum<.0001,"Corrected near/rear roof stations keep every original source pixel")
 check(actual.get_meta("native_foundation")==old.get_meta("native_foundation"),"Original building ground footprint unchanged")
 var clearance=minf((profile[0]-feet[0]).dot(outward),(back_profile[0]-feet[0]).dot(outward));var old_clearance=minf((prior[0]-feet[0]).dot(outward),(prior[0]+old_rear-feet[0]).dot(outward))
 check(old_clearance<0. and absf(clearance-.25)<.00001,"Original inset eave now covers the source wall with measured25cmminimum overhang")
 var eaves:Array=actual.get_meta("native_eave_surface");var tops:Array=actual.get_meta("native_body_tops");var polygon=PackedVector2Array()
 for i in [0,1,3,2]:polygon.append(Vector2(eaves[i].x,eaves[i].z))
 for i in feet.size():
  check(Vector2(tops[i].x,tops[i].z).distance_to(Vector2(feet[i].x,feet[i].z))<.00001,"Wall top remains over original foundation corner")
  check(Geometry2D.is_point_in_polygon(Vector2(feet[i].x,feet[i].z),polygon),"Corrected eaves cover every original wall corner")
  check(tops[i].distance_to(House.base_point(feet[i],0.,eaves))<.00001,"Wall top joins the existing sloped eave plane")
 var before=registration_records(details,old);var current=registration_records(details,actual);var old_missing=0;var error=0.
 for sample in before:
  if sample.samples.is_empty():old_missing+=1
 for sample in current:
  var nearest=INF
  for hit in sample.samples:nearest=minf(nearest,hit.error)
  check(nearest<.0001,"Every window frame anchor has actual facade backing with matching source UVs");error=maxf(error,nearest)
 check(old_missing==4,"Frozen original mesh independently reproduces the four missing upper window anchors")
 check(actual.get_surface_count()==3,"Roof backing is separate from original facade paint and timber lining")
 var support:PackedVector3Array=actual.surface_get_arrays(2)[Mesh.ARRAY_VERTEX];var roof_quads:Array=actual.get_meta("native_roof_quads");var support_ok=support.size()==roof_quads.size()*6;var at=0
 for quad in roof_quads:
  for index in [0,1,2,0,2,3]:
   support_ok=support_ok and at<support.size() and support[at].distance_to(quad[index]-Vector3.UP*.003)<.0001;at+=1
 check(support_ok,"Continuous roof backing covers every original roof quad just below the source skin")
 var material:ShaderMaterial=actual.surface_get_material(2)
 check(material.get_shader_parameter("base_texture")==House.Data.ATLAS and is_equal_approx(material.get_shader_parameter("atlas_tile_pixels"),48.),"Chimney gaps reuse an owned48pixelnative roof crop without changing the atlas")
 var result={"old_left_eave_clearance":old_clearance,"left_eave_clearance":clearance,"end_plane_offset":actual.get_meta("source_eave_correction").end_offset,"roof_source_pixel_max_error":maximum,"window_source_pixel_max_error":error,"old_missing_wall_anchors":old_missing,"window_anchors":current,"prior_window_anchors":before,"before_bounds":var_to_str(old.get_aabb()),"after_bounds":var_to_str(actual.get_aabb()),"inference":"Measured rear roof curve and corrected rear ridge source landmark replace the translated front cross-section. Front depth is constrained to25cmminimum left overhang; separate rear plane sits35cmoutside original rear wall. Original near roof pixels/foundation stay exact, rear samples follow original visible curve; three concealed right samples inferred. Existing bilinear eave join supports the source facade; original collision/layout retained."}
 print("11280_EAVE ",JSON.stringify(result).substr(0,220));return result

func porch_checks(actual:Mesh,details:Mesh)->Dictionary:
 var House=load("res://scripts/forest/forest_venoa_buildings.gd");var old=load("res://scripts/forest/forest_venoa_native_height.gd").native_mesh(load("res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Village Native Height/Before/BlueCGVillageBuilding_11283.res"));var row:Dictionary=House.Data.FORMS[11283];var origin=House.v(row.origin);var near:Array=actual.get_meta("native_roof_points");var rear:Array=actual.get_meta("native_back_roof_points");var maximum=0.
 for i in near.size():
  maximum=maxf(maximum,House.project(near[i],origin).distance_to(House.v(row.roof[i])));maximum=maxf(maximum,House.project(rear[i],origin).distance_to(House.v(row.back_roof[i])))
 check(maximum<.0001,"Porch depth keeps every original near/rear roof pixel station")
 check(actual.get_meta("native_foundation")==old.get_meta("native_foundation"),"Original11283foundation remains exact")
 var eaves:Array=actual.get_meta("native_eave_surface");var polygon=PackedVector2Array();var wood:PackedVector3Array=actual.surface_get_arrays(1)[Mesh.ARRAY_VERTEX];var feet=[];var supported=[]
 for i in [0,1,3,2]:polygon.append(Vector2(eaves[i].x,eaves[i].z))
 for pixel in row.floor:feet.append(House.at_height(House.v(pixel),0.,origin))
 feet.append(feet[0]+feet[2]-feet[1])
 for foot:Vector3 in feet:check(Geometry2D.is_point_in_polygon(Vector2(foot.x,foot.z),polygon),"Roof covers every original foundation corner")
 for index in row.porch_posts.size():
  var pixel:Array=row.porch_posts[index];var foot=House.at_height(House.v(pixel),0.,origin);var top=foot+Vector3.UP*(pixel[1]-row.porch_heads[index][1])*.045;var corners=true
  for y in [.16,top.y]:
   for x in [-.22,.22]:
    for z in [-.22,.22]:
     var point=Vector3(foot.x+x,y,foot.z+z);var found=false
     for vertex:Vector3 in wood:
      if vertex.distance_to(point)<.0001:found=true;break
     corners=corners and found
  check(corners,"Actual timber post vertices extend from grounded foot to source-measured header")
  check(House.project(top,origin).distance_to(House.v(row.porch_heads[index]))<.0001,"Porch header keeps the original visible source height")
  supported.append({"source_pixel":pixel,"foot":var_to_str(foot),"top":var_to_str(top)})
 check(actual.get_surface_count()==6,"Porch paint/timber/stone/roof/infill/cargo have distinct source surfaces")
 var backing:PackedVector3Array=actual.surface_get_arrays(3)[Mesh.ARRAY_VERTEX];var quads:Array=actual.get_meta("native_roof_quads");var backing_ok=backing.size()==quads.size()*6;var cursor=0
 for quad in quads:
  for index in [0,1,2,0,2,3]:backing_ok=backing_ok and cursor<backing.size() and backing[cursor].distance_to(quad[index]-Vector3.UP*.003)<.0001;cursor+=1
 check(backing_ok,"Continuous native roof backing closes the dormer silhouette cutouts")
 var rear_wall:ShaderMaterial=actual.surface_get_material(4)
 check(rear_wall.get_shader_parameter("base_texture")==House.Parts.SurfaceAtlas,"Back wall uses infill instead of duplicating the forward gable window")
 var back_spec:Dictionary=load("res://scripts/forest/forest_venoa_facade_details.gd").FRAMES[11283][2];var test_pixel:Vector2=back_spec.pixels[0].lerp(back_spec.pixels[-1],.8);var back_point=House.on_plane(test_pixel,feet[1],feet[2],origin);var probe=ArrayMesh.new();probe.set_meta("original_graphic",11283);probe.set_meta("source_attachments",[[test_pixel,back_point]])
 check(registration_records(probe,actual)[0].samples.is_empty() and not registration_records(probe,actual,4)[0].samples.is_empty(),"Solid infill replaces the duplicate upper-window paint on the wall behind the porch")
 var props:PackedVector3Array=actual.surface_get_arrays(5)[Mesh.ARRAY_VERTEX];var prop_min=INF;var prop_max=-INF
 for vertex:Vector3 in props:prop_min=minf(prop_min,vertex.y);prop_max=maxf(prop_max,vertex.y)
 check(absf(prop_min)<.0001 and prop_max>=1.9 and row.porch_cargo.crates.size()==2,"One barrel and two stacked crate assemblies remain grounded under the source porch")
 var samples=registration_records(details,actual);var missing=0;var error=0.;var buried=0
 for sample in samples:
  var point:Vector3=details.get_meta("source_attachments")[samples.find(sample)][1]
  if point.y<0.:buried+=1;continue
  var closest=INF
  for hit in sample.samples:closest=minf(closest,hit.error)
  if closest==INF:missing+=1
  error=maxf(error,closest);check(closest<.0003,"Every above-ground frame attachment has matching actual source facade UVs")
 var result={"source_roof_pixel_max_error":maximum,"source_window_door_uv_max_error":error,"missing_above_ground_anchors":missing,"buried_source_anchors":buried,"supports":supported,"end_plane_offset":actual.get_meta("source_eave_correction").end_offset,"original_foundation_preserved":true,"roof_backing":"Original source near/rear roof contour, roof depth constrained by original foundation; separate observed-height porch posts/header and inferred rafters/braced infill.","window_door_anchors":samples}
 print("11283_PORCH ",JSON.stringify(result).substr(0,220));return result
