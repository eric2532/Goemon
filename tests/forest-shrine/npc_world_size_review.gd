extends "res://tests/forest-shrine/east_alyut_stable_review.gd"
func family_root()->String:return "res://build/Other Files/Asset Toolkit/NPC World Size 2026-12-04/"
func expected_gate_model(serial:int,g:Dictionary)->Mesh:return gate_model(serial,g)
func extra_gate_source_paths()->Array:
 return super.extra_gate_source_paths()+["scripts/forest/forest_falan_tour.gd","scripts/forest/forest_explorer_npcs.gd"]
func npc_visuals()->Array:
 var result=[]
 for group:Node3D in game.world.map_features.find_children("OriginalFalanNPCs","Node3D",true,false):
  for sprite:Sprite3D in group.get_children():
   var record:Dictionary=sprite.get_meta("npc_record",{});var scenery=bool(record.get("scenery",false))
   check(is_equal_approx(sprite.pixel_size,.043 if not after()or scenery else .0344),"Shared NPC world size respects character/scenery ownership")
   var texture=sprite.texture;var at=sprite.global_position
   var lift=(at.y-game.model.world_height(at.x,at.z))/sprite.global_basis.get_scale().y
   result.append({"name":sprite.get_meta("npc_name",""),"record":var_to_str(record),"transform":var_to_str(sprite.global_transform),"pixel_size":sprite.pixel_size,"offset":[sprite.offset.x,sprite.offset.y],"ground_lift":lift,"scenery":scenery,"texture":var_to_str(texture.region)if texture is AtlasTexture else str(texture.resource_path)if texture!=null else""})
 return result
func review_village(area:String,source:int):
 if area!="alyut":return
 await super.review_village(area,source)
 var visuals=npc_visuals();check(visuals.any(func(v):return not v.scenery),"Actual map contains character NPCs for rendered size review")
 if after():
  var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(family_root()+"Before/2400.json"));var old:Array=prior.npc_visuals
  check(old.size()==visuals.size(),"Every original NPC/scenery placement remains present")
  for i in mini(old.size(),visuals.size()):
   var a:Dictionary=old[i];var b:Dictionary=visuals[i]
   check(a.name==b.name and a.record==b.record and a.transform==b.transform and a.texture==b.texture,"NPC identity, original art and interaction anchor remain exact")
   if b.scenery:check(a.offset==b.offset and is_equal_approx(a.pixel_size,b.pixel_size),"Interactive scenery retains its original visual size")
   else:check(is_equal_approx(b.pixel_size,a.pixel_size*.8)and is_equal_approx(b.offset[0],a.offset[0])and absf(b.offset[1]-(float(a.offset[1])-float(b.ground_lift)*.2/float(b.pixel_size)))<.0001,"Character shrinks20percent around its ground anchor without moving its node")
 var record:Dictionary=records[-1];record.npc_visuals=visuals
 var file=FileAccess.open(output()+str(source)+".json",FileAccess.WRITE);file.store_string(JSON.stringify(record,"  "));file.close()
