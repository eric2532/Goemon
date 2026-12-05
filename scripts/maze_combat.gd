extends "res://scripts/crossgate_combat.gd"
## Maze uses the shared sword contact and the recovered Blue Cross Gate throw.
const DAGGER_RANGE=preload("res://scripts/recovered_enemy_projectile.gd").THROWN_RANGE
const DAGGER_SPEED=preload("res://scripts/recovered_enemy_projectile.gd").THROWN_SPEED
const FIST_SWING=preload("res://assets/audio/crossgate/hounds/cgply00a.wav")
const FIST_CONTACT=preload("res://assets/audio/crossgate/kazi/cgply10a.wav")
const BLADE_DANCE_SHOTS=6
const BladeDance=preload("res://scripts/spells/spell_catalog.gd")
const Weapon=preload("res://scripts/rogue_roster.gd").MazeWeapon
var throw_release=0.0
var assassination_enabled=false

func guard_threat()->int:
 if is_attacking() and clip=="7" and elapsed<throw_release:return hero.crossgate_attack_serial
 return super.guard_threat()

func prepare_projectiles():
 if hero.model.gear_external:
  super.prepare_projectiles();return
 var throw_duration:float=hero.model.appearance.clips["7:0"].duration
 var throw_rate=minf(hero.ATTACK_SPEED_CAP,hero.base_attack_speed_multiplier()*AttackChain.MAX_MULTIPLIER)
 var in_flight=ceili(dagger_range()/DAGGER_SPEED/throw_duration*throw_rate)+1
 if hero.model.combo_glow!=null:
  in_flight+=int(Skills.effective(hero,hero.RogueRoster.crossgate_profile(hero.character_id).id+"/blade-dance","count"))
 Pool.service(game).warm(hero,Shot,"maze_dagger",{"kind":"maze_dagger"},in_flight)

func input(event:InputEvent):
 if not hero.model.beast_master and not hero.model.gear_external and event.is_action_pressed("equip") and not event.is_echo():
  if hero.model.daggers:start_blade_dance()
  return
 super.input(event)

func use_stance_skill()->bool:
 if not hero.model.daggers or not is_instance_valid(hero.ai_target) or hero.ai_target.dead or combo_cooldown>0:return false
 start_blade_dance()
 if not is_attacking():return false
 combo_cooldown=hero.lab_skill("maze/blade-dance","cooldown",COMBO_COOLDOWN)
 return true

func start_blade_dance():
 if not active or hero.model.combo_glow==null or not hero.model.daggers or hero.dodge_time>0 or (is_attacking() and not primary_can_yield_to_skill()) or mode=="dead" or hero.hp<=0 or combo_cooldown>0:return
 if not hero.spend_skill_mana("maze/blade-dance"):return
 hero.interrupt_attack_for_movement()
 prepare_attack_pose(hero.facing)
 ticket=hero.attack_chain.begin(BladeDance.BLADE_DANCE)
 var speed=hero.spell_loadout.primary_combo_cast_speed()
 if speed>1.0:ticket.shin_cast_speed=speed
 link_primary_combo()
 clip="6"
 duration=COMBO_CHARGE_FRAMES*COMBO_CHARGE_FRAME_TIME
 hero.attack_duration=duration;hero.attack_left=duration
 var glow:Sprite3D=hero.model.combo_glow
 ShineTiers.physical_shine(glow,ticket)
 glow.scale=Vector3.ONE*Skills.shine_factor(ticket)
 glow.frame=0
 glow.modulate.a=.35 if game.settings.get("reduced_flashes",false) else 1.0
 glow.show()
 hero.play_sound("cg_blade_dance_charge",.8,ticket)

func cancel(preserve_power:bool=false):
 if clip=="6":hero.model.combo_glow.hide()
 if not preserve_power:assassination_enabled=false
 super.cancel(preserve_power)

func disable_assassination():
 assassination_enabled=false
 if assassinating():cancel(true)

