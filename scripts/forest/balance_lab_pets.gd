extends HBoxContainer

const Pets=preload("res://scripts/forest/pet_catalog.gd")
const Balance=preload("res://scripts/forest/pet_balance.gd")
var game
var selected=""
var target_slot=0
var slots:Array[Button]=[]
var entries:ItemList
var search:LineEdit
var race:OptionButton
var title:Label
var fields:VBoxContainer
var status:Label
var assign:Button

func _ready():
 name="BalanceLabPets"
 size_flags_vertical=Control.SIZE_EXPAND_FILL
 add_theme_constant_override("separation",18)
 var browse=VBoxContainer.new();browse.custom_minimum_size.x=300;add_child(browse)
 search=LineEdit.new();search.placeholder_text="Search pet name or source ID";browse.add_child(search)
 race=OptionButton.new();browse.add_child(race)
 for group in Pets.categories():race.add_item(group)
 entries=ItemList.new();entries.size_flags_vertical=Control.SIZE_EXPAND_FILL;entries.fixed_icon_size=Vector2i(36,36);browse.add_child(entries)
 search.text_changed.connect(func(_words):refresh_entries())
 race.item_selected.connect(func(_index):refresh_entries())
 entries.item_selected.connect(func(index):selected=entries.get_item_metadata(index);refresh_editor())
 var editor=VBoxContainer.new();editor.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(editor)
 var heading=Label.new();heading.text="Assigned pets · click a slot to edit or replace it";editor.add_child(heading)
 var pack=HFlowContainer.new();editor.add_child(pack)
 for i in Pets.MAX_ACTIVE:
  var slot=Button.new();slot.toggle_mode=true;slot.custom_minimum_size=Vector2(118,62);slot.expand_icon=true;slot.add_theme_constant_override("icon_max_width",32)
  slot.pressed.connect(select_slot.bind(i));pack.add_child(slot);slots.append(slot)
 var actions=HBoxContainer.new();editor.add_child(actions)
 assign=Button.new();assign.text="Assign to slot 1";actions.add_child(assign);assign.pressed.connect(assign_selected)
 var remove=Button.new();remove.text="Remove from slot";actions.add_child(remove);remove.pressed.connect(remove_slot)
 title=Label.new();title.add_theme_font_size_override("font_size",21);editor.add_child(title)
 var note=Label.new();note.text="Edits save automatically as this pet's defaults in Explore and Survival.\nBlank gains keep original growth; entered gains add each level after Lv 1.
Attack speed uses percentage points. Size: 100% is original; range 10–200%, with no level growth.\nDefense reduces incoming damage by Defense / (100 + Defense).";note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;editor.add_child(note)
 var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;editor.add_child(scroll)
 fields=VBoxContainer.new();fields.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(fields)
 status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;editor.add_child(status)
 var loadout=Pets.sanitized(game.settings.forest_pet_loadout)
 if not loadout.is_empty():selected=loadout[0]
 refresh_slots();refresh_entries();refresh_editor()

func refresh_slots():
 var pack=Pets.sanitized(game.settings.forest_pet_loadout)
 target_slot=mini(target_slot,mini(pack.size(),Pets.MAX_ACTIVE-1))
 for i in slots.size():
  var filled=i<pack.size()
  slots[i].text="%d · %s"%[i+1,pet_name(pack[i]) if filled else "Empty"]
  slots[i].icon=Pets.portrait(Pets.skin(pack[i])) if filled else null
  slots[i].set_pressed_no_signal(i==target_slot);slots[i].disabled=i>pack.size()
 assign.text="Assign to slot %d"%(target_slot+1)
 assign.disabled=selected.is_empty() or selected in pack

func pet_name(key:String)->String:return Pets.display_name(Pets.skin(key),game.settings.forest_pet_names)

func refresh_entries():
 entries.clear()
 var query=search.text.to_lower().strip_edges()
 var exact_key=Pets.skin(query)>=0
 var words=Array(query.split(" ",false))
 var group=race.get_item_text(race.selected)
 for i in Pets.COUNT:
  if not Pets.listed(i):continue
  if group!="All" and Pets.category(i)!=group and not (group in Pets.ACQUISITION_FILTERS and Pets.family(i)==group) and not (group=="Aura & effects" and Pets.effect(i)):continue
  var key=Pets.key(i);var label=pet_name(key)
  if exact_key and key!=query:continue
  var haystack=(label+" "+key+" "+Pets.category(i)).to_lower()
  if not words.all(func(word):return word in haystack):continue
  var at=entries.add_item(label,Pets.portrait(i));entries.set_item_metadata(at,key);entries.set_item_tooltip(at,label+"\n"+key)
  if selected==key:entries.select(at)

