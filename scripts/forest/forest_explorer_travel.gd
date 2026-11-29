extends RefCounted
## Direct travel uses each place's existing entrance.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Tour=preload("res://scripts/forest/forest_falan_tour.gd")
const East=preload("res://scripts/forest/forest_east_region.gd")

const HUBS={
 "city":"法蘭城", "castle":"里謝里雅堡",
 "freyja":"芙蕾雅 · 西門", "east_gate":"芙蕾雅 · 東門", "south_gate":"芙蕾雅 · 南門",
 "west_lakes":"芙蕾雅 · 西部湖區", "north_coast":"芙蕾雅 · 北岸", "south_lakes":"芙蕾雅 · 南部湖區",
 "il_village":"伊爾村", "laruka":"聖拉魯卡村", "alyut":"亞留特村", "venoa":"維諾亞村",
 "sokia_coast":"索奇亞 · 海岸", "sokia_desert":"索奇亞 · 沙漠",
 "kili":"奇利村", "ghana_road":"迦納南路", "ghana_north_road":"迦納北岸", "ghana":"迦納村",
 "tomato_road":"北方的山道", "tomato_farm":"蕃茄種植場",
}
const FIXED_ENTRANCES={
 400:["莎蓮娜 · 傑諾瓦與蒂娜道路",Vector2i(223,443)],
 4000:["傑諾瓦鎮",Vector2i(25,41)],
 4200:["蒂娜村",Vector2i(38,46)],
 402:["莎蓮娜 · 阿巴尼斯雪原",Vector2i(183,162)],
 4300:["阿巴尼斯村",Vector2i(37,70)],
 4400:["魔法大學",Vector2i(75,171)],
 32181:["亞斯提亞",Vector2i(94,66)],
 32193:["往山的礦路",Vector2i(33,39)],
 32194:["守護之花",Vector2i(23,23)],
 32183:["四方守護聖獸的回憶",Vector2i(26,33)],
 14017:["海賊的巢穴",Vector2i(3,18)],
 16510:["神獸古城",Vector2i(25,20)],
 16507:["黑色的祈禱",Vector2i(12,5)],
 24008:["詛咒的迷宮",Vector2i(8,7)],
 15000:["莎蓮娜海底洞窟",Vector2i(22,33)],
 15524:["峡之洞窟",Vector2i(16,19)],
 15517:["森林小路",Vector2i(39,15)],
 13002:["流星山丘",Vector2i(75,83)],
 3100:["哈貝魯村",Vector2i(49,83)],
 3355:["砂塵洞穴",Vector2i(7,21)],
 31807:["無名洞窟",Vector2i(36,24)],
 32197:["黑暗醫師的巢穴",Vector2i(12,65)],
 32468:["神秘花谷",Vector2i(24,7)],
 32469:["秘密花園",Vector2i(17,77)],
 1160:["魔女之家",Vector2i(15,13)],
 32014:["冒險者訓練中心",Vector2i(8,19)],
 15203:["海賊之島",Vector2i(45,31)],
 30001:["德威特島",Vector2i(262,408)],
 30010:["亞諾曼城",Vector2i(142,221)],
 30011:["尼維爾海村",Vector2i(23,62)],
 30012:["克瑞村",Vector2i(31,53)],
 30013:["摩頓村",Vector2i(92,42)],
 30002:["傑諾姆島",Vector2i(134,202)],
 30014:["雷歐娜村",Vector2i(58,83)],
 31955:["朝日村",Vector2i(62,42)],
 31956:["旭日村",Vector2i(42,63)],
 31957:["碧波鎮",Vector2i(38,11)],
 32016:["難民村",Vector2i(22,46)],
 32062:["死之島",Vector2i(23,26)],
 32152:["織之島",Vector2i(34,34)],
 32174:["小菇村",Vector2i(81,126)],
 32200:["弗利德島",Vector2i(86,159)],
 32203:["漢米頓商城",Vector2i(120,130)],
 32205:["漢米頓村",Vector2i(124,143)],
 32276:["哈那可半島",Vector2i(146,127)],
 32277:["亞紀城",Vector2i(39,65)],
 32282:["絲米村",Vector2i(50,35)],
 33000:["米內葛爾島",Vector2i(235,314)],
 33100:["阿凱魯法城",Vector2i(25,45)],
 33200:["阿凱魯法村",Vector2i(232,171)],
 33500:["坎那貝拉村",Vector2i(13,48)],
 43000:["庫魯克斯島",Vector2i(284,437)],
 43100:["哥拉爾鎮",Vector2i(175,105)],
 43500:["米諾基亞鎮",Vector2i(143,114)],
 43700:["雷克塔爾鎮",Vector2i(76,106)],
 43900:["麥尼村",Vector2i(62,83)],
 44100:["柯馬特依村",Vector2i(38,72)],
 46054:["無名島",Vector2i(36,14)],
 59520:["艾爾莎島",Vector2i(122,103)],
 59521:["艾夏島",Vector2i(190,116)],
 59522:["利夏島",Vector2i(93,62)],
 59501:["溫迪爾平原",Vector2i(224,68)],
 59500:["蓋雷布倫森林",Vector2i(108,124)],
 59510:["法蘭城遺跡",Vector2i(97,32)],
 59503:["布拉基姆高地",Vector2i(31,192)],
 59502:["梅布爾隘地",Vector2i(198,48)],
 59524:["丘斯特村",Vector2i(80,136)],
 59526:["辛梅爾",Vector2i(189,108)],
 59537:["精靈之下宮",Vector2i(103,76)],
 59670:["盡頭的風穴",Vector2i(176,139)],
}
const ALTERNATE_SITE_ENTRANCES=[11002,11005,15004,15594]
static var destinations:Dictionary={}

