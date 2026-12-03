extends SceneTree
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Owner=preload("res://scripts/forest/forest_east_green_tower_backgrounds.gd")
const Sources=preload("res://tests/forest-shrine/east_review_sources.gd")
var checks=0
var errors=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:errors+=1
 print("GREEN_TOWER_", "PASS "if ok else"FAIL ",label)
func run():
 var state=Maps.state(43500);var raw:PackedByteArray=state.raw.duplicate();var bits:PackedByteArray=state.bits.duplicate();var owner=Owner.new(state);var mesh=Owner.Cottages.mesh();var old=Owner.Cottages.Red.mesh();var data=Owner.Cottages.data()
 check(owner.houses.size()==3 and owner.backgrounds.size()==data.changed_tuple_count and owner.water.size()==313,"Three matching northern source compounds and313closed source water cells")
 check(not owner.owns_roof(Vector2i(58,191),1233287),"Different southern one-lobe source remains unchanged")
 check(mesh.get_meta("closed_tower_modules",0)==5 and mesh.get_meta("owner_y_conversions",0)==1,"Two closed roof lobes, green turret wall/roof and hidden support use one height conversion")
 var same=true;var at:Vector3=mesh.get_meta("source_projection_shift");var retained:Array=mesh.get_meta("east_cpu_arrays");var original:Array=old.get_meta("east_cpu_arrays")
 for slot in int(mesh.get_meta("shared_main_surfaces")):
  var before:Array=original[slot].duplicate(true);var vertices:PackedVector3Array=before[Mesh.ARRAY_VERTEX]
  for i in vertices.size():vertices[i]+=at
  before[Mesh.ARRAY_VERTEX]=vertices
  if slot in [0,2]:
   var faces={}
   for first in range(0,vertices.size(),3):faces[var_to_str([vertices[first],vertices[first+1],vertices[first+2]])]=true
   var actual:PackedVector3Array=retained[slot][Mesh.ARRAY_VERTEX]
   for first in range(0,actual.size(),3):same=same and faces.has(var_to_str([actual[first],actual[first+1],actual[first+2]]))
   continue
  for attribute in Mesh.ARRAY_MAX:
   if attribute==Mesh.ARRAY_TEX_UV:continue
   if slot==1 and attribute==Mesh.ARRAY_VERTEX:
    for i in vertices.size():
     if before[Mesh.ARRAY_TEX_UV2][i]!=Owner.Cottages.East.Surfaces.TILES.tree_window:same=same and vertices[i]==retained[slot][Mesh.ARRAY_VERTEX][i]
   else:same=same and var_to_bytes(before[attribute])==var_to_bytes(retained[slot][attribute])
 check(same,"Main solids/stairs/supports/helmet stay exact; native paint retains complete original triangles and only inferred back windows change aspect")
 var seams=0
 for slot in [1,3]:
  var a:Array=retained[slot];var seen={};var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var tiles:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
  for first in range(0,p.size(),3):
   if tiles[first]==Owner.Cottages.East.Surfaces.TILES.tree_window or absf(p[first].y-p[first+1].y)<.00001 and absf(p[first].y-p[first+2].y)<.00001:continue
   for i in range(first,first+3):
    var key=var_to_str(p[i].snapped(Vector3.ONE*.0001));var phase=Vector2(fposmod(uv[i].x,1.),fposmod(uv[i].y,1.))
    if seen.has(key):
     var difference:Vector2=(phase-seen[key]).abs();seams+=int(minf(difference.x,1.-difference.x)>.001 or minf(difference.y,1.-difference.y)>.001)
    else:seen[key]=phase
 check(seams==0,"Rounded wall/roof UVs remain continuous at shared ring vertices including the wrap seam")
 var windows=0;var matching_aspect=true;var wall:Array=retained[1]
 for first in range(0,wall[Mesh.ARRAY_VERTEX].size(),6):
  if wall[Mesh.ARRAY_TEX_UV2][first]!=Owner.Cottages.East.Surfaces.TILES.tree_window:continue
  windows+=1;var p:PackedVector3Array=wall[Mesh.ARRAY_VERTEX];var width=p[first].distance_to(p[first+5]);var height=p[first].distance_to(p[first+1]);matching_aspect=matching_aspect and absf(width/height-60./70.)<.05
 check(windows==3 and matching_aspect,"Three inferred rear windows keep the complete native60x70detail aspect instead of a stretched cropped placeholder")
 var module_surface=int(mesh.get_meta("shared_main_surfaces"));var full_wrap=true
 for spec:Dictionary in data.modules:
  var surfaces=1 if spec.get("tiled_front",false)else 2;var a:Array=retained[module_surface+surfaces-1];var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var low=INF;var high=-INF
  for first in range(0,p.size(),3):
   if absf(p[first].y-p[first+1].y)<.00001 and absf(p[first].y-p[first+2].y)<.00001:continue
   for i in range(first,first+3):low=minf(low,uv[i].x);high=maxf(high,uv[i].x)
  var pitch=4.78 if spec.material=="leaf_roof_red"else 2.6 if spec.material=="leaf_roof_green"else 1.5;var repeats=maxi(1,roundi(PI*float(spec.diameter)/(Owner.Cottages.East.Fit.HORIZONTAL*sqrt(2.))/pitch))
  full_wrap=full_wrap and high-low>=float(repeats)*.9;module_surface+=surfaces
 check(full_wrap,"Every raised lobe/turret/support UV wraps its complete circumference around the actual raised module center")
 check(absf(mesh.get_meta("original_stair_door_floor",0.)-75.*.045)<.00001 and mesh.get_meta("original_stair_door_width",0.)<2.,"Separate door frame/panel meets the existing loft stair without adding an entrance or changing its source footprint")
 check(mesh.get_aabb().position.y>-.4 and mesh.get_aabb().end.y<18. and mesh.get_aabb().size.x<40. and mesh.get_aabb().size.z<40.,"Source-specific modules stay at cottage scale")
 var old_script=GDScript.new();old_script.source_code=FileAccess.get_file_as_string("res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Green Tower/blue-owner-before-floor-helper.gd")
 check(old_script.reload()==OK,"Archived blue owner compiles for exact preservation comparison")
 var before=Node3D.new();var after=Node3D.new();var prior=old_script.new(state);prior.build(before,state);Owner.Base.new(state).build(after,state);var equal_=before.get_child_count()==after.get_child_count()
 for i in mini(before.get_child_count(),after.get_child_count()):
  var a:MeshInstance3D=before.get_child(i);var b:MeshInstance3D=after.get_child(i);equal_=equal_ and a.name==b.name and a.transform==b.transform and a.mesh.get_surface_count()==b.mesh.get_surface_count()
  for slot in mini(a.mesh.get_surface_count(),b.mesh.get_surface_count()):equal_=equal_ and var_to_bytes(a.mesh.surface_get_arrays(slot))==var_to_bytes(b.mesh.surface_get_arrays(slot))and a.material_override==b.material_override
 check(equal_,"Shared floor helper retains every accepted blue floor/water vertex, normal, UV, material, name and transform exactly")
 var holder=Node3D.new();owner.build(holder,state);var proof:Dictionary=holder.get_meta("minokia_green_tower_compounds",{})
 check(holder.get_child_count()==3 and proof.get("no_gpu_ground_readback",false)and proof.get("native_water_cells",0)==313,"Production floor owner uses original retained CPU arrays")
 check(proof.get("original_bg_triangles",0)==owner.backgrounds.size()*2 and proof.get("original_water_triangles",0)==626,"Original BG and water triangle counts remain exact")
 check(state.raw==raw and state.bits==bits,"Complete original raw source and walk mask remain unchanged")
 var triangles=0
 for a:Array in retained:triangles+=a[Mesh.ARRAY_VERTEX].size()/3
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Green Tower/preflight.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"mesh_bounds":var_to_str(mesh.get_aabb()),"triangles":triangles,"surfaces":mesh.get_surface_count(),"metadata":proof,"scope":"CPU geometry/source/shared blue helper preservation only. No camera, rendered placement, normal door crossing or visual acceptance."},"  "));file.close();before.free();after.free();holder.free();print("GREEN_TOWER_PREFLIGHT checks=",checks," failures=",errors);quit(1 if errors else 0)
