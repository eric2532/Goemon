extends SceneTree
const INPUTS=["res://scripts/forest/forest_east_village_props.gd","res://scripts/forest/forest_original_maps.gd"]
var dependencies={}
var checked=[]
var inspected=0
func _initialize():run.call_deferred()
func inspect_folder(folder:String):
 for name in DirAccess.get_directories_at(folder):inspect_folder(folder+name+"/")
 for name in DirAccess.get_files_at(folder):
  if name.get_extension()!="res":continue
  var path=folder+name;var resource=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);var sources:Dictionary=resource.get_meta("source_inputs",{});var affected=false;inspected+=1
  for input:String in INPUTS:
   if sources.has(input):dependencies[input].append(path);affected=true
  if not affected:continue
  for input:String in sources:assert(FileAccess.get_sha256(input)==sources[input],"Changed-owner saved scenery dependency must be current: "+path+" -> "+input)
  checked.append(path)
func run():
 for input:String in INPUTS:dependencies[input]=[]
 inspect_folder("res://assets/maps/falan/east_region/")
 assert(dependencies[INPUTS[0]].size()==5,"All five village-helper stockades are covered")
 var hashes={}
 for input:String in INPUTS:hashes[input]=FileAccess.get_sha256(input)
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/East Gate Region/Alyut Stable/changed-input-dependencies.json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"checks":checked.size()+1,"failures":0,"inspected_saved_meshes":inspected,"changed_inputs":hashes,"dependencies":dependencies,"all_affected_full_source_inputs_current":true,"scope":"Actual saved East-region.res metadata for both modified production scripts; all inputs of every affected resource verified. Five stockade geometry/material comparisons and two ground.scn signature/geometry checks are separate evidence."},"  "));file.close()
 print("STABLE_CHANGED_DEPENDENCIES checks=",checked.size()+1," failures=0 inspected=",inspected);quit()
