extends "res://scripts/recovered_goemon_gameplay_tests.gd"
const Gear=preload("res://scripts/forest/equipment.gd")
const Spells=preload("res://scripts/spells/spell_catalog.gd")
const Pets=preload("res://scripts/forest/pet_catalog.gd")
const OUT="res://build/Other Files/Asset Toolkit/Equipment Weapon Clear/"

func choose(hub,item:String):
 hub.show_page("weapons");hub.auto_equip(hub.collection.find(item))

func run():
 create_timer(240).timeout.connect(func():printerr("EQUIPMENT_WEAPON_CLEAR_TIMEOUT");quit(1))
 DirAccess.make_dir_recursive_absolute(OUT);root.size=Vector2i(1280,800)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path=cfg;root.add_child(game);current_scene=game;await frames(3)
 game.set_process(false);game.set_physics_process(false);game.player.set_physics_process(false)
 game.army_runtime.set_process(false);game.army_runtime.set_physics_process(false)
 game.settings.forest_pet_loadout=[Pets.key(0)]
 game.settings.forest_pet_skills={Pets.key(0):["kazi/fire","",""]}
 game.settings.chest_swords=Gear.CHEST_WEAPONS.duplicate()
 game.begin_arena();game.choose_rogue_character(43);await frames(3)
 var hub=game.equipment_hub
 var pet_skills=game.settings.forest_pet_skills.duplicate(true)
 for character in Gear.Roster.CROSSGATE:
  if character==Gear.Roster.MAZE_ID:game.settings.kaz_skin=preload("res://scripts/kaz_skins.gd").MAZE
  game.player.select_character(character);hub.refresh_party();hub.select_owner(0);hub.show_page("weapons")
  var key=Gear.Roster.loadout_key(character,game.settings)
  var native="weapon:"+Gear.default_weapon(character,game.settings)
  var routes=Gear.allowed(character,game.settings)
  var other=hub.available_items().filter(func(id):return routes[Gear.ITEMS[id].weapon].get("base_weapon",Gear.ITEMS[id].weapon)!=Gear.ITEMS[native].weapon)[0]
  hub.show_page("skills");hub.selected_slot="equip";hub.assign_skill(Spells.BEARS)
  choose(hub,native)
  check(game.player.spell_loadout.assignments(character).get("equip")==Spells.BEARS,"Fighter %d keeps skills when selecting its current native weapon"%character)
  for item in hub.available_items().filter(func(id):return id!=native and Gear.ITEMS[id].weapon==Gear.ITEMS[native].weapon):
   choose(hub,item)
   check(Gear.equipped(game.settings.gear_loadouts,character)==item and game.player.spell_loadout.assignments(character).get("equip")==Spells.BEARS,"Fighter %d keeps skills with same-type %s"%[character,item])
  choose(hub,other)
  check(Gear.equipped(game.settings.gear_loadouts,character)==other and hub.status.text.is_empty(),"Fighter %d saves the new weapon"%character)
  check(game.player.spell_loadout.assignments(character).is_empty() and hub.skill_buttons.values().all(func(hit):return hit.get_node("GearIcon").texture==null),"Fighter %d clears runtime and visible skill slots"%character)
  game.load_settings()
  check(game.player.spell_loadout.assignments(character).is_empty(),"Fighter %d keeps skills empty after reload"%character)
  if ":" in key:check(game.settings.spell_loadouts.get(key,null)=={},"Empty appearance record blocks inherited skills")
 game.player.select_character(43);hub.refresh_party();hub.select_owner(0)
 choose(hub,"weapon:bow")
 hub.show_page("skills");hub.selected_slot="equip";hub.assign_skill(Spells.RANDOM_SHOT)
 hub.selected_slot="surge";hub.assign_skill(Spells.BEARS)
 var bow_skills=game.player.spell_loadout.assignments(43).duplicate()
 choose(hub,"weapon:BW033");game.load_settings()
 check(game.player.spell_loadout.assignments(43)==bow_skills and Gear.equipped(game.settings.gear_loadouts,43)=="weapon:BW033","Bow upgrade preserves restricted and unrestricted skills after reload")
 choose(hub,"weapon:bow")
 check(game.player.spell_loadout.assignments(43)==bow_skills,"Switching back to an ordinary bow preserves skills")
 game.settings.spell_loadouts["43"]={"equip":Spells.RANDOM_SHOT}
 game.settings.spell_loadouts["34:102488"]={"equip":Spells.BEARS}
 game.save_settings();hub.read_loadouts()
 var saved_spells=game.settings.spell_loadouts.duplicate(true)
 game.model.team_progression.skill_levels[Spells.BEARS]=7
 var levels=game.model.team_progression.skill_levels.duplicate(true)
 var path=game.settings_path;var saved=FileAccess.get_sha256(path)
 game.settings_path="user://missing-weapon-clear-folder/settings.cfg"
 choose(hub,"weapon:sword")
 check(game.settings.spell_loadouts==saved_spells and FileAccess.get_sha256(path)==saved and Gear.equipped(hub.draft,43)=="weapon:bow","Failed write restores weapon and skills together")
 game.settings_path=path
 choose(hub,"weapon:sword")
 check(Gear.equipped(game.settings.gear_loadouts,43)=="weapon:sword" and game.player.spell_loadout.assignments(43).is_empty() and not hub.enter_button.disabled,"Bow to sword succeeds and clears restricted and unrestricted skills")
 check(game.settings.spell_loadouts["43"]==saved_spells["43"] and game.settings.spell_loadouts["34:102488"]==saved_spells["34:102488"] and game.settings.forest_pet_skills==pet_skills,"Other appearance, inherited and pet skill records stay intact")
 check(game.model.team_progression.skill_levels==levels,"Weapon switching preserves learned skills")
 hub.show_page("skills");hub.selected_slot="equip";hub.assign_skill(Spells.BEARS)
 choose(hub,"weapon:sword")
 check(game.player.spell_loadout.assignments(43).get("equip")==Spells.BEARS,"Clicking the equipped item preserves newly assigned skills")
 hub.show_page("accessories");hub.auto_equip(hub.collection.find("accessory:dash-boots"))
 check(game.player.spell_loadout.assignments(43).get("equip")==Spells.BEARS,"Accessory edits preserve skills")
 hub.select_category_slot("weapons","1");hub.unequip()
 check(game.player.spell_loadout.assignments(43).is_empty(),"Removing a sword clears skills when the fallback is a bow")
 choose(hub,"weapon:bow")
 hub.show_page("skills");hub.selected_slot="equip";hub.assign_skill(Spells.RANDOM_SHOT)
 choose(hub,"weapon:BW033");hub.select_category_slot("weapons","1");hub.unequip()
 check(game.player.spell_loadout.assignments(43).get("equip")==Spells.RANDOM_SHOT,"Removing an upgraded bow preserves skills when the fallback is also a bow")
 for family in ["sword","axe"]:
  choose(hub,"weapon:"+family);hub.show_page("skills");hub.selected_slot="equip";hub.assign_skill(Spells.BEARS)
  for item in Gear.CHEST_WEAPONS.filter(func(id):return Gear.ITEMS[id].weapon==family):
   choose(hub,item)
   check(Gear.equipped(game.settings.gear_loadouts,43)==item and game.player.spell_loadout.assignments(43).get("equip")==Spells.BEARS,"Same-type replacement preserves skills for "+item)
 choose(hub,"weapon:bow")
 if DisplayServer.get_name()!="headless":
  await frames(3);await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(OUT+"cleared-skills.png")==OK,"Captured equipment with cleared skill slots")
 game.queue_free();current_scene=null;paused=false;await frames(4)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
 print("EQUIPMENT_WEAPON_CLEAR_RESULT checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
