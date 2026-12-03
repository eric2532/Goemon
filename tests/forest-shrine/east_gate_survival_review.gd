extends "res://tests/forest-shrine/east_gate_survival_progression_test.gd"
func clear_fight():
 var s=game.east_gate_survival
 for i in 100:
  eliminate(s.live());game.army_runtime.integration_tick(.25);s.tick(.8);flush_arrivals()
  if s.stage=="reward":return
func run():
 DirAccess.make_dir_recursive_absolute(OUT)
 root.size=Vector2i(1280,800)
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/survival-review-%d.cfg"%OS.get_process_id()
 root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestEastGateSurvival",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false
 game.equipment_hub.enter_map()
 for i in 4:await physics_frame
 game.set_physics_process(false);game.player.set_physics_process(false);game.set_process(false);game.exploration_loot.set_process(false)
 game.tuning.invincible=true
 var s=game.east_gate_survival;var loot=game.exploration_loot
 eliminate(s.live());s.pending=[]
 s.index=s.encounters.find_custom(func(row):return row.key=="habaru");s.start_wave()
 drain_groups();game.army_runtime.import_arrivals()
 check(s.live().filter(func(e):return e.get("survival_primary",false)and e.skin==0).size()==4,"Rendered 熊弟 encounter contains four original bosses")
 game.camera_rig.set_process(false)
 game.camera_rig.camera.global_position=Vector3(0,100,30);game.camera_rig.camera.look_at(Vector3(0,6,0))
 game.camera_rig.camera.projection=Camera3D.PROJECTION_ORTHOGONAL;game.camera_rig.camera.size=140.
 for i in 600:
  game.army_runtime.integration_tick(1./60.);s.tick(1./60.)
  if i%30==0:await process_frame
 check(s.themed_arrivals==[16,16,16,16],"Every 熊弟 lane delivers sixteen extra bears")
 check(s.live().filter(func(e):return e.get("survival_themed",false)and e.skin==1).size()==64,"Four 熊弟 bring 64 extra original bears beyond their Explore escorts")
 check(s.live().size()==104,"熊弟 boss phase is a visible 104-enemy bear swarm")
 await capture("four-habaru")
 clear_fight();check(s.stage=="reward","Rendered 熊弟 encounter clears required escorts")
 var earned=loot.slots.filter(func(slot):return slot.active and slot.get("boss",false))
 check(earned.size()==1,"熊弟 swarm awards exactly one weapon chest")
 game.player.position=game.model.world_point(Vector2.ZERO,.15);loot.open_nearest();s.tick(.8);flush_arrivals()
 check(loot.opened_chests.has(s.reward_key)and not loot.open_nearest(),"熊弟 weapon reward is claimable once")
 loot.clear();s.index=s.encounters.size()-1;s.start_wave();drain_groups();game.army_runtime.import_arrivals()
 check(s.live().filter(func(e):return e.get("survival_primary",false)).size()==4,"Final wave spawns four copies of its source boss")
 for i in 60:
  game.army_runtime.integration_tick(1./60.);s.tick(1./60.)
  if i%30==0:await process_frame
 await capture("final-bosses")
 clear_fight();check(s.stage=="reward","Final encounter clears through native deaths")
 game.player.position=game.model.world_point(Vector2.ZERO,.15)
 var key=InputEventKey.new();key.physical_keycode=KEY_F;key.pressed=true;game._input(key);s.tick(.8);flush_arrivals()
 check(game.model.phase=="victory"and loot.opened_chests.has(s.reward_key),"Actual F claims final weapon and opens victory screen")
 game.crowd.army.presentation.clear()
 await capture("victory")
 var retry=game.forest_ui.overlay.find_children("*","Button",true,false).filter(func(button):return button.text=="RESTART")
 check(retry.size()==1,"Victory has a visible retry button")
 retry[0].pressed.emit();await scene_changed;game=current_scene;game.settings_path="/tmp/survival-review-retry-%d.cfg"%OS.get_process_id()
 for i in 6:await physics_frame
 check(game.east_gate_survival.enabled()and game.model.wave==1 and game.player.hp>0,"Victory button retries Survival at wave one")
 game.set_physics_process(false);game.player.set_physics_process(false);game.tuning.invincible=true
 game.settings.forest_pet_loadout=[];loot=game.exploration_loot;loot.clear()
 var ineligible=Loot.FOODS.size()+Loot.Nutrition.ITEMS.keys().find("pet-stew")
 loot.spawn_food(ineligible,game.player.position);loot._process(Loot.FOOD_LIFETIME+1)
 check(not loot.slots[0].active,"Ineligible pet food expires and releases its pool slot")
 game.player.hp=0;game.defeat();game.set_phase_view();await capture("defeat")
 retry=game.forest_ui.overlay.find_children("*","Button",true,false).filter(func(button):return button.text=="RESTART")
 retry[0].pressed.emit();await scene_changed;game=current_scene;game.settings_path="/tmp/survival-review-defeat-retry-%d.cfg"%OS.get_process_id()
 for i in 6:await physics_frame
 check(game.east_gate_survival.enabled()and game.model.wave==1 and game.player.hp>0,"Defeat button retries Survival at wave one")
 game.show_main_menu();await scene_changed;game=current_scene;game.settings_path="/tmp/survival-review-explore-%d.cfg"%OS.get_process_id()
 for i in 4:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.model.team_progression.cards_enabled=false;game.equipment_hub.enter_map()
 for i in 6:await physics_frame
 check(game.model.falan_area=="city"and game.model.phase=="wave"and game.explore_access.enabled(),"Normal Freyja and Falan still launches Explore")
 check(not game.model.has_meta("east_gate_survival")and not game.model.has_meta("survival_combat"),"Normal Explore has no Survival state or combat-bank override")
 var found={}
 for i in Loot.FOODS.size()*5:
  var food=game.exploration_loot.draw_food_drop(false)
  if food>=0:found[food]=true
 check(found.size()==Loot.FOODS.size(),"Normal Explore retains its original field-food drop pool")
 print("SURVIVAL_REVIEW_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
