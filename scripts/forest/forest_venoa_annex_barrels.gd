extends RefCounted
const Forms=preload("res://scripts/forest/forest_original_map_solids.gd")
const Village=preload("res://scripts/forest/forest_east_village_props.gd")
const Art=preload("res://scripts/forest/forest_original_map_art.gd")
const IDS=[10032]
static var prepared:Mesh
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial==10032 and g.origin==[-56.,-90.] and g.footprint==[1.,2.] and g.rgba_sha256=="d2e6a9f4085bdea3ad60e10aa74c73af98e886dfa9f35b414ae9023040d5fc79","Review changed original three-barrel source")
 if prepared!=null:return prepared
 # Existing three-cask layout already inverts the source foot pixels; only its height frame changes.
 prepared=Village.village_measured(Forms.Street.barrel_mesh(serial,Art.data().graphics[str(serial)]))
 for slot in prepared.get_surface_count():prepared.surface_set_material(slot,load("res://scripts/forest/forest_ruby_region_art.gd").annex_fence_surface(prepared.surface_get_material(slot)))
 prepared.set_meta("source_barrels",3);prepared.set_meta("height_frame","original-owner")
 return prepared
