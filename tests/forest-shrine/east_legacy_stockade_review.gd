extends "res://tests/forest-shrine/east_legacy_arch_gate_review.gd"
const Stockades=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const Native=preload("res://scripts/forest/forest_original_map_art.gd")
const STOCK_IDS=[11143,11145,11146]
func family_root()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Shapes/Legacy Owners/"
func duplicate_gate_box(_node:MultiMeshInstance3D,_pose:Transform3D)->bool:return false
func expected_duplicate_gate_boxes()->int:return 0
func gate_model(serial:int,g:Dictionary)->Mesh:
 var original:Dictionary=Native.data().graphics[str(serial)]
 check(g.rgba_sha256==original.rgba_sha256 and Vector2(g.origin[0],g.origin[1])==Vector2(original.origin[0],original.origin[1])and Vector2(g.footprint[0],g.footprint[1])==Vector2(original.footprint[0],original.footprint[1]),"Village/source stockade native identity and numeric frame "+str(serial))
 return Stockades.mesh(original,serial)
func preferred_gate_views()->Array:return [Vector2i(59,62),Vector2i(62,56)]if review_area=="il_village"else[Vector2i(66,43),Vector2i(60,43)]
func original_road_pair()->Array:
 for view:Dictionary in gate_views:
  var start=Vector2i(view.cell[0],view.cell[1]);var a=village_cell(start)
  for delta:Vector2i in[Vector2i(0,2),Vector2i(0,-2),Vector2i(2,0),Vector2i(-2,0),Vector2i(0,1),Vector2i(1,0),Vector2i(0,-1),Vector2i(-1,0)]:
   var end=start+delta;var b=village_cell(end);var clear=true
   for i in 25:clear=clear and road_clear_point(a.lerp(b,float(i)/24.))
   if clear:return[start,end]
 return []
func target_bounds()->AABB:
 var expected={};var counts={};var focus_cell=Vector2i(59,58)if review_area=="il_village"else Vector2i(64,43)
 var focus=village_cell(focus_cell);var result:AABB;var first=true
 for row:Array in Props.data().areas[review_area]:
  var serial=int(row[2])
  if serial in STOCK_IDS:expected[Vector2i(row[0],row[1])]=serial
 var found={}
 for node:MultiMeshInstance3D in game.world.map_features.find_children("NativeEastVillageProp_*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial not in STOCK_IDS:continue
  var g:Dictionary=Props.data().graphics[str(serial)];var model=gate_model(serial,g)
  check(node.multimesh.mesh==expected_gate_model(serial,g),"Actual stockade batch uses expected reference or saved model "+str(serial))
  for i in node.multimesh.instance_count:
   var pose=node.global_transform*node.multimesh.get_instance_transform(i);var matching=[]
   for cell:Vector2i in expected:
    if expected[cell]!=serial:continue
    var at=game.model.world_point(village_cell(cell))
    if pose.origin.distance_to(at)<.002:matching.append(cell)
   check(matching.size()==1,"Every stockade keeps an exact original source anchor and height")
   if matching.size()!=1:continue
   var cell:Vector2i=matching[0];check(not found.has(cell),"Stockade source tuple appears once");found[cell]=serial;counts[serial]=counts.get(serial,0)+1
   if village_cell(cell).distance_to(focus)>7.:continue
   var bounds=pose*(Props.mesh(serial).get_aabb().merge(model.get_aabb()));result=bounds if first else result.merge(bounds);first=false
 check(found==expected and found.size()==(24 if review_area=="il_village"else 22),"All46native stockades remain active at their original tuples")
 check(not first,"Source stockade review cluster has measured bounds")
 print("LEGACY_STOCKADE_COUNTS area=",review_area," count=",found.size()," graphics=",counts)
 return result
func extra_gate_source_paths()->Array:
 var paths=["tests/forest-shrine/east_legacy_arch_gate_review.gd","scripts/forest/forest_east_ghana_stockade.gd","scripts/forest/forest_east_ghana_stockade_parts.gd",Stockades.ROOT+"data.json",Stockades.ROOT+"shapes.json"]
 for serial in STOCK_IDS:paths.append(Stockades.ROOT+str(serial)+".res")
 return paths
func review_village(area:String,source:int):
 await super.review_village(area,source)
 if not after()or area!="alyut":return
 var protected=protected_state();var bounds=target_bounds();var flank=await choose_view(Vector2i(66,49),true,bounds)
 check(not flank.is_empty(),"Additional reachable stockade flank is available beyond the stable roof")
 if flank.is_empty():return
 await capture_gate("2400-flank",flank)
 check(protected_state()==protected,"Additional flank leaves all gameplay/physics/source owners unchanged")
 var record:Dictionary=records[-1];record.additional_flank=flank;record.captures.append(captures[-1])
 var file=FileAccess.open(output()+str(source)+".json",FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close()
