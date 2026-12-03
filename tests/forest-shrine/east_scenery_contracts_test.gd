extends SceneTree
const Trees=preload("res://scripts/forest/forest_east_native_trees.gd")
const Preview=preload("res://tests/forest-shrine/east_source100_rounded_leaf_candidate.gd")
const Party=preload("res://scripts/forest/forest_south_kili_population.gd")
const Routes=preload("res://scripts/forest/forest_explore_routes.gd")
const Region=preload("res://scripts/forest/forest_east_region.gd")
class ModelDouble extends Node:
 var falan_area="interior"
 var falan_floor=32469
 var seed_value=1
 var falan_scale=1.
class GameDouble extends RefCounted:
 const FalanTour=preload("res://scripts/forest/forest_falan_tour.gd")
 var model=ModelDouble.new()
 var explorer_npcs={"actors":[]}
class NamePopulation extends RefCounted:
 static var payload:Dictionary={}
 static func data()->Dictionary:return payload
class NameWaves extends "res://scripts/forest/forest_waves.gd":
 func spawn_enemy(_variant:int,point:Vector3,_source:int=-1,skin:int=0)->Dictionary:return{"id":901,"skin":skin,"pos":point}
var checks=0
var errors=[]
func check(value:bool,label:String):
 checks+=1
 if not value:errors.append(label);push_error(label)
func _initialize():run.call_deferred()
func run():
 Trees.Base.Art.load_east();var g:Dictionary=Trees.Base.Art.data().graphics["10074"];var mesh:Mesh=Trees.mesh(10074,g);var preview:Mesh=Trees.Traced.compact_branch_grid(Preview.mesh(10074),g,Trees.data().graphics["10074"])
 check(mesh!=null and mesh.get_meta("east_rounded_leaf_volume",false),"Existing production owner selects10074volume")
 if mesh==null:quit(1);return
 check(mesh==Trees.mesh(10074,g),"Production10074mesh is cached")
 var arrays:Array=mesh.get_meta("east_cpu_arrays");var reference:Array=preview.get_meta("east_cpu_arrays");var maximum=0.
 check(arrays.size()==reference.size(),"Production keeps reviewed surface count")
 for slot in arrays.size():
  check(arrays[slot][Mesh.ARRAY_TEX_UV]==reference[slot][Mesh.ARRAY_TEX_UV]and arrays[slot][Mesh.ARRAY_INDEX]==reference[slot][Mesh.ARRAY_INDEX],"Reviewed UV/index channels remain exact "+str(slot))
  var points:PackedVector3Array=arrays[slot][Mesh.ARRAY_VERTEX];var expected:PackedVector3Array=reference[slot][Mesh.ARRAY_VERTEX]
  check(points.size()==expected.size(),"Reviewed vertex count remains exact "+str(slot))
  for index in points.size():maximum=maxf(maximum,points[index].distance_to(expected[index]));assert(points[index].is_finite())
 check(maximum<.00005,"Production geometry matches the reviewed fit and unchanged wood")
 var paint:ShaderMaterial=mesh.surface_get_material(3);var texture:Texture2D=paint.get_shader_parameter("source_paint");var imported=texture.get_image()
 if imported.is_compressed():imported.decompress()
 imported.convert(Image.FORMAT_RGBA8);var original=Image.load_from_file(Trees.ROOT+"10074-rounded-leaf.png");var pixel_ok=imported.get_size()==original.get_size()
 for y in original.get_height():
  for x in original.get_width():
   if original.get_pixel(x,y).a>.5:pixel_ok=pixel_ok and imported.get_pixel(x,y)==original.get_pixel(x,y)
 check(pixel_ok,"Cached texture preserves every opaque prepared leaf pixel")
 var zone={"id":901,"groups":[["contract",100]],"maximum":1};var group={"raw":["","","","0","0"],"members":[[7,4,4,100]],"details":[{"enemy":"41291"}]}
 var old_rng=RandomNumberGenerator.new();old_rng.seed=724;var old_bags={};var legacy=Party.group_from_data(zone,old_bags,old_rng,{"contract":group})
 var new_rng=RandomNumberGenerator.new();new_rng.seed=724;var new_bags={};var newer=group.duplicate(true);newer.details=[{"enemy_id":"41291"}];var modern=Party.group_from_data(zone,new_bags,new_rng,{"contract":newer})
 check(legacy==[[7,4,"41291","contract"]]and modern==legacy,"Both recorded enemy-key contracts preserve exact party identity and level")
 check(old_rng.state==new_rng.state and JSON.stringify(old_bags)==JSON.stringify(new_bags),"Enemy-key compatibility preserves shuffle bags and RNG state")
 var model=preload("res://scripts/forest/forest_model.gd").new();model.falan_area="interior";model.falan_floor=0;var waves=NameWaves.new(model)
 NamePopulation.payload={"species":[{"skin":0,"name":"Generic"}],"groups":{"contract":{"details":[{"enemy":"9999","name":"Wrong"},{"enemy":"41291","name":"Legacy original"}]}}}
 var legacy_enemy=waves.spawn_regional_member(NamePopulation,{"id":901,"source_party_contract":true},[0,4,"41291","contract"],Vector3.ZERO,true)
 NamePopulation.payload.groups.contract={"source_members":[{"enemy_id":"9999","name":"Wrong"},{"enemy_id":"41291","name":"Modern original"}]}
 var modern_enemy=waves.spawn_regional_member(NamePopulation,{"id":901,"source_party_contract":true},[0,4,"41291","contract"],Vector3.ZERO,true)
 check(legacy_enemy.enemy_name=="Legacy original"and modern_enemy.enemy_name=="Modern original","Real spawn name consumer matches original enemy ID in either recorded schema")
 check(legacy_enemy.source_enemy==modern_enemy.source_enemy and legacy_enemy.source_group==modern_enemy.source_group and legacy_enemy.level==modern_enemy.level and legacy_enemy.max_hp==modern_enemy.max_hp and legacy_enemy.damage_scale==modern_enemy.damage_scale,"Name restoration preserves source identity, levels and combat stats")
 var saved=Routes.catalog;Routes.catalog=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/explore-access.json"));var game=GameDouble.new();game.model.set_meta("falan_links",[])
 var gates=Routes.candidates(game);var gate=gates.filter(func(row):return str(row.actor)=="1102771")
 check(gate.size()==1 and gate[0].target==100 and gate[0].landing==Vector2i(455,108),"Interior32469keeps its original source100return without an interior frame")
 check(Region.source_point(100,Vector2i(455,108))==Vector2(267,114),"Original source100arrival projection stays exact")
 Routes.catalog=saved;game.model.free()
 var file=FileAccess.open(Preview.ROOT+"publication-contracts.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"maximum_geometry_difference_m":maximum,"source_hashes":{"NativeTrees":FileAccess.get_sha256("res://scripts/forest/forest_east_native_trees.gd"),"Party":FileAccess.get_sha256("res://scripts/forest/forest_south_kili_population.gd"),"Routes":FileAccess.get_sha256("res://scripts/forest/forest_explore_routes.gd")},"scope":"Focused geometry/cache/pixel, source-key/bag and real destination projection contracts. Canonical rendered maps, source crossings and full-population performance remain separate."},"  "));file.close();print("EAST_SCENERY_CONTRACTS checks=",checks," failures=",errors.size());quit(errors.size())
