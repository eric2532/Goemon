extends "res://tests/forest-shrine/crossgate_mouse_auto_attack_test.gd"

func auto_case(id:int):
 for multiplier in [1.0,2.0,6.0]:
  await settle(id);fixture_attack_speed(id,1.0);game.update_character_tuning(id,"accuracy",100)
  var p=game.player;var kit=p.active_ability
  p.accessory_bonuses.range=multiplier
  var ranged:bool=kit.primary_is_ranged()
  var distance_:float=14.0 if ranged else kit.primary_reach()+6.0
  var target=place_target(distance_)
  await point_at(target)
  var label="%d / x%.0f"%[id,multiplier]
  if not ranged:check(not kit.primary_in_range(target,Vector3.FORWARD),label+" begins outside actual melee contact")
  toggle_key();await run_ticks(1)
  check(kit.mode==("attack" if ranged else "primary_approach"),label+" fires from range or uses the existing melee approach")
  if not ranged:check(target.hp==target.max_hp,label+" approach deals no out-of-range damage")
  await run_ticks(300)
  check(target.hp<target.max_hp,label+" lands real native damage with the equipped reach bonus")
  if not ranged:check(kit.primary_in_range(target,p.facing),label+" approaches within actual equipped contact reach")
  toggle_key();await run_ticks(100)
  var serial:int=p.crossgate_attack_serial
  await run_ticks(30)
  check(p.crossgate_attack_serial==serial,label+" toggle off stops further automatic attacks")
  p.accessory_bonuses.erase("range")

func run():
 await super.run()
 print("AUTO_MELEE_RANGE_RESULT checks=%d failures=%d"%[checks,failures])
