extends SceneTree
## Reuse the frozen route ledger; count only these existing native prop IDs.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const IDS=[10427,10452,10453]
const LEDGER="res://build/Other Files/Asset Toolkit/East Gate Region/region-checklist.json"
const OUT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/region-placement-census.json"
func _initialize():run.call_deferred()
func run():
 var ledger:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(LEDGER));var maps=[];var owners={};var scanned=0;var total=0
 for map:Dictionary in ledger.maps:
  var observed:Dictionary=map.get("observed",{});var owner=str(observed.get("owner","unavailable"));owners[owner]=int(owners.get(owner,0))+1
  if owner!="original_maps":continue
  var runtime=int(observed.runtime);var row=Maps.state(runtime);var n=int(row.size.x*row.size.y);var placements=[];var counts={}
  for i in n:
   var serial=int(row.raw.decode_u16(20+(n+i)*2))
   if serial not in IDS:continue
   placements.append({"cell":[i%row.size.x,i/row.size.x],"serial":serial});counts[str(serial)]=int(counts.get(str(serial),0))+1
  scanned+=1
  if not placements.is_empty():maps.append({"source":int(map.id),"runtime":runtime,"title":map.title,"placements":placements,"counts":counts});total+=placements.size()
  if scanned%100==0:print("PLANTER_CENSUS scanned=",scanned," matched_maps=",maps.size())
 var result={"ledger_sha256":FileAccess.get_sha256(LEDGER),"ledger_fixed_maps":ledger.maps.size(),"owners":owners,"original_map_contexts_scanned":scanned,"matched_maps":maps.size(),"placements":total,"maps":maps,"scope":"Exact three native low-planter IDs in the frozen fixed-map route ledger. Existing other owners and generated families are separate, not excluded from the regional goal. No geometry activation or route discovery."}
 var file=FileAccess.open(OUT,FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close();print("PLANTER_CENSUS_DONE maps=",maps.size()," placements=",total);quit()
