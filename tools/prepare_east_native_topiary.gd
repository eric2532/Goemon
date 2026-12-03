extends SceneTree
## Native ivy-covered brick column; shared mouldings and complete volumetric shrub leaves.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Meadow=preload("res://scripts/forest/forest_wind_meadow_assets.gd")
const Profiles=preload("res://scripts/forest/forest_east_fallback_families.gd")
const Source=preload("res://scripts/forest/forest_coastal_mesh.gd")
const Fort=preload("res://scripts/forest/forest_stone_fort.gd")
const ROOT="res://assets/maps/falan/east_region/native_topiary/"
const BASE="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Native Tiered Topiary/"
const INPUTS=["res://tools/prepare_east_native_topiary.gd","res://tools/prepare_east_native_topiary.py",ROOT+"data.json",ROOT+"10464-native.png","res://scripts/forest/forest_wind_meadow_assets.gd","res://scripts/forest/wind_meadow_foliage.gdshader","res://scripts/forest/forest_east_fallback_families.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_stone_fort.gd","res://assets/materials/forest_stone.gdshader","res://assets/models/environments/wind_meadow/leafy_shrub.glb"]
const Q=Vector3(.707106781,0,.707106781)
const D=Vector3(-.707106781,0,.707106781)
func _initialize():run.call_deferred()
func floor_point(pixel:Vector2,origin:Array)->Vector3:
 var u=pixel.x+float(origin[0]);var v=pixel.y+float(origin[1]);return Vector3((u/(32./3.)-v/8.)*.5,0,(u/(32./3.)+v/8.)*.5)
func projected(p:Vector3,origin:Array)->Vector2:return Vector2((p.x+p.z)*(32./3.)-float(origin[0]),(p.z-p.x)*8.-p.y/.045-float(origin[1]))
func crown(spec:Dictionary,row:Dictionary,foot:Vector3)->Dictionary:
 var part:Dictionary=Meadow.source("leafy_shrub")[0];var arrays:Array=part.mesh.surface_get_arrays(0).duplicate(true);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR];var mean=Vector3.ZERO
 assert(points.size()==3840 and points.size()%4==0,"Reuse every existing shrub leaf")
 if row.soft_column:
  for start in range(0,points.size(),4):
   var center=(points[start]+points[start+1]+points[start+2]+points[start+3])*.25;var normalized=(center-part.mesh.get_aabb().get_center())/(part.mesh.get_aabb().size*.5);var soft=Vector3(signf(normalized.x)*pow(absf(normalized.x),.55),signf(normalized.y)*pow(absf(normalized.y),.55),signf(normalized.z)*pow(absf(normalized.z),.55))*(part.mesh.get_aabb().size*.5)
   for j in 4:points[start+j]=soft+(points[start+j]-center)*1.80
 var cloud=AABB(points[0],Vector3.ZERO)
 for p in points:cloud=cloud.expand(p)
 for i in points.size():points[i]-=cloud.get_center()
 var rect=Rect2(row.rect[0],row.rect[1],row.rect[2]-row.rect[0],row.rect[3]-row.rect[1]);var sx=rect.size.x/((32./3.)*sqrt(2.)*cloud.size.x);var sz=sx*float(row.depth_to_width)*cloud.size.x/cloud.size.z
 var lo=0.;var hi=10.;var low_v=0.;var high_v=0.
 for iteration in 45:
  var sy=(lo+hi)*.5;low_v=INF;high_v=-INF
  for p:Vector3 in points:
   var v=sqrt(2.)*8.*p.z*sz-p.y*sy/.045;low_v=minf(low_v,v);high_v=maxf(high_v,v)
  if high_v-low_v>rect.size.y:hi=sy
  else:lo=sy
 var sy=(lo+hi)*.5;assert(sy>.01,"Unseen crown depth leaves room for genuine vertical foliage")
 var center=foot+Q*((rect.get_center().x+float(spec.origin[0]))/((32./3.)*sqrt(2.))-foot.dot(Q))
 center.y=.045*(8.*(center.z-center.x)+(low_v+high_v)*.5-(rect.get_center().y+float(spec.origin[1])))
 var basis=Basis(Q*sx,Vector3.UP*sy,D*sz);var normal_basis=basis.inverse().transposed();var image_bounds=Rect2();var first=true
 for i in points.size():
  points[i]=basis*points[i]+center;normals[i]=(normal_basis*normals[i]).normalized();var pixel=projected(points[i],spec.origin)
  image_bounds=Rect2(pixel,Vector2.ZERO)if first else image_bounds.expand(pixel);first=false
 for c:Color in colors:mean+=Vector3(c.r,c.g,c.b)
 mean/=colors.size();arrays[Mesh.ARRAY_VERTEX]=points;arrays[Mesh.ARRAY_NORMAL]=normals
 var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);var material=ShaderMaterial.new();material.shader=Meadow.WIND;material.set_shader_parameter("tree",true);material.set_shader_parameter("strength",0.);var native:Array=spec.native_leaf_mean_linear;material.set_shader_parameter("foliage_tint",Vector3(native[0],native[1],native[2])/mean);mesh.surface_set_material(0,material)
 assert(image_bounds.position.distance_to(rect.position)<.002 and image_bounds.size.distance_to(rect.size)<.002,"Keep measured native crown silhouette span")
 assert(mesh.get_aabb().size.x>.5 and mesh.get_aabb().size.z>.5,"Never flatten the crown for source projection")
 return {"mesh":mesh,"center":center,"projection":var_to_str(image_bounds),"native_rect":row.rect,"leaf_quads":960,"bounds":var_to_str(mesh.get_aabb()),"scale":var_to_str(Vector3(sx,sy,sz))}
