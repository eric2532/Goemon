extends SceneTree
const INPUT="res://scripts/forest/forest_falan_tour.gd"
var inspected=0
var affected=[]
func _initialize():run.call_deferred()
func inspect_folder(folder:String):
 for name in DirAccess.get_directories_at(folder):inspect_folder(folder+name+"/")
 for name in DirAccess.get_files_at(folder):
  if name.get_extension()!="res":continue
  var path=folder+name;var resource=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE);var sources:Dictionary=resource.get_meta("source_inputs",{});inspected+=1
  if not sources.has(INPUT):continue
  for input:String in sources:assert(FileAccess.get_sha256(input)==sources[input],"NPC-size edit must not stale saved scenery: "+path+" -> "+input)
  affected.append(path)
func run():
 inspect_folder("res://assets/maps/falan/east_region/")
 var file=FileAccess.open("res://build/Other Files/Asset Toolkit/NPC World Size 2026-12-04/dependencies.json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"checks":inspected,"failures":0,"tour_sha256":FileAccess.get_sha256(INPUT),"affected_saved_meshes":affected,"scope":"Actual saved East-region.res inputs for the modified common NPC constructor. Ground signatures are verified separately; no blanket cache rehash or unnecessary rebuild."},"  "));file.close()
 print("NPC_SIZE_DEPENDENCIES checks=",inspected," failures=0 affected=",affected.size());quit()
