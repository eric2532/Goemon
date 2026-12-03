extends SceneTree
## Save the existing native Falan masters unchanged; no mesh construction in gameplay.
const Details=preload("res://scripts/forest/forest_falan_street_details.gd")
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const ROOT="res://assets/maps/falan/east_region/native_planters/"
const REPORT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/preparation.json"
const INPUTS=["res://tools/prepare_east_minokia_planters.gd","res://scripts/forest/forest_falan_street_details.gd","res://scripts/forest/forest_falan_building_shapes.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_falan_lamps.gd","res://scripts/forest/forest_wind_meadow_assets.gd","res://scripts/forest/wind_meadow_foliage.gdshader","res://assets/maps/falan/city_street_surfaces.gd","res://assets/maps/falan/city_street_surfaces.json","res://assets/maps/falan/city_planter_art.png","res://assets/maps/falan/city_planter_leaves.png","res://assets/models/environments/wind_meadow/leafy_shrub.glb"]
func _initialize():run.call_deferred()
func run():
 var state=Maps.state(43500);assert(not state.raw.is_empty(),"Prime original Minokia graphic bindings")
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
 var rows=[];var checks=0;var inputs={};var verifying="--check"in OS.get_cmdline_user_args()
 for path in INPUTS:inputs[path]=FileAccess.get_sha256(path)
 var provenance:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/city_street_surfaces.json"))
 for serial in [10427,10452,10453]:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var body=Details.prepare(serial);var leaves=Details.foliage(serial);var expected=ArrayMesh.new();var arrays=[]
  assert(g.rgba_sha256==provenance.graphics[str(serial)].rgba_sha256,"Falan master and Minokia placement use the same original bitmap")
  assert(Details.Data.PLANTERS[serial][1]==-Vector2(g.origin[0],g.origin[1])and Vector2(g.footprint[0],g.footprint[1])==Vector2.ONE,"Keep exact source anchor and footprint without refitting")
  for part:Mesh in [body,leaves]:
   for slot in part.get_surface_count():
    expected.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part.surface_get_arrays(slot));expected.surface_set_material(expected.get_surface_count()-1,part.surface_get_material(slot))
  for slot in expected.get_surface_count():arrays.append(expected.surface_get_arrays(slot))
  expected.set_meta("minokia_native_planter",serial);expected.set_meta("source_rgba_sha256",g.rgba_sha256);expected.set_meta("source_origin",g.origin);expected.set_meta("source_inputs",inputs);expected.set_meta("prepared_arrays",arrays);expected.set_meta("body_surface_count",body.get_surface_count())
  var path=ROOT+str(serial)+".res"
  if not verifying:assert(ResourceSaver.save(expected,path,ResourceSaver.FLAG_COMPRESS)==OK,"Save exact existing planter master")
  var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
  assert(saved!=null and saved.get_surface_count()==3 and saved.get_aabb().is_equal_approx(expected.get_aabb()),"Retain both original masonry surfaces and volumetric foliage")
  assert(saved.get_meta("source_inputs")==inputs and saved.get_meta("source_rgba_sha256")==g.rgba_sha256,"Prepared source metadata stays current")
  for slot in 3:assert(var_to_bytes(saved.surface_get_arrays(slot))==var_to_bytes(arrays[slot]),"Every original body/leaf array remains byte-identical")
  var triangles=0
  for a:Array in arrays:triangles+=(a[Mesh.ARRAY_INDEX].size()if a[Mesh.ARRAY_INDEX]is PackedInt32Array and not a[Mesh.ARRAY_INDEX].is_empty()else a[Mesh.ARRAY_VERTEX].size())/3
  rows.append({"serial":serial,"checks":7,"failures":0,"resource":path,"sha256":FileAccess.get_sha256(path),"bounds":var_to_str(saved.get_aabb()),"triangles":triangles,"surfaces":3,"source_origin":g.origin,"source_rgba_sha256":g.rgba_sha256});checks+=7
 var report={"checks":checks,"failures":0,"assets":rows,"source_hashes":inputs,"scope":"Exact reuse of three existing Falan planter/leaf masters, offline saved resources only; no source placement or gameplay change."}
 var file=FileAccess.open(REPORT,FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("MINOKIA_PLANTERS_PREPARED checks=",checks," failures=0 check_only=",verifying);quit()
