extends SceneTree
## Reuse closed masonry profiles; keep original10463paint on its observed faces.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Profiles=preload("res://scripts/forest/forest_east_fallback_families.gd")
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const Fort=preload("res://scripts/forest/forest_stone_fort.gd")
const ROOT="res://assets/maps/falan/east_region/native_brick_piers/"
const BASE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Brick Piers/"
const INPUTS=["res://tools/prepare_east_native_brick_piers.gd","res://tools/prepare_east_native_brick_piers.py",ROOT+"data.json",ROOT+"10463-native.png","res://scripts/forest/forest_east_fallback_families.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_stone_fort.gd","res://assets/materials/forest_stone.gdshader","res://assets/textures/edo/rock.png"]
func _initialize():run.call_deferred()
func project(p:Vector3,spec:Dictionary)->Vector2:return Vector2((p.x+p.z)*32./3.-float(spec.origin[0]),(p.z-p.x)*8.-p.y/.045-float(spec.origin[1]))
func run():
 Maps.state(33500);var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json")).graphics["10463"];var g:Dictionary=Maps.Art.data().graphics["10463"];assert(g.origin==spec.origin and g.rgba_sha256==spec.rgba_sha256 and g.footprint==spec.footprint,"Original pier identity/footprint")
 var texture:Texture2D=load(ROOT+"10463-native.png");var body=Source.new([],texture,.045);body.tiles={"stone":Vector2.ZERO,"cap":Vector2.ZERO};var paint=Source.new([Rect2(0,0,40,119),Vector2(20,101),Vector2.ONE,0],texture,.045)
 var r=float(spec.cap_half_width);var shaft=float(spec.shaft_half_width);var height=float(spec.height)
 var rings=[Vector3(r,0,r),Vector3(r,.15,r),Vector3(.86,.24,.86),Vector3(shaft,.36,shaft),Vector3(shaft,3.53,shaft),Vector3(r,3.56,r),Vector3(r,height-.06,r)]
 Profiles.profile(body,paint,rings,Vector3.ZERO,0.)
 # The observed pale top is a genuine horizontal square, with its own exact source UVs.
 var cap=Source.new([],texture,.045);cap.tiles=body.tiles;Profiles.profile(cap,paint,[Vector3(r,height-.06,r),Vector3(r,height-.003,r)])
 paint.quad(Vector3(-r,height,-r),Vector3(r,height,-r),Vector3(r,height,r),Vector3(-r,height,r))
 var expected=ArrayMesh.new();var parts=[body.finish(),cap.finish(),paint.finish()];var c:Array=spec.native_brick_rgb;var p:Array=spec.native_pale_rgb;var materials=[Fort.material(Color(c[0],c[1],c[2]),true),Fort.material(Color(p[0],p[1],p[2]),false),parts[2].surface_get_material(0)]
 materials[0]=materials[0].duplicate();materials[0].set_shader_parameter("masonry_tile",Vector2(.42,.135))
 for slot in parts.size():expected.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts[slot].surface_get_arrays(0));expected.surface_set_material(slot,materials[slot])
 var corners=[Vector3(r,height,-r),Vector3(-r,height,-r),Vector3(-r,height,r),Vector3(r,height,r)];var corner_error=0.
 for i in corners.size():corner_error=maxf(corner_error,project(corners[i],spec).distance_to(Vector2(spec.cap_corners[i][0],spec.cap_corners[i][1])))
 assert(corner_error<.001,"Native cap diamond fixes scale and height without flattening depth")
 assert(parts[0].get_aabb().is_equal_approx(AABB(Vector3(-r,0,-r),Vector3(r*2,height-.06,r*2)))and expected.get_aabb().size.y<=height+.0001,"Source-sized separate cap/shaft/foot with3mmpaint clearance")
 var triangles=0
 for physical in [0,1]:
  var a:Array=expected.surface_get_arrays(physical);var edge_counts={}
  for i in range(0,a[Mesh.ARRAY_VERTEX].size(),3):
   var ids=[]
   for j in 3:var point:Vector3=a[Mesh.ARRAY_VERTEX][i+j];assert(point.is_finite());ids.append("%.5f,%.5f,%.5f"%[point.x,point.y,point.z])
   if ids[0]==ids[1]or ids[1]==ids[2]or ids[0]==ids[2]:continue
   for j in 3:
    var edge=[ids[j],ids[(j+1)%3]];edge.sort();var key="|".join(edge)
    if edge[0]!=edge[1]:edge_counts[key]=int(edge_counts.get(key,0))+1
  assert(edge_counts.values().all(func(n):return n==2),"Physical brick body and stone cap have no open backs/bottoms")
 var inputs={};var arrays=[]
 for path in INPUTS:inputs[path]=FileAccess.get_sha256(path)
 for slot in expected.get_surface_count():arrays.append(expected.surface_get_arrays(slot))
 expected.set_meta("native_brick_pier",10463);expected.set_meta("source_origin",spec.origin);expected.set_meta("source_rgba_sha256",spec.rgba_sha256);expected.set_meta("source_inputs",inputs);expected.set_meta("prepared_arrays",arrays)
 var path=ROOT+"10463.res";var verifying="--check"in OS.get_cmdline_user_args()
 if not verifying:assert(ResourceSaver.save(expected,path,ResourceSaver.FLAG_COMPRESS)==OK)
 var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);assert(saved.get_aabb().is_equal_approx(expected.get_aabb())and saved.get_meta("source_inputs")==inputs and saved.get_surface_count()==3)
 for slot in 3:
  assert(var_to_bytes(saved.surface_get_arrays(slot))==var_to_bytes(arrays[slot]),"Saved source geometry arrays reproduce exactly")
  var raw:Array=arrays[slot];triangles+=(raw[Mesh.ARRAY_INDEX].size()if raw[Mesh.ARRAY_INDEX]is PackedInt32Array and not raw[Mesh.ARRAY_INDEX].is_empty()else raw[Mesh.ARRAY_VERTEX].size())/3
 var file=FileAccess.open(BASE+("preparation-check.json"if verifying else"preparation.json"),FileAccess.WRITE);file.store_string(JSON.stringify({"checks":11,"failures":0,"check_only":verifying,"surfaces":3,"triangles":triangles,"bounds":var_to_str(saved.get_aabb()),"cap_corner_error_pixels":corner_error,"physical_open_edges":0,"separate_stone_cap":true,"source_hashes":inputs,"resource_sha256":FileAccess.get_sha256(path),"scope":"Native square cap/shaft/base using existing closed profile builder. Separate solid stone cap; original observed face/top paint exact. Hidden rear palette/cap thickness inferred. Actual default map views and crossings required."},"  "));file.close();print("NATIVE_BRICK_PIERS_PREPARED checks=11 failures=0 check_only=",verifying);quit()
