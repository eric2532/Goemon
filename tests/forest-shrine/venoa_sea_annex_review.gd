extends "res://tests/forest-shrine/venoa_sea_approach_scenery_review.gd"
func run():
 OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Survey/"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));root.size=Vector2i(1440,900)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/sea-annex-review-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 var smoke=game.smoke_test;game.smoke_test=true;game.find_child("ForestFalan",true,false).pressed.emit();game.smoke_test=smoke
 game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.tuning.invincible=true;game.player.set_auto_attack(false)
 var arrival=Vector2(-12,57) if OS.get_cmdline_user_args().has("--gate-exit-view") or OS.get_cmdline_user_args().has("--furniture-coast") or OS.get_cmdline_user_args().has("--columns-coast") else Vector2(27,-36)
 var layout=Tour.Indoor.layout(15004);layout.seed=90824;Tour.travel(game,layout,{"arrival":arrival,"yaw":0.,"velocity":Vector3.ZERO})
 for i in 12:await physics_frame
 game.player.set_physics_process(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false);game.explorer_clock.load_hour(12);game.explorer_clock.update_lighting()
 if OS.get_cmdline_user_args().has("--freeze-floor"):
  var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Floor/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
  if FileAccess.file_exists(dir+"floor-before.bin"):printerr("Preserve the frozen original floor baseline; do not overwrite it");quit(1);return
  var floor_=game.world.map_features.find_child("ArchivedRoomFloor",true,false)
  var f=FileAccess.open(dir+"floor-before.bin",FileAccess.WRITE);f.store_buffer(var_to_bytes(floor_.mesh.surface_get_arrays(0)));f.close()
  f=FileAccess.open(dir+"physical-before.bin",FileAccess.WRITE);f.store_buffer(var_to_bytes(physical_records()));f.close()
  print("SEA_ANNEX_FLOOR_BASELINE vertices=",floor_.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size());quit();return
 if OS.get_cmdline_user_args().has("--annex-floor"):
  await floor_review();return
 if OS.get_cmdline_user_args().has("--gate"):
  await gate_review();return
 if OS.get_cmdline_user_args().has("--furniture"):
  await furniture_review();return
 if OS.get_cmdline_user_args().has("--stockades"):
  await stockade_review();return
 if OS.get_cmdline_user_args().has("--bound-post"):
  await guard_prop_review(16814);return
 if OS.get_cmdline_user_args().has("--woven-platform"):
  await guard_prop_review(16582);return
 if OS.get_cmdline_user_args().has("--native-fences"):
  await native_fence_review();return
 if OS.get_cmdline_user_args().has("--log-clusters"):
  await log_cluster_review();return
 if OS.get_cmdline_user_args().has("--flat-crossed"):
  await flat_crossed_review();return
 if OS.get_cmdline_user_args().has("--panel"):
  await panel_review();return
 if OS.get_cmdline_user_args().has("--seat"):
  await seat_review();return
 if OS.get_cmdline_user_args().has("--columns"):
  await column_review();return
 if OS.get_cmdline_user_args().has("--barrels"):
  await guard_prop_review(10032);return
 if OS.get_cmdline_user_args().has("--freeze-gate") or OS.get_cmdline_user_args().has("--freeze-gate-graphics"):
  var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Gate/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
  var graphical=OS.get_cmdline_user_args().has("--freeze-gate-graphics");var suffix="-graphics" if graphical else ""
  if FileAccess.file_exists(dir+"before"+suffix+".res"):printerr("Preserve the frozen original gate; do not overwrite it");quit(1);return
  var gate:MeshInstance3D=game.world.map_features.find_child("NativeUnderseaAnnex_11078",true,false)
  check(ResourceSaver.save(gate.mesh,dir+"before"+suffix+".res")==OK,"Frozen actual native gate mesh and materials")
  var props={}
  for node in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
   if node==gate:continue
   var arrays=[]
   for i in node.mesh.get_surface_count():arrays.append(var_to_bytes(node.mesh.surface_get_arrays(i)))
   props[str(node.name)]=[node.global_transform,arrays]
  var f=FileAccess.open(dir+"other-props-before"+suffix+".bin",FileAccess.WRITE);f.store_buffer(var_to_bytes(props));f.close()
  if graphical:
   var previous:Dictionary=bytes_to_var(FileAccess.get_file_as_bytes(dir+"other-props-before.bin"));var differences=[]
   for name in props:
    for i in props[name][1].size():
     if props[name][1][i]==previous[name][1][i]:continue
     var a:Array=bytes_to_var(previous[name][1][i]);var b:Array=bytes_to_var(props[name][1][i]);var attributes=[]
     for slot in a.size():
      if var_to_bytes(a[slot])==var_to_bytes(b[slot]):continue
      var sample=[]
      for j in mini(a[slot].size(),b[slot].size()):
       if a[slot][j]!=b[slot][j]:
        sample.append([j,var_to_str(a[slot][j]),var_to_str(b[slot][j])])
        if sample.size()==3:break
      attributes.append({"slot":slot,"before_size":a[slot].size(),"after_size":b[slot].size(),"samples":sample})
     differences.append({"name":name,"surface":i,"attributes":attributes})
   f=FileAccess.open(dir+"backend-differences.json",FileAccess.WRITE);f.store_string(JSON.stringify(differences,"  "));f.close()
  print("SEA_ANNEX_GATE_BASELINE other_props=",props.size()," gate_bounds=",gate.mesh.get_aabb());quit(1 if failures else 0);return
 var annex=game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false);check(annex.size()==39,"All39original guard-area placements are active")
 var inventory=[]
 for node in annex:inventory.append({"name":str(node.name),"source_cell":var_to_str(node.get_meta("source_cell")),"graphic":node.get_meta("source_graphic"),"transform":var_to_str(node.global_transform),"bounds":var_to_str(node.mesh.get_aabb()),"surfaces":node.mesh.get_surface_count()})
 var fence_review=OS.get_cmdline_user_args().has("--fences")
 var active=OS.get_cmdline_user_args().has("--require-active")
 var fences=[];var source_materials=[];var saved=[];var native=[];var other=[]
 if fence_review:
  OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Fence Diagnostic/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
  if active:OUT_CURRENT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Active Annex Fences/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
  var forms=load("res://scripts/forest/forest_original_map_solids.gd");var original=load("res://scripts/forest/forest_original_map_art.gd")
  var owner=load("res://scripts/forest/forest_ruby_region_art.gd")
  for node in annex:
   var serial=int(node.get_meta("source_graphic"));var g:Dictionary=owner.annex_data.graphics[str(serial)];var source:Dictionary=original.data().graphics.get(str(serial),g)
   if forms.kind(serial,false,source)!="fence":
    other.append([node,node.get_active_material(0),node.global_transform,var_to_bytes(node.mesh.surface_get_arrays(0))]);continue
   var key=[serial,"fence"];var cached=forms.meshes.has(key);var raw:Mesh=forms.mesh(serial,"fence",source,original.solid_texture(int(source.page)) if source.has("page") else load("res://assets/maps/falan/black_prayer/undersea-annex.png"))
   if not cached:forms.meshes.erase(key)
   check(raw.get_surface_count()==1 and node.mesh.get_surface_count()==1,"Existing timber fence has one reusable surface")
   var prepared=owner.annex_fence_surface(raw.surface_get_material(0));var before:ShaderMaterial=node.get_active_material(0)
   if active:
    check(before==prepared,"Default playable fence owns its reviewed timber/rope material")
    var r:Array=g.rect
    before=owner.Fit.material("",Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO),true,load("res://assets/maps/falan/black_prayer/undersea-annex.png"),Rect2(r[0],r[1],r[2],r[3]),load("res://assets/maps/falan/black_prayer/undersea-annex-mask.png"),Color(g.fallback_rgb[0],g.fallback_rgb[1],g.fallback_rgb[2]),null,Rect2(g.origin[0],g.origin[1],r[2],r[3]))
    before.set_shader_parameter("original_palette",true);before.set_shader_parameter("falan_source_contour",true);before=owner.source_surface(before)
   fences.append(node);native.append(before);source_materials.append(node.get_active_material(0) if active else prepared);saved.append([node.material_override,node.global_transform,var_to_bytes(node.mesh.surface_get_arrays(0))])
  check(fences.size()==18,"All18original guard-area timber fences are compared")
 var connected=floor_component(15004,Vector2(27,-36));var views=[];paused=true;game.paused=true
 for point:Vector2 in [Vector2(-24,42),Vector2(-21,27),Vector2(-36,36)]:
  check(connected.has(point),"Frozen guard-area viewpoint is on original connected floor")
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Original guard-area viewpoint retains native clearance")
  var toward=Vector2(-27,36);var yaw=atan2(-(toward-point).x,-(toward-point).y)
  var label="annex-angle%d"%(views.size()+1)
  if fence_review:
   for j in fences.size():fences[j].material_override=native[j]
   await normal_shot(label+"-before",yaw)
   for j in fences.size():fences[j].material_override=source_materials[j]
   await normal_shot(label+"-after",yaw)
   var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal camera/player fence material pair")
   for j in fences.size():check(fences[j].global_transform==saved[j][1] and var_to_bytes(fences[j].mesh.surface_get_arrays(0))==saved[j][2],"Original fence arrays and transform stay exact")
  else:await normal_shot(label,yaw)
  views.append(var_to_str(point))
 for j in fences.size():fences[j].material_override=saved[j][0]
 for row in other:check(row[0].get_active_material(0)==row[1] and row[0].global_transform==row[2] and var_to_bytes(row[0].mesh.surface_get_arrays(0))==row[3],"Other21guard props retain exact material, transform and arrays")
 var fence_ids=[]
 for node in fences:fence_ids.append(node.get_meta("source_graphic"))
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"views":views,"captures":frames,"inventory":inventory,"fence_graphics":fence_ids,"active":active,"scope":"Actual default18fence materials versus former full-picture projection at literal normal-camera/player matches; existing timber/rope atlas with owned lit surface. All39source placements/meshes/transforms retained, other21prop materials unchanged. Source-connected viewpoints/native clearance, no walking or full-scene acceptance." if active else "Read-only current normal-camera survey/temporary fence material comparison of source15004guard area.39original props inventoried; source-connected viewpoint and native clearance checks, no walking or full-scene acceptance."},"  "));f.close();print("SEA_ANNEX_REVIEW checks=",checks," failures=",failures);quit(1 if failures else 0)

func reviewed_annex_mesh(serial:int)->Mesh:
 var owner=load("res://scripts/forest/forest_ruby_region_art.gd")
 if serial==11030:return owner.annex_meshes[serial]
 if serial in owner.NATIVE_ANNEX_FENCES:return owner.annex_native_fence(serial,owner.annex_meshes[serial])
 for path in ["forest_venoa_annex_furniture.gd","forest_venoa_annex_stockades.gd","forest_venoa_annex_barrels.gd","forest_venoa_annex_post.gd","forest_venoa_annex_platform.gd","forest_venoa_annex_columns.gd","forest_venoa_annex_seat.gd","forest_venoa_annex_panel.gd","forest_venoa_annex_log_clusters.gd"]:
  var finish=load("res://scripts/forest/"+path)
  if serial in finish.IDS:return finish.mesh(serial,owner.annex_data.graphics[str(serial)])
 return null

func physical_records()->Array:
 var result=[]
 for node in game.world.find_children("*","CollisionShape3D",true,false):
  if node.shape==null:continue
  var fields={}
  for property in node.shape.get_property_list():
   if property.usage&PROPERTY_USAGE_STORAGE and property.name not in ["resource_local_to_scene","resource_name","script"]:fields[property.name]=node.shape.get(property.name)
  result.append(var_to_str([node.global_transform,node.disabled,node.shape.get_class(),fields]))
 result.sort();return result