func swap_weapon():
 if not active or hero.hp<=0 or assassinating() or (is_attacking() and clip=="5"):return
 var primary:int=hero.model.primary_throwing_weapon
 var order=[primary,1-primary,Weapon.FIST]
 set_weapon(order[(order.find(hero.model.maze_weapon)+1)%order.size()])
 if not hero.ai_controlled:game.save_skin_equipment(hero.character_id,{"weapon":hero.model.maze_weapon})

func set_weapon(weapon:int):
 if weapon==hero.model.maze_weapon:return
 clear_primary_hold()
 stop_primary_approach()
 if clip=="7" and state.has("primary_target"):cancel(true)
 if is_attacking() and clip=="5":cancel(true)
 disable_assassination()
 hero.model.set_maze_weapon(weapon)
 hero.spell_loadout.refresh_numbered_slots()

func is_throwing_kunai()->bool:
 return not hero.model.gear_external and ((clip=="6" and not assassinating()) or clip=="7")

func ground_attack_velocity()->Vector3:
 return Vector3.INF if is_throwing_kunai() and not state.has("approach_velocity") else super.ground_attack_velocity()

func start_attack(heavy:bool=false,allow_accessories:bool=true):
 if is_attacking() or mode=="dead" or hero.hp<=0:return
 if not hero.model.daggers:
  super.start_attack(heavy,allow_accessories)
  return
 if allow_accessories and spell_owner==null and hero.spell_loadout.accessory_attack():return
 start_basic_attack(hero.facing)
 begin_combined_power(locked_primary_enemy())

func start_basic_attack(direction:Vector3,selected:Ninja=null):
 if not hero.model.daggers:
  super.start_basic_attack(direction,selected)
  return
 if mode=="primary_approach":cancel(true)
 face_dagger(direction)
 ticket=hero.attack_chain.begin("maze_dagger","",hero.model.beast_master)
 prepare_primary_combo(ticket)
 start_dagger_throw(selected)

func start_dagger_throw(selected:Ninja=null):
 prepare_attack_pose(hero.facing)
 ticket.crossgate_sound_source=hero.character_id
 if ticket.action!=BladeDance.BLADE_DANCE:lock_dagger_target(selected)
 clip="7"
 var throw_pose:Dictionary=hero.model.appearance.clips["7:%d"%hero.model.direction()]
 duration=float(throw_pose.duration)
 if ticket.action=="maze_dagger":ticket.normal_attack_damage=Skills.basic_damage(hero.model.normal_attack_pattern(),hero)
 throw_release=duration*int(hero.model.appearance.release_frame)/throw_pose.frames.size()
 hero.attack_duration=duration;hero.attack_left=duration

func lock_dagger_target(selected:Ninja=null):
 fire_target=null
 var origin=hero.auto_aim_origin()
 var target=selected if selected!=null else AttackChain.nearest_visible_target(hero,origin,dagger_range())
 if target!=null:
  fire_target=weakref(target)
  face_dagger(AttackChain.aim_point(target,origin)-origin)

func advance_attack(delta:float):
 if hero.model.gear_external:
  super.advance_attack(delta);return
 if clip=="6":
  elapsed+=delta*float(ticket.get("shin_cast_speed",1.0))
  hero.attack_left=maxf(0,duration-elapsed)
  if elapsed+.00001<duration:
   hero.model.combo_glow.frame=ShineTiers.charge_frame(ticket,elapsed/COMBO_CHARGE_FRAME_TIME,9,12)
  else:
   hero.model.combo_glow.hide()
   start_dagger_throw()
  return
 if clip!="7":
  super.advance_attack(delta)
  return
 if controls_primary_facing() and not track_primary_windup(delta):return
 elapsed+=delta*primary_attack_tempo()
 hero.attack_left=maxf(0,duration-elapsed)
 if marker==0 and elapsed>=throw_release:
  marker=1
  state.primary_committed=true
  if ticket.action==BladeDance.BLADE_DANCE:throw_blade_dance()
  else:throw_dagger()
  combined_contact()
 if elapsed>=duration:
  if hero.combined_power_busy():finish_primary_swing()
  else:cancel(true)

