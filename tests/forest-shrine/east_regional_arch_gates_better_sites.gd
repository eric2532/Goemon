extends "res://tests/forest-shrine/east_regional_arch_gates_review.gd"
## Reconstruct only the verified old arch/gate renderer for matched before views; production stays active.
var visual_boxes:Array[AABB]=[]
func family_root()->String:return ARCH_REGION+"Better Sites/"
func census_file()->String:return ARCH_REGION+"Better Sites/review-census.json"
func sites_file()->String:return ARCH_REGION+"Better Sites/region-review-sites.json"
func family_source_paths()->Array:return super.family_source_paths()+["tests/forest-shrine/east_regional_arch_gates_better_sites.gd"]
func load_entry(source:int,entry:Vector2i)->bool:
 var loaded=await super.load_entry(source,entry)
 if not loaded:return false
 visual_boxes.clear();collect_camera_canopies(-1);visual_boxes.append_array(camera_canopies)
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial in appearance_ids():
   if not after():
    var g:Dictionary=Maps.Art.data().graphics[str(serial)];node.multimesh.mesh=Maps.Forms.mesh(serial,Maps.Forms.kind(serial,false,g),g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial))
   continue
  if not Maps.Art.data().graphics.has(str(serial)):continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var kind=Maps.Forms.kind(serial,false,g)
  if kind not in ["prop","pillar","ruin_wall","wall","room_wall","building","fence","parapet"]:continue
  var bounds=node.multimesh.mesh.get_aabb()
  if bounds.size.y<.7:continue
  for i in node.multimesh.instance_count:visual_boxes.append((node.global_transform*node.multimesh.get_instance_transform(i))*bounds)
 observations.append({"supplemental_arch/gate_source":source,"old_renderer_scene_reconstruction":not after(),"production_assets_changed":false,"visual_obstacle_bounds":visual_boxes.size(),"scope":"Conservative canopy/upright-prop bounds reject obvious visual occlusion; actual image review still required. Original player/camera collision is unchanged."})
 return true
func feature_sightline(camera:Camera3D,target:Vector3,bounds:AABB)->Dictionary:
 var result=super.feature_sightline(camera,target,bounds)
 if not result.clear:return result
 for obstacle:AABB in visual_boxes:
  var hit=obstacle.intersects_segment(camera.global_position,target)
  if hit!=null and not bounds.grow(.05).has_point(hit):
   result.clear=false;result.visual_obstacle=var_to_str(obstacle);return result
 return result

func prepared_mesh(serial:int,g:Dictionary)->Mesh:
 var result=super.prepared_mesh(serial,g)
 if after()or serial not in[11331,11332]:return result
 var other=11331 if serial==11332 else 11332
 var shift=Vector3(12. if serial==11332 else -12.,0,0);var graphic:Dictionary=Maps.Art.data().graphics[str(other)]
 var native=Arches.mesh(other,graphic);var old=Maps.Forms.mesh(other,Maps.Forms.kind(other,false,graphic),graphic,Maps.Art.solid_texture(int(graphic.page)),false,Maps.Forms.east_fallback_owned(other));var shell=Maps.Forms.Street.Harbor.structure();var bounds=native.get_aabb().merge(old.get_aabb());bounds.position+=shift;shell.box(bounds)
 return Maps.Forms.Tina.join(result,shell.finish(),Transform3D.IDENTITY)
