extends "res://tests/forest-shrine/east_regional_timber_review.gd"
const Village=preload("res://scripts/forest/forest_east_village_props.gd")
func family_root()->String:return "res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Frame Trace/"
func family_source_paths()->Array:return super.family_source_paths()+["scripts/forest/forest_tina_street_details.gd","scripts/forest/forest_east_village_props.gd","tests/forest-shrine/east_stockade_frame_trace.gd"]
func counts_and_anchors(row:Dictionary):
 var result=super.counts_and_anchors(row);var records=[]
 for node:MultiMeshInstance3D in game.world.map_features.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(node.get_meta("source_graphic",0))
  if serial not in [11140,11141,11142,11143,11145,11146,11149,11152]:continue
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var mesh:Mesh=node.multimesh.mesh;var poses=[]
  for i in node.multimesh.instance_count:poses.append(var_to_str(node.multimesh.get_instance_transform(i)))
  var record={"serial":serial,"kind":Maps.Forms.kind(serial,false,g),"count":node.multimesh.instance_count,"bounds":var_to_str(mesh.get_aabb()),"poses":poses,"rgba_sha256":g.rgba_sha256,"rect":g.rect,"origin":g.origin,"footprint":g.footprint}
  if serial in Maps.Forms.Street.WALLS:
   var old:Mesh=Maps.Forms.Street.wall_mesh(serial,g);var fitted:Mesh=Village.village_measured(old)
   check(mesh==Maps.Forms.mesh(serial,record.kind,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial)),"Actual43600wall uses OriginalMapSolids recipe "+str(serial))
   check(mesh.get_aabb().is_equal_approx(old.get_aabb()),"Actual wall retains unscaled Harbor bounds "+str(serial))
   check(is_equal_approx(fitted.get_aabb().size.y/old.get_aabb().size.y,.045/Maps.Forms.Street.Harbor.PIXEL_HEIGHT),"Existing joined-village fit restores0.045m/pixel "+str(serial))
   var straight=true
   for i in node.multimesh.instance_count:straight=straight and node.multimesh.get_instance_transform(i).basis.is_equal_approx(Basis.IDENTITY)
   check(straight,"No later instance scale corrects the wall height "+str(serial))
   record.harbor_m_per_pixel=Maps.Forms.Street.Harbor.PIXEL_HEIGHT;record.original_map_m_per_pixel=Maps.Forms.HEIGHT_PER_PIXEL;record.fitted_bounds=var_to_str(fitted.get_aabb());record.height_ratio=fitted.get_aabb().size.y/old.get_aabb().size.y
  records.append(record)
 observations.append({"actual_adjoining_stockade_renderers":records,"scope":"Read-only43600trace. Candidate bounds are computed from the existing joined-village fitting helper; no scene swap or production changes."});return result