func select_slot(index:int):
 target_slot=index
 var pack=Pets.sanitized(game.settings.forest_pet_loadout)
 if index<pack.size():selected=pack[index]
 refresh_slots();refresh_editor()

func assign_selected():
 if selected.is_empty():return
 var pack=Pets.sanitized(game.settings.forest_pet_loadout)
 if selected in pack:return
 if target_slot==pack.size():pack.append(selected)
 else:pack[target_slot]=selected
 save_pack(pack)

func remove_slot():
 var pack=Pets.sanitized(game.settings.forest_pet_loadout)
 if target_slot>=pack.size():return
 pack.remove_at(target_slot)
 if save_pack(pack):
  selected=pack[mini(target_slot,pack.size()-1)] if not pack.is_empty() else ""
  refresh_editor()

func save_pack(pack:Array)->bool:
 var previous=game.settings.forest_pet_loadout
 game.settings.forest_pet_loadout=pack
 if game.save_settings()!=OK:
  game.settings.forest_pet_loadout=previous;status.text="Could not save the assigned pets. Previous selection retained.";return false
 status.text="Assigned pets saved. Play draft or Play stock to use this pack."
 refresh_slots();return true

func refresh_editor():
 for child in fields.get_children():fields.remove_child(child);child.queue_free()
 refresh_slots()
 title.text="Choose a pet" if selected.is_empty() else pet_name(selected)+" · "+selected
 if selected.is_empty():return
 var grid=GridContainer.new();grid.columns=4;grid.add_theme_constant_override("h_separation",14);grid.add_theme_constant_override("v_separation",12);fields.add_child(grid)
 for text in ["Stat","Base at Lv 1","Added per level",""]:
  var label=Label.new();label.text=text;grid.add_child(label)
 var pet_key=selected
 var stock=Balance.defaults(pet_key)
 var saved:Dictionary=game.settings.forest_pet_balance.get(selected,{})
 for row in [Balance.SIZE_FIELD]+Balance.FIELDS:
  var label=Label.new();label.text=row[1];label.custom_minimum_size.x=150;grid.add_child(label)
  var edits=[]
  for growth in [false,true]:
   if growth and row==Balance.SIZE_FIELD:
    var unused=Label.new();unused.text="—";grid.add_child(unused);continue
   var field:String=row[0]+("_per_level" if growth else "")
   var input=LineEdit.new();input.name=field;input.custom_minimum_size.x=132;input.text=str(saved[field]) if saved.has(field) else ("" if growth else str(stock[field]));input.placeholder_text="Original curve" if growth else "";grid.add_child(input)
   input.tooltip_text="Original: %s"%stock[field]
   input.text_submitted.connect(func(_value):commit(input,pet_key,field,0.0 if growth else row[2],row[3]))
   input.focus_exited.connect(func():
    if input.is_inside_tree():commit(input,pet_key,field,0.0 if growth else row[2],row[3]))
   edits.append(input)
  var reset=Button.new();reset.text="Reset";grid.add_child(reset)
  reset.pressed.connect(func():
   var next=game.settings.forest_pet_balance.duplicate(true)
   if next.has(pet_key):
    next[pet_key].erase(row[0]);next[pet_key].erase(row[0]+"_per_level")
    if next[pet_key].is_empty():next.erase(pet_key)
   if save_stats(next):
    for input in edits:input.text="" if str(input.name).ends_with("_per_level") else str(stock[input.name]))

func commit(input:LineEdit,pet_key:String,field:String,low:float,high:float):
 if input.is_queued_for_deletion():return
 var words=input.text.strip_edges();var value=float(words)
 if words.is_empty() and field.ends_with("_per_level"):
  var next=game.settings.forest_pet_balance.duplicate(true)
  if next.has(pet_key):
   next[pet_key].erase(field)
   if next[pet_key].is_empty():next.erase(pet_key)
  save_stats(next);return
 if not words.is_valid_float() or not is_finite(value) or value<low or value>high:
  status.text="Enter a number from %s to %s. Previous value retained."%[low,high];return
 var next=game.settings.forest_pet_balance.duplicate(true)
 next.get_or_add(pet_key,{})[field]=value
 save_stats(next)

func save_stats(next:Dictionary)->bool:
 var previous:Dictionary=game.settings.forest_pet_balance
 if previous==next:return true
 game.settings.forest_pet_balance=Balance.sanitize(next)
 if game.save_settings()!=OK:
  game.settings.forest_pet_balance=previous;status.text="Could not save pet defaults. Previous values retained.";return false
 status.text="Saved defaults for %s. These follow this pet when you change slots or restart."%pet_name(selected)
 return true
