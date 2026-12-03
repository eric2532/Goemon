extends RefCounted
## Private setup-only adapter for the existing whole East Il bridge.
const Regions=preload("res://scripts/forest/forest_freyja_regions.gd")
const Art=preload("res://scripts/forest/forest_freyja_art.gd")
const Destination=preload("res://scripts/forest/forest_freyja_destination_art.gd")
class ReferenceModel extends RefCounted:
 var terrain
 func surface_height(x:float,z:float)->float:return terrain.height(x,z)
static var master:Node3D
static var source_heights={}
static var source_bounds=Rect2()
static var rail_boxes=[]
static var contract={}
static func digest(bytes:PackedByteArray)->String:
 var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(bytes);return hash_.finish().hex_encode()
static func reset():
 if is_instance_valid(master):master.free()
 master=null;source_heights.clear();source_bounds=Rect2();rail_boxes.clear();contract.clear()
static func transform_for(area:String)->Transform3D:
 var frame:Transform2D=Regions.frame(area).inverse()*Regions.frame("east_gate")
 return Transform3D(Basis(Vector3(frame.x.x,0,frame.x.y),Vector3.UP,Vector3(frame.y.x,0,frame.y.y)),Vector3(frame.origin.x,0,frame.origin.y))
static func collect_boxes(node:Node,pose:Transform3D=Transform3D.IDENTITY):
 if node is Node3D:pose=pose*node.transform
 if node is CollisionShape3D and node.shape is BoxShape3D:rail_boxes.append(pose*AABB(-node.shape.size*.5,node.shape.size))
 for child in node.get_children():collect_boxes(child,pose)
static func prepare(reference):
 assert(reference.variant=="east_gate" and not reference.get_meta("east_source100_context_private",false),"Whole Il owner requires immutable canonical East reference")
 var fingerprint=digest(reference.heights.to_byte_array())
 if is_instance_valid(master):
  assert(contract.reference_height_sha256==fingerprint,"Cached whole Il master cannot change reference terrain");return
 master=Node3D.new();master.name="Original100WholeIlBridge"
 Art.il_bridge(master,null,reference)
 var rails=Node3D.new();rails.name="ExistingIlRailsAndPosts";master.add_child(rails)
 var proxy=ReferenceModel.new();proxy.terrain=reference;Destination.il_canal_crossing(rails,proxy,"east_gate");collect_boxes(rails)
 var vertices:PackedVector3Array=master.find_child("ArchivedGrassDeck",true,false).mesh.get_meta("source_surface_arrays")[Mesh.ARRAY_VERTEX]
 var frame:Transform2D=Regions.frame("east_gate");var low=Vector2(INF,INF);var high=Vector2(-INF,-INF);var source=[]
 for v:Vector3 in vertices:
  var p:Vector2=frame*Vector2(v.x,v.z)/3.;source.append(Vector3(p.x,v.y,p.y));low=low.min(p);high=high.max(p)
 source_bounds=Rect2(low,high-low)
 for i in range(0,source.size(),3):
  var a=source[i];var b=source[i+1];var c=source[i+2];var av=Vector2(a.x,a.z);var bv=Vector2(b.x,b.z);var cv=Vector2(c.x,c.z)
  var determinant=(bv-av).cross(cv-av);assert(absf(determinant)>.00001,"Existing deck triangle is nondegenerate")
  var start=Vector2i((av.min(bv).min(cv)*2.).round());var end=Vector2i((av.max(bv).max(cv)*2.).round())
  for z in range(start.y,end.y+1):
   for x in range(start.x,end.x+1):
    var at=Vector2(x,z)*.5;var u=(at-av).cross(cv-av)/determinant;var v=(bv-av).cross(at-av)/determinant
    if u<-.000001 or v<-.000001 or u+v>1.000001:continue
    var y=PackedFloat32Array([a.y+(b.y-a.y)*u+(c.y-a.y)*v])[0];var key=Vector2i(x,z)
    assert(not source_heights.has(key) or absf(source_heights[key]-y)<.00001,"Existing deck triangles must agree at shared vertices")
    source_heights[key]=y
 contract={"reference_height_sha256":fingerprint,"deck_vertices_sha256":digest(vertices.to_byte_array()),"deck_vertices":vertices.size(),"source_bounds":var_to_str(source_bounds),"half_grid_vertices":source_heights.size(),"existing_rail_boxes":rail_boxes.size(),"source_builders":["forest_freyja_art.gd::il_bridge","forest_freyja_destination_art.gd::il_canal_crossing"],"support":"Actual emitted deck triangles; no flat6m piece"}
 assert(source_heights.size()==105 and rail_boxes.size()==2,"Existing7x3deck and two rails retain their original footprint")
static func prepare_canonical():
 if is_instance_valid(master):return
 var reference=Art.Terrain.new();reference.variant="east_gate";reference.horizontal_scale=2.;reference.configure([]);prepare(reference)
