extends SceneTree
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const OUT="res://build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/route-seed-diagnostic.json"
func _initialize():run.call_deferred()
func digest(value:Variant)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(value));return h.finish().hex_encode()
func run():
 var rows=[]
 for source in [33000,43000]:
  var first=Maps.links(Maps.runtime_id(source),90824);var second=Maps.links(Maps.runtime_id(source),90825);var replay=Maps.links(Maps.runtime_id(source),90824)
  var fixed_a=first.filter(func(link):return not link.has("east_generator")and not link.has("east_generator_return"));var fixed_b=second.filter(func(link):return not link.has("east_generator")and not link.has("east_generator_return"))
  assert(digest(first)==digest(replay),"Same source seed preserves complete travel definitions")
  assert(digest(first)!=digest(second),"Generated links legitimately depend on the existing run seed")
  assert(digest(fixed_a)==digest(fixed_b),"Original fixed travel definitions stay exact across seed changes")
  rows.append({"source":source,"same_seed_replay_exact":true,"different_seed_changes_generated_links":true,"fixed_links_identical":true,"seeds":[90824,90825],"hashes":[digest(first),digest(second)],"links":first.size(),"fixed_links":fixed_a.size()})
 var file=FileAccess.open(OUT,FileAccess.WRITE);file.store_string(JSON.stringify({"checks":6,"failures":0,"maps":rows,"scope":"Controlled current-owner diagnostic only. Original before fixture did not record its run seed, so its two cross-run link-hash failures remain historical/unresolved comparisons. This proves seed dependence, not the exact historical seed or whole-route playthrough."},"  "));file.close();print("PLANTER_ROUTE_SEED_DIAGNOSTIC checks=6 failures=0");quit()
