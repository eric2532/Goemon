extends RefCounted
## Immutable OriginalCliffs chunks; existing map owner retains collision and travel.
const ROOT="res://assets/maps/falan/east_region/treesea_cliffs/"
const SOURCES=[11032,11033,11034,11035,11036,11037]
static var scenes={}
static var manifest={}
static func sha(bytes:PackedByteArray)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()
static func instantiate(source:int,state:Dictionary)->Node3D:
 if source not in SOURCES:return null
 if manifest.is_empty():
  manifest=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"bake.json"))
  for path in manifest.source_inputs:assert(FileAccess.get_sha256("res://"+path)==manifest.source_inputs[path],"Rebuild stale TreeSea cliff source: "+path)
 var row:Dictionary=manifest.records[str(source)]
 if not scenes.has(source):
  assert(FileAccess.get_sha256(ROOT+str(source)+".scn")==row.scene_sha256,"Preserve prepared TreeSea geometry")
  scenes[source]=load(ROOT+str(source)+".scn")
 var node:Node3D=scenes[source].instantiate()
 assert(node.get_meta("source_raw_sha256")==sha(state.raw)and node.get_meta("source_walk_sha256")==sha(state.bits),"Keep exact original TreeSea map/walk")
 assert(node.get_meta("recovered_cliff_cells").size()==int(row.placements),"Keep every original TreeSea cliff footprint")
 return node
