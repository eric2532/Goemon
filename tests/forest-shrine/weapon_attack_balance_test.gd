extends "res://scripts/recovered_goemon_gameplay_tests.gd"
const Gear=preload("res://scripts/forest/equipment.gd")
const Skills=preload("res://scripts/spells/skill_balance.gd")
const ORIGINAL_ATTACK={"sword":50,"SW016":55,"SW020":150,"SW042":45,"SW052":300,"SW082":400,"SW101":300,"three-weapon":0,"axe":70,"AX018":150,"AX013":300,"AX024":500,"polearm":40,"bow":80,"BW033":500,"staff":0,"unarmed":0,"boomerang":60,"water-dragon-boomerang":0,"kunai":80,"beast-master":0}
const OUT="res://build/Other Files/Asset Toolkit/Weapon Attack Balance/"

func run():
 create_timer(180).timeout.connect(func():printerr("WEAPON_ATTACK_BALANCE_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(OUT);root.size=Vector2i(1280,800)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path=cfg;root.add_child(game);current_scene=game;await frames(3)
 for node in [game,game.player,game.army_runtime]:node.set_process(false);node.set_physics_process(false)
 game.settings.forest_pet_loadout=[];game.settings.chest_swords=Gear.CHEST_WEAPONS.duplicate()
 game.begin_arena();game.choose_rogue_character(43);await frames(3)
 var p=game.player;var hub=game.equipment_hub
 check(Gear.ITEMS.values().filter(func(item):return item.has("weapon")).size()==ORIGINAL_ATTACK.size(),"Balance matrix covers every equipment weapon")
 for weapon in ORIGINAL_ATTACK:
  if weapon=="water-dragon-boomerang":
   check(game.save_equipment_loadouts({}, {}, {}, {Gear.Roster.skin_setting(37):900050}),"Select the original Water Dragon appearance")
   p.select_character(37);hub.read_loadouts();hub.refresh_party();hub.select_owner(0)
  elif weapon=="kunai":
   p.select_character(37);hub.refresh_party();hub.select_owner(0)
  elif p.character_id!=43:
   p.select_character(43);hub.refresh_party();hub.select_owner(0)
  var id="weapon:"+weapon;var expected=float(ORIGINAL_ATTACK[weapon]-20)
  check(Gear.ITEMS[id].effects.attack==expected,"Base ATK reduced by exactly 20: "+weapon)
  hub.show_page("weapons");hub.auto_equip(hub.collection.find(id))
  check(Gear.equipped(game.settings.gear_loadouts,p.character_id)==id and p.accessory_bonuses.attack==expected,"Equipment applies reduced ATK: "+weapon)
  check(Skills.basic_damage(p.model.normal_attack_pattern(),p)==50+expected,"Normal attack calculation includes the reduced ATK: "+weapon)
  check(hub.item_data(id).description.contains("ATK %s%d"%["+" if expected>=0 else "",int(expected)]),"Equipment describes the real ATK: "+weapon)
  game.load_settings();Gear.refresh_bonuses(p)
  check(p.accessory_bonuses.attack==expected,"Reduced ATK survives reload: "+weapon)
  if id in Gear.CHEST_WEAPONS:
   var upgraded=Gear.item_data(id,{"sword_upgrades":{id:2}})
   check(upgraded.effects.attack==roundf(expected*1.2) and upgraded.description.contains("ATK +%d"%roundi(expected*1.2)),"Duplicate ranks still scale the new base ATK: "+weapon)
 p.accessory_bonuses.attack=123
 check(Skills.basic_damage({},p)==50,"Beast Master still ignores positive accessory attack")
 Gear.refresh_bonuses(p)
 check(Skills.basic_damage({},p)==30,"Beast Master applies its negative weapon ATK")
 p.select_character(34);hub.refresh_party();hub.select_owner(0);hub.show_page("weapons");hub.auto_equip(hub.collection.find("weapon:sword"))
 check(Skills.set_level(p,"blademaster/mirror-image",30) and p.spell_loadout.equip(34,"special_5","blademaster/mirror-image"),"Prepare the existing nine-copy skill")
 var copies=p.spell_loadout.instances["34:blademaster/mirror-image"].controller.mirrors
 check(copies.bodies.size()==9 and copies.bodies.all(func(body):return body.accessory_bonuses.get("attack",0)==30 and Skills.basic_damage({},body)==80),"Nine prepared native copies inherit the reduced sword ATK")
 for i in 3:Gear.apply(p)
 check(p.accessory_bonuses.attack==30 and Skills.basic_damage({},p)==80,"Repeated equipment application does not stack the reduction")
 if DisplayServer.get_name()!="headless":
  await frames(3);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(OUT+"sword-atk-30.png")==OK,"Capture the actual equipment ATK description")
 game.queue_free();current_scene=null;paused=false;await frames(4);DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("WEAPON_ATTACK_BALANCE_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