static func catalog()->Dictionary:
 if not destinations.is_empty():return destinations
 var titles={}
 for area in HUBS:destinations["land:"+area]={"title":HUBS[area],"area":area}
 for source in FIXED_ENTRANCES:
  var entrance:Array=FIXED_ENTRANCES[source]
  destinations["area:%d"%source]={"title":entrance[0],"source":source,"cell":entrance[1]}
  titles[entrance[0]]=true
 for port in Tour.Regions.Sokia.COAST_PORTS:
  if port[2]==13014:continue # Downhill end of the same path from 13002.
  var title:String=port[5].get_slice(" · ",0)
  destinations.get_or_add("area:%d"%port[2],{"title":title,"source":port[2],"cell":Vector2i(port[3],port[4])})
  titles[title]=true
 for site in Tour.Regions.Sites.SITES:
  if site[3]=="village" or site[2] in ALTERNATE_SITE_ENTRANCES:continue
  var title:String=site[1].get_slice(", ",0)
  if site[2]==47010:title="Imur Forest"
  destinations.get_or_add("site:%d"%site[2],{"title":title,"site":site})
 var generated=Maps.generated()
 var branches={}
 var ends={}
 for key in generated.SPECS:
  var spec:Dictionary=generated.SPECS[key]
  if not spec.end.is_empty():ends.get_or_add(spec.title,[]).append(spec.end[0])
 for key in generated.SPECS:
  var spec:Dictionary=generated.SPECS[key]
  var title:String=spec.title
  if titles.has(title) or title in ["通路","头目的～(略)"]:continue
  var follows:bool=spec.entry[0] in ends.get(title,[])
  if not branches.has(title) or (branches[title].follows and not follows):
   branches[title]={"key":key,"follows":follows}
 for title in branches:
  var key:String=branches[title].key
  destinations["dungeon:"+key]={"title":title,"branch":key}
 return destinations

static func options()->Array:
 var choices=[]
 for key in catalog():choices.append([key,destinations[key].title])
 return choices

static func open(game)->bool:
 if not game.playing or game.paused or game.transitioning or game.ordinary_pause or game.model.phase!="wave" or game.player.hp<=0 or Tour.area(game.model).is_empty():return false
 if not game.get_tree().has_meta("falan_venture"):return false
 var trigger=Label3D.new()
 game.show_boss_dialogue("區域旅行",[{"choices_only":true,"options":options()}],trigger,game.close_boss_dialogue)
 trigger.free()
 game.dialogue.chosen.connect(choose.bind(game))
 return true

static func choose(answer:String,game):
 if not is_instance_valid(game.dialogue) or game.dialogue.speaker!="區域旅行":return
 if answer=="cancel":game.close_boss_dialogue();return
 var destination:Dictionary=catalog().get(answer,{})
 if destination.is_empty():return
 var tree:SceneTree=game.get_tree()
 var seed_:int=game.model.seed_value
 var layout:Dictionary
 var arrival:Vector2
 if destination.has("area"):
  var area:String=destination.area
  layout=Tour.outdoor_layout(tree.get_meta("falan_venture"),area)
  arrival=Tour.Frontier.OUTSIDE_ARRIVAL.get(area,Tour.Regions.entry_point(area))
  if area=="city":arrival=Tour.Frontier.CITY_ARRIVAL.east_gate
  if area=="castle":arrival=Vector2(105,0)
 elif destination.has("site"):
  var site:Array=destination.site
  var outside:Vector2=Tour.Regions.frame(site[0]).inverse()*site[4]
  game.close_boss_dialogue()
  tree.remove_meta("falan_exit")
  Tour.enter_site(game,site[0],{"to":"freyja_site","site":site[2],"arrival":site[6],"yaw":game.camera_rig.yaw},outside)
  return
 elif destination.has("branch"):
  var generated=Maps.generated()
  var floor_:int=generated.floor_id(destination.branch,1)
  layout=Maps.layout(floor_)
  arrival=generated.landing(floor_,seed_,true)
 else:
  var source:int=destination.source
  if not East.can_travel_source(game,source,destination.cell):
   game.toast("入口暫時無法通行")
   return
  var floor_:int=game.explorer_clock.phase_floor(Maps.runtime_id(source))
  layout=Tour.Indoor.layout(floor_)
  var origin:Vector2=Tour.Indoor.floor_info(floor_,seed_)[1]
  var preferred=Maps.source_point(floor_,destination.cell,seed_) if Maps.owns(floor_) else origin+Vector2(destination.cell)*3.
  arrival=Tour.Indoor.safe_point(floor_,preferred,seed_)
 game.close_boss_dialogue()
 tree.remove_meta("falan_exit")
 tree.remove_meta("freyja_site_return")
 game.transitioning=true
 Tour.travel.call_deferred(game,layout,{"arrival":arrival,"yaw":game.camera_rig.yaw,"velocity":Vector3.ZERO})
