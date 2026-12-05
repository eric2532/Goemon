extends "res://tests/forest-shrine/east_regional_arch_gates_review.gd"
const GroundCache=preload("res://scripts/forest/forest_east_ground_cache.gd")
func review_path()->String:return ARCH_REGION+"Cached Continental/"
func family_source_paths()->Array:
 return super.family_source_paths()+["tests/forest-shrine/east_regional_arch_gates_review.gd","scripts/forest/forest_east_ground_cache.gd",GroundCache.ROOT+"33000.json",GroundCache.ROOT+"33000.scn",GroundCache.ROOT+"43000.json",GroundCache.ROOT+"43000.scn"]
func load_entry(source:int,entry:Vector2i)->bool:
 var started=Time.get_ticks_usec();var loaded=await super.load_entry(source,entry)
 if not loaded:return false
 var record:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(GroundCache.ROOT+str(source)+".json"));var caches=game.world.map_features.find_children("RecoveredEastGroundCache","Node3D",true,false)
 check(record.inputs==GroundCache.signature(),"Current continental ground input signature "+str(source))
 check(caches.size()==1 and caches[0].get_child_count()==int(record.batches),"Actual map loads its prepared ground chunks "+str(source))
 if not caches.is_empty():check(int(caches[0].get_meta("source_floor_placements",0))==int(record.floor_placements),"Actual cached floor placement count "+str(source))
 var elapsed=(Time.get_ticks_usec()-started)/1000.;root.title="Cross Gate · Continental cache review";root.show();root.grab_focus()
 print("CACHED_CONTINENT_LOADED source=",source," pid=",OS.get_process_id()," chunks=",record.batches," load_ms=",elapsed," focused=",DisplayServer.window_is_focused())
 if "--wait-for-focus"in OS.get_cmdline_user_args():
  print("CACHED_CONTINENT_WAIT_FOR_FOCUS pid=",OS.get_process_id()," title=",root.title)
  var deadline=Time.get_ticks_msec()+45000
  while not DisplayServer.window_is_focused()and Time.get_ticks_msec()<deadline:await process_frame
 observations.append({"cached_continent_source":source,"prepared_ground_instances":caches.size(),"batches":record.batches,"floor_placements":record.floor_placements,"source_load_to_ready_ms":elapsed,"focused_after_wait":DisplayServer.window_is_focused(),"scope":"Actual prepared-ground loading and geometry/gameplay preservation; this is not a controlled loading speedup or foreground FPS sample."})
 return true
