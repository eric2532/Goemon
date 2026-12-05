extends SceneTree
## Prepare immutable connected cliff chunks; original maps continue to own gameplay.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Cliffs=preload("res://scripts/forest/forest_original_cliffs.gd")
const ROOT="res://assets/maps/falan/east_region/treesea_cliffs/"
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/TreeSea Ground Trace/"
func _initialize():run.call_deferred()
func sha(bytes:PackedByteArray)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()
func run():
 var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"data.json"));var rows={}
 var inputs=data.source_inputs.duplicate()
 inputs["tools/bake_east_treesea_cliffs.gd"]=FileAccess.get_sha256("res://tools/bake_east_treesea_cliffs.gd")
 inputs[ROOT.trim_prefix("res://")+"data.json"]=FileAccess.get_sha256(ROOT+"data.json")
 var material=Maps.Forms.Fort.material(Color(data.stone_tone),false)
 for key in data.maps:
  var source=int(key);var id=Maps.runtime_id(source);var state=Maps.state(id);var record:Dictionary=data.maps[key]
  assert(sha(state.raw)==record.source_raw_sha256 and sha(state.bits)==record.source_walk_sha256,"Keep original TreeSea layout/walk")
  var context:Dictionary=data.context.duplicate(true);context.profiles=data.profiles;context.graphics=data.graphics;context.cap_paint=data.cap_paint;context.texture=load(ROOT+"paint.png")
  var placements=[];var cells=state.size.x*state.size.y
  for row in record.placements:
   var cell=Vector2i(row[0],row[1]);assert(not Maps.open(state.bits,state.size,cell));placements.append([1,0,Vector2.ZERO,int(row[2]),cells+cell.y*state.size.x+cell.x,cell])
  var node=Node3D.new();node.name="TreeSeaNativeCliffs"
  Cliffs.build(node,placements,state.size,state.bits,state.origin,source,Vector2i.ZERO,context)
  assert(node.get_meta("recovered_cliff_cells").size()==placements.size(),"Retain every original cliff cell")
  var open_vertices=0;var bounds=AABB();var first=true
  for child:MeshInstance3D in node.get_children():
   child.owner=node
   child.mesh.surface_set_material(0,material)
   var a=child.mesh.surface_get_arrays(0)
   for local:Vector3 in a[Mesh.ARRAY_VERTEX]:
    var p=child.position+local;var cell=Vector2i(floori((p.x-state.origin.x+1.5)/3.),floori((p.z-state.origin.y+1.5)/3.))
    if Maps.open(state.bits,state.size,cell):
     var dx=fposmod(p.x-state.origin.x+1.5,3.);var dz=fposmod(p.z-state.origin.y+1.5,3.)
     if minf(minf(dx,3.-dx),minf(dz,3.-dz))>.001:open_vertices+=1
   var box=child.transform*child.mesh.get_aabb();bounds=box if first else bounds.merge(box);first=false
  assert(open_vertices==0,"Cliff relief must stay out of original walkable cells")
  node.set_meta("treesea_native_cliffs",source);node.set_meta("source_raw_sha256",record.source_raw_sha256);node.set_meta("source_walk_sha256",record.source_walk_sha256);node.set_meta("source_inputs",inputs)
  var packed=PackedScene.new();assert(packed.pack(node)==OK);assert(ResourceSaver.save(packed,ROOT+key+".scn",ResourceSaver.FLAG_COMPRESS)==OK)
  rows[key]={"placements":placements.size(),"chunks":node.get_child_count(),"triangles":node.get_meta("recovered_cliff_triangles"),"bounds":var_to_str(bounds),"open_walk_vertices":open_vertices,"scene_sha256":FileAccess.get_sha256(ROOT+key+".scn")}
  node.free();print("TREESEA_BAKED ",key," ",rows[key])
 var report={"records":rows,"source_inputs":inputs,"default_active":false,"scope":"Six original source maps, all native cliff cells and original walk clearances. Prepared static geometry only; current playable enrollment and per-map visual/crossing checks remain required."}
 for path in [OUT+"six-map-preparation.json",ROOT+"bake.json"]:
  var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 quit()
