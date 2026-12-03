extends "res://tests/forest-shrine/east_native_gateway_review.gd"
func review_path()->String:return BASE_GATE+"Crossing/"
func walk_to_exit(target:Vector2,source:int)->bool:
 var direction=(target-map_position()).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y);Input.action_press("move_forward")
 for i in 480:
  await physics_frame
  if game.model.falan_floor!=source or game.transitioning:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 for i in 600:
  await physics_frame
  if not game.transitioning:break
 return not game.transitioning and game.model.falan_floor!=source
func review_map(row:Dictionary,_sites:Dictionary,hashes:Dictionary):
 if int(row.source)!=43500:return
 var loaded=await load_entry(43500,Vector2i(18,83));check(loaded,"Original Minokia arrival loads for gateway crossings")
 if not loaded:return
 var original=protected_state();var crossings=[]
 for route in [[Vector2i(142,114),Vector2i(146,114),Vector2i(510,842)], [Vector2i(19,84),Vector2i(15,84),Vector2i(432,824)]]:
  check(current_component.has(route[0]),"Gateway approach belongs to the original arrival component")
  await position_at(Maps.point(43500,route[0]))
  var outward=await walk_to_exit(Maps.point(43500,route[1]),43500);check(outward and game.model.falan_floor==43000,"Normal input passes through original Minokia gateway onto Kuruks Island")
  var returned=false
  if outward and game.model.falan_floor==43000:returned=await walk_to_exit(Maps.point(43000,route[2]),43000)
  check(returned and game.model.falan_floor==43500,"Normal input returns through original gateway to Minokia")
  crossings.append({"start":var_to_str(route[0]),"outward":outward,"returned":returned,"final_source":Maps.source_id(game.model.falan_floor)})
  if not returned or game.model.falan_floor!=43500:break
 check(protected_state()==original,"Both gateway round trips preserve original raw/walk/Native/collision/48NPC identities/links/seed")
 var instances=counts_and_anchors(row);var changed=Sources.changed(hashes);check(changed.is_empty(),"Gateway crossing source pins remain unchanged")
 var file=FileAccess.open(review_path()+"gateway-crossings.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"crossings":crossings,"protected":original,"instances":instances,"source_hashes":hashes,"source_changed":changed,"observations":observations,"scope":"Normal input through each existing Minokia/Kuruks gateway and back; direct source entry uses original recorded arrival. No route/collision edits."},"  "));file.close()
