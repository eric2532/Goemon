extends "res://tests/forest-shrine/elsa_map_review.gd"
## Direct loads for matched art review; crossings use the ordinary Explore handler.
const RUINS_OUT="res://build/Other Files/Asset Toolkit/Falan Ruins/"

func run():
 print("RUINS_START")
 var phase="before" if "--before" in OS.get_cmdline_user_args() else "hybrid"
 capture_output=RUINS_OUT+phase+"/"
 await setup_review_game()
 print("RUINS_SETUP")
 var points=[[97,32,"entrance"],[97,42,"entrance-walls"],[98,125,"south-gate"],[118,92,"landmark"],[96,84,"fountain"],[80,76,"broken-palace"],[129,92,"east-ruins"],[82,60,"west-ruins"],[102,100,"gardens"],[96,135,"exit"]]
 if "--route" in OS.get_cmdline_user_args():points=[[97,32,"entrance"],[97,42,"entrance-walls"],[118,92,"landmark"],[96,135,"exit"]]
 if "--delivery" in OS.get_cmdline_user_args():points=[[97,32,"entrance"],[91,48,"turret"],[97,42,"entrance-walls"],[123,104,"central-dome"],[118,92,"landmark"],[96,135,"exit"]]
 if "--pilot" in OS.get_cmdline_user_args():points=[[91,48,"turret"],[97,42,"entrance-walls"]]
 for point in points:
  var cell=Original.safe_cell(59510,Vector2i(point[0],point[1]))
  var at=Original.source_point(59510,cell)
  if game.model.falan_floor!=59510:
   Tour.travel(game,Original.layout(59510),{"arrival":at,"yaw":0.,"velocity":Vector3.ZERO})
   for i in 6:await physics_frame
  if phase=="before":restore_original_art()
  await position_at(at)
  game.falan_crossing_position=Vector2.INF
  for view in 2:
   game.camera_rig.yaw=0. if view==0 else -PI*.25
   game.camera_rig.pitch=game.COMBAT_CAMERA_PITCH
   game.camera_rig.distance=game.ViewPreferences.CAMERA_DEFAULT
   game.camera_rig.current_distance=game.camera_rig.combat_distance()
   game.camera_rig.reset_follow()
   for i in 12:await process_frame
   if DisplayServer.get_name()!="headless":
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(capture_output+point[2]+"-%d.png"%view)
  print("RUINS_VIEW ",phase," ",point[2]," ",cell)
 if "--crossings" in OS.get_cmdline_user_args():await ruins_crossings()
 print("RUINS_REVIEW checks=",checks," failures=",failures)
 await finish()

func ruins_crossings():
 var at=Original.source_point(59511,Vector2i(19,19))
 Tour.travel(game,Original.layout(59511),{"arrival":at,"yaw":0.,"velocity":Vector3.ZERO})
 for i in 6:await physics_frame
 await cross(59510)
 check(game.model.falan_floor==59510,"Normal time-passage entrance reaches the ruins")
 check(game.player.position.distance_to(game.model.world_point(Original.source_point(59510,Vector2i(97,32)),.15))<.6,"Original ruins entrance landing")
 await position_at(Original.source_point(59510,Vector2i(96,137)))
 await cross(59500)
 check(game.model.falan_floor==59500,"Normal ruins exit reaches the forest")

func restore_original_art():
 var scenery=load("res://scripts/forest/forest_elsa_scenery.gd")
 var hybrid=load("res://scripts/forest/forest_falan_ruins_hybrid.gd")
 for row in hybrid.data().meshes:
  for node in game.find_children(row.name,"MeshInstance3D",true,false):node.visible=false
 var reference={};var original_meshes={}
 for token in ["175"]+hybrid.data().fits.keys():
  var row:Dictionary=scenery.props.groups[token]
  var g={"rect":row.rect,"origin":row.origin,"cut":[row.master],"edges":row.edges}
  reference[token]=scenery.Fit.transformed(scenery.relief_shape(g,scenery.prop_textures[int(row.page)][0],scenery.prop_textures[int(row.page)][1],row.edges),scenery.Fit.native_coastal_frame())
  var candidate=scenery.meshes.get("prop:"+token+":ruins")
  if candidate!=null:original_meshes[candidate]=reference[token]
 for node in game.find_children("*","MultiMeshInstance3D",true,false):
  var token=String(node.name).trim_prefix("ElsaOriginalObject_").get_slice("@",0)
  if original_meshes.has(node.multimesh.mesh):node.multimesh.mesh=original_meshes[node.multimesh.mesh];node.visible=true
  elif reference.has(token):node.multimesh.mesh=reference[token];node.visible=true
