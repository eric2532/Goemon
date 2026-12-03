extends "res://tests/forest-shrine/east_common_bridge_player_pet_review.gd"
## Explicit travel-only diagnostic; default encounters are never changed.
func rehearse(area:String):
 var cleared=[];var army=game.army_runtime
 for row:Dictionary in game.model.enemies.values():
  var handle:int=army.handles.get(row.id,0)
  if handle==0 or not army.valid(handle):continue
  var state=army.unit_state(handle);var source=source_position(area,state.position)
  if not Rect2(548,227,17,13).has_point(source):continue
  cleared.append({"id":row.id,"source":[source.x,source.y],"hp":state.get("hp",0),"kind":state.get("kind",0)});army.damage_enemy(row.id,100000.)
 for i in 15:await physics_frame
 encounter_isolation.append({"area":area,"method":"Existing damage/retirement API in temporary scene only","source_rectangle":[548,227,17,13],"cleared":cleared})
 await super.rehearse(area)
func run():
 live_out=BASE+"Whole Il Controlled Travel/";live_phase="WholeIlControlledTravel"
 await super.run()
