extends "res://tests/forest-shrine/bluecg_pet_recovery_test.gd"
## Same real controls/native owner as the recovery fixture; new source forms only.
var current_review_keys=["puk3:755","joy-ex:967","ch1:459","puk3:538"]
func representative_keys()->Array:return current_review_keys
func review_hovering_target()->bool:return false
func start_mode(mode:String):
 await super.start_mode(mode)
 print("ELF_MODE_INPUT_STATE ",mode," playing=",game.playing," phase=",game.model.phase," ordinary_pause=",game.ordinary_pause," paused=",game.paused," transition=",game.transitioning," hp=",game.player.hp," settings=",game.settings_open," roster=",game.rogue_roster_open," dialogue=",is_instance_valid(game.dialogue)," equipment=",is_instance_valid(game.equipment_hub))
func spawn_target(point:Vector3,skin:int=2):
 # Original bandit body overlaps the hovering Gyarados. The grounded mouse is
 # below its source body; do not extend attack range/body just for the review.
 return super.spawn_target(point,skin)
func snapshot(stem:String,only_pet:String=""):
 var layer=CanvasLayer.new();root.add_child(layer)
 var caption=Label.new();layer.add_child(caption);caption.position=Vector2(410,120)
 caption.add_theme_font_size_override("font_size",18);caption.add_theme_color_override("font_outline_color",Color.BLACK);caption.add_theme_constant_override("outline_size",6)
 caption.text="Recovered 精靈族 | PROVISIONAL world sizes\n"+(Pets.label(Pets.skin(only_pet))+" beside player"if not only_pet.is_empty()else "Normal camera / original client art / existing controls")
 if "-idle-"in stem:
  ticks(240);game.crowd.army.presentation.tick(4.0)
  for moment in 3:
   ticks(21);await super.snapshot("elf-"+stem+"-settled-%d"%moment,only_pet)
 else:await super.snapshot("elf-"+stem,only_pet)
 layer.queue_free()
func review_categories():
 game.show_pet_loadout();await frames(3)
 var panel=game.pet_loadout_panel
 check(is_instance_valid(panel),"Actual pet menu opens")
 if not is_instance_valid(panel):return
 for group in ["精靈族","灰熊厲害","贊助","野獸系","昆蟲系"]:
  panel.filter(group);await frames(2)
  var visible=0
  for skin in Pets.COUNT:
   var expected=Pets.listed(skin) and (Pets.category(skin)==group or (group in Pets.ACQUISITION_FILTERS and Pets.family(skin)==group))
   check(panel.cards[skin].visible==expected,"Actual category card membership: "+group+"/"+Pets.key(skin))
   if expected:visible+=1
  check(visible>0,"Category contains the combined original and recovered roster: "+group)
  if group=="精靈族":
   for key_ in representative_keys():check(panel.cards[Pets.skin(key_)].visible,"New source elf appears in unified menu: "+key_)
   await RenderingServer.frame_post_draw
   if DisplayServer.get_name()!="headless":check(root.get_texture().get_image().save_png(RECOVERY_OUT+"elf-unified-race-menu.png")==OK,"Captured actual unified elf menu")
 game.close_pet_loadout();await frames(3)
 stop_regular_ticks()
func run():
 create_timer(600).timeout.connect(func():printerr("ELF_BATCH_REVIEW_TIMEOUT");quit(1))
 cfg="/tmp/bluecg-elf-review-%d.cfg"%OS.get_process_id()
 DirAccess.make_dir_recursive_absolute(RECOVERY_OUT);root.size=Vector2i(1280,800)
 if FileAccess.file_exists(LEDGER):ledger=JSON.parse_string(FileAccess.get_file_as_string(LEDGER))
 await start_mode("explore")
 await review_categories()
 var selected=[]
 for skin in range(2532,Pets.COUNT):selected.append(Pets.key(skin))
 for start in range(0,selected.size(),5):await lifecycle(selected.slice(start,mini(start+5,selected.size())),start/5)
 var review_keys=current_review_keys.duplicate();var explore_factors={}
 for key_ in review_keys:
  current_review_keys=[key_];await representatives("explore");explore_factors[key_]=mode_results["explore"]
 await close_mode()
 await start_mode("survival")
 for key_ in review_keys:
  current_review_keys=[key_];await representatives("survival")
  var consistent=explore_factors[key_]==mode_results["survival"]
  check(consistent,"New source form retains identical scale in both actual modes: "+key_)
  record(key_,"explore_survival_scale",consistent,"Same provisional per-form size in actual Explore/Survival. Original world size unverified.")
 save_ledger();await close_mode()
 print("BLUECG_ELF_BATCH_REVIEW_RESULT checks=",checks," failures=",failures," lifecycle_forms=",tested," source_size_verified=false")
 quit(1 if failures else 0)