func floor_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Floor/"
 OUT_CURRENT=dir+"Matched/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 var floor_:MeshInstance3D=game.world.map_features.find_child("ArchivedRoomFloor",true,false);var actual:Mesh=floor_.mesh
 var old:Array=bytes_to_var(FileAccess.get_file_as_bytes(dir+"floor-before.bin"));var current:Array=actual.surface_get_arrays(0)
 var old_cells={};var cells={};var added=[];var info=Tour.Indoor.floor_info(15004);var origin:Vector2=info[1]
 for row in [[old,old_cells],[current,cells]]:
  var vertices:PackedVector3Array=row[0][Mesh.ARRAY_VERTEX]
  for i in range(0,vertices.size(),3):
   var center=(vertices[i]+vertices[i+1]+vertices[i+2])/3.;var cell=Vector2i(((Vector2(center.x,center.z)-origin)/3.).round())
   row[1][cell]=int(row[1].get(cell,0))+1
   if is_same(row[1],cells) and not old_cells.has(cell):added.append_array([i,i+1,i+2])
 var Room=load("res://scripts/forest/forest_falan_room_art.gd");var tiles=Room.floor_tiles(15004,info[0]);var native={}
 var census=JSON.parse_string(FileAccess.get_file_as_string(dir+"source-footprints.json"))
 for row in census.cells:
  var cell=Vector2i(int(row.x),int(row.z));native[cell]=true
  check(tiles.decode_u16((cell.y*info[0].x+cell.x)*2)==int(row.tile),"Independent frozen footprint retains its original rock tile")
 check(native.size()==42,"Original39guard props cover42confirmed stone-floor cells")
 var absent=0
 for cell in native:
  check(cells.get(cell,0)==2,"Each original prop footprint has exactly two floor triangles")
  if not old_cells.has(cell):absent+=1
 for cell in cells:
  if not old_cells.has(cell):check(native.has(cell),"Only a source-confirmed prop footprint receives new floor")
 check(added.size()==absent*6 and absent>0,"Only missing source cells add their original two triangles")
 var stripped=current.duplicate(true);added.reverse()
 for slot in stripped.size():
  if stripped[slot]==null or stripped[slot].is_empty():continue
  check(slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV],"Known original floor attribute")
  var data=stripped[slot];var stride=4 if slot==Mesh.ARRAY_TANGENT else 1
  for index in added:
   for offset in range(stride-1,-1,-1):data.remove_at(index*stride+offset)
  stripped[slot]=data
 check(var_to_bytes(stripped)==var_to_bytes(old),"Every pre-existing floor vertex/normal/tangent/UV remains exact")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"physical-before.bin"),"Every original static collision shape/transform remains exact")
 var marker={Vector2i(0,0):Room.FLOOR_OVERLAY};var bytes=var_to_bytes(marker);Room.annex_floor_furnished(marker,tiles,info[0]);check(var_to_bytes(marker)==bytes,"Visual floor support never mutates physical furnishing data")
 var connected=floor_component(15004,Vector2(27,-36));var before=ArrayMesh.new();before.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,old);before.surface_set_material(0,actual.surface_get_material(0))
 if DisplayServer.get_name()!="headless":
  paused=true;game.paused=true
  for point:Vector2 in [Vector2(-24,42),Vector2(-21,27),Vector2(-36,36)]:
   check(connected.has(point),"Floor review retains its original connected viewpoint")
   game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
   check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Original floor-review viewpoint retains native clearance")
   var toward=Vector2(-27,36);var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="annex-floor-angle%d"%(frames.size()/2+1)
   floor_.mesh=before;await normal_shot(label+"-before",yaw)
   floor_.mesh=actual;await normal_shot(label+"-after",yaw)
   var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Matched normal floor camera/player")
 check(floor_.mesh==actual,"Default playable floor remains active")
 var report={"checks":checks,"failures":failures,"added_source_cells":absent,"source_footprints":native.size(),"vertices_before":old[Mesh.ARRAY_VERTEX].size(),"vertices_after":current[Mesh.ARRAY_VERTEX].size(),"captures":frames,"scope":"Default15004guard-prop floor support, only original1396–1411stone tiles. Frozen actual pre-fix floor and static physical records compared. Every previous floor attribute/static shape exact; native masks/slabs/ramps/warps and original physical furnishing dictionary unchanged. Normal camera direct views, no walking/FPS acceptance."}
 var f=FileAccess.open(dir+("headless.json" if DisplayServer.get_name()=="headless" else "review.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("SEA_ANNEX_FLOOR_REVIEW checks=",checks," failures=",failures," added_cells=",absent);quit(1 if failures else 0)

func gate_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Gate/"
 var active=OS.get_cmdline_user_args().has("--require-active")
 OUT_CURRENT=dir+("Active/" if active else "Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--gate-exit-view"):OUT_CURRENT=dir+"Active Exit View/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--current-regression"):OUT_CURRENT=dir+"Current Regression/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 var gate:MeshInstance3D=game.world.map_features.find_child("NativeUnderseaAnnex_11078",true,false);var owner=load("res://scripts/forest/forest_ruby_region_art.gd")
 var g:Dictionary=owner.annex_data.graphics["11078"];var saved:Mesh=gate.mesh;var before:Mesh=load(dir+("before-graphics.res" if DisplayServer.get_name()!="headless" and FileAccess.file_exists(dir+"before-graphics.res") else "before.res"));var proposed:Mesh=owner.annex_gate(g)
 check(before.get_surface_count()==1,"Frozen broken gate has its original single projected surface")
 check(proposed.get_surface_count()==9,"Existing native gate has separate leaf/reverse/rim/post/strap surfaces")
 if active:
  check(saved.get_surface_count()==proposed.get_surface_count(),"Default playable gate owns the reviewed native model")
  for i in proposed.get_surface_count():check(var_to_bytes(saved.surface_get_arrays(i))==var_to_bytes(proposed.surface_get_arrays(i)) and saved.surface_get_material(i)==proposed.surface_get_material(i),"Active gate retains exact prepared part arrays/materials")
 else:check(var_to_bytes(saved.surface_get_arrays(0))==var_to_bytes(before.surface_get_arrays(0)),"Frozen old gate matches actual pre-fix geometry")
 check(proposed.get_meta("height_frame")=="original-owner" and proposed.get_aabb().size.y>5. and proposed.get_aabb().size.y<7.5,"Native .045m/pixel gate frame is reused without a second height fit")
 check(proposed.get_meta("source_origin")==g.origin and proposed.get_meta("source_footprint")==g.footprint,"Native gate origin and footprint remain source-identical")
 check(gate.transform==Transform3D(Basis.IDENTITY,Vector3(-27,0,48)),"Original PG1gate cell/identity basis stays exact")
 var suffix="-graphics" if DisplayServer.get_name()!="headless" and FileAccess.file_exists(dir+"other-props-before-graphics.bin") else ""
 var others:Dictionary=bytes_to_var(FileAccess.get_file_as_bytes(dir+"other-props-before"+suffix+".bin"));var count=0
 for node in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
  if node==gate:continue
  count+=1;check(others.has(str(node.name)),"Original neighbouring prop remains")
  var original:Array=others[str(node.name)];var expected=reviewed_annex_mesh(int(node.get_meta("source_graphic")))
  if expected!=null:
   check(node.global_transform==original[0] and node.mesh==expected,"Later reviewed furnishing/wall keeps original placement and active assembly");continue
  check(node.global_transform==original[0] and node.mesh.get_surface_count()==original[1].size(),"Original neighbouring prop transform/surfaces exact")
  for i in node.mesh.get_surface_count():check(var_to_bytes(node.mesh.surface_get_arrays(i))==original[1][i],"Neighbour array remains exact: "+str(node.name)+" surface="+str(i))
 check(count==38,"All38other source props remain")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin"),"Every original static collision record remains exact")
 var connected=floor_component(15004,Vector2(-12,57) if OS.get_cmdline_user_args().has("--gate-exit-view") else Vector2(27,-36));var at=Vector2(-27,48);var views=[]
 var targets=[Vector2(-12,57),Vector2(-18,57)] if OS.get_cmdline_user_args().has("--gate-exit-view") else [Vector2(-21,45),Vector2(-33,45),Vector2(-12,24)]
 for target_point:Vector2 in targets:
  var point:Vector2=connected[0]
  for p:Vector2 in connected:
   if p.distance_squared_to(target_point)<point.distance_squared_to(target_point):point=p
  if not views.has(point):views.append(point)
 check(views.size()>=2,"Original gate has two distinct source-connected review angles")
 paused=true;game.paused=true
 for i in views.size():
  var point:Vector2=views[i];game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Original gate viewpoint retains native clearance")
  var yaw=atan2(-(at-point).x,-(at-point).y);var label="gate-angle%d"%(i+1)
  gate.mesh=before;await normal_shot(label+"-before",yaw)
  gate.mesh=saved if active else proposed;await normal_shot(label+"-after",yaw)
  var a=frames[frames.size()-2];var c=frames.back();check(a.camera==c.camera and a.player==c.player,"Literal normal-camera/player gate pair")
 gate.mesh=saved
 var report={"checks":checks,"failures":failures,"active":active,"views":var_to_str(views),"source_component_entry":var_to_str(Vector2(-12,57) if OS.get_cmdline_user_args().has("--gate-exit-view") else Vector2(27,-36)),"component_cells":connected.size(),"captures":frames,"native_bounds":var_to_str(proposed.get_aabb()),"scope":"Existing source11078arched gate assembly,9surfaces, at original15004PG1cell/identity basis. Exact saved native .045m/pixel frame; no second isometric-bounds refit. Palette0master and palette2source share exact alpha silhouette; existing native part materials reused intentionally. All38otherprop placements and frozen static collisions exact; unchanged props match frozen original arrays, later furnishings/walls match their reviewed assemblies. Normal camera/source-connected viewpoints; no normal-input crossing or FPS claim."}
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("SEA_ANNEX_GATE_REVIEW checks=",checks," failures=",failures);quit(1 if failures else 0)

func furniture_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Furniture/"
 var active=OS.get_cmdline_user_args().has("--require-active");var coast=OS.get_cmdline_user_args().has("--furniture-coast")
 OUT_CURRENT=dir+("Active" if active else "Diagnostic")+(" Coast/" if coast else "/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 if OS.get_cmdline_user_args().has("--furniture-details") or OS.get_cmdline_user_args().has("--furniture-close"):OUT_CURRENT=dir+("Active Close/" if OS.get_cmdline_user_args().has("--furniture-close") else "Active Details/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--current-regression"):OUT_CURRENT=dir+"Current Regression/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 var finish=load("res://scripts/forest/forest_venoa_annex_furniture.gd");var owner=load("res://scripts/forest/forest_ruby_region_art.gd");var nodes=[];var old=[];var before=[];var after=[];var other=[];var inventory=[]
 for node in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic"))
  if serial not in finish.IDS:
   var arrays=[]
   for slot in node.mesh.get_surface_count():arrays.append(var_to_bytes(node.mesh.surface_get_arrays(slot)))
   other.append([node,node.mesh,node.global_transform,arrays]);continue
  var path=dir+"Before/"+str(serial)+".res";var g:Dictionary=owner.annex_data.graphics[str(serial)]
  if not active and not FileAccess.file_exists(path):check(ResourceSaver.save(node.mesh,path)==OK,"Freeze original actual furnishing mesh/materials")
  var previous:Mesh=load(path);var prepared:Mesh=finish.mesh(serial,g)
  if active:check(node.mesh==prepared,"Default playable owner uses the prepared native furnishing")
  else:
   check(previous.get_surface_count()==node.mesh.get_surface_count(),"Frozen original furnishing surface count")
   for slot in node.mesh.get_surface_count():check(var_to_bytes(previous.surface_get_arrays(slot))==var_to_bytes(node.mesh.surface_get_arrays(slot)),"Frozen original furnishing arrays exact")
  check(prepared.get_meta("source_footprint")==g.footprint and prepared.get_meta("height_frame")=="original-owner","Original source footprint and native owner frame retained")
  # Primitive bounds include tiny margins beyond their tessellated vertices.
  var source_height=finish.Forms.source_height(g)
  if serial==17195:
   var b:Array=g.bounds;var expected=Rect2(g.origin[0]+b[0],g.origin[1]+b[1],b[2]-b[0],b[3]-b[1]);var bounds=finish.native_bounds(finish.Fit.mesh_points(prepared))
   check(bounds.position.distance_to(expected.position)<.01 and bounds.size.distance_to(expected.size)<.01 and prepared.get_aabb().position.y>0.,"Raised candle fixture preserves its encoded native image offset")
   var table=finish.mesh(16574,owner.annex_data.graphics["16574"]).get_aabb();table.position+=Vector3(3,0,0)
   var candle=prepared.get_aabb()
   var contact=AABB();var first=true
   for p:Vector3 in finish.Fit.mesh_points(prepared):
    if p.y>candle.position.y+.005:continue
    if first:contact=AABB(p,Vector3.ZERO);first=false
    else:contact=contact.expand(p)
   check(not first and absf(candle.position.y-table.end.y)<.01 and Rect2(Vector2(table.position.x,table.position.z),Vector2(table.size.x,table.size.z)).grow(.01).encloses(Rect2(Vector2(contact.position.x,contact.position.z),Vector2(contact.size.x,contact.size.z))),"Candle contact ring rests inside its original neighbouring tabletop")
  else:check(absf(prepared.get_aabb().size.y-source_height)<maxf(.01,source_height*.01),"Native source height budget retained: "+str(serial))
  if serial in [16574,16577]:
   var bounds=finish.native_bounds(finish.Fit.mesh_points(prepared));var b:Array=g.bounds
   check(absf(bounds.size.x-(float(b[2])-float(b[0])))<.01 and absf(bounds.get_center().x-(float(g.origin[0])+(float(b[0])+float(b[2]))*.5))<.01,"Original visible tabletop width and horizontal anchor retained")
  nodes.append(node);old.append([node.mesh,node.global_transform]);before.append(previous);after.append(node.mesh if active else prepared)
  var triangles=0
  for slot in prepared.get_surface_count():
   var arrays=prepared.surface_get_arrays(slot);triangles+=(arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null and not arrays[Mesh.ARRAY_INDEX].is_empty() else arrays[Mesh.ARRAY_VERTEX].size())/3
  inventory.append({"graphic":serial,"cell":var_to_str(node.get_meta("source_cell")),"before_bounds":var_to_str(previous.get_aabb()),"after_bounds":var_to_str(prepared.get_aabb()),"surfaces":prepared.get_surface_count(),"triangles":triangles})
 check(nodes.size()==8 and other.size()==31,"Exactly eight source furnishings change;31otherprops retained")
 var protected={}
 for row in other:protected[str(row[0].name)]=[row[2],row[3]]
 if active:
  var original:Dictionary=bytes_to_var(FileAccess.get_file_as_bytes(dir+"../Annex Gate/other-props-before-graphics.bin"))
  for name in protected:
   if name=="NativeUnderseaAnnex_11078":continue
   var node:MeshInstance3D=game.world.map_features.find_child(name,true,false);var expected=reviewed_annex_mesh(int(node.get_meta("source_graphic")))
   if expected!=null:
    check(node.mesh==expected and protected[name][0]==original[name][0],"Later reviewed wall retains original placement/active assembly");continue
   check(protected[name]==original[name],"Original graphical neighbour arrays/transform remain exact")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin"),"All original static collision records remain exact")
 var connected=floor_component(15004,Vector2(-12,57) if coast else Vector2(27,-36));paused=true;game.paused=true
 var views=[Vector2(-12,57),Vector2(-18,57)] if coast else [Vector2(-24,42),Vector2(-21,27),Vector2(-36,36)]
 var aims=[];var labels=[]
 if OS.get_cmdline_user_args().has("--furniture-details") or OS.get_cmdline_user_args().has("--furniture-close"):
  views=[]
  for j in nodes.size():
   var serial=int(nodes[j].get_meta("source_graphic"))
   if serial==10432:continue
   if OS.get_cmdline_user_args().has("--furniture-close") and serial not in [16172,16520,16524]:continue
   var center:Vector3=nodes[j].position+after[j].get_aabb().get_center();var aim=Vector2(center.x,center.z);var wanted=aim+(Vector2(-6,-6) if serial==16172 else Vector2(6,6) if serial in [16520,16524] else Vector2(6,-6));var point:Vector2=connected[0]
   for p:Vector2 in connected:
    if p.distance_to(aim)>=4. and p.distance_squared_to(wanted)<point.distance_squared_to(wanted):point=p
   views.append(point);aims.append(aim);labels.append("graphic"+str(serial))
 for i in views.size():
  var point:Vector2=views[i];check(connected.has(point),"Original component contains the furnishing viewpoint")
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Furnishing viewpoint keeps native clearance")
  var toward:Vector2=aims[i] if not aims.is_empty() else Vector2(-6,57) if coast else Vector2(-27,36);var yaw=atan2(-(toward-point).x,-(toward-point).y);var label=labels[i] if not labels.is_empty() else "furniture-angle%d"%(i+1)
  for j in nodes.size():nodes[j].mesh=before[j]
  await normal_shot(label+"-before",yaw)
  for j in nodes.size():nodes[j].mesh=after[j]
  await normal_shot(label+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player furnishing comparison")
  for j in nodes.size():check(nodes[j].global_transform==old[j][1],"Original furnishing placement remains exact")
 for row in other:
  check(row[0].mesh==row[1] and row[0].global_transform==row[2],"Unchanged neighbour mesh/reference/transform")
  for slot in row[3].size():check(var_to_bytes(row[0].mesh.surface_get_arrays(slot))==row[3][slot],"Unchanged neighbouring mesh arrays")
 for j in nodes.size():nodes[j].mesh=old[j][0]
 var report={"checks":checks,"failures":failures,"active":active,"coastal_component":coast,"captures":frames,"inventory":inventory,"scope":"Source-confirmed plain tables/open bins/cushion/cooking pot/three candles/stool assembled from existing native components. Native .045source height and original logical footprints/cells; no second isometric height fit.31otherprops retained during this comparison; frozen unaffected arrays and later reviewed wall assemblies checked. All original static collision records unchanged. Normal direct-load views; no current input crossing/FPS claim."}
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("SEA_ANNEX_FURNITURE_REVIEW checks=",checks," failures=",failures);quit(1 if failures else 0)

func stockade_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Stockades/"
 var active=OS.get_cmdline_user_args().has("--require-active")
 OUT_CURRENT=dir+("Active/" if active else "Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 if OS.get_cmdline_user_args().has("--current-regression"):OUT_CURRENT=dir+"Current Regression/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 var Finish=load("res://scripts/forest/forest_venoa_annex_stockades.gd");var Owner=load("res://scripts/forest/forest_ruby_region_art.gd");var Original=load("res://scripts/forest/forest_original_map_art.gd")
 var all=game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false);var nodes=[];var before=[];var after=[];var neighbours=[];var records={};var inventory=[]
 var mask=load("res://assets/maps/falan/black_prayer/undersea-annex-mask.png").get_image()
 for node in all:
  var serial=int(node.get_meta("source_graphic"));var arrays=[];var materials=[]
  for slot in node.mesh.get_surface_count():arrays.append(var_to_bytes(node.mesh.surface_get_arrays(slot)));materials.append(node.mesh.surface_get_material(slot))
  if serial not in Finish.IDS:
   records[str(node.name)]=[node.global_transform,arrays];neighbours.append([node,node.mesh,node.global_transform,arrays,materials]);continue
  var g:Dictionary=Owner.annex_data.graphics[str(serial)];var source:Dictionary=Original.data().graphics[str(serial)];var candidate:Mesh=Finish.mesh(serial,g)
  var image=load(Original.ROOT+Original.data().pages[int(source.page)]).get_image();var exact=true
  for y in int(g.rect[3]):
   for x in int(g.rect[2]):
    if absf(image.get_pixel(source.rect[0]+x,source.rect[1]+y).a-mask.get_pixel(g.rect[0]+x,g.rect[1]+y).r)>.001:exact=false
  check(exact,"Original cave and prepared wall have identical alpha silhouettes")
  var master:Mesh=Finish.Models.mesh(source,serial)
  check(candidate.get_aabb()==master.get_aabb(),"Native master bounds remain exact without another fit")
  for slot in master.get_surface_count():
   var a=candidate.surface_get_arrays(slot);var b=master.surface_get_arrays(slot)
   if slot in [0,4]:a[Mesh.ARRAY_TEX_UV]=b[Mesh.ARRAY_TEX_UV]
   for attribute in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
    var delta=0.
    for i in b[attribute].size():delta=maxf(delta,a[attribute][i].distance_to(b[attribute][i]) if attribute==Mesh.ARRAY_NORMAL else absf(a[attribute][i]-b[attribute][i]))
    check(delta<.00007,"Repacked normal/tangent directions stay within measured native precision")
    a[attribute]=b[attribute]
   check(var_to_bytes(a)==var_to_bytes(b),"Saved master geometry and non-palette attributes remain exact")
  var painted:Image=candidate.surface_get_material(0).get_shader_parameter("base_texture").get_image();var source_rgb=load("res://assets/maps/falan/black_prayer/undersea-annex.png").get_image();var colors_exact=true
  for y in int(g.rect[3]):
   for x in int(g.rect[2]):
    var color=source_rgb.get_pixel(g.rect[0]+x,g.rect[1]+y);color.a=mask.get_pixel(g.rect[0]+x,g.rect[1]+y).r
    if painted.get_pixel(x,y)!=color:colors_exact=false
  check(colors_exact,"Source-facing texture preserves original cave RGB and alpha")
  check(candidate.get_meta("source_round_timber_count")== (4 if serial==11143 else 3),"Each original wall keeps its own log arrangement")
  check(node.get_meta("source_cell")==Vector2i(9,33) if serial==11143 else node.get_meta("source_cell")==Vector2i(11,32),"Original wall source cell remains exact")
  var path=dir+"Before/"+str(serial)+".res"
  if active:check(FileAccess.file_exists(path) and node.mesh==candidate,"Playable source uses the reviewed native wall")
  elif not FileAccess.file_exists(path):check(ResourceSaver.save(node.mesh,path)==OK,"Freeze actual pre-change wall")
  nodes.append(node);before.append(load(path));after.append(candidate)
  var triangles=0
  for slot in candidate.get_surface_count():
   var a=candidate.surface_get_arrays(slot);triangles+=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and not a[Mesh.ARRAY_INDEX].is_empty() else a[Mesh.ARRAY_VERTEX].size())/3
  inventory.append({"graphic":serial,"cell":var_to_str(node.get_meta("source_cell")),"transform":var_to_str(node.global_transform),"before_bounds":var_to_str(before.back().get_aabb()),"after_bounds":var_to_str(candidate.get_aabb()),"surfaces":candidate.get_surface_count(),"triangles":triangles})
 check(nodes.size()==2 and neighbours.size()==37,"Only two source-matched walls change")
 for node in nodes:
  var cell:Vector2i=node.get_meta("source_cell");check(node.position==Vector3(-45+cell.x*3,0,-75+cell.y*3) and node.basis==Basis.IDENTITY,"Original wall local transform stays exact")
 var baseline=dir+"Before/neighbours.bin"
 if not active and not FileAccess.file_exists(baseline):
  var f=FileAccess.open(baseline,FileAccess.WRITE);f.store_buffer(var_to_bytes(records));f.close()
 var previous:Dictionary=bytes_to_var(FileAccess.get_file_as_bytes(baseline))
 for name in records:
  var node:MeshInstance3D=game.world.map_features.find_child(name,true,false);var serial=int(node.get_meta("source_graphic"))
  if serial in [10032,16814,16582,11325] or serial in Owner.NATIVE_ANNEX_FENCES:
   check(records[name][0]==previous[name][0] and node.mesh==reviewed_annex_mesh(int(node.get_meta("source_graphic"))),"Later reviewed props retain original placement and active assembly")
  else:check(records[name]==previous[name],"Other prop matches actual graphical baseline")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin"),"Original static collision records remain exact")
 var connected=floor_component(15004,Vector2(27,-36));paused=true;game.paused=true
 var views=[]
 for j in nodes.size():
  var center:Vector3=nodes[j].position+after[j].get_aabb().get_center();var aim=Vector2(center.x,center.z)
  for offset:Vector2 in [Vector2(9,6),Vector2(-9,6)]:views.append([aim,aim+offset])
 # The gate review exposes the second wall's rear from this original open cell.
 views.append([Vector2(-27,48),Vector2(-9,21)])
 for view in views:
  var aim:Vector2=view[0];var wanted:Vector2=view[1]
  var point:Vector2=connected[0]
  for p:Vector2 in connected:
   if p.distance_to(aim)>=5. and p.distance_squared_to(wanted)<point.distance_squared_to(wanted):point=p
  check(connected.has(point),"Wall viewpoint stays on original entry component")
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Wall viewpoint retains native clearance")
  var yaw=atan2(-(aim-point).x,-(aim-point).y);var label="wall-angle%d"%(frames.size()/2+1)
  for j in nodes.size():nodes[j].mesh=before[j]
  await normal_shot(label+"-before",yaw)
  for j in nodes.size():nodes[j].mesh=after[j]
  await normal_shot(label+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal camera/player wall pair")
 for row in neighbours:
  check(row[0].mesh==row[1] and row[0].global_transform==row[2],"Other prop reference/placement unchanged")
  for slot in row[3].size():check(var_to_bytes(row[0].mesh.surface_get_arrays(slot))==row[3][slot] and row[0].mesh.surface_get_material(slot)==row[4][slot],"Other prop geometry/material unchanged")
 if not active:
  for j in nodes.size():nodes[j].mesh=before[j]
 var report={"checks":checks,"failures":failures,"active":active,"inventory":inventory,"captures":frames,"scope":"Two existing native closed stockade assemblies at original annex cells; unchanged saved geometry in original-owner .045m/pixel frame. Cave palette and original master alpha/anchors match; only source-facing UVs/materials remapped to original cave palette. Rounded bark/endgrain/ropes/unseen stone retain existing materials.37otherprops and static collision records exact. Direct-load normal camera pairs; no normal input or FPS acceptance."}
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("SEA_ANNEX_STOCKADES checks=",checks," failures=",failures);quit(1 if failures else 0)

func guard_prop_review(serial:int):
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/"+("Annex Barrels/" if serial==10032 else "Annex Bound Post/" if serial==16814 else "Annex Woven Platform/");var active=OS.get_cmdline_user_args().has("--require-active")
 OUT_CURRENT=dir+("Active/" if active else "Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 if OS.get_cmdline_user_args().has("--current-regression"):OUT_CURRENT=dir+"Current Regression/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 var Finish=load("res://scripts/forest/"+("forest_venoa_annex_barrels.gd" if serial==10032 else "forest_venoa_annex_post.gd" if serial==16814 else "forest_venoa_annex_platform.gd"));var Owner=load("res://scripts/forest/forest_ruby_region_art.gd");var node:MeshInstance3D=game.world.map_features.find_child("NativeUnderseaAnnex_"+str(serial),true,false);var actual:Mesh=node.mesh;var placement=node.global_transform
 if Finish==null or not Finish.can_instantiate():printerr("Invalid guard prop script");quit(1);return
 var after:Mesh=Finish.mesh(serial,Owner.annex_data.graphics[str(serial)]);var path=dir+"Before/"+str(serial)+".res"
 if not active and not FileAccess.file_exists(path):check(ResourceSaver.save(actual,path)==OK,"Freeze actual pre-change guard prop mesh/materials")
 check(FileAccess.file_exists(path),"Actual original prop baseline retained");var before:Mesh=load(path)
 if active:check(actual==after,"Current playable owner uses the reviewed native prop assembly")
 else:
  for slot in before.get_surface_count():check(var_to_bytes(before.surface_get_arrays(slot))==var_to_bytes(actual.surface_get_arrays(slot)),"Actual graphical before geometry retained")
 var others=[];var records={}
 for other in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
  if other==node:continue
  var arrays=[];var materials=[]
  for slot in other.mesh.get_surface_count():arrays.append(var_to_bytes(other.mesh.surface_get_arrays(slot)));materials.append(other.mesh.surface_get_material(slot))
  others.append([other,other.mesh,other.global_transform,arrays,materials]);records[str(other.name)]=[other.global_transform,arrays]
 var baseline=dir+"Before/neighbours.bin"
 if not active and not FileAccess.file_exists(baseline):
  var f=FileAccess.open(baseline,FileAccess.WRITE);f.store_buffer(var_to_bytes(records));f.close()
 check(others.size()==38,"All38original neighbouring props remain")
 var frozen:Dictionary=bytes_to_var(FileAccess.get_file_as_bytes(baseline))
 for name in records:
  var later:MeshInstance3D=game.world.map_features.find_child(name,true,false);var id=int(later.get_meta("source_graphic"))
  if (serial==10032 and id==16814) or id in [16582,11325] or id in Owner.NATIVE_ANNEX_FENCES:
   check(records[name][0]==frozen[name][0] and later.mesh==reviewed_annex_mesh(id),"Later reviewed prop keeps its original placement and assembly")
  else:check(records[name]==frozen[name],"Other prop matches actual pre-change graphical records")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin"),"All original static collision records remain exact")
 var cell=Vector2i(8,36) if serial==10032 else Vector2i(10,37) if serial==16814 else Vector2i(4,36)
 check(node.position==Vector3(-45+cell.x*3,0,-75+cell.y*3) and node.basis==Basis.IDENTITY and node.get_meta("source_cell")==cell,"Original source anchor and identity basis retained")
 var triangles=0;var feet=[]
 if serial==10032:
  check(after.get_meta("source_barrels")==3 and after.get_meta("height_frame")=="original-owner","Three original casks use native .045m/pixel owner frame")
  var source:Dictionary=Finish.Art.data().graphics["10032"];var raw:Mesh=Finish.Forms.Street.barrel_mesh(10032,source);var ratio=.045/Finish.Forms.Street.Harbor.PIXEL_HEIGHT
  check(after.get_surface_count()==raw.get_surface_count(),"Existing staves/hoops and original lid surfaces reused")

  for slot in raw.get_surface_count():
   var a=after.surface_get_arrays(slot);var b=raw.surface_get_arrays(slot);var exact=true
   for i in b[Mesh.ARRAY_VERTEX].size():
    if a[Mesh.ARRAY_VERTEX][i].distance_to(b[Mesh.ARRAY_VERTEX][i]*Vector3(1,ratio,1))>.00001:exact=false
   check(exact,"Original whole model positions retain XZ and only convert source Y frame")
   check(var_to_bytes(a[Mesh.ARRAY_INDEX])==var_to_bytes(b[Mesh.ARRAY_INDEX]) and after.surface_get_material(slot)==Owner.annex_fence_surface(raw.surface_get_material(slot)),"Original topology and reviewed lit per-part materials retained")
  var cap_vertices:PackedVector3Array=after.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
  for item in [[Vector2(18,79),3.4],[Vector2(61,103),3.4],[Vector2(35,57),3.7]]:
   var pixel:Vector2=item[0];var sum_=(pixel.x-56.)*3./32.;var difference=(pixel.y-90.)/8.;var foot=Vector3((sum_-difference)*.5,0,(sum_+difference)*.5);feet.append(var_to_str(foot));var cap=foot+Vector3.UP*(item[1]+.005)*ratio;var found=false
   for vertex in cap_vertices:
    if vertex.distance_to(cap)<.00001:found=true;break
   check(found,"Original individual lid centre remains above its source foot pixel")
 elif serial==16814:
  check(after.get_meta("source_bound_uprights")==4 and after.get_meta("height_frame")=="original-owner","Source four-upright assembly has native owner frame")
  var expected=[Vector2(14,2),Vector2(19.5,8),Vector2(28,6),Vector2(35,14)];var points=Finish.Fit.mesh_points(after);var tops=after.get_meta("native_top_centres")
  for i in expected.size():
   var top:Vector3=tops[i];var pixel=Vector2((top.x+top.z)*32./3.+15.,(top.z-top.x)*8.-top.y/.045+80.);var found=false
   for point:Vector3 in points:
    if point.distance_to(top)<.00001:found=true;break
   check(found and pixel.distance_to(expected[i])<.0001,"Each source upper end is real geometry at its measured native pixel")
  check(after.get_aabb().size.x>.7 and after.get_aabb().size.z>1. and after.get_surface_count()==3,"Timber/base, rope wraps and metal strips have separate physical surfaces")
  for slot in after.get_surface_count():
   var material=after.surface_get_material(slot)
   check(material.get_shader_parameter("original_palette")==false if slot==0 else material.shader==Finish.Forms.Fort.SHADER,"Physical parts use light instead of whole-picture projection or unlit emission")
 else:
  check(after.get_meta("source_footprint")==[1.,2.] and after.get_meta("height_frame")=="original-owner","Original woven platform logical footprint and native frame retained")
  var height=float(after.get_meta("woven_top_height"));var bounds=after.get_aabb()
  check(absf(height-1.44)<.00001 and bounds.position.y==0 and absf(bounds.end.y-height-.003)<.00001,"Woven surface sits at source height on grounded supports")
  check(absf(bounds.size.x-3.)<.00001 and absf(bounds.size.z-6.)<.00001,"Original one-by-two-cell physical extent retained")
  var points=Owner.Fit.mesh_points(after);var feet_={}
  for point:Vector3 in points:
   if point.y<.005:feet_[Vector2(point.x,point.z)]=true
  check(feet_.size()>=4,"Existing modular support geometry reaches the ground")
  var top=after.surface_get_arrays(after.get_surface_count()-1);var uv:PackedVector2Array=top[Mesh.ARRAY_TEX_UV];var vertices:PackedVector3Array=top[Mesh.ARRAY_VERTEX];var normal:PackedVector3Array=top[Mesh.ARRAY_NORMAL]
  var native:Dictionary=Finish.Art.data().graphics[str(serial)];var texture:Texture2D=load(Finish.Art.ROOT+Finish.Art.data().pages[int(native.page)]);var sampled=true
  for i in vertices.size():
   var pixel=uv[i]*texture.get_size()-Vector2(native.rect[0],native.rect[1]);var point:Vector3=vertices[i];var expected=Vector2((point.x+point.z)*32./3.+65.,(point.z-point.x)*8.-point.y/.045+80.)
   if pixel.distance_to(expected.clamp(Vector2(.5,.5),Vector2(99.5,102.5)))>.001 or point.y<height or normal[i].y<.99 or pixel.y>73.:sampled=false
  check(sampled,"Only the source woven top is sampled on a real upward face; checker ground shadow is excluded")
 for slot in after.get_surface_count():
  var a=after.surface_get_arrays(slot);triangles+=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and not a[Mesh.ARRAY_INDEX].is_empty() else a[Mesh.ARRAY_VERTEX].size())/3
 var connected=floor_component(15004,Vector2(27,-36));paused=true;game.paused=true
 var views=[[Vector2(-24,42),Vector2(-24,32)],[Vector2(-21,27),Vector2(-18,32)],[Vector2(-36,36),Vector2(-21,35)]] if serial==10032 else [[Vector2(-36,36),Vector2(-33,30)],[Vector2(-24,42),Vector2(-36,30)],[Vector2(-21,27),Vector2(-33,36)]] if serial==16582 else [[Vector2(-12,39),Vector2(-18,36)],[Vector2(-18,33),Vector2(-12,36)],[Vector2(-36,36),Vector2(-12,39)]]
 for view in views:
  var point:Vector2=view[0]
  if serial==16814:
   var wanted=point;point=connected[0]
   for p:Vector2 in connected:
    if p.distance_to(Vector2(-15,36))>=3.5 and p.distance_squared_to(wanted)<point.distance_squared_to(wanted):point=p
  check(connected.has(point),"Prop viewpoint belongs to original entry component")
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Prop viewpoint retains native clearance")
  var toward:Vector2=view[1];var yaw=atan2(-(toward-point).x,-(toward-point).y);var label=("barrels-angle%d" if serial==10032 else "post-angle%d" if serial==16814 else "platform-angle%d")%(frames.size()/2+1)
  node.mesh=before;await normal_shot(label+"-before",yaw);node.mesh=after;await normal_shot(label+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player prop pair")
  check(node.global_transform==placement,"Original prop placement remains exact")
 for row in others:
  check(row[0].mesh==row[1] and row[0].global_transform==row[2],"Other prop reference/placement unchanged")
  for slot in row[3].size():check(var_to_bytes(row[0].mesh.surface_get_arrays(slot))==row[3][slot] and row[0].mesh.surface_get_material(slot)==row[4][slot],"Other prop arrays/materials unchanged")
 node.mesh=actual
 var report={"checks":checks,"failures":failures,"active":active,"graphic":serial,"captures":frames,"before_bounds":var_to_str(before.get_aabb()),"after_bounds":var_to_str(after.get_aabb()),"triangles":triangles,"surfaces":after.get_surface_count(),"source_feet":feet,"scope":("Existing source10032three-cask model and original foot/cap centres; only native .1to.045Y frame conversion, no legacy second fit or whole-picture projection." if serial==10032 else "Source16582woven surface and wood frame on reused supports, native1.44height and1x2footprint; shadow excluded from top UVs. Underside support inferred from existing modular frame." if serial==16582 else "Source16814four bound uprights, crossbar, base, rope and metal strips from existing timber/rope/metal parts. Four native top centres matched; inferred hidden depth and rope wrap. No new gameplay owner or whole-picture projection.")+"38otherprop records/material references and original static collisions exact. Original native part materials reused. Direct-load static normal-camera pairs; no normal-input/FPS acceptance."}
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("SEA_ANNEX_PROP id=",serial," checks=",checks," failures=",failures);quit(1 if failures else 0)

func native_fence_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Fence Frame/";var active=OS.get_cmdline_user_args().has("--require-active")
 OUT_CURRENT=dir+("Active/" if active else "Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 if OS.get_cmdline_user_args().has("--current-regression"):OUT_CURRENT=dir+"Current Regression/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 var Owner=load("res://scripts/forest/forest_ruby_region_art.gd");var Native=load("res://scripts/forest/forest_venoa_annex_furniture.gd");var nodes=[];var before=[];var after=[];var original=[];var other=[];var records={};var inventory={};var ratio=Owner.Fit.VERTICAL*.045
 for node in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic"));var arrays=[];var materials=[]
  for slot in node.mesh.get_surface_count():arrays.append(var_to_bytes(node.mesh.surface_get_arrays(slot)));materials.append(node.mesh.surface_get_material(slot))
  if serial not in Owner.NATIVE_ANNEX_FENCES:
   other.append([node,node.mesh,node.global_transform,arrays,materials]);records[str(node.name)]=[node.global_transform,arrays];continue
  var g:Dictionary=Owner.annex_data.graphics[str(serial)];var path=dir+"Before/"+str(serial)+".res"
  if not active and not FileAccess.file_exists(path):check(ResourceSaver.save(node.mesh,path)==OK,"Freeze actual source-fitted timber fence")
  check(FileAccess.file_exists(path),"Original graphical fence baseline retained");var city:Mesh=load(path);var prepared:Mesh=Owner.annex_native_fence(serial,Owner.annex_meshes[serial])
  if active:check(node.mesh==prepared,"Default playable owner uses native-frame timber fence")
  else:check(node.mesh==Owner.annex_meshes[serial],"Preview starts with actual old city-frame mesh")
  var cell:Vector2i=node.get_meta("source_cell");check(node.position==Vector3(-45+cell.x*3,0,-75+cell.y*3) and node.basis==Basis.IDENTITY,"Original source cell and identity placement remain exact")
  check(city.get_surface_count()==prepared.get_surface_count(),"Original fence surface count retained")
  for slot in city.get_surface_count():
   var a=prepared.surface_get_arrays(slot);var b=city.surface_get_arrays(slot);var exact=true
   for i in b[Mesh.ARRAY_VERTEX].size():
    var p:Vector3=a[Mesh.ARRAY_VERTEX][i];var q:Vector3=b[Mesh.ARRAY_VERTEX][i]
    if p.x!=q.x or p.z!=q.z or absf(p.y-q.y*ratio)>.00001:exact=false
   check(exact,"Only city-to-native Y conversion changes vertices; XZ exactly retained")
   var direction_ok=true;var normal_basis=Owner.Fit.native_coastal_frame().basis.transposed()
   for i in b[Mesh.ARRAY_NORMAL].size():
    var expected:Vector3=(normal_basis*b[Mesh.ARRAY_NORMAL][i]).normalized();var normal:Vector3=a[Mesh.ARRAY_NORMAL][i]
    if not normal.is_finite() or normal.distance_to(expected)>.00015:direction_ok=false
   check(direction_ok,"Physical normals follow the native height conversion within packed precision")
   a[Mesh.ARRAY_VERTEX]=b[Mesh.ARRAY_VERTEX];a[Mesh.ARRAY_NORMAL]=b[Mesh.ARRAY_NORMAL]
   check(var_to_bytes(a)==var_to_bytes(b),"Original topology/UVs/colors/tangents remain exact")
   check(prepared.surface_get_material(slot)==Owner.annex_meshes[serial].surface_get_material(slot) and prepared.surface_get_material(slot).get_shader_parameter("original_palette")==false,"Accepted owned lit timber/rope material stays unchanged")
  var b:Array=g.bounds;var target=Rect2(g.origin[0]+b[0],g.origin[1]+b[1],b[2]-b[0],b[3]-b[1])
  var old_bounds=Owner.Fit.projected_bounds(Owner.Fit.mesh_points(city),Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO));var native_bounds=Native.native_bounds(Owner.Fit.mesh_points(prepared))
  check(old_bounds.position.distance_to(target.position)<.05 and old_bounds.size.distance_to(target.size)<.05,"Old fit matches its original city projector")
  check(native_bounds.position.distance_to(target.position)<.05 and native_bounds.size.distance_to(target.size)<.05,"Native source projection now preserves the same exact artwork rectangle")
  check(prepared.get_meta("height_frame")=="original-owner" and absf(prepared.get_aabb().position.y)<.00001,"Native frame keeps each original fence grounded")
  nodes.append(node);before.append(city);after.append(prepared);original.append([node.mesh,node.global_transform])
  if not inventory.has(str(serial)):
   var triangles=0
   for slot in prepared.get_surface_count():
    var a=prepared.surface_get_arrays(slot);triangles+=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and not a[Mesh.ARRAY_INDEX].is_empty() else a[Mesh.ARRAY_VERTEX].size())/3
   inventory[str(serial)]={"before_bounds":var_to_str(city.get_aabb()),"after_bounds":var_to_str(prepared.get_aabb()),"triangles":triangles,"surfaces":prepared.get_surface_count(),"native_source_rect":var_to_str(native_bounds)}
 check(nodes.size()==16 and other.size()==23 and inventory.size()==8,"Only16matching timber fences/eight shared shapes change; decorative10451/10455remain")
 var baseline=dir+"Before/neighbours.bin"
 if not active and not FileAccess.file_exists(baseline):
  var f=FileAccess.open(baseline,FileAccess.WRITE);f.store_buffer(var_to_bytes(records));f.close()
 var frozen:Dictionary=bytes_to_var(FileAccess.get_file_as_bytes(baseline))
 for name in records:
  var node:MeshInstance3D=game.world.map_features.find_child(name,true,false)
  if int(node.get_meta("source_graphic")) in [16582,11325]:check(records[name][0]==frozen[name][0] and node.mesh==reviewed_annex_mesh(int(node.get_meta("source_graphic"))),"Later reviewed prop retains original placement and active assembly")
  else:check(records[name]==frozen[name],"Other prop graphical arrays/placements remain exact")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin"),"All original static collision records remain exact")
 var connected=floor_component(15004,Vector2(27,-36));paused=true;game.paused=true
 for point:Vector2 in [Vector2(-24,42),Vector2(-21,27),Vector2(-36,36)]:
  check(connected.has(point),"Normal fence-frame viewpoint lies on original entry component")
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Original viewpoint retains native clearance")
  var toward=Vector2(-27,36);var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="fences-angle%d"%(frames.size()/2+1)
  for j in nodes.size():nodes[j].mesh=before[j]
  await normal_shot(label+"-before",yaw)
  for j in nodes.size():nodes[j].mesh=after[j]
  await normal_shot(label+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player fence-frame pair")
 for row in other:
  check(row[0].mesh==row[1] and row[0].global_transform==row[2],"Other prop reference/placement unchanged")
  for slot in row[3].size():check(var_to_bytes(row[0].mesh.surface_get_arrays(slot))==row[3][slot] and row[0].mesh.surface_get_material(slot)==row[4][slot],"Other prop arrays/materials unchanged")
 for j in nodes.size():check(nodes[j].global_transform==original[j][1],"Original fence placement retained");nodes[j].mesh=original[j][0]
 var report={"checks":checks,"failures":failures,"active":active,"captures":frames,"inventory":inventory,"placements":nodes.size(),"city_to_native_y":ratio,"scope":"Only16source-compatible timber fences convert fitted city height to .045m/pixel original-owner frame. Native and former city projector rectangles match the original source exactly. XZ/topology/UVs/colors/tangents/materials and23otherprops/static collisions retained.10451/10455different decorative forms left unchanged. Static normal-camera direct loads; no normal input/FPS acceptance."}
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("SEA_ANNEX_NATIVE_FENCES checks=",checks," failures=",failures);quit(1 if failures else 0)

func column_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Columns/";var active=OS.get_cmdline_user_args().has("--require-active")
 OUT_CURRENT=dir+("Active/" if active else "Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 var coast=OS.get_cmdline_user_args().has("--columns-coast")
 if coast:OUT_CURRENT=dir+"Active Coast/";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 if OS.get_cmdline_user_args().has("--columns-current"):OUT_CURRENT=dir+("Current Coast/" if coast else "Current Regression/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT))
 var Finish=load("res://scripts/forest/forest_venoa_annex_columns.gd");var Owner=load("res://scripts/forest/forest_ruby_region_art.gd");var g:Dictionary=Owner.annex_data.graphics["11325"];var nodes=[];var old=[];var others=[];var records={}
 if Finish==null or not Finish.can_instantiate():printerr("Invalid column script");quit(1);return
 var after:Mesh=Finish.mesh(11325,g);var before_path=dir+"Before/11325.res"
 if after==null:printerr("Column assembly failed");quit(1);return
 for node in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
  var arrays=[];var materials=[]
  for slot in node.mesh.get_surface_count():arrays.append(var_to_bytes(node.mesh.surface_get_arrays(slot)));materials.append(node.mesh.surface_get_material(slot))
  if int(node.get_meta("source_graphic"))!=11325:
   others.append([node,node.mesh,node.global_transform,arrays,materials]);records[str(node.name)]=[node.global_transform,arrays];continue
  if not active and not FileAccess.file_exists(before_path):check(ResourceSaver.save(node.mesh,before_path)==OK,"Freeze actual original graphical column")
  nodes.append(node);old.append([node.mesh,node.global_transform])
  if active:check(node.mesh==after,"Current owner uses the reviewed stone column")
  else:check(node.mesh==Owner.annex_meshes[11325],"Preview begins with actual original column")
  var cell:Vector2i=node.get_meta("source_cell");check(cell in [Vector2i(4,41),Vector2i(5,41),Vector2i(8,41)] and node.position==Vector3(-45+cell.x*3,0,-75+cell.y*3) and node.basis==Basis.IDENTITY,"Original source column cell/identity placement retained")
 check(nodes.size()==3 and others.size()==36,"Only three original source11325instances change")
 var baseline=dir+"Before/neighbours.bin"
 if not active and not FileAccess.file_exists(baseline):
  var f=FileAccess.open(baseline,FileAccess.WRITE);f.store_buffer(var_to_bytes(records));f.close()
 var frozen:Dictionary=bytes_to_var(FileAccess.get_file_as_bytes(baseline))
 for name in records:
  var other:MeshInstance3D=game.world.map_features.find_child(name,true,false);var id=int(other.get_meta("source_graphic"))
  if id in [10451,10455]:check(records[name][0]==frozen[name][0] and other.mesh==reviewed_annex_mesh(id),"Later reviewed seat/panel retain original placement and active assembly")
  else:check(records[name]==frozen[name],"Other original prop matches frozen graphical records")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin"),"All original static collision records remain exact")
 var before:Mesh=load(before_path);var native:Mesh=Owner.Fit.transformed(before,Owner.Fit.native_coastal_frame().affine_inverse());var bounds=native.get_aabb();var parts:Array=after.get_meta("closed_parts")
 check(absf(after.get_aabb().end.y-bounds.end.y-.003)<.00002 and after.get_aabb().position.y==0,"Native overall height and grounded base retained")
 check(after.get_meta("height_frame")=="original-owner" and after.get_meta("source_footprint")==[1.,1.],"Original source footprint and native owner frame retained")
 check(parts.size()==3 and absf(parts[0].end.y-parts[2].position.y)<.00001 and absf(parts[1].end.y-parts[0].position.y)<.00001,"Shaft/base/cap meet without floating seams")
 var triangles=0
 for slot in range(3):
  var a=after.surface_get_arrays(slot);var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX];var edges={}
  for i in range(0,indices.size(),3):
   for j in 3:
    var p=vertices[indices[i+j]];var q=vertices[indices[i+(j+1)%3]];var x=var_to_str(p.snapped(Vector3.ONE*.00001));var y=var_to_str(q.snapped(Vector3.ONE*.00001));var key=x+"|"+y if x<y else y+"|"+x;edges[key]=int(edges.get(key,0))+1
  var closed=true
  for count_ in edges.values():closed=closed and count_==2
  check(closed and indices.size()==36,"Each reused box part is closed, including cap underside")
  check(after.surface_get_material(slot).get_shader_parameter("original_palette")==false if slot==0 else after.surface_get_material(slot).shader==Finish.Forms.Fort.SHADER,"Body/cap/base use actual lit stone materials")
  triangles+=indices.size()/3
 var top=after.surface_get_arrays(3);triangles+=top[Mesh.ARRAY_VERTEX].size()/3;var uv:PackedVector2Array=top[Mesh.ARRAY_TEX_UV];var points:PackedVector3Array=top[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=top[Mesh.ARRAY_NORMAL];var mapped=true;var expected_corners=[Vector2(0,24),Vector2(32,0),Vector2(53,15.75),Vector2(21,39.75)];var found={}
 for i in points.size():
  var point:Vector3=points[i];var pixel=Vector2((point.x+point.z)*32./3.+25.,(point.z-point.x)*8.-point.y/.045+113.);var sampled=uv[i]*Vector2(56,135)
  if sampled.distance_to(pixel.clamp(Vector2(.5,.5),Vector2(55.5,134.5)))>.001 or normals[i].y<.99 or pixel.y>40.:mapped=false
  for j in expected_corners.size():
   if pixel.distance_to(expected_corners[j])<.1:found[j]=true
 check(mapped and found.size()==4,"Original rectangular cap corners and top-only source art preserved")
 var source_image:Image=after.surface_get_material(0).get_shader_parameter("base_texture").get_image();var stone_only=true
 for x in range(19,49):
  var u=(x-19.)/29.
  for y in range(int(ceil(46.-22.*u)),int(floor(120.-22.*u))+1):
   if source_image.get_pixel(x,y).a<.99:stone_only=false
 check(stone_only,"Original shaft patch excludes transparent ground/checker area")
 var connected=floor_component(15004,Vector2(-12,57) if coast else Vector2(27,-36));paused=true;game.paused=true
 var views=[[Vector2(-12,57),Vector2(-21,48)],[Vector2(-18,57),Vector2(-24,48)]] if coast else [[Vector2(-24,42),Vector2(-30,48)],[Vector2(-33,39),Vector2(-30,48)],[Vector2(-9,21),Vector2(-27,48)]]
 for view in views:
  var wanted:Vector2=view[0];var point:Vector2=connected[0]
  for p:Vector2 in connected:
   if p.distance_squared_to(wanted)<point.distance_squared_to(wanted):point=p
  check(connected.has(point),"Column viewpoint belongs to original entry component")
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Column viewpoint retains native clearance")
  var toward:Vector2=view[1];var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="columns-angle%d"%(frames.size()/2+1)
  for node in nodes:node.mesh=before
  await normal_shot(label+"-before",yaw)
  for node in nodes:node.mesh=after
  await normal_shot(label+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player column pair")
 for row in others:
  check(row[0].mesh==row[1] and row[0].global_transform==row[2],"Other prop reference/placement unchanged")
  for slot in row[3].size():check(var_to_bytes(row[0].mesh.surface_get_arrays(slot))==row[3][slot] and row[0].mesh.surface_get_material(slot)==row[4][slot],"Other prop arrays/materials unchanged")
 for j in nodes.size():check(nodes[j].global_transform==old[j][1],"Original column placement unchanged");nodes[j].mesh=old[j][0]
 var report={"checks":checks,"failures":failures,"active":active,"captures":frames,"before_bounds":var_to_str(before.get_aabb()),"after_bounds":var_to_str(after.get_aabb()),"parts":parts.map(func(b):return var_to_str(b)),"triangles":triangles,"surfaces":after.get_surface_count(),"scope":"Three original11325columns: source rectangular cap/shaft dimensions, native height, closed source-compatible box parts, lit stone and original cap top art. Logical1x1footprints/three root transforms and static collisions retained;36otherprops unchanged. Source-hidden underside inferred. Static direct-load normal camera; no walking/FPS acceptance."}
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("SEA_ANNEX_COLUMNS checks=",checks," failures=",failures);quit(1 if failures else 0)

func seat_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Curved Seat/";var active=OS.get_cmdline_user_args().has("--require-active")
 OUT_CURRENT=dir+("Active Side/" if OS.get_cmdline_user_args().has("--seat-side") else "Active/" if active else "Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 var Finish=load("res://scripts/forest/forest_venoa_annex_seat.gd");var Owner=load("res://scripts/forest/forest_ruby_region_art.gd");var g:Dictionary=Owner.annex_data.graphics["10451"]
 if Finish==null or not Finish.can_instantiate():printerr("Invalid curved seat script");quit(1);return
 var node:MeshInstance3D=game.world.map_features.find_child("NativeUnderseaAnnex_10451",true,false);var after:Mesh=Finish.mesh(10451,g);var original=node.mesh;var placement=node.global_transform
 if after==null:printerr("Curved seat assembly failed");quit(1);return
 var path=dir+"Before/10451.res"
 if not active and not FileAccess.file_exists(path):check(ResourceSaver.save(original,path)==OK,"Freeze actual original graphical seat")
 var before:Mesh=load(path)
 check(node.get_meta("source_cell")==Vector2i(5,37) and node.position==Vector3(-30,0,36) and node.basis==Basis.IDENTITY,"Original source seat root/cell retained")
 check(node.mesh==after if active else node.mesh==Owner.annex_meshes[10451],"Actual runtime seat uses expected owner")
 var others=[];var records={}
 for other in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
  if other==node:continue
  var arrays=[];var materials=[]
  for slot in other.mesh.get_surface_count():arrays.append(var_to_bytes(other.mesh.surface_get_arrays(slot)));materials.append(other.mesh.surface_get_material(slot))
  others.append([other,other.mesh,other.global_transform,arrays,materials]);records[str(other.name)]=[other.global_transform,arrays]
 var baseline=dir+"Before/neighbours.bin"
 if not active and not FileAccess.file_exists(baseline):
  var f=FileAccess.open(baseline,FileAccess.WRITE);f.store_buffer(var_to_bytes(records));f.close()
 check(others.size()==38 and records==bytes_to_var(FileAccess.get_file_as_bytes(baseline)),"All38other original props match actual graphical baseline")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin"),"Original static collision records exact")
 var minimum=Vector2(INF,INF);var maximum=Vector2(-INF,-INF);var triangles=0
 for slot in after.get_surface_count():
  var arrays=after.surface_get_arrays(slot)
  for p:Vector3 in arrays[Mesh.ARRAY_VERTEX]:
   var pixel=Vector2((p.x+p.z)*32./3.,(p.z-p.x)*8.-p.y/.045);minimum=minimum.min(pixel);maximum=maximum.max(pixel)
  triangles+=(arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null and arrays[Mesh.ARRAY_INDEX].size()>0 else arrays[Mesh.ARRAY_VERTEX].size())/3
 var target=Rect2(-33,-45,58,64)
 check(minimum.distance_to(target.position)<.001 and maximum.distance_to(target.end)<.001,"Native seat projection matches original source bounds/anchor")
 check(absf(after.get_aabb().position.y)<.00001 and after.get_aabb().size.y>1.0 and after.get_aabb().size.y<3.0,"Whole seat feet grounded and source-native height")
 check(after.get_surface_count()==1 and after.surface_get_material(0)==Finish.Bench.wood,"Complete existing short-seat geometry and wood material reused")
 var connected=floor_component(15004,Vector2(27,-36));paused=true;game.paused=true
 var views=[[Vector2(-24,30),Vector2(-39,36)],[Vector2(-33,30),Vector2(-33,45)],[Vector2(-24,36),Vector2(-33,30)]] if OS.get_cmdline_user_args().has("--seat-side") else [[Vector2(-24,30),Vector2(-30,36)],[Vector2(-33,30),Vector2(-30,36)],[Vector2(-33,36),Vector2(-30,36)]]
 for view in views:
  var wanted:Vector2=view[0];var point:Vector2=connected[0]
  for p:Vector2 in connected:
   if p.distance_squared_to(wanted)<point.distance_squared_to(wanted):point=p
  check(connected.has(point),"Seat viewpoint on original entry component")
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Seat viewpoint native clearance retained")
  var toward:Vector2=view[1];var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="seat-angle%d"%(frames.size()/2+1)
  node.mesh=before;await normal_shot(label+"-before",yaw);node.mesh=after;await normal_shot(label+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player seat pair")
 for row in others:
  check(row[0].mesh==row[1] and row[0].global_transform==row[2],"Other prop reference/placement unchanged")
  for slot in row[3].size():check(var_to_bytes(row[0].mesh.surface_get_arrays(slot))==row[3][slot] and row[0].mesh.surface_get_material(slot)==row[4][slot],"Other prop arrays/materials unchanged")
 check(node.global_transform==placement,"Original seat transform unchanged");node.mesh=original
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"active":active,"captures":frames,"before_bounds":var_to_str(before.get_aabb()),"after_bounds":var_to_str(after.get_aabb()),"triangles":triangles,"surfaces":after.get_surface_count(),"scope":"Source10451short curved-arm seat: reuse existing complete slatted seat/turned posts/curved arms, fit once to original source rectangle/native frame. Original root/logical footprint,38otherprops/static collision retained. Source-hidden back/depth follows existing whole seat master. Static direct-load normal camera, no normal-input/FPS acceptance."},"  "));f.close();print("SEA_ANNEX_SEAT checks=",checks," failures=",failures);quit(1 if failures else 0)

func panel_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Three Post Panel/";var active=OS.get_cmdline_user_args().has("--require-active")
 OUT_CURRENT=dir+("Native Ground Regression/" if OS.get_cmdline_user_args().has("--ground-current") else "Native Cluster Regression/" if OS.get_cmdline_user_args().has("--clusters-current") else "Native Backing Regression/" if OS.get_cmdline_user_args().has("--backing-current") else "Native Cliff Regression/" if OS.get_cmdline_user_args().has("--panel-current") else "Active/" if active else "Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 var Finish=load("res://scripts/forest/forest_venoa_annex_panel.gd");var Owner=load("res://scripts/forest/forest_ruby_region_art.gd");var g:Dictionary=Owner.annex_data.graphics["10455"]
 if Finish==null or not Finish.can_instantiate():printerr("Invalid three-post panel script");quit(1);return
 var node:MeshInstance3D=game.world.map_features.find_child("NativeUnderseaAnnex_10455",true,false);var after:Mesh=Finish.mesh(10455,g);var original=node.mesh;var placement=node.global_transform
 if after==null:printerr("Three-post panel assembly failed");quit(1);return
 var path=dir+"Before/10455.res"
 if not active and not FileAccess.file_exists(path):check(ResourceSaver.save(original,path)==OK,"Freeze actual original graphical panel")
 var before:Mesh=load(path)
 check(node.get_meta("source_cell")==Vector2i(8,40) and node.position==Vector3(-21,0,45) and node.basis==Basis.IDENTITY,"Original source panel root/cell retained")
 check(node.mesh==after if active else node.mesh==Owner.annex_meshes[10455],"Actual runtime panel uses expected owner")
 var others=[];var records={}
 for other in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
  if other==node:continue
  var arrays=[];var materials=[]
  for slot in other.mesh.get_surface_count():arrays.append(var_to_bytes(other.mesh.surface_get_arrays(slot)));materials.append(other.mesh.surface_get_material(slot))
  others.append([other,other.mesh,other.global_transform,arrays,materials]);records[str(other.name)]=[other.global_transform,arrays]
 var baseline=dir+"Before/neighbours.bin"
 if not active and not FileAccess.file_exists(baseline):
  var f=FileAccess.open(baseline,FileAccess.WRITE);f.store_buffer(var_to_bytes(records));f.close()
 var frozen:Dictionary=bytes_to_var(FileAccess.get_file_as_bytes(baseline));check(others.size()==38,"All38original neighbouring props retained")
 for name in records:
  var later:MeshInstance3D=game.world.map_features.find_child(name,true,false);var id=int(later.get_meta("source_graphic"))
  if id in [11141,11149,11030]:check(records[name][0]==frozen[name][0] and later.mesh==reviewed_annex_mesh(id),"Later reviewed props keep original roots and active assembly")
  else:check(records[name]==frozen[name],"Other prop matches actual frozen graphical record")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin"),"Original static collision records exact")
 var minimum=Vector2(INF,INF);var maximum=Vector2(-INF,-INF);var triangles=0
 for slot in after.get_surface_count():
  var arrays=after.surface_get_arrays(slot)
  for p:Vector3 in arrays[Mesh.ARRAY_VERTEX]:
   var pixel=Vector2((p.x+p.z)*32./3.,(p.z-p.x)*8.-p.y/.045);minimum=minimum.min(pixel);maximum=maximum.max(pixel)
  triangles+=(arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null and arrays[Mesh.ARRAY_INDEX].size()>0 else arrays[Mesh.ARRAY_VERTEX].size())/3
 for i in 3:
  var foot:Vector3=after.get_meta("source_feet")[i];var tip:Vector3=after.get_meta("source_tips")[i]
  var projected=Vector2((foot.x+foot.z)*32./3.,(foot.z-foot.x)*8.)-Vector2(g.origin[0],g.origin[1]);var upper=Vector2((tip.x+tip.z)*32./3.,(tip.z-tip.x)*8.-tip.y/.045)-Vector2(g.origin[0],g.origin[1])
  check(projected.distance_to(Finish.FEET[i])<.0001 and upper.distance_to(Finish.TIPS[i])<.0001,"Original three post feet/tips match source pixels")
 check(absf(after.get_aabb().position.y)<.00001 and after.get_aabb().size.y>1.0 and after.get_aabb().size.y<3.0,"Whole panel feet grounded and source-native height")
 check(after.get_surface_count()==2 and absf(after.get_aabb().end.y-1.935)<.00001,"Source-native three posts/two rails with separate pale tips")
 var connected=floor_component(15004,Vector2(27,-36));paused=true;game.paused=true
 var views=[[Vector2(-18,39),Vector2(-24,45)],[Vector2(-24,39),Vector2(-24,48)],[Vector2(-24,42),Vector2(-12,45)]]
 for view in views:
  var wanted:Vector2=view[0];var point:Vector2=connected[0]
  for p:Vector2 in connected:
   if p.distance_squared_to(wanted)<point.distance_squared_to(wanted):point=p
  check(connected.has(point),"Seat viewpoint on original entry component")
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Seat viewpoint native clearance retained")
  var toward:Vector2=view[1];var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="panel-angle%d"%(frames.size()/2+1)
  node.mesh=before;await normal_shot(label+"-before",yaw);node.mesh=after;await normal_shot(label+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player panel pair")
 for row in others:
  check(row[0].mesh==row[1] and row[0].global_transform==row[2],"Other prop reference/placement unchanged")
  for slot in row[3].size():check(var_to_bytes(row[0].mesh.surface_get_arrays(slot))==row[3][slot] and row[0].mesh.surface_get_material(slot)==row[4][slot],"Other prop arrays/materials unchanged")
 check(node.global_transform==placement,"Original panel transform unchanged");node.mesh=original
 if OS.get_cmdline_user_args().has("--remains-survey"):await remains_survey()
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"active":active,"captures":frames,"before_bounds":var_to_str(before.get_aabb()),"after_bounds":var_to_str(after.get_aabb()),"triangles":triangles,"surfaces":after.get_surface_count(),"scope":"Source10455three-post/two-rail panel: existing rounded profiles and closed box rails, source-measured feet/tips/native heights, separate pale caps. Original root/logical footprint,38otherprops/static collision retained. Rail depth and hidden backs inferred from source-visible narrow faces. Static direct-load normal camera, no normal-input/FPS acceptance."},"  "));f.close();print("SEA_ANNEX_PANEL checks=",checks," failures=",failures);quit(1 if failures else 0)

func log_cluster_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Log Clusters/";var active=OS.get_cmdline_user_args().has("--require-active")
 OUT_CURRENT=dir+("Native Ground Regression/" if OS.get_cmdline_user_args().has("--ground-current") else "Active/" if active else "Diagnostic/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 var Finish=load("res://scripts/forest/forest_venoa_annex_log_clusters.gd");var Owner=load("res://scripts/forest/forest_ruby_region_art.gd")
 if Finish==null or not Finish.can_instantiate():printerr("Invalid log cluster script");quit(1);return
 var nodes=[];var originals=[];var before={};var after={};var others=[];var records={};var geometry=[]
 for serial in Finish.IDS:
  var g:Dictionary=Owner.annex_data.graphics[str(serial)];var node:MeshInstance3D=game.world.map_features.find_child("NativeUnderseaAnnex_"+str(serial),true,false);var path=dir+"Before/"+str(serial)+".res"
  if not active and not FileAccess.file_exists(path):check(ResourceSaver.save(node.mesh,path)==OK,"Freeze actual original cluster box mesh")
  before[serial]=load(path);after[serial]=Finish.mesh(serial,g)
  if after[serial]==null:printerr("Log cluster assembly failed");quit(1);return
  nodes.append(node);originals.append([node.mesh,node.global_transform]);check(node.mesh==(after[serial] if active else Owner.annex_meshes[serial]),"Actual owner uses expected original/native assembly")
  var cell=Vector2i(7,32) if serial==11141 else Vector2i(10,32);check(node.get_meta("source_cell")==cell and node.position==Vector3(-45+cell.x*3,0,-75+cell.y*3) and node.basis==Basis.IDENTITY,"Original source root/cell/identity basis retained")
  var mesh:Mesh=after[serial];var spec:Dictionary=Finish.SPECS[serial];var cuts:Array=mesh.get_meta("native_cut_centres");check(cuts.size()==(3 if serial==11141 else 2),"Original distinct log count retained")
  for i in cuts.size():
   var p:Vector3=cuts[i];var pixel=Vector2((p.x+p.z)*32./3.-g.origin[0],(p.z-p.x)*8.-p.y/.045-g.origin[1]);check(pixel.distance_to(spec.cuts[i])<.0001,"Original measured cut-end centre on both source axes")
  var bounds=mesh.get_aabb();check(absf(bounds.position.y)<.00001 and bounds.position.x>=-1.5001 and bounds.position.z>=-1.5001 and bounds.end.x<=1.5001 and bounds.end.z<=1.5001,"Grounded physical bodies stay within original1x1logical footprint")
  var paint=mesh.surface_get_arrays(3);var tops_only=true
  for n:Vector3 in paint[Mesh.ARRAY_NORMAL]:tops_only=tops_only and n.y>.99
  check(tops_only,"Original picture paint only on actual upward log cut faces")
  var colors:PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR];var varied={}
  for color:Color in colors:varied[var_to_str(color)]=true
  var material:ShaderMaterial=mesh.surface_get_material(0);var uniforms=material.shader.get_shader_uniform_list().map(func(row):return row.name)
  check(uniforms.has("use_vertex_color") and material.get_shader_parameter("use_vertex_color")==true and varied.size()>3,"Actual masonry shader reads the brick colour variation")
  var triangles=0;var edges={}
  for slot in mesh.get_surface_count():
   var arrays=mesh.surface_get_arrays(slot);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];triangles+=points.size()/3
   if slot==3:continue
   for i in range(0,points.size(),3):
    if (points[i+1]-points[i]).cross(points[i+2]-points[i]).length_squared()<.0000000001:continue
    for j in 3:
     var a=var_to_str((points[i+j]*10000).round());var b=var_to_str((points[i+(j+1)%3]*10000).round());var key=a+"|"+b if a<b else b+"|"+a;edges[key]=int(edges.get(key,0))+1
  var closed=true
  for count_ in edges.values():closed=closed and count_%2==0
  check(closed,"Physical masonry/logs/bindings are closed volumes; source paint only coats faces")
  geometry.append({"serial":serial,"before_bounds":var_to_str(before[serial].get_aabb()),"after_bounds":var_to_str(bounds),"triangles":triangles,"surfaces":mesh.get_surface_count(),"log_count":cuts.size()})
 for node in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
  if node in nodes:continue
  var arrays=[];var materials=[]
  for slot in node.mesh.get_surface_count():arrays.append(var_to_bytes(node.mesh.surface_get_arrays(slot)));materials.append(node.mesh.surface_get_material(slot))
  others.append([node,node.mesh,node.global_transform,arrays,materials]);records[str(node.name)]=[node.global_transform,arrays]
 var baseline=dir+"Before/neighbours.bin"
 if not active and not FileAccess.file_exists(baseline):
  var f=FileAccess.open(baseline,FileAccess.WRITE);f.store_buffer(var_to_bytes(records));f.close()
 var frozen:Dictionary=bytes_to_var(FileAccess.get_file_as_bytes(baseline));var retained=others.size()==37
 for name in records:
  var other:MeshInstance3D=game.world.map_features.find_child(name,true,false)
  if int(other.get_meta("source_graphic"))==11030:retained=retained and records[name][0]==frozen[name][0] and other.mesh==reviewed_annex_mesh(11030)
  else:retained=retained and records[name]==frozen[name]
 check(retained,"36unchanged props match frozen graphical baseline; later reviewed11030retains original root and active owner")
 check(var_to_bytes(physical_records())==FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin"),"Original frozen static collisions exact")
 var connected=floor_component(15004,Vector2(27,-36));paused=true;game.paused=true
 var views=[[Vector2(-21,21),Vector2(-30,24)],[Vector2(-15,18),Vector2(-27,18)],[Vector2(-21,27),Vector2(-33,18)],[Vector2(-9,21),Vector2(-21,18)],[Vector2(-15,15),Vector2(-18,27)],[Vector2(-21,24),Vector2(-12,15)]]
 for view in views:
  var wanted:Vector2=view[0];var point:Vector2=connected[0]
  for p:Vector2 in connected:
   if p.distance_squared_to(wanted)<point.distance_squared_to(wanted):point=p
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(connected.has(point) and game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Original source-connected view retains native clearance")
  var toward:Vector2=view[1];var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="clusters-angle%d"%(frames.size()/2+1)
  for i in nodes.size():nodes[i].mesh=before[Finish.IDS[i]]
  await normal_shot(label+"-before",yaw)
  for i in nodes.size():nodes[i].mesh=after[Finish.IDS[i]]
  await normal_shot(label+"-after",yaw)
  var a=frames[frames.size()-2];var b=frames.back();check(a.camera==b.camera and a.player==b.player,"Literal normal-camera/player cluster pair")
 for row in others:
  check(row[0].mesh==row[1] and row[0].global_transform==row[2],"Other prop mesh/placement exact")
  for slot in row[3].size():check(var_to_bytes(row[0].mesh.surface_get_arrays(slot))==row[3][slot] and row[0].mesh.surface_get_material(slot)==row[4][slot],"Other prop arrays/material references exact")
 for i in nodes.size():check(nodes[i].global_transform==originals[i][1],"Original cluster transform exact");nodes[i].mesh=originals[i][0]
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"active":active,"geometry":geometry,"captures":frames,"scope":"Source11141three logs/11149two logs: existing closed timber, rounded masonry courses and separate bindings, native measured cut centres. Original endgrain paint coats actual upward cut faces only; staggered closed masonry blocks and existing bark supply side surfaces. Rear/base depth inferred from original feet. Original roots/logical footprints,36otherprops plus later reviewed11030flat ground art/static collision retained. Static direct-load normal camera; no normal-input/FPS/whole-map acceptance."},"  "));f.close();print("SEA_LOG_CLUSTERS checks=",checks," failures=",failures);quit(1 if failures else 0)

func remains_survey():
 var previous=OUT_CURRENT;var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Remains Survey/";OUT_CURRENT=dir;DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir));var first=frames.size();var Owner=load("res://scripts/forest/forest_ruby_region_art.gd");var connected=floor_component(15004,Vector2(27,-36));var rows=[];var physical=var_to_bytes(physical_records())
 for serial in [11030,11036]:
  var node:MeshInstance3D=game.world.map_features.find_child("NativeUnderseaAnnex_"+str(serial),true,false);var mesh=node.mesh;var pose=node.global_transform;var arrays=[];var materials=[];var triangles=0
  for slot in mesh.get_surface_count():
   var a=mesh.surface_get_arrays(slot);arrays.append(var_to_bytes(a));materials.append(mesh.surface_get_material(slot));triangles+=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and a[Mesh.ARRAY_INDEX].size()>0 else a[Mesh.ARRAY_VERTEX].size())/3
  var g:Dictionary=Owner.annex_data.graphics[str(serial)];var original=load("res://scripts/forest/forest_original_map_art.gd").data().graphics[str(serial)];var kind=load("res://scripts/forest/forest_original_map_solids.gd").kind(serial,false,original)
  var views=[[Vector2(-27,30),Vector2(-33,27)],[Vector2(-27,33),Vector2(-36,30)]] if serial==11030 else [[Vector2(-24,36),Vector2(-9,39)],[Vector2(-24,42),Vector2(-9,39)]]
  for i in views.size():
   var view=views[i];var wanted:Vector2=view[0];var point:Vector2=connected[0]
   for p:Vector2 in connected:
    if p.distance_squared_to(wanted)<point.distance_squared_to(wanted):point=p
   game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
   check(connected.has(point) and game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Unchanged ground-prop viewpoint retains original source component and clearance")
   var toward:Vector2=view[1];await normal_shot("source%d-angle%d-current"%[serial,i+1],atan2(-(toward-point).x,-(toward-point).y))
  check(node.mesh==mesh and node.global_transform==pose,"Read-only remaining prop mesh/root retained")
  for slot in arrays.size():check(var_to_bytes(mesh.surface_get_arrays(slot))==arrays[slot] and mesh.surface_get_material(slot)==materials[slot],"Read-only remaining prop arrays/materials exact")
  if serial==11030:check(kind=="detail_flat_panel" and mesh.get_aabb().size.y<.001 and mesh.get_aabb().position.y>=0 and mesh.get_aabb().position.y<.10,"Source11030remains low flat ground art without upright faces")
  rows.append({"serial":serial,"source_cell":var_to_str(node.get_meta("source_cell")),"root":var_to_str(node.position),"source_origin":g.origin,"source_footprint":g.footprint,"source_hash":g.rgba_sha256,"actual_family":kind,"bounds":var_to_str(mesh.get_aabb()),"triangles":triangles,"surfaces":mesh.get_surface_count(),"changed":false})
 check(var_to_bytes(physical_records())==physical,"Read-only survey static collisions exact")
 var pictures=frames.slice(first);frames.resize(first);var f=FileAccess.open(dir+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks_total_including_guard":checks,"failures_total":failures,"props":rows,"captures":pictures,"scope":"Read-only current11030/11036source-ground presentation. No mesh/material/root/collision/source bitmap changed; no normal-input/FPS acceptance. Flat11030can remain ground art;11036crate fallback needs visual/source assessment."},"  "));f.close();OUT_CURRENT=previous

func flat_crossed_review():
 var dir="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Annex Crossed Ground/";var active=OS.get_cmdline_user_args().has("--require-active");OUT_CURRENT=dir+("Active/" if active else "Diagnostic Visible/");DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_CURRENT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir+"Before/"))
 var Owner=load("res://scripts/forest/forest_ruby_region_art.gd");var node:MeshInstance3D=game.world.map_features.find_child("NativeUnderseaAnnex_11030",true,false);var g:Dictionary=Owner.annex_data.graphics["11030"];var original=node.mesh;var pose=node.global_transform;var path=dir+"Before/11030.res"
 if not active and not FileAccess.file_exists(path):check(ResourceSaver.save(original,path)==OK,"Freeze original graphical ground panel")
 var before:Mesh=load(path);var after:Mesh=Owner.annex_ground_art(g)
 check(node.mesh==(Owner.annex_meshes[11030] if active else original),"Actual ground-art owner")
 if active:check(var_to_bytes(node.mesh.surface_get_arrays(0))==var_to_bytes(after.surface_get_arrays(0)),"Active source-native ground geometry")
 check(node.get_meta("source_cell")==Vector2i(5,35) and node.position==Vector3(-30,0,30) and node.basis==Basis.IDENTITY,"Original source cell/root retained")
 var a=after.surface_get_arrays(0);check(after.get_surface_count()==1 and a[Mesh.ARRAY_VERTEX].size()==6 and after.get_aabb().size.y<.0001 and absf(after.get_aabb().position.y-.035)<.0001,"Only one flat ground plane, no upright or box")
 for i in a[Mesh.ARRAY_VERTEX].size():
  var p:Vector3=a[Mesh.ARRAY_VERTEX][i];var pixel=Vector2((p.x+p.z)*32./3.-g.origin[0],(p.z-p.x)*8.-p.y/.045-g.origin[1]);check(pixel.distance_to(a[Mesh.ARRAY_TEX_UV][i]*Vector2(g.rect[2],g.rect[3]))<.0001,"Source pixel projection and UV agree without city fit/clamp")
 var mat:ShaderMaterial=after.surface_get_material(0);check(mat.get_shader_parameter("alpha_cutout")==true and mat.get_shader_parameter("falan_source_projection")!=true,"Actual flat material uses source alpha with direct UVs")
 var image:Image=mat.get_shader_parameter("base_texture").get_image();var atlas:Texture2D=load("res://assets/maps/falan/black_prayer/undersea-annex.png");var mask:Texture2D=load("res://assets/maps/falan/black_prayer/undersea-annex-mask.png");var correct=true;var clear=0;var solid=0
 for y in image.get_height():
  for x in image.get_width():
   var rgba=image.get_pixel(x,y);var rgb=atlas.get_image().get_pixel(x+int(g.rect[0]),y+int(g.rect[1]));var alpha=mask.get_image().get_pixel(x+int(g.rect[0]),y+int(g.rect[1])).r
   correct=correct and rgba.r==rgb.r and rgba.g==rgb.g and rgba.b==rgb.b and rgba.a==alpha
   if rgba.a<.5:clear+=1
   else:solid+=1
 check(correct and clear>0 and solid>0,"Every original crop RGB/alpha pixel retained; transparent background stays cut out")
 var others=[];var records={}
 for other in game.world.map_features.find_children("NativeUnderseaAnnex_*","MeshInstance3D",true,false):
  if other==node:continue
  var arrays=[];var materials=[]
  for slot in other.mesh.get_surface_count():arrays.append(var_to_bytes(other.mesh.surface_get_arrays(slot)));materials.append(other.mesh.surface_get_material(slot))
  others.append([other,other.mesh,other.global_transform,arrays,materials]);records[str(other.name)]=[other.global_transform,arrays]
 var baseline=dir+"Before/neighbours.bin"
 if not active and not FileAccess.file_exists(baseline):
  var f=FileAccess.open(baseline,FileAccess.WRITE);f.store_buffer(var_to_bytes(records));f.close()
 check(others.size()==38 and records==bytes_to_var(FileAccess.get_file_as_bytes(baseline)),"All38other props match original graphical records")
 var physics=FileAccess.get_file_as_bytes(dir+"../Annex Floor/physical-before.bin");check(var_to_bytes(physical_records())==physics,"Frozen original collision retained")
 var connected=floor_component(15004,Vector2(27,-36));paused=true;game.paused=true
 for view in [[Vector2(-27,30),Vector2(-33,27)],[Vector2(-27,33),Vector2(-36,30)]]:
  var wanted:Vector2=view[0];var point:Vector2=connected[0]
  for p:Vector2 in connected:
   if p.distance_squared_to(wanted)<point.distance_squared_to(wanted):point=p
  game.player.position=game.model.world_point(point,.15);game.player.velocity=Vector3.ZERO;game.player.reset_physics_interpolation();game.model.hero_position=game.player.position;game.world.sync(0)
  check(connected.has(point) and game.army_runtime.native.can_reach(game.player.position,game.player.position,.35),"Ground-art view on original source component with native clearance")
  var toward:Vector2=view[1];var yaw=atan2(-(toward-point).x,-(toward-point).y);var label="ground-angle%d"%(frames.size()/2+1)
  node.mesh=before;await normal_shot(label+"-before",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during before view");node.mesh=after;await normal_shot(label+"-after",yaw);check(var_to_bytes(physical_records())==physics,"Original collision during after view")
  check(frames[-2].camera==frames[-1].camera and frames[-2].player==frames[-1].player,"Literal normal-camera/player pair")
 for row in others:
  check(row[0].mesh==row[1] and row[0].global_transform==row[2],"Other mesh/root retained")
  for slot in row[3].size():check(var_to_bytes(row[0].mesh.surface_get_arrays(slot))==row[3][slot] and row[0].mesh.surface_get_material(slot)==row[4][slot],"Other arrays/materials exact")
 check(node.global_transform==pose,"Original ground placement exact");node.mesh=original
 var f=FileAccess.open(OUT_CURRENT+"review.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"active":active,"captures":frames,"before_bounds":var_to_str(before.get_aabb()),"after_bounds":var_to_str(after.get_aabb()),"clear_pixels":clear,"solid_pixels":solid,"triangles":2,"surfaces":1,"scope":"11030flat original crossed ground pieces only: native source pixel axes/direct UVs/source alpha, existing lit material. Original root,38otherprops and collision exact during both views. No upright geometry, bitmap edit, normal-input/FPS or whole-map acceptance."},"  "));f.close();print("SEA_CROSSED_GROUND checks=",checks," failures=",failures);quit(1 if failures else 0)
