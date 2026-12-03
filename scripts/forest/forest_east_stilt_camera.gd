extends RefCounted
## Exact low-fence camera refinement; the complete original player barrier stays closed.
const Camera=preload("res://scripts/forest/forest_original_water_camera.gd")
const Solids=preload("res://scripts/forest/forest_art.gd")
const FENCES=[10621,10622,10625,10626,10627]
const TUPLES=[[95,5007,10621],[96,5005,2],[97,5006,2],[98,5002,2],[99,5001,10625],[100,5007,10622],[101,5004,10622],[102,5006,10622],[103,5006,10622],[104,5002,10622],[105,5003,10622],[106,5001,10622],[107,5006,2],[108,5005,2],[109,5006,10625],[110,5002,10627],[111,20068,10626]]
static func apply(root:Node3D,source:int,row:Dictionary)->Dictionary:
 if source!=43500 or row.size!=Vector2i(200,200):return {"error":"Wrong original town/frame"}
 var cells:int=row.size.x*row.size.y
 for tuple:Array in TUPLES:
  var cell=Vector2i(113,tuple[0]);var index=cell.y*row.size.x+cell.x
  if Camera.is_open(row.bits,row.size,cell)or row.raw.decode_u16(20+index*2)!=tuple[1]or row.raw.decode_u16(20+(cells+index)*2)!=tuple[2]:return {"error":"Exact water/fence source tuple changed","cell":var_to_str(cell)}
 var body=root.find_child("RecoveredShalenaBoundary_711",true,false)as CollisionObject3D
 if body==null:return {"error":"Original boundary711missing"}
 var shape=body.get_child(0)as CollisionShape3D
 if shape==null or not shape.shape is BoxShape3D:return {"error":"Original boundary shape unavailable"}
 var extent:Vector3=shape.shape.size;var midpoint:Vector3=shape.position
 var expected=Vector3(row.origin.x+114.*3.-1.5,4.25,row.origin.y+309.)
 if not extent.is_equal_approx(Vector3(.04,8.5,51.))or not midpoint.is_equal_approx(expected):return {"error":"Original boundary extent/position changed"}
 var tops={};var visible_height=0.
 for batch:MultiMeshInstance3D in root.find_children("*","MultiMeshInstance3D",true,false):
  var serial=int(batch.get_meta("source_graphic",-1))
  if serial not in FENCES:continue
  if not batch.basis.is_equal_approx(Basis.IDENTITY)or not is_zero_approx(batch.position.y):return {"error":"Fence owner frame changed"}
  var high=batch.multimesh.mesh.get_aabb().end.y
  tops[str(serial)]=high;visible_height=maxf(visible_height,high)
 if tops.size()!=FENCES.size()or visible_height<=0. or visible_height+.03>=8.5:return {"error":"Complete low-fence measurements unavailable","measured_mesh_tops":tops}
 var split=visible_height+.03;var before=AABB(midpoint-extent*.5,extent)
 var lower=extent;lower.y=split;var upper=extent;upper.y=8.5-split
 var low_center=midpoint;low_center.y=split*.5;var high_center=midpoint;high_center.y=(split+8.5)*.5
 var union=AABB(low_center-lower*.5,lower).merge(AABB(high_center-upper*.5,upper))
 assert(union.position.is_equal_approx(before.position)and union.size.is_equal_approx(before.size),"Keep the exact original full-height player-barrier union")
 var high_body=Solids.solid(root,high_center,upper,body.collision_layer,"stone");high_body.name="MinokiaUpperFenceBarrier_711"
 var low_shape=shape.shape.duplicate();low_shape.size=lower;shape.shape=low_shape;shape.position=low_center
 var exclusions:Array[RID]=[];exclusions.assign(root.get_meta(Camera.PROP_ROOT_RIDS,[]));exclusions.append(high_body.get_rid());root.set_meta(Camera.PROP_ROOT_RIDS,exclusions)
 var proof={"minokia_low_fence_camera":true,"source":43500,"exact_tuple_count":TUPLES.size(),"source_run":{"along_x":false,"row":114,"start":95,"end":112},"measured_mesh_tops":tops,"visible_height":visible_height,"camera_split_height":split,"original_player_barrier":var_to_str(before),"preserved_player_collision_union":var_to_str(union),"upper_camera_only_exclusion":true,"source_art_or_walk_changes":false}
 root.set_meta("minokia_low_fence_camera",proof)
 return proof
