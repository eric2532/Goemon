extends SceneTree
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Blue=preload("res://scripts/forest/forest_east_blue_stilt_backgrounds.gd")
const Red=preload("res://scripts/forest/forest_east_red_stilt_backgrounds.gd")
const Gold=preload("res://scripts/forest/forest_east_stilt_backgrounds.gd")
const Sources=preload("res://tests/forest-shrine/east_review_sources.gd")
var checks=0
var errors=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:errors+=1
 print("BLUE_PRODUCTION_","PASS "if ok else"FAIL ",label)
func run():
 var paths=[get_script().resource_path,"scripts/forest/forest_east_blue_stilt_backgrounds.gd","scripts/forest/forest_east_blue_stilt_compound.gd","scripts/forest/forest_original_maps.gd","scripts/forest/forest_original_map_solids.gd","scripts/forest/forest_original_map_art.gd"]
 for name:String in DirAccess.get_files_at(Blue.ROOT):
  if name.get_extension()in["json","png"]:paths.append(Blue.ROOT+name)
 var before=Sources.snapshot(paths);var state=Maps.state(43500);var raw:PackedByteArray=state.raw.duplicate();var bits:PackedByteArray=state.bits.duplicate();var owner=Blue.new(state);var gold=Gold.new(state);var red=Red.new(state)
 check(owner.houses.size()==4 and owner.backgrounds.size()==166 and owner.water.size()==332,"Exactly four native roofs,166structural BG and332closed water BG tuples")
 var disjoint=true
 for cell:Vector2i in owner.backgrounds:disjoint=disjoint and not gold.backgrounds.has(cell)and not red.backgrounds.has(cell)and not gold.pool.tuples.has(cell)and not red.water.has(cell)
 for cell:Vector2i in owner.water:disjoint=disjoint and not gold.backgrounds.has(cell)and not red.backgrounds.has(cell)and not gold.pool.tuples.has(cell)and not red.water.has(cell)
 check(disjoint,"Blue background/water ownership is disjoint from accepted Gold and Red")
 check(owner.owns_roof(Vector2i(61,177),1233286)and not owner.owns_background(Vector2i(61,177),5000),"Southern original roof is available without enrolling its outer-region water")
 var holder=Node3D.new();owner.build(holder,state);var proof:Dictionary=holder.get_meta("minokia_blue_compounds",{})
 check(holder.get_child_count()==3 and proof.get("no_gpu_ground_readback",false),"Three floor meshes use only retained CPU tile arrays")
 check(proof.get("original_bg_triangles",0)==332 and proof.get("original_water_triangles",0)==664,"Exact original166structural and332water triangle pairs retained")
 check(proof.get("retained_native_water_exceptions",0)==2,"Two genuine southern-town BGwater exceptions remain original water")
 var mesh=Blue.Cottages.mesh();var original=Gold.Cottages.mesh(1233284);var exact=mesh.get_surface_count()==original.get_surface_count()
 for slot in mesh.get_surface_count():
  var a:Array=mesh.get_meta("east_cpu_arrays")[slot];var b:Array=original.get_meta("east_cpu_arrays")[slot]
  for channel in Mesh.ARRAY_MAX:
   if channel!=Mesh.ARRAY_TEX_UV:exact=exact and var_to_bytes(a[channel])==var_to_bytes(b[channel])
 check(exact,"Blue reuses every non-UV gold master geometry attribute exactly")
 check(mesh==Blue.Cottages.mesh()and mesh.get_meta("owner_y_conversions")==1,"Immutable blue mesh is cached with one Y conversion")
 check(state.raw==raw and state.bits==bits,"Complete raw source and walk mask are unchanged")
 var changed=Sources.changed(before);check(changed.is_empty(),"Sources remain frozen through owner preparation")
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/blue-production-preflight.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"metadata":proof,"source_hashes":before,"source_changed":changed,"scope":"Headless source/CPU owner preparation only; no Main hook or actual gameplay/visual acceptance."},"  "));file.close();holder.free();print("BLUE_PRODUCTION_PREFLIGHT checks=",checks," failures=",errors);quit(1 if errors else 0)
