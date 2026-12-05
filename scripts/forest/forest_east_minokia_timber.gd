extends RefCounted
## Original west gate and distinct three-/four-log masonry screens, prepared offline.
const East=preload("res://scripts/forest/forest_east_region_art.gd")
const Gates=preload("res://scripts/forest/forest_east_il_gate_parts.gd")
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Profiles=preload("res://scripts/forest/forest_east_fallback_families.gd")
const Tiles=preload("res://assets/maps/original_crossgate/building-surfaces.gd")
const ROOT="res://assets/maps/falan/east_region/minokia_timber/"
const IDS=[11079,11147,11148]
static var catalog:Dictionary={}
static var meshes:Dictionary={}
static func data()->Dictionary:
 if catalog.is_empty():catalog=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return catalog
static func owns(cell:Vector2i,serial:int)->bool:
 for item:Dictionary in data().placements:
  if int(item.serial)==serial and cell==Vector2i(item.cell[0],item.cell[1]):return true
 return false
static func validate(row:Dictionary):
 assert(row.size==Vector2i(200,200))
 for item in [[row.raw,data().source_raw_sha256],[row.bits,data().source_walk_sha256]]:
  var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(item[0]);assert(hash_.finish().hex_encode()==item[1],"Original Minokia timber map/walk")
 for p:Dictionary in data().placements:
  var i=int(p.cell[1])*row.size.x+int(p.cell[0]);assert(row.raw.decode_u16(20+(row.size.x*row.size.y+i)*2)==int(p.serial))
static func mesh(serial:int,g:Dictionary)->Mesh:
 if meshes.has(serial):return meshes[serial]
 var row:Dictionary=data().graphics[str(serial)];assert(row.source_rgba_sha256==g.rgba_sha256 and row.origin==g.origin and row.footprint==g.footprint)
 var result:Mesh=load(ROOT+str(serial)+".res");assert(result.get_meta("native_minokia_timber",0)==serial and result.get_meta("source_rgba_sha256")==g.rgba_sha256)
 for path in result.get_meta("source_inputs"):assert(FileAccess.get_sha256(path)==result.get_meta("source_inputs")[path],"Rebuild stale Minokia timber: "+path)
 meshes[serial]=result;return result
static func paint(serial:int,name_:String):
 var row:Dictionary=data().graphics[str(serial)]
 return East.PreparedSkin.new([Rect2(0,0,row.size[0],row.size[1]),-Vector2(row.origin[0],row.origin[1]),Vector2.ONE,0],load(ROOT+str(serial)+"-"+name_+".png"),.045)
static func structure():
 var skin=East.PreparedSkin.new([],load("res://assets/maps/original_crossgate/building-surfaces.png"),.045);skin.tiles=Tiles.TILES.duplicate();skin.tiles.stone=Tiles.TILES.tina_ruin_stone;skin.tiles.cap=Tiles.TILES.tina_ruin_stone;skin.tiles.gold=Tiles.TILES.tina_ruin_stone
 skin.pitches={"stone":1.2,"cap":1.2,"tina_hollow_bark":1.8,"tina_log_end":1.};return skin
static func build(serial:int)->Mesh:
 var row:Dictionary=data().graphics[str(serial)]
 if serial==11079:return Gates.build(serial,row,ROOT)
 var g={"origin":row.origin,"rect":[0,0,row.size[0],row.size[1]]};var feet=[]
 for p:Array in row.feet:feet.append(Gates.point(Vector2(p[0],p[1]),0.,g))
 var x:Vector3=feet[2]-feet[1];var z:Vector3=feet[1]-feet[0];var w=x.length();var d=z.length();var pose=Transform3D(Basis(x.normalized(),Vector3.UP,z.normalized()),feet[0])
 var stone=structure();var unused_local_paint=paint(serial,"stone-front")
 for column in 3:
  var high=float(row.columns[column]);var count_=ceili(high/.48)
  for course in count_:
   var low=course*.48;var top=minf(high,(course+1)*.48)-.012;var half=(w/3.-.018)*.5;var width_depth=d*.5-.008
   var rings=[Vector3(half-.025,low,width_depth-.025),Vector3(half,low+.035,width_depth),Vector3(half,top-.035,width_depth),Vector3(half-.025,top,width_depth-.025)]
   Profiles.profile(stone,unused_local_paint,rings,Vector3(w*(column+.5)/3.,0,d*.5),.045)
 var masonry=East.transformed_existing(stone.finish(),pose);var stone_material=masonry.surface_get_material(0).duplicate();stone_material.set_shader_parameter("base_color",Color(row.stone_tint[0],row.stone_tint[1],row.stone_tint[2]));masonry.surface_set_material(0,stone_material);var logs=structure();var cuts=[]
 for item:Dictionary in row.logs:
  var base=pose*Vector3(w*float(item.along),0,d*float(item.across));var ground_pixel=(base.z-base.x)*8.-float(row.origin[1]);var high=(ground_pixel-float(item.pixel[1]))*.045;var bottom=float(item.base)
  assert(high>bottom+.8,"Native log has exposed vertical body")
  var local=structure();Forms.Tina.timber_log(local,Vector3.ZERO,Vector3.BACK,high-bottom,float(item.radius),"tina_hollow_bark","tina_log_end")
  var model=East.transformed_existing(local.finish(),Transform3D(Basis(Quaternion(Vector3.BACK,Vector3.UP)),base+Vector3.UP*(bottom+high)*.5))
  var arrays:Array=model.get_meta("east_cpu_arrays")[0]
  for i in arrays[Mesh.ARRAY_VERTEX].size():
   logs.surface.set_normal(arrays[Mesh.ARRAY_NORMAL][i]);logs.surface.set_uv(arrays[Mesh.ARRAY_TEX_UV][i]);logs.surface.set_uv2(arrays[Mesh.ARRAY_TEX_UV2][i]);logs.surface.add_vertex(arrays[Mesh.ARRAY_VERTEX][i])
  var top=base+Vector3.UP*high;var pixel=Vector2((top.x+top.z)*32./3.-float(row.origin[0]),(top.z-top.x)*8.-top.y/.045-float(row.origin[1]));assert(pixel.distance_to(Vector2(item.pixel[0],item.pixel[1]))<.02,"Original cut-end center remains exact")
  cuts.append({"pixel":item.pixel,"world":var_to_str(top),"radius":item.radius,"base":bottom,"height":high})
 var timber=logs.finish();var stone_front=paint(serial,"stone-fill");var bark_front=paint(serial,"bark-front");var eye=Vector3(-1,.72,1).normalized()
 for pair in [[masonry,stone_front],[timber,bark_front]]:
  var arrays:Array=pair[0].get_meta("east_cpu_arrays")[0]
  for i in arrays[Mesh.ARRAY_VERTEX].size():
   var n:Vector3=arrays[Mesh.ARRAY_NORMAL][i]
   if n.dot(eye)>.18 and n.y<.7:pair[1].projected_vertex(arrays[Mesh.ARRAY_VERTEX][i]+n*.012,n,arrays[Mesh.ARRAY_VERTEX][i])
 var result=East.combine([masonry,timber,stone_front.finish(),bark_front.finish()]);result.set_meta("physical_surface_count",2);result.set_meta("native_cut_centers",cuts);return result
