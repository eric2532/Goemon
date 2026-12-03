extends "res://tests/forest-shrine/east_other_owner_interface_review.gd"
## Complete existing destination scenes, not just their terrain resources.
func destination_ray(area:String,p:Vector2,high:float,low:float)->Dictionary:
 var query=PhysicsRayQueryParameters3D.create(world_point(area,p,high),world_point(area,p,low),1);query.exclude=excluded
 var hit=game.world.get_world_3d().direct_space_state.intersect_ray(query)
 if hit.is_empty():return {"hit":false}
 return {"hit":true,"height":hit.position.y/1.3,"collider":collider_info(hit.collider)}
func body_contacts(area:String,p:Vector2,y:float)->Array:
 var shape:CollisionShape3D=game.player.body_shape;var query=PhysicsShapeQueryParameters3D.new();query.shape=shape.shape
 var pose:Transform3D=shape.global_transform;pose.origin=world_point(area,p,y)+(shape.global_position-game.player.global_position)+Vector3.UP*.195
 query.transform=pose;query.collision_mask=1;query.exclude=excluded;query.margin=0.
 var rows=[]
 for hit:Dictionary in game.world.get_world_3d().direct_space_state.intersect_shape(query,16):rows.append(collider_info(hit.collider))
 return rows
func run():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(INTERFACE_OUT));phase="OtherOwnerDestinations"
 var paths=[get_script().resource_path,"scripts/forest/forest_freyja_art.gd","scripts/forest/forest_freyja_destination_art.gd","scripts/forest/forest_freyja_terrain.gd","scripts/forest/forest_freyja_regions.gd","scripts/forest/forest_world.gd","scripts/forest/forest_model.gd","scripts/forest/forest_falan_tour.gd","scripts/forest/forest_east_region_art.gd","scripts/forest/forest_painterly_surface.gdshader","scripts/forest/crowd/army_runtime.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib",BASE+"Binding Fixture/inputs.json",BASE+"Other Owner Interfaces/Allied Lane/allied-payload-review.json"]
 var base_script:Script=get_script()
 while base_script!=null:paths.append(base_script.resource_path);base_script=base_script.get_base_script()
 var before=Fresh.snapshot(paths);check(Tour.Regions.private_source_context==null,"Complete destination audit starts with default context null")
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-interface-destinations-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID);game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 var fixed:Array=read(BASE+"Binding Fixture/inputs.json").outside_interfaces;var authority=read(BASE+"Other Owner Interfaces/Allied Lane/allied-payload-review.json");var records=[];var area_checks={}
 for area:String in ["freyja","south_gate"]:
  await open_area(area);excluded.clear();collect_exclusions(root)
  var nav=Army.navigation_data(game.model,true);var exported=Export.export_nav(area,"complete-destination",nav,INTERFACE_OUT);var same=true
  for key:String in ["heights","covered","pieces","obstacle_min","obstacle_max","diagonal_flips"]:same=same and exported.arrays[key].sha256==authority.exports[area].generic.arrays[key].sha256
  check(same,"Complete existing destination retains the model-only canonical bytes "+area);area_checks[area]={"native_reproduced":same,"source_frame":frame_data(area),"exports":exported}
  for i in fixed.size():
   var row:Dictionary=fixed[i];var a=Vector2(row.cell[0],row.cell[1]);var b=Vector2(row.target[0],row.target[1]);var samples=[]
   for s in 21:
    var p=a.lerp(b,s/20.);var at=local_point(area,p);var high:float=game.model.terrain.height(at.x,at.y)
    var sample={"source":[p.x,p.y],"gd_height":high if is_finite(high) else null,"highest_static":destination_ray(area,p,80.,-15.),"support_near_native":destination_ray(area,p,high+.25,high-.25)if is_finite(high)else {"hit":false}}
    if s in [0,20]:sample.actual_player_capsule_contacts=body_contacts(area,p,high)if is_finite(high)else[]
    samples.append(sample)
   records.append({"area":area,"index":i,"cell":row.cell,"target":row.target,"samples":samples})
 check(records.size()==197*2,"All fixed interfaces inspected in both complete existing destination scenes")
 var changed=Fresh.changed(before);check(changed.is_empty(),"Complete destination source inputs stayed frozen");check(Tour.Regions.private_source_context==null,"Complete destination audit leaves the context null")
 var report={"checks":checks,"failures":errors,"observations":observations,"owners":area_checks,"records":records,"source_hashes":before,"source_changed":changed,"scope":"Two normal existing destination scene loads from one title/cache. Exact fixed source points, complete scenery/city-vista colliders, native-height support rays and actual player-capsule overlap queries. No movement, handoff, layout, private Host or water changes."}
 var file=FileAccess.open(INTERFACE_OUT+"complete-destination-review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("EAST_OTHER_OWNER_DESTINATIONS checks=",checks," failures=",errors," records=",records.size());await finish()
