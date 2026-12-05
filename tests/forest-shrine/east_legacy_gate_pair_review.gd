extends "res://tests/forest-shrine/east_legacy_arch_gate_review.gd"
const Timber=preload("res://scripts/forest/forest_east_minokia_timber.gd")
const Counterpart=preload("res://scripts/forest/forest_east_gate_11080.gd")
func family_root()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates/Legacy Gate Pair/"
func pieces()->Array:return [[11075,Vector2i(60,71)],[11079,Vector2i(60,72)]]if review_area=="il_village"else[[11079,Vector2i(65,64)],[11080,Vector2i(68,64)]]
func original_gate()->Node3D:return game.world.find_child("IlVillageTimberGate"if review_area=="il_village"else"AlyutSouthGate",true,false)
func gate_model(serial:int,g:Dictionary)->Mesh:
 if serial==11079:return Timber.mesh(serial,g)
 if serial==11080:return Counterpart.mesh(g)
 return Models.mesh(serial,g)
func expected_gate_model(serial:int,g:Dictionary)->Mesh:return gate_model(serial,g)if after()or serial==11075 else Props.mesh(serial)
func preferred_gate_views()->Array:return [Vector2i(63,73),Vector2i(61,70)]if review_area=="il_village"else[Vector2i(66,66),Vector2i(66,60)]
func original_road_pair()->Array:return super.original_road_pair()if review_area=="il_village"else[Vector2i(66,66),Vector2i(66,62)]
func duplicate_gate_box(_node:MultiMeshInstance3D,pose:Transform3D)->bool:
 if review_area!="alyut":return false
 for side in[-1,1]:
  if pose.is_equal_approx(Transform3D(Basis.IDENTITY.scaled(Vector3(.82,3.3,.82)),Vector3(0,1.65,side*4.5))):return true
  if pose.is_equal_approx(Transform3D(Basis.IDENTITY.scaled(Vector3(2.55,3.8,.24)),Vector3(-1.3,1.9,side*4.35))):return true
  for height in[1.2,2.7]:
   if pose.is_equal_approx(Transform3D(Basis.IDENTITY.scaled(Vector3(2.47,.14,.12)),Vector3(-1.3,height,side*4.21))):return true
 return false
func extra_gate_source_paths()->Array:
 var paths=["tests/forest-shrine/east_legacy_arch_gate_review.gd","scripts/forest/forest_east_minokia_timber.gd",Timber.ROOT+"data.json",Timber.ROOT+"11079.res","scripts/forest/forest_east_gate_11080.gd","tools/prepare_east_gate_11080.py","tools/prepare_east_gate_11080.gd"]
 for name in DirAccess.get_files_at(Counterpart.ROOT):
  if name.get_extension()in["res","json","png"]:paths.append(Counterpart.ROOT+name)
 return paths
