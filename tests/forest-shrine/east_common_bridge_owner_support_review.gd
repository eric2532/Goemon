extends "res://tests/forest-shrine/east_common_bridge_owner_review.gd"
## Rehearses the complete existing owner and its exact private Native support.
const Owner=preload("res://scripts/forest/forest_east_host_il_bridge_owner.gd")
const SUPPORT_OUT=BASE+"Whole Il Owner Support/"
var support_rows=[]
var support_reviews={}
var support_exports={}
var crossing_rows=[]
func candidate(area:String,destination:String=SUPPORT_OUT)->Dictionary:
 var field=Field.new();field.setup(read(BASE+"Frames/"+area+"-field.json"))
 var closed_before=JSON.stringify(field.proposal.closed_rectangles)
 support_reviews[area]=Owner.install_support(field)
 check(JSON.stringify(field.proposal.closed_rectangles)==closed_before,"Actual owner projection retains every original closed rectangle "+area)
 check(support_reviews[area].max_covered_original_open_triangle_slope<=.35,"Owner and shared-vertex apron retain Native slope bound "+area)
 var model=ProbeModel.new();model.terrain=field
 if area=="east_gate":
  var bounds:Rect2=field.mask_bounds();var low=Vector2i((bounds.position/6.).floor());model.navigation_region=Rect2i(low,Vector2i((bounds.end/6.).ceil())-low)
 var nav=Army.navigation_data(model,false);nav.route_spacing=3.*1.3
 var local=field.native_data();var pose=Transform3D(Basis.from_scale(Vector3.ONE*1.3),Vector3.ZERO)
 for key:String in ["obstacle_min","obstacle_max"]:nav[key]=pose*local[key];nav["friendly_"+key]=nav[key].duplicate()
 var source_count=nav.obstacle_min.size();var actual=Army.navigation_data(game.model,true)
 for key:String in ["obstacle_min","obstacle_max","friendly_obstacle_min","friendly_obstacle_max"]:nav[key].append_array(actual[key])
 check(source_count==field.proposal.closed_rectangles.size()+2 and nav.obstacle_min.size()==source_count+actual.obstacle_min.size(),"Native adds only the two actual existing rail boxes "+area)
 var native=ClassDB.instantiate("GoemonCrowdRuntime");native.set_navigation(nav)
 support_exports[area]=Export.export_nav(area,"actual-deck-owner",nav,destination)
 var body=StaticBody3D.new();body.name="ExactOwnerPrivateFieldCollision";body.collision_layer=1<<27;body.collision_mask=0;body.scale=Vector3.ONE*1.3
 var shape=CollisionShape3D.new();shape.shape=field.collision();body.add_child(shape);root.add_child(body)
 return {"field":field,"native":native,"nav":nav,"body":body}
func support_cases(area:String,state:Dictionary):
 var bridge=game.world.find_child("IlRiverBridge",true,false)
 if area=="north_coast":bridge=game.world.find_child("Original100WholeIlBridge",true,false).find_child("IlRiverBridge",true,false)
 mark_owner(bridge,1<<28);await physics_frame;await physics_frame
 for row:Dictionary in source_rows:
  if row.area!="north_coast":continue
  var p=Vector2(row.cell[0]+row.offset[0],row.cell[1]+row.offset[1]);var deck=ray(area,p,1<<28);var effective=ray(area,p,(1<<27)|(1<<28));var at=source_local(area,p)
  var high:float=state.field._covered_height(at.x,at.y);var error=absf(deck.height-high) if deck.hit and is_finite(high) else INF
  check(error<.0002,"Actual deck collision agrees with private GD support "+area+str(p))
  check(effective.hit and effective.collider.contains("IlRiverBridge"),"Existing deck wins candidate physical support "+area+str(p))
  var radii=[]
  for radius:float in [.25,.35,.4967896938,.60]:
   var clear:bool=state.native.ally_ground_clear(source_world(area,p,high),radius);check(clear,"Exact owner actual Native body support "+area+str(p)+"/"+str(radius));radii.append({"radius":radius,"clear":clear})
  support_rows.append({"area":area,"source":[p.x,p.y],"deck":deck,"effective_collision":effective,"private_height":high,"absolute_collision_error":error if is_finite(error) else null,"radii":radii})
 restore_tags()
 for direction in [1,-1]:
  var a=Vector2(552,233) if direction==1 else Vector2(561,233);var b=Vector2(561,233) if direction==1 else Vector2(552,233);var okay=true;var samples=[]
  for i in 73:
   var p=a.lerp(b,i/72.);var at=source_local(area,p);var high:float=state.field._covered_height(at.x,at.y)
   var clear=is_finite(high) and state.native.ally_ground_clear(source_world(area,p,high),.4967896938);okay=okay and clear
   if not clear:samples.append([p.x,p.y,high if is_finite(high) else null])
  var from=source_local(area,a);var to=source_local(area,b);var start=source_world(area,a,state.field._covered_height(from.x,from.y));var end=source_world(area,b,state.field._covered_height(to.x,to.y))
  var reachable:bool=state.native.can_reach_ally(start,end,.4967896938)
  check(okay and reachable,"Existing original Il bridge center crossing "+area+"/"+str(direction))
  crossing_rows.append({"area":area,"source_a":[a.x,a.y],"source_b":[b.x,b.y],"all73_body_samples_clear":okay,"reachable":reachable,"failed_samples":samples})
 state.body.queue_free();await physics_frame
