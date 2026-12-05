extends SceneTree
const Enemies=preload("res://scripts/forest/survival_enemy_catalog.gd")
const UI=preload("res://scripts/forest/balance_lab_ui.gd")
func _initialize():
	var banks={}
	for entry in Enemies.build().values():banks[entry.bank.resource_path]=banks.get(entry.bank.resource_path,0)+1
	var report={"enemies":Enemies.build().values().map(func(entry):return {"key":entry.key,"label":entry.label,"source":entry.search}),"boss_fights":UI.Data.CustomWaves.boss_fights().map(func(spec):return {"key":spec.key,"name":spec.name}),"unavailable_enemies":Enemies.excluded,"unavailable_boss_fights":UI.Data.CustomWaves.unavailable_boss_fights(),"banks":banks}
	var path="res://build/Other Files/Asset Toolkit/Mixed Waves/roster-coverage.json"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(report,"\t"));file.close()
	print("SURVIVAL_ROSTER_INVENTORY enemies=",Enemies.build().size()," boss_fights=",UI.Data.CustomWaves.boss_fights().size()," unavailable=",Enemies.excluded.size()," banks=",banks)
	quit()
