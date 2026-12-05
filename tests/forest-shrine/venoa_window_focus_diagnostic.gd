extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var longer=OS.get_cmdline_user_args().has("--long-focus")
 print("FOCUS_INITIAL server=",DisplayServer.get_name()," no_focus=",root.get_flag(Window.FLAG_NO_FOCUS)," visible=",root.visible," mode=",root.mode," focused=",DisplayServer.window_is_focused()," id=",root.get_window_id()," position=",root.position," size=",root.size)
 root.title="Cross Gate scenery focus diagnostic";root.show()
 if longer:
  root.move_to_center()
  var label=Label.new();label.text="Cross Gate source-window focus diagnostic";label.position=Vector2(80,80);label.add_theme_font_size_override("font_size",30);root.add_child(label)
 root.grab_focus()
 var until=Time.get_ticks_msec()+(300000 if longer else 60000);var next_log=0
 print("FOCUS_READY server=",DisplayServer.get_name()," position=",root.position," size=",root.size)
 while Time.get_ticks_msec()<until:
  await process_frame
  if Time.get_ticks_msec()>=next_log:
   print("FOCUS_TICK no_focus=",root.get_flag(Window.FLAG_NO_FOCUS)," focused=",DisplayServer.window_is_focused()," root=",root.has_focus()," visible=",root.visible," position=",root.position);next_log=Time.get_ticks_msec()+5000
 quit()
