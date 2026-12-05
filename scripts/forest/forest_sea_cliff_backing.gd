extends RefCounted
const Cliffs=preload("res://scripts/forest/forest_original_cliffs.gd")
const Indoor=preload("res://scripts/forest/forest_falan_interior.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const FLOORS=[15005,15003,15004]
static func cells(source:int)->Dictionary:
 assert(source in FLOORS)
 var owner=load("res://scripts/forest/forest_ruby_region_art.gd")
 if owner.caves.is_empty():owner.caves=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/black_prayer/region-cave-walls.json"))
 var info=Indoor.floor_info(source);var size_:Vector2i=info[0];var bits:PackedByteArray=info[2].hex_decode();var pools=Indoor.RoomArt.pool_tiles(source,size_);var result={};var profiles=Cliffs.data()
 for row in owner.caves.maps[str(source)]:
  var cell=Vector2i(row[0],row[1]);var serial=int(row[2]);assert(Rect2i(Vector2i.ZERO,size_).has_point(cell),"Original cliff cell within source map")
  if not profiles.has(str(serial)) or float(profiles[str(serial)].height)<3.:continue
  var g:Dictionary=Art.data().graphics[str(serial)];assert(g.footprint==[1.,1.],"Review any wider source sea-cliff footprint")
  if Indoor.open_cell(bits,size_,cell.x,cell.y) or Indoor.RoomArt.is_pool(pools,size_,cell):continue
  result[cell]=[6.21,serial,cell]
 return result
static func build(root:Node3D,source:int)->Node3D:
 assert(root.find_child("SourceSeaCliffBacking",true,false)==null,"One source backing per sea floor")
 var confirmed=cells(source);var info=Indoor.floor_info(source);var origin:Vector2=info[1];var holder=Node3D.new();holder.name="SourceSeaCliffBacking";root.add_child(holder)
 # Only unseen rock interiors reach the existing source-height ceiling; original front profiles remain intact.
 var context={"profiles":Cliffs.data(),"graphics":Art.data().graphics,"texture":Cliffs.texture(),"cap_paint":Cliffs.cap_paint,"minimum_crown_fraction":1.,"respect_source_cells":true}
 var chunks={};var cache={};var material:Material
 for cliff in root.find_children("RubyRegionNativeCaveWall_*","MultiMeshInstance3D",true,false):
  material=cliff.material_override;break
 assert(material!=null,"Reuse the actual active sea stone surface")
 for cell:Vector2i in confirmed:
  var p=origin+Vector2(cell)*3.;var key=Vector2i(floori(p.x/48.),floori(p.y/48.))
  if not chunks.has(key):chunks[key]=[]
  chunks[key].append(cell)
 for key:Vector2i in chunks:
  var node=MeshInstance3D.new();node.name="SourceRockJoin_%d_%d"%[key.x,key.y];node.position=Vector3(key.x*48.,0,key.y*48.)
  node.mesh=Cliffs.section_mesh(confirmed,chunks[key],Vector3(origin.x,0,origin.y)-node.position,cache,context);node.material_override=material;holder.add_child(node)
 holder.set_meta("source_cells",confirmed.keys());holder.set_meta("source_map",source)
 return holder
