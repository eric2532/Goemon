extends SceneTree
## Fallback-only paint control; whole-stone cave mode intentionally replaces projection.
const Owner=preload("res://scripts/forest/forest_ruby_region_art.gd")
const Finish=preload("res://scripts/forest/forest_venoa_cliff_material.gd")
const OUT="res://build/Other Files/Asset Toolkit/Venoa Scenery 2026-12-04/Sea Cave Approach/Source Paint/"
func _initialize():
 create_timer(120).timeout.connect(func():printerr("VENOA_SOURCE_PAINT_TIMEOUT");quit(1))
 run.call_deferred()
func shot(name:String)->Image:
 for i in 8:await process_frame
 RenderingServer.force_draw(false);await process_frame
 var result=root.get_texture().get_image();result.convert(Image.FORMAT_RGBA8);assert(result.save_png(OUT+name+".png")==OK)
 return result
func run():
 root.size=Vector2i(512,512);root.msaa_3d=Viewport.MSAA_DISABLED;root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED;root.use_taa=false
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 Owner.caves=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/black_prayer/region-cave-walls.json"))
 var scene=Node3D.new();root.add_child(scene);var camera=Camera3D.new();scene.add_child(camera);camera.current=true;camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.far=10000
 var findings=[]
 for serial in [12537,13000]:
  var g:Dictionary=Owner.caves.graphics[str(serial)];var original:ShaderMaterial=Owner.cave_mesh(serial).surface_get_material(0)
  var frame:Transform3D=original.get_shader_parameter("falan_source_frame");var h=Owner.Fit.HORIZONTAL;var v=Owner.Fit.VERTICAL;var ray=Vector3(1,16./v,1)
  var inverse=Basis(Vector3(h,8,ray.x),Vector3(0,-v,ray.y),Vector3(-h,8,ray.z)).inverse();var points=[]
  for pixel in [Vector2.ZERO,Vector2(0,g.rect[3]),Vector2(g.rect[2],g.rect[3]),Vector2(g.rect[2],0)]:points.append(frame.affine_inverse()*(inverse*Vector3(pixel.x+g.origin[0],pixel.y+g.origin[1],0)))
  var normal=(frame.basis.inverse()*ray).normalized()
  if (points[2]-points[0]).cross(points[1]-points[0]).dot(normal)<0:points.reverse()
  var surface=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in [0,1,2,0,2,3]:surface.set_normal(normal);surface.set_uv(Vector2.ZERO);surface.add_vertex(points[i])
  var node=MeshInstance3D.new();node.mesh=surface.commit();scene.add_child(node);node.material_override=original
  var center:Vector3=(points[0]+points[2])*.5;camera.position=center+normal*5000;camera.look_at(center,Vector3.UP);camera.size=maxf(points[0].distance_to(points[1]),points[1].distance_to(points[2]))*1.08
  var before=await shot(str(serial)+"-before")
  var clone=ShaderMaterial.new();var clone_shader=Shader.new();clone_shader.code=original.shader.code;clone.shader=clone_shader
  for uniform in original.shader.get_shader_uniform_list():
   var value=original.get_shader_parameter(uniform.name)
   if value!=null:clone.set_shader_parameter(uniform.name,value)
  node.material_override=clone;var control=await shot(str(serial)+"-control")
  if before.get_data()!=control.get_data():printerr("VENOA_SOURCE_PAINT_CONTROL_DIFF ",serial);quit(1);return
  node.material_override=Finish.material(original,serial>=13000);var after=await shot(str(serial)+"-after")
  var a=before.get_data();var b=after.get_data();var max_delta=0;var changed=0;var covered=0;var background=before.get_pixel(0,0)
  var interior_delta=0;var silhouette_changes=0;var edge_changes=0
  for y in before.get_height():
   for x in before.get_width():
    var painted=before.get_pixel(x,y)!=background
    if painted:covered+=1
    if painted!=(after.get_pixel(x,y)!=background):silhouette_changes+=1
    var offset=(y*before.get_width()+x)*4;var delta=0
    for channel in 4:delta=maxi(delta,absi(int(a[offset+channel])-int(b[offset+channel])))
    if delta<=1:continue
    var edge=false
    for dy in range(-2,3):
     for dx in range(-2,3):
      if before.get_pixel(clampi(x+dx,0,511),clampi(y+dy,0,511))==background:edge=true
    if edge:edge_changes+=1
    else:interior_delta=maxi(interior_delta,delta)
  if covered<10000:printerr("VENOA_SOURCE_PAINT_FAIL insufficient source paint coverage");quit(1);return
  for i in a.size():
   var delta=absi(int(a[i])-int(b[i]));max_delta=maxi(max_delta,delta)
   if delta>1:changed+=1
  print("VENOA_SOURCE_PAINT ",serial," max_channel_delta=",max_delta," channels_over_one=",changed)
  findings.append({"serial":serial,"max_channel_delta":max_delta,"channels_over_one":changed,"covered_pixels":covered,"unchanged_shader_control_equal":true,"interior_max_delta":interior_delta,"silhouette_changes":silhouette_changes,"filtered_cutout_edge_changes":edge_changes,"cutout_edge_radius_pixels":2})
  print("VENOA_SOURCE_PAINT_INTERIOR ",serial," max_delta=",interior_delta," silhouette_changes=",silhouette_changes," filtered_edge_pixels=",edge_changes," painted_pixels=",covered)
  if interior_delta>1 or silhouette_changes>0:
   printerr("VENOA_SOURCE_PAINT_FAIL native paint changed");quit(1);return
  node.queue_free();await process_frame
 var file=FileAccess.open(OUT+"review.json",FileAccess.WRITE);file.store_string(JSON.stringify(findings,"  "));file.close();print("VENOA_SOURCE_PAINT_PASS graphics=2");quit()
