extends RefCounted
## Private source-context reuse of the existing connected cliff owner.
const Cliffs=preload("res://scripts/forest/forest_original_cliffs.gd")
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const ROOT="res://build/Other Files/Asset Toolkit/East Gate Region/Scenery Pass2026-12-02/Forest137Study/Candidate/"
static var prepared:Dictionary={}
static func digest(bytes:PackedByteArray)->String:
 var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(bytes);return hash_.finish().hex_encode()
static func data()->Dictionary:
 if prepared.is_empty():prepared=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"))
 return prepared
static func apply(game,override:Dictionary={})->Dictionary:
 var record=data() if override.is_empty() else override;var id=Maps.runtime_id(11032);var state:Dictionary=Maps.state(id,game.model.seed_value)
 assert(game.model.falan_floor==id and digest(state.raw)==record.source_raw_sha256 and digest(state.bits)==record.source_walk_sha256,"Private cliff review needs the exact current TreeSea source/walk")
 var context:Dictionary=record.context.duplicate(true)
 context.profiles=record.profiles;context.graphics=record.graphics;context.cap_paint=record.cap_paint
 var image=Image.load_from_file(record.get("texture_path",ROOT+"paint.png"));image.generate_mipmaps();context.texture=ImageTexture.create_from_image(image)
 var placements=[];var cells:int=state.size.x*state.size.y
 for row:Array in record.placements:
  var cell=Vector2i(row[0],row[1]);var serial=int(row[2]);var g:Dictionary=Maps.Art.data().graphics[str(serial)]
  assert(g.rgba_sha256==record.graphics[str(serial)].rgba_sha256 and not Maps.open(state.bits,state.size,cell))
  placements.append([1,0,Vector2.ZERO,serial,cells+cell.y*state.size.x+cell.x,cell])
 var originals=[];var count_=0
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",-1))
  if serial<13720 or serial>13755:continue
  count_+=node.multimesh.instance_count;originals.append([node.get_parent(),node]);node.get_parent().remove_child(node)
 assert(count_==record.placements.size(),"Keep every original cliff placement in the private replacement")
 var root=Node3D.new();root.name="PrivateTreeSeaCliffMass";game.world.map_features.add_child(root)
 var begin=Time.get_ticks_usec()
 Cliffs.build(root,placements,state.size,state.bits,state.origin,11032,Vector2i.ZERO,context)
 assert(root.get_meta("recovered_cliff_cells").size()==record.placements.size(),"No source cell was added or omitted by connected reconstruction")
 return {"root":root,"originals":originals,"placements":count_,"original_batches":originals.size(),"mass_chunks":root.get_meta("recovered_cliff_chunks"),"triangles":root.get_meta("recovered_cliff_triangles"),"setup_ms":(Time.get_ticks_usec()-begin)/1000.}
static func restore(replacement:Dictionary):
 replacement.root.get_parent().remove_child(replacement.root);replacement.root.free()
 for row:Array in replacement.originals:row[0].add_child(row[1])
