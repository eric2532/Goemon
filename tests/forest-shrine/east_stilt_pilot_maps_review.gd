extends "res://tests/forest-shrine/east_landmark_review.gd"
## Current Minokia owner, original town entry and reachable pilot-cottage cameras.
const Cottages=preload("res://scripts/forest/forest_east_stilt_compounds.gd")
const Region=preload("res://scripts/forest/forest_east_region.gd")
const Runtime=preload("res://scripts/forest/crowd/army_runtime.gd")
const Travel=preload("res://scripts/forest/forest_explorer_travel.gd")
const PROOF="res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/source-contracts.json"
const OUTPUT="res://build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Pilot Actual Baseline/"
const SUBJECT=Vector2i(108,101)
func review_path()->String:return OUTPUT
func additional_source_paths()->Array:return []
func prepare_candidate(_state:Dictionary)->Dictionary:return {}
func fixture_scope()->String:return "Current canonical43500 via existing EastRegion source travel, destination seed, all16source roofs,48actor records, original walk/links/Native/collision and one normal road crossing. Two reachable gameplay cameras frame the full pilot using private measured bounds only; no mesh/BG replacement, stair route, Main edit or publication."
func sites()->Array:return [[43500,1233284,SUBJECT,"minokia-pilot-baseline",Vector2i(102,106),Vector2i(110,112)]]
func site_owned(source:int,serial:int)->bool:return source==43500 and serial==1233284
func site_mesh(_source:int,serial:int,_graphic:Dictionary)->Mesh:return Cottages.mesh(serial)
func capture_native_axis(_site:Array,_initial:Vector2i):pass
func digest(bytes:PackedByteArray)->String:
 var state=HashingContext.new();state.start(HashingContext.HASH_SHA256);state.update(bytes);return state.finish().hex_encode()
func npc_ids()->Array:
 var ids=[]
 for sprite:Sprite3D in game.world.find_children("*","Sprite3D",true,false):
  var record:Dictionary=sprite.get_meta("npc_record",{})
  if int(record.get("source",-1))==43500:ids.append(str(record.id))
 ids.sort();return ids
func roof_counts(raw:PackedByteArray,size_:Vector2i,aliases:Dictionary)->Dictionary:
 var counts={};var cells=size_.x*size_.y
 for index in cells:
  var native=raw.decode_u16(20+(cells+index)*2);var serial=int(aliases.get(str(native),native))
  if serial not in range(1233283,1233288):continue
  counts[str(serial)]=int(counts.get(str(serial),0))+1
 return counts
func walk_pilot_road():
 var start=Maps.source_point(43500,Vector2i(102,109));var target=Maps.source_point(43500,Vector2i(102,106))
 await position_at(start)
 var direction=(target-start).normalized();game.camera_rig.yaw=atan2(-direction.x,-direction.y)
 Input.action_press("move_forward")
 var frames=0
 for index in 360:
  await physics_frame;frames+=1
  if map_position().distance_to(target)<.6 or game.model.falan_floor!=43500:break
 Input.action_release("move_forward");game.player.velocity=Vector3.ZERO
 check(game.model.falan_floor==43500,"Ordinary pilot-road movement retains Minokia")
 check((map_position()-start).dot(direction)>7.5 and absf((map_position()-start).cross(direction))<.6,"Ordinary controls traverse the original open road beside the cottage")
 observations.append({"normal_input_walk":true,"source_start":[102,109],"source_target":[102,106],"physics_frames":frames,"final_map_position":var_to_str(map_position()),"scope":"Short existing town-road traversal only; no new stair route or house entry is inferred."})