func run():
 phase="WholeIlOwnerSupport";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SUPPORT_OUT));DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVIEW+phase))
 var paths=[get_script().resource_path,"scripts/forest/forest_east_host_il_bridge_owner.gd","scripts/forest/forest_freyja_art.gd","scripts/forest/forest_freyja_destination_art.gd","scripts/forest/forest_east_host_source_field.gd","scripts/forest/forest_east_host_source_context.gd","scripts/forest/crowd/army_runtime.gd","native/terrain_math/bin/libgoemon_terrain_math.macos.universal.dylib",BASE+"Frames/east_gate-field.json",BASE+"Frames/north_coast-field.json"]
 var before=Fresh.snapshot(paths);source_rows=read(BASE+"Binding Fixture/binding-review.json").bridge_unresolved
 check(Tour.Regions.private_source_context==null,"Whole-owner rehearsal starts without Host activation")
 game=load("res://scenes/forest_title.tscn").instantiate();game.settings_path="/tmp/east-whole-il-owner-%d.cfg"%OS.get_process_id();root.add_child(game);current_scene=game
 for i in 4:await process_frame
 game.find_child("ForestFalan",true,false).pressed.emit();game.choose_rogue_character(game.player.RogueRoster.KAZI_ID)
 game.settings.forest_level_up_cards=false;game.equipment_hub.enter_button.pressed.emit();game.model.team_progression.cards_enabled=false;game.tuning.invincible=true;game.player.set_auto_attack(false);game.camera_rig.set_process(false);game.camera_rig.set_process_unhandled_input(false)
 await open_area("east_gate");Owner.prepare(game.model.terrain)
 var deck:MeshInstance3D=game.world.find_child("IlRiverBridge",true,false).find_child("ArchivedGrassDeck",true,false)
 check(Owner.contract.deck_vertices_sha256==Owner.digest(deck.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].to_byte_array()),"Cached whole owner uses the exact actual normal East deck bytes")
 var east=candidate("east_gate");await support_cases("east_gate",east)
 for row:Dictionary in source_rows:
  if row.area!="east_gate" or row.cell[0]>450:continue
  var p=Vector2(row.cell[0]+row.offset[0],row.cell[1]+row.offset[1]);check(not east.native.ally_ground_clear(source_world("east_gate",p,6.),.4967896938),"Existing city rail remains blocked "+str(p))
 await open_area("north_coast")
 var valley=game.world.find_child("WindMeadowValley",true,false);var ground:ShaderMaterial
 for child in valley.get_children():
  if child is MeshInstance3D and child.material_override is ShaderMaterial:ground=child.material_override;break
 var whole=Owner.build(valley,"north_coast",ground);check(whole.find_child("ExistingIlRailsAndPosts",true,false)!=null,"North reuses the complete existing rail and post builder")
 var north=candidate("north_coast");await support_cases("north_coast",north)
 var at=source_local("north_coast",Vector2(556.5,233));await fixed_capture("north-complete-existing-master",game.model.world_point(at+Vector2(14,-10))+Vector3.UP*13.,game.model.world_point(at)+Vector3.UP*1.,"Private whole-master projection with exact deck support; Host remains unloaded")
 whole.queue_free();await physics_frame;check(Tour.Regions.private_source_context==null,"Whole owner rehearsal keeps process context null")
 check(not Host.ready(read("res://build/Other Files/Asset Toolkit/East Gate Region/Village Props/Cliff Audit/Source Context Audit/Prototype/field100-restore.json")),"Whole owner rehearsal keeps default Host unready")
 var changed=Fresh.changed(before);check(changed.is_empty(),"Whole owner rehearsal inputs stayed frozen")
 var report={"checks":checks,"failures":errors,"observations":observations,"master":Owner.contract,"support_projection":support_reviews,"source_cases":support_rows,"crossings":crossing_rows,"exports":support_exports,"captures":captures,"source_hashes":before,"source_changed":changed,"scope":"PRIVATE complete existing East master reused in North, actual deck support and Native/body/collision/centerline diagnostics. No Host install, actual player/pet crossing, scene handoff, global water change or app export."}
 var file=FileAccess.open(SUPPORT_OUT+"whole-il-owner-support-review.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("WHOLE_IL_OWNER_SUPPORT checks=",checks," failures=",errors," source_samples=",support_rows.size()," crossings=",crossing_rows.size())
 east.clear();north.clear();Owner.reset();await finish()
