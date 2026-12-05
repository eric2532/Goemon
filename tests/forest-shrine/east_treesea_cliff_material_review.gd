extends "res://tests/forest-shrine/east_treesea_cliff_review.gd"
const TRIAL="res://build/Other Files/Asset Toolkit/East Gate Region/Scenery Pass2026-12-02/Forest137Study/Native UV Trial/"
func review_path()->String:return TRIAL+"Stone Relief/"
func review_source_paths()->Array:
 return super.review_source_paths()+["tests/forest-shrine/east_treesea_cliff_material_review.gd","tools/prepare_east_treesea_cliff_material.py",TRIAL+"data.json",TRIAL+"paint.png","scripts/forest/forest_freyja_destination_art.gd","assets/materials/forest_stone.gdshader","assets/maps/falan/venoa_scenery/cliff_stone.png","assets/maps/falan/venoa_scenery/cliff_moss.png"]
func prepare_cliff()->Dictionary:
 var record=JSON.parse_string(FileAccess.get_file_as_string(TRIAL+"data.json"))
 record.context.wall_subdivisions=4;record.context.wall_relief_scale=.36;record.context.wall_relief_limit=.30;record.context.respect_source_cells=true
 var result=Cliff.apply(game,record)
 var material=preload("res://scripts/forest/forest_stone_fort.gd").material(Color("687760"),false)
 for node:MeshInstance3D in result.root.find_children("*","MeshInstance3D",true,false):node.material_override=material
 return result
func capture(label:String,source:int,stand:Vector2i,method:String):
 var id=Maps.runtime_id(source)
 stand=Vector2i(116,102)if "dense-0"in label else Vector2i(116,98)
 var at=Maps.point(id,stand);var target=Maps.point(id,Vector2i(112,102))
 check(camera_component.has(stand)and game.model.terrain.disk_clear(Vector3(at.x,0,at.y),.55),"Cliff detail stand stays in the original arrival-connected open component")
 await position_at(at)
 var toward=(target-at).normalized();game.camera_rig.yaw=atan2(-toward.x,-toward.y);game.camera_rig.pitch=.32;game.camera_rig.reset_follow()
 for i in 18:await physics_frame;game.camera_rig.update_camera(1./60.)
 game.camera_rig.camera.look_at(game.model.world_point(target,3.));game.camera_rig.camera.reset_physics_interpolation()
 await super.capture(label,source,stand,method+"; original cliff detail stand; same exact camera before/after")