func run():
 var paths=review_source_paths()+[get_script().resource_path,PROOF,"scripts/forest/forest_east_region.gd","scripts/forest/forest_explorer_travel.gd","scripts/forest/forest_elsa_landmark_floor.gd","scripts/forest/forest_east_stilt_compounds.gd","tools/prepare_east_stilt_compounds.py",Cottages.ROOT+"data.json",Cottages.ROOT+"1233284-native.png",Cottages.ROOT+"1233284-front.png",Cottages.ROOT+"1233284-surfaces.png","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib","scripts/forest/crowd/army_runtime.gd","scripts/forest/crowd/army_kit_data.gd","scripts/forest/crowd/east_region_sprites.gd","assets/characters/crossgate/east_region/motions.json","assets/maps/falan/east_region/routes.json","assets/maps/falan/east_region/population.json"]
 paths.append("tests/forest-shrine/east_stilt_pilot_maps_review.gd");paths.append_array(additional_source_paths())
 var output=review_path();var hashes=Sources.snapshot(paths);var proof:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PROOF))
 root.size=Vector2i(1440,900);root.title="Cross Gate · Minokia source cottage baseline"
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-stilt-pilot-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for index in 4:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false
 game.tuning.invincible=true;game.player.set_auto_attack(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 var destination:Vector2i=Travel.FIXED_ENTRANCES[43500][1]
 check(Region.travel_source(game,43500,destination),"Original Explore source owner accepts Minokia's existing destination seed")
 for index in 600:
  await physics_frame
  if not game.transitioning and game.model.falan_floor==43500:break
 check(game.model.falan_floor==43500 and Maps.outdoor(43500),"Actual EastRegion travel loads original outdoor43500")
 if game.model.falan_floor!=43500:await finish();return
 var state:Dictionary=Maps.state(43500,game.model.seed_value);var aliases:Dictionary=Maps.Art.data().maps[Maps.path_for(43500)].get("graphic_aliases",{})
 check(state.size==Vector2i(200,200)and digest(state.raw)==proof.source_raw_sha256 and digest(state.bits)==proof.source_walk_sha256,"Current town uses the complete original source tuples and walk mask")
 check(map_position().distance_to(Maps.source_point(43500,destination))<.2,"Source owner retains the exact recorded destination cell")
 var destination_seed=game.model.seed_value;var navigation=var_to_bytes(Runtime.navigation_data(game.model));var obstacles=game.model.scenery_obstacles.duplicate(true);var links=Maps.links(43500,destination_seed).duplicate(true);var actors=npc_ids()
 var expected=roof_counts(state.raw,state.size,aliases);var actual={}
 for batch:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",0))
  if serial not in range(1233283,1233288):continue
  actual[str(serial)]=int(actual.get(str(serial),0))+batch.multimesh.instance_count
 check(actual==expected and expected.values().reduce(func(total,value):return total+value,0)==16,"Current map retains every original16roof placement across the five drawings")
 check(Region.residents().actors.filter(func(actor):return int(actor.source)==43500).size()==48,"Original48source actor records remain enrolled")
 use_camera_component(43500,destination);check(camera_component.size()==3604,"Destination belongs to the original main town walk component")
 observations.append({"source":43500,"destination_cell":[destination.x,destination.y],"destination_model_seed":destination_seed,"roof_counts":actual,"registered_source_actors":48,"scene_npc_ids":actors,"native_navigation_sha256":digest(navigation),"scenery_obstacles_sha256":digest(var_to_bytes(obstacles)),"links_sha256":digest(var_to_bytes(links)),"source_raw_sha256":digest(state.raw),"source_walk_sha256":digest(state.bits),"private_cottage_mesh_swap":false,"private_bg_derivative":false})
 var candidate=prepare_candidate(state)
 if not candidate.is_empty():observations.append(candidate)
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
 await walk_pilot_road()
 for site in sites():await landmark(site)
 check(game.model.seed_value==destination_seed and game.model.falan_floor==43500,"Cameras retain the same source destination seed and map")
 check(var_to_bytes(Runtime.navigation_data(game.model))==navigation and game.model.scenery_obstacles==obstacles,"Normal movement/cameras retain complete Native payload and collision ownership")
 check(Maps.links(43500,destination_seed)==links and npc_ids()==actors,"Original travel links and source NPC presentation identities remain unchanged")
 check(Tour.Regions.private_source_context==null,"No private terrain context is enabled")
 var changed=Sources.changed(hashes);check(changed.is_empty(),"Pinned scenery/native sources remain unchanged through the baseline")
 var file=FileAccess.open(output+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"captures":captures,"observations":observations,"metrics":metrics,"source_hashes":hashes,"source_changed_during_run":changed,"scope":fixture_scope()},"  "));file.close();print("EAST_STILT_PILOT_BASELINE checks=",checks," failures=",errors," captures=",captures.size());await finish()