func face_dagger(direction:Vector3):
 var flat=Vector3(direction.x,0,direction.z)
 if flat.length_squared()<=.0001:return
 hero.facing=flat.normalized()
 hero.model.rotation.y=atan2(-hero.facing.x,-hero.facing.z)

func dagger_range()->float:return DAGGER_RANGE*hero.lab_weapon("range_scale",1.0)*hero.pickup_multiplier("range")*float(hero.accessory_bonuses.get("range",1.0))

func throw_dagger():
 var origin=hero.auto_aim_origin()
 var direction=hero.facing
 var target=fire_target.get_ref() if fire_target!=null else null
 if fire_target!=null and (not is_instance_valid(target) or target.dead):target=AttackChain.nearest_visible_target(hero,origin,dagger_range())
 if is_instance_valid(target) and not target.dead:
  var offset=AttackChain.aim_point(target,origin)-origin
  if offset.length_squared()>.0001:direction=offset.normalized()
 face_dagger(direction)
 hero.play_sound("cg_dagger_throw",.8,ticket)
 launch_dagger(origin,direction,ticket.duplicate())

func throw_blade_dance():
 var origin:Vector3=hero.auto_aim_origin()
 var reach=dagger_range()*hero.lab_skill("maze/blade-dance","range_scale",1.0)
 var candidates=[]
 for enemy in AttackChain.enemy_candidates(game,origin,reach):
  if not is_instance_valid(enemy) or enemy.dead:continue
  var offset=AttackChain.aim_point(enemy,origin)-origin
  var distance=offset.length_squared()
  if distance>reach*reach:continue
  candidates.append([distance,enemy.get_instance_id(),enemy,offset])
 candidates.sort_custom(func(a,b):return a[1]<b[1] if a[0]==b[0] else a[0]<b[0])
 var volley_ticket=ticket.duplicate()
 volley_ticket.normal_attack_damage=Skills.scale_skill_damage(hero,250.0)
 var count=0
 for row in candidates:
  var enemy:Ninja=row[2]
  if game.has_method("forest_enemy_visible") and not game.forest_enemy_visible(enemy):continue
  var offset:Vector3=row[3]
  if not AttackChain.clear_line(hero,origin,origin+offset):continue
  var direction=hero.facing if offset.is_zero_approx() else offset.normalized()
  if count==0:
   face_dagger(direction)
   combo_cooldown=hero.lab_skill("maze/blade-dance","cooldown",COMBO_COOLDOWN)
   hero.play_sound("cg_dagger_throw",.8,ticket)
  launch_dagger(origin,direction,volley_ticket,weakref(enemy))
  count+=1
  if count==skill_count(BLADE_DANCE_SHOTS,ticket):break

func launch_dagger(origin:Vector3,direction:Vector3,attack_ticket:Dictionary,target:WeakRef=null):
 var damage_scale=hero.base_character_attack_multiplier() if attack_ticket.get("base_damage_only",false) else hero.damage_multiplier()
 Pool.service(game).launch(hero,Shot,"maze_dagger",{"position":origin,"velocity":direction*DAGGER_SPEED,"lifetime":dagger_range()/DAGGER_SPEED,"damage":float(attack_ticket.get("sure_strike_damage",attack_ticket.get("normal_attack_damage",250.0)))*damage_scale,"attack_ticket":attack_ticket,"target":target})

func strike_cut():
 if hero.model.maze_weapon!=Weapon.FIST:
  super.strike_cut()
  return
 strike(Vector3(0,1,0),Vector3(0,1,-SHIN_PUNCH_REACH),CUT_RADIUS*cast_model().basis.get_scale().x,DAMAGE_SCALE,-1.0,Vector3.INF,1,[],shin_sound(true))

func primary_melee_length()->float:
 if not hero.model.gear_external and hero.model.maze_weapon==Weapon.FIST:return SHIN_PUNCH_REACH
 return super.primary_melee_length()

func melee_visual_reach()->float:
 if hero.model.daggers:return 0.0
 if hero.model.maze_weapon==Weapon.FIST:return (SHIN_PUNCH_REACH+CUT_RADIUS)*cast_model().basis.get_scale().x*hero.melee_range_multiplier()
 return super.melee_visual_reach()
