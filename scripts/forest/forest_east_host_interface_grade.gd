extends RefCounted
## Private setup-time grade to the existing, unchanged East border owner.
const PATCH="res://build/Other Files/Asset Toolkit/East Gate Region/Il Source Completion/Low Source Candidate/Host/Original100 Candidate/Common Source Candidate/GeometryGrade04/Other Owner Interfaces/Inside Grade01/inside-grade.json"
static var cached={}
static func reset():cached.clear()
static func apply(field,product_path:String)->Dictionary:
 if field.variant!="east_gate":return {}
 if field.private_geometry.has("interface_grade_applied"):return field.private_geometry.interface_grade_applied
 if cached.is_empty():cached=JSON.parse_string(FileAccess.get_file_as_string(PATCH))
 assert(cached.hard_conflicts.is_empty() and cached.raw_sha256==field.proposal.raw_sha256,"Interface grade requires the same source and compatible fixed planes")
 assert(FileAccess.get_sha256(product_path)==cached.base_field_sha256,"Interface grade must match the exact prepared field")
 var bed:PackedFloat32Array=field.private_field.get_meta("bed");var compiled=[];var columns=int(field.proposal.base_columns)
 for row:Dictionary in cached.changes:
  var half=Vector2i(row.source_half[0],row.source_half[1]);var local:Vector2=field.source_point(Vector2(half)*.5);var grid=Vector2i(field.coordinate(local.x,local.y).round());var at=grid.y*field.width+grid.x
  assert(absf(field.heights[at]-float(row.old_high))<.00001 and absf(bed[at]-float(row.old_bed))<.00001 and field.covered[at]==int(row.covered),"Interface grade cannot overwrite another owner or changed field")
  var xs=[half.x/2] if half.x%2==0 else[half.x/2,half.x/2+1];var zs=[half.y/2] if half.y%2==0 else[half.y/2,half.y/2+1]
  for z in zs:
   for x in xs:assert(field.scoped(Vector2i(x,z)),"Interface grade never mutates an outside/shared-border channel")
  compiled.append([at,grid,row])
 for item:Array in compiled:
  var at:int=item[0];var grid:Vector2i=item[1];var row:Dictionary=item[2];field.heights[at]=float(row.high);bed[at]=float(row.bed)
  for dz in [-1,0]:
   for dx in [-1,0]:field.modified[((grid.y+dz)/2)*(columns-1)+(grid.x+dx)/2]=true
 field.private_field.set_meta("heights",field.heights);field.private_field.set_meta("bed",bed)
 field.private_geometry.interface_visual_anchor_heights=cached.visual_anchor_overrides
 field.private_geometry.erase("mesh");field.private_geometry.erase("collision");field.flat_corridor_cache.clear();field.disk_region_cache.clear();field.cliff_cache.clear();field.building_ground_cache.clear()
 var result={"patch_sha256":FileAccess.get_sha256(PATCH),"changed_vertices":compiled.size(),"visual_anchor_overrides":cached.visual_anchor_overrides.size(),"selected_interfaces":cached.selected_interface_indices,"outside_channels_changed":0,"covered_bits_changed":0,"frame_or_position_changed":false}
 field.private_geometry.interface_grade_applied=result;return result
