extends "res://tests/forest-shrine/east_red_stilt_entry_review.gd"
## Active default pilot owner, with no private mesh, floor or camera-owner replacement.
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Red Canonical/"
func additional_source_paths()->Array:return super.additional_source_paths()+["tests/forest-shrine/east_red_stilt_entry_review.gd","scripts/forest/forest_east_red_stilt_backgrounds.gd","assets/maps/falan/east_region/native_signs/1233156-source.res"]
func fixture_scope()->String:return "Current playable default43500Redpilot at68,82, activated through the production CPUfloor owner; no private apply/swap.55source BGtuples,96closedwater cells andonePGroof, originalSource/walk/Native/collision/48NPC/seed/links retained; southern50,176remains generic. Reachable60,91source-facing +73,91front-right +rear eyes, then actual68,88→43570(9,15)normal entry/return. Mainbody/wing accepted; rear joins/repeated timber/helmetback remain recorded inference. Gold intact; Survival untouched."
func compound_proof()->Dictionary:
 var proof:Dictionary=game.world.map_features.get_meta("minokia_red_compound",{})
 check(proof.get("houses",0)==1 and proof.get("changed_bg_tuples",0)==55 and proof.get("native_water_cells",0)==96,"Default production owner activates the one original red pilot with55BG+96native-water tuples")
 check(proof.get("original_bg_triangles",0)==110 and proof.get("original_water_triangles",0)==192 and proof.get("no_gpu_ground_readback",false),"Canonical red floor geometry comes from the original110/192CPUprepared triangles without ground readback")
 check(proof.get("southern_source_unchanged",false),"Production owner leaves the disconnected southern red source unchanged")
 var pilot=Maps.point(43500,Vector2i(68,82));var south=Maps.point(43500,Vector2i(50,176));var pilot_count=0;var south_count=0
 var graphic:Dictionary=Maps.Art.data().graphics["1233283"];var original=Maps.Forms.mesh(1233283,"prop",graphic,Maps.Art.solid_texture(int(graphic.page)))
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  if int(batch.get_meta("source_graphic",0))!=1233283:continue
  for index in batch.multimesh.instance_count:
   var pose=batch.transform*batch.multimesh.get_instance_transform(index)
   if pose.origin.distance_to(Vector3(pilot.x,0,pilot.y))<.00001:
    pilot_count+=1;check(batch.multimesh.mesh==Red.mesh()and pose.basis.is_equal_approx(Basis.IDENTITY),"Default red pilot uses the approved cached complete wing mesh at its unchanged source pose")
   elif pose.origin.distance_to(Vector3(south.x,0,south.y))<.00001:
    south_count+=1;check(batch.multimesh.mesh==original,"Southern red roof remains the original generic source mesh")
   else:check(false,"Unexpected red source placement in current playable map")
 check(pilot_count==1 and south_count==1,"Canonical map contains exactly one rebuilt pilot and one untouched southern red roof")
 check(Red.mesh().get_meta("red_roof_wing",false),"Canonical red mesh includes the source-local adjoining roof wing")
 return {"canonical_red_owner":proof,"pilot_anchors":pilot_count,"untouched_southern_anchors":south_count,"private_scene_apply":false}
func extra_views():
 var first=await red_camera(0)
 check(not first.is_empty(),"Canonical source-facing red eye remains reachable")
 if not first.is_empty():await matched_capture("red-canonical-source-facing",first)
 var rear=await red_camera(1)
 check(not rear.is_empty(),"Canonical second rear/wing eye remains reachable")
 if not rear.is_empty():await matched_capture("red-canonical-rear",rear)
