extends SceneTree
const Maps=preload("res://scripts/forest/forest_original_maps.gd")
const Parts=preload("res://scripts/forest/forest_east_ghana_stockade_parts.gd")
const Models=preload("res://scripts/forest/forest_east_ghana_stockade.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Stockade Preview/preparation.json"
func _initialize():run.call_deferred()
func run():
 var source:Dictionary=Models.data();var g:Dictionary=Maps.Art.data().graphics["11145"];var row:Dictionary=source.graphics["11145"];assert(g.rgba_sha256==row.source_rgba_sha256)
 var mesh:Mesh=Parts.build(g,row);assert(mesh.get_surface_count()==5 and mesh.get_meta("source_round_timber_count")==3)
 var edges={};var triangles=0
 for slot in mesh.get_surface_count():
  var arrays=mesh.surface_get_arrays(slot);var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];triangles+=points.size()/3
  for p:Vector3 in points:assert(p.is_finite())
  if slot==4:continue
  for i in range(0,points.size(),3):
   if(points[i+1]-points[i]).cross(points[i+2]-points[i]).length_squared()<.000000001:continue
   for j in 3:
    var a=str(Vector3i((points[i+j]*10000.).round()));var b=str(Vector3i((points[i+(j+1)%3]*10000.).round()));var key=a+":"+b if a<b else b+":"+a;edges[key]=edges.get(key,0)+1
 for count_ in edges.values():assert(count_%2==0,"Closed original stone and round-log physical sections")
 var prior:Mesh=Parts.Village.village_measured(Maps.Forms.Street.wall_mesh(11145,g));assert(prior.get_aabb().grow(.005).encloses(mesh.get_aabb()),"Keep original wall XZextent and fitted height envelope")
 var errors=[]
 for cut:Dictionary in mesh.get_meta("native_cut_centers"):
  var p:Vector3=cut.world_center;var pixel:Vector2=cut.native_pixel;var source_x=-float(g.origin[0])+(p.x+p.z)*32./3.;var source_y=-float(g.origin[1])+(p.z-p.x)*8.-(p.y+float(mesh.get_meta("native_source_low_height")))/.045
  var error=Vector2(source_x,source_y).distance_to(pixel);errors.append(error);assert(error<.02,"Original cut-end centers match both source pixel axes")
 var hashes={}
 for path in [get_script().resource_path,"res://tools/prepare_east_ghana_stockade.py","res://scripts/forest/forest_east_ghana_stockade_parts.gd","res://scripts/forest/forest_east_village_props.gd","res://scripts/forest/forest_tina_street_details.gd","res://scripts/forest/forest_tina_building_details.gd","res://scripts/forest/forest_tina_harbor_details.gd","res://scripts/forest/forest_falan_proportions.gd","res://scripts/forest/forest_coastal_mesh.gd","res://scripts/forest/forest_falan_building_shapes.gd","res://assets/maps/falan/flora/bark.png","res://assets/maps/falan/tina/wall-outlines.json","res://assets/maps/original_crossgate/building-surfaces.gd","res://assets/maps/original_crossgate/building-surfaces.png",Models.ROOT+"data.json",Maps.Art.ROOT+Maps.Art.data().pages[int(g.page)]]:hashes[path]=FileAccess.get_sha256(path)
 mesh.set_meta("source_inputs",hashes);mesh.set_meta("source_rgba_sha256",g.rgba_sha256);mesh.set_meta("native_ghana_stockade",11145)
 var path=Models.ROOT+"11145.res";assert(ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)==OK);var saved:Mesh=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
 for slot in mesh.get_surface_count():assert(var_to_bytes(saved.surface_get_arrays(slot))==var_to_bytes(mesh.surface_get_arrays(slot)),"Exact saved Ghana stockade arrays")
 var f=FileAccess.open(OUT,FileAccess.WRITE);f.store_string(JSON.stringify({"checks":9,"failures":0,"triangles":triangles,"surfaces":5,"bounds":var_to_str(mesh.get_aabb()),"closed_physical_slots":[0,1,2,3],"native_cut_centers":mesh.get_meta("native_cut_centers"),"cut_xy_errors_pixels":errors,"source_hashes":hashes,"resource_sha256":FileAccess.get_sha256(path),"scope":"Original crop/placement, finite/closed physical volume, fitted source envelope, native cut centers on both axes and exact save/reload. Actual-map visual/crossing checks required."},"  "));f.close();print("GHANA_STOCKADE_PREPARED checks=9 failures=0 triangles=",triangles);quit()