static func build(parent:Node3D,area:String,ground:ShaderMaterial=null)->Node3D:
 assert(is_instance_valid(master) and area in ["east_gate","north_coast"])
 var result:Node3D=master.duplicate();result.transform=transform_for(area);parent.add_child(result)
 result.find_child("ArchivedGrassDeck",true,false).material_override=ground
 return result
static func contains_source(p:Vector2)->bool:return p.x>=source_bounds.position.x-.00001 and p.y>=source_bounds.position.y-.00001 and p.x<=source_bounds.end.x+.00001 and p.y<=source_bounds.end.y+.00001
static func install_support(field)->Dictionary:
 assert(is_instance_valid(master) and int(field.proposal.schema)>=2 and field.spacing==1.5)
 var changes=[];var owner_quads={};var adjacent={};var origin=Vector2(field.proposal.origin[0],field.proposal.origin[1]);var columns=int(field.proposal.base_columns)
 for half:Vector2i in source_heights:
  var local:Vector2=field.source_point(Vector2(half)*.5);var grid=Vector2i(((local-origin)/field.spacing).round());var at=grid.y*field.width+grid.x
  assert(grid.x>0 and grid.y>0 and grid.x<field.width-1 and grid.y<field.width-1,"Existing bridge footprint fits this private field")
  changes.append({"source_half":[half.x,half.y],"old_height":field.heights[at],"old_covered":field.covered[at],"height":source_heights[half]})
  field.heights[at]=source_heights[half];field.covered[at]=1
  for dz in [-1,0]:
   for dx in [-1,0]:adjacent[Vector2i(grid.x+dx,grid.y+dz)]=true
 for quad:Vector2i in adjacent:
  var middle=origin+(Vector2(quad)+Vector2.ONE*.5)*field.spacing;var source:Vector2=Regions.frame(field.variant)*middle/3.
  if contains_source(source):
   owner_quads[quad.y*field.width+quad.x]=true;field.diagonal_flips[quad.y*field.width+quad.x]=int(field.variant=="east_gate")
  field.modified[(quad.y/2)*(columns-1)+quad.x/2]=true
 field.private_field.set_meta("heights",field.heights);field.private_field.set_meta("covered",field.covered);field.private_field.set_meta("diagonal_flips",field.diagonal_flips)
 field.private_geometry.exact_il_owner_bounds=Regions.frame(field.variant).inverse()*Rect2(source_bounds.position*3.,source_bounds.size*3.)
 field.private_geometry.exact_il_owner_rail_boxes=native_rail_obstacles(field.variant)
 field.set_meta("east_source100_exact_il_owner",true)
 field.private_geometry.erase("mesh");field.private_geometry.erase("collision");field.flat_corridor_cache.clear();field.disk_region_cache.clear();field.cliff_cache.clear();field.building_ground_cache.clear()
 assert(owner_quads.size()==84,"Only the exact existing14x6quarter-quad footprint receives owner diagonal support")
 var edge=[];var max_slope=0.;var max_clear_slope=0.
 for quad:Vector2i in adjacent:
  var at=quad.y*field.width+quad.x;var h00=field.heights[at];var h10=field.heights[at+1];var h01=field.heights[at+field.width];var h11=field.heights[at+field.width+1]
  var slope=maxf(Vector2(h10-h00,h01-h00).length(),Vector2(h11-h01,h11-h10).length())/field.spacing if field.diagonal_flips[at]==0 else maxf(Vector2(h10-h00,h11-h10).length(),Vector2(h11-h01,h01-h00).length())/field.spacing
  max_slope=maxf(max_slope,slope)
  var covered_=field.covered[at]!=0 and field.covered[at+1]!=0 and field.covered[at+field.width]!=0 and field.covered[at+field.width+1]!=0
  var middle=origin+(Vector2(quad)+Vector2.ONE*.5)*field.spacing;var source_open:bool=field.source_open(field.source_cell(middle))
  if covered_ and source_open:max_clear_slope=maxf(max_clear_slope,slope)
  if not owner_quads.has(at):edge.append({"local_quad":[quad.x,quad.y],"slope":slope,"all4covered":covered_,"original_open":source_open})
 return {"changed_vertices":changes,"exact_owner_quads":owner_quads.size(),"adjacent_apron_quads":edge,"max_owner_and_apron_triangle_slope":max_slope,"max_covered_original_open_triangle_slope":max_clear_slope,"scope":"Actual deck vertex projection; shared boundary vertices also affect the explicitly reported adjacent quads. Original source closed rectangles remain unchanged."}
static func native_rail_obstacles(area:String)->Array:
 var result=[];var pose=transform_for(area)
 for box:AABB in rail_boxes:result.append(pose*box)
 return result
