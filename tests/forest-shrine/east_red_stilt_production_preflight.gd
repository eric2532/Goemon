extends SceneTree
## Build only the exact production floor owner; no game or uploaded-ground matching.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Red=preload("res://scripts/forest/forest_east_red_stilt_backgrounds.gd")
const Sources=preload("res://tests/forest-shrine/east_review_sources.gd")
var checks=0
var errors=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:errors+=1
 print("RED_PRODUCTION_", "PASS "if ok else"FAIL ",label)
func run():
 var paths=[get_script().resource_path,"scripts/forest/forest_east_red_stilt_backgrounds.gd","scripts/forest/forest_east_red_stilt_compound.gd","scripts/forest/forest_east_stilt_backgrounds.gd","scripts/forest/forest_original_maps.gd","scripts/forest/forest_original_map_solids.gd","scripts/forest/forest_original_map_art.gd","assets/maps/original_crossgate/east/catalog.json"]
 for name:String in DirAccess.get_files_at(Red.ROOT):
  if name.get_extension()in["json","png"]:paths.append(Red.ROOT+name)
 var before=Sources.snapshot(paths);var state=Maps.state(43500);var raw:PackedByteArray=state.raw.duplicate();var bits:PackedByteArray=state.bits.duplicate();var owner=Red.new(state)
 check(owner.backgrounds.size()==55 and owner.water.size()==96,"Exact55building/wing and96closedwater source tuples")
 check(owner.owns_roof(Vector2i(68,82),1233283)and not owner.owns_roof(Vector2i(50,176),1233283),"Only the requested original northern red roof is enrolled")
 for x in range(67,70):
  var cell=Vector2i(x,88);var index=cell.y*state.size.x+cell.x
  check(not owner.owns_background(cell,1186)and state.raw.decode_u16(20+index*2)==1186 and state.raw.decode_u16(20+(state.size.x*state.size.y+index)*2)==0 and bool(state.bits[index>>3]&(1<<(index&7))),"Original open doorway1186 is retained at"+str(cell))
 var holder=Node3D.new();owner.build(holder,state);var proof:Dictionary=holder.get_meta("minokia_red_compound",{})
 check(holder.get_child_count()==3 and proof.get("no_gpu_ground_readback",false),"Production prepares three floor meshes directly from retained CPU tile arrays")
 check(proof.get("original_bg_triangles",0)==110 and proof.get("original_water_triangles",0)==192,"Original55floor and96water triangle counts retained")
 check(Red.Cottages.mesh().get_meta("red_roof_wing",false),"Owned six roof headers have their adjoining3Droof cap")
 check(state.raw==raw and state.bits==bits,"Production floor setup leaves complete source bytes and walk mask unchanged")
 var changed=Sources.changed(before);check(changed.is_empty(),"Production sources remain frozen")
 var path="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/red-production-preflight.json";var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify({"checks":checks,"failures":errors,"metadata":proof,"source_hashes":before,"source_changed":changed,"scope":"Headless exact production BGowner construction only. No Game/camera/private triangle matching, actual controls or visual acceptance."},"  "));file.close();holder.free()
 print("EAST_RED_PRODUCTION_PREFLIGHT checks=",checks," failures=",errors);quit(1 if errors else 0)
