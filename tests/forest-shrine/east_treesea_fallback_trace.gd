extends SceneTree
## Trace existing TreeSea batches to source art and dispatch; no scenery replacement.
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/TreeSea Ground Trace/"
func _initialize():run.call_deferred()
func run():
 var scene=Node3D.new();root.add_child(scene)
 var state:Dictionary=Maps.state(11032);var raw=state.raw.duplicate();var walk=state.bits.duplicate()
 var obstacles=Maps.build(scene,11032);var records={}
 for serial in [13746,13723,15022]:
  var g:Dictionary=Maps.Art.data().graphics[str(serial)];var family=Maps.Forms.kind(serial,false,g);var instances=0;var batches=0;var mesh:Mesh
  for node:MultiMeshInstance3D in scene.find_children("*","MultiMeshInstance3D",true,false):
   if int(node.get_meta("source_graphic",-1))!=serial:continue
   mesh=node.multimesh.mesh;instances+=node.multimesh.instance_count;batches+=1
  assert(mesh!=null,"Trace the actual source-owned TreeSea batch")
  var expected=Maps.Forms.mesh(serial,family,g,Maps.Art.solid_texture(int(g.page)),false,Maps.Forms.east_fallback_owned(serial) or family=="prop"and Maps.EastArt.minor_prop_allowed(serial,g))
  assert(mesh==expected,"Identify the actual unchanged dispatch result")
  var material:ShaderMaterial=mesh.surface_get_material(0);var texture:Texture2D=material.get_shader_parameter("base_texture");var arrays=mesh.surface_get_arrays(0)
  var texture_path=texture.resource_path;var page=Image.load_from_file(ProjectSettings.globalize_path(texture_path));var transparent=0;var opaque=0
  if page!=null:
   for y in range(int(g.rect[1]),int(g.rect[1]+g.rect[3])):
    for x in range(int(g.rect[0]),int(g.rect[0]+g.rect[2])):
     if page.get_pixel(x,y).a<.5:transparent+=1
     else:opaque+=1
  records[str(serial)]={"family":family,"instances":instances,"batches":batches,"bounds":var_to_str(mesh.get_aabb()),"surfaces":mesh.get_surface_count(),"surface0_vertices":arrays[Mesh.ARRAY_VERTEX].size(),"texture":texture_path,"alpha_cutout":material.get_shader_parameter("alpha_cutout"),"actual_texture_crop_transparent":transparent,"actual_texture_crop_opaque":opaque,"source_rgba_sha256":g.rgba_sha256,"source_origin":g.origin,"source_size":[g.rect[2],g.rect[3]],"source_footprint":g.footprint,"same_actual_dispatch_mesh":true}
 assert(state.raw==raw and state.bits==walk,"Trace leaves original map/walk unchanged")
 var f=FileAccess.open(OUT+"live-dispatch.json",FileAccess.WRITE);f.store_string(JSON.stringify({"source":11032,"records":records,"checks":7,"failures":0,"obstacle_count":obstacles.size(),"source_unchanged":true,"scope":"Headless source renderer/texture/geometry trace only. No gameplay crossing, visual or FPS acceptance; no production scenery change."},"  "));f.close()
 scene.free();print("TREESEA_FALLBACK_TRACE checks=7 failures=0");quit()