func masonry(spec:Dictionary,foot:Vector3,height:float)->Mesh:
 var texture:Texture2D=load(ROOT+"10464-native.png");var brick=Source.new([],texture,.045);brick.tiles={"stone":Vector2.ZERO,"cap":Vector2.ZERO};var rim=Source.new([],texture,.045);rim.tiles=brick.tiles
 var native=Source.new([Rect2(0,0,spec.size[0],spec.size[1]),-Vector2(spec.origin[0],spec.origin[1]),Vector2.ONE,0],texture,.045);var hidden=Source.new([Rect2(0,0,spec.size[0],spec.size[1]),-Vector2(spec.origin[0],spec.origin[1]),Vector2.ONE,0],texture,.045)
 Profiles.profile(brick,native,[Vector3(.42,0,.42),Vector3(.42,.44,.42)],foot,.025)
 Profiles.profile(brick,hidden,[Vector3(.28,.44,.28),Vector3(.28,height,.28)],foot,.025)
 Profiles.profile(rim,hidden,[Vector3(.43,.44,.43),Vector3(.52,.48,.52),Vector3(.52,.53,.52),Vector3(.43,.58,.43)],foot,.025)
 var result=ArrayMesh.new();var rows=[brick.finish(),rim.finish(),native.finish()];var b:Array=spec.native_brick_rgb;var c:Array=spec.native_rim_rgb;var mats=[Fort.material(Color(b[0],b[1],b[2]),true),Fort.material(Color(c[0],c[1],c[2]),false),rows[2].surface_get_material(0)]
 for slot in rows.size():result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rows[slot].surface_get_arrays(0));result.surface_set_material(slot,mats[slot])
 result.set_meta("source_masonry_base",true);return result
func run():
 Maps.state(33500);var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json")).graphics["10464"];var native:Dictionary=Maps.Art.data().graphics["10464"];assert(spec.rgba_sha256==native.rgba_sha256 and spec.origin==native.origin)
 var foot=floor_point(Vector2(spec.foot_pixel[0],spec.foot_pixel[1]),spec.origin);var crown_rows=[]
 for row:Dictionary in spec.crowns:crown_rows.append(crown(spec,row,foot))
 assert(crown_rows[1].mesh.get_aabb().end.y-crown_rows[0].mesh.get_aabb().position.y>.2,"Leafy stem overlaps the umbrella in depth; image strips must not create a bare join")
 var body=masonry(spec,foot,crown_rows[0].center.y);var expected=ArrayMesh.new();var parts=[body,crown_rows[0].mesh,crown_rows[1].mesh];var source_inputs={};var arrays=[]
 for path in INPUTS:source_inputs[path]=FileAccess.get_sha256(path)
 for part:Mesh in parts:
  for slot in part.get_surface_count():expected.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part.surface_get_arrays(slot));expected.surface_set_material(expected.get_surface_count()-1,part.surface_get_material(slot))
 for slot in expected.get_surface_count():arrays.append(expected.surface_get_arrays(slot))
 expected.set_meta("native_topiary",10464);expected.set_meta("source_origin",spec.origin);expected.set_meta("source_rgba_sha256",spec.rgba_sha256);expected.set_meta("source_inputs",source_inputs);expected.set_meta("prepared_arrays",arrays);expected.set_meta("source_leaf_quads",1920);expected.set_meta("source_foot",foot)
 expected.set_meta("source_masonry_base",true);expected.set_meta("invented_wood_roots",false)
 var verifying="--check"in OS.get_cmdline_user_args();var path=ROOT+"10464.res"
 if not verifying:assert(ResourceSaver.save(expected,path,ResourceSaver.FLAG_COMPRESS)==OK)
 var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);assert(saved.get_meta("source_inputs")==source_inputs and saved.get_aabb().is_equal_approx(expected.get_aabb())and saved.get_surface_count()==5 and saved.get_meta("source_masonry_base",false)and not saved.get_meta("invented_wood_roots",true))
 var triangles=0
 for slot in saved.get_surface_count():
  assert(var_to_bytes(saved.surface_get_arrays(slot))==var_to_bytes(arrays[slot]),"Prepared ivy and separate masonry reproduce exactly")
  var a:Array=arrays[slot];triangles+=(a[Mesh.ARRAY_INDEX].size()if a[Mesh.ARRAY_INDEX]is PackedInt32Array and not a[Mesh.ARRAY_INDEX].is_empty()else a[Mesh.ARRAY_VERTEX].size())/3
 var crowns=[]
 for row:Dictionary in crown_rows:var recorded=row.duplicate();recorded.erase("mesh");recorded.center=var_to_str(recorded.center);crowns.append(recorded)
 var report={"checks":14,"failures":0,"check_only":verifying,"surfaces":saved.get_surface_count(),"triangles":triangles,"leaf_quads":1920,"crowns":crowns,"source_foot":var_to_str(foot),"source_masonry_base":true,"invented_wood_roots":false,"bounds":var_to_str(saved.get_aabb()),"source_hashes":source_inputs,"resource_sha256":FileAccess.get_sha256(path),"scope":"Native ivy-covered masonry plinth/column, pale rim and two complete shrub leaf clouds. Reuse closed moulding profiles and original base paint. Measured source crown spans, inferred unseen depth/base registration; no original pixel/placement edit. Incorrect wood interpretation rejected; actual views required."}
 var file=FileAccess.open(BASE+("preparation-check.json"if verifying else"preparation.json"),FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("NATIVE_TOPIARY_PREPARED checks=14 failures=0 check_only=",verifying);quit()
