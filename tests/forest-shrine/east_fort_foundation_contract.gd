extends SceneTree
## The fitted native silhouette, UVs and collision bounds must survive a lighting-only repair.
const Parts=preload("res://scripts/forest/forest_falan_fort_parts.gd")
const OUT="res://build/Other Files/Asset Toolkit/East Gate Region/Verification/Footing Source Trace/"
func _initialize():run.call_deferred()
func run():
 var checks=0;var failures=0;var rows={}
 for serial in Parts.Data.PARTS:
  var mesh:Mesh=Parts.prepare(serial);var surfaces=[];var worst=0.;var triangles=0
  for part in mesh.get_surface_count():
   var a=mesh.surface_get_arrays(part);var shape={}
   for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:shape[str(slot)]=var_to_bytes(a[slot]).hex_encode().sha256_text()
   surfaces.append(shape)
   var paint=mesh.surface_get_material(part)
   if paint.get_shader_parameter("base_texture")!=Parts.BasePaint:continue
   var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var ids=a[Mesh.ARRAY_INDEX]
   var order=ids if ids is PackedInt32Array and not ids.is_empty() else range(points.size())
   for i in range(0,order.size(),3):
    var n=(points[order[i+2]]-points[order[i]]).cross(points[order[i+1]]-points[order[i]])
    if n.length_squared()<1e-10:continue
    n=n.normalized();triangles+=1
    for j in 3:worst=maxf(worst,rad_to_deg(acos(clampf(n.dot(normals[order[i+j]].normalized()),-1,1))))
  rows[str(serial)]={"bounds":var_to_str(mesh.get_aabb()),"surfaces":surfaces,"base_triangles":triangles,"worst_base_normal_degrees":worst}
 var before="--before" in OS.get_cmdline_user_args()
 var path=OUT+("before-contract.json" if before else "after-contract.json")
 if not before:
  var baseline:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OUT+"before-contract.json")).rows
  for serial in rows:
   checks+=1
   if rows[serial].bounds!=baseline[serial].bounds or rows[serial].surfaces!=baseline[serial].surfaces:failures+=1;printerr("FORT_FOUNDATION_GEOMETRY_CHANGED ",serial)
  # The two actually traced square faces are flat, not the deliberately smooth round ring faces.
  for serial in ["10653","10661"]:
   checks+=1
   if float(rows[serial].worst_base_normal_degrees)>.1:failures+=1;printerr("FORT_FOUNDATION_NORMAL_FAIL ",serial," ",rows[serial].worst_base_normal_degrees)
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"rows":rows,"scope":"Original22fort silhouettes, source UV/color/index arrays and bounds; normal correctness on two actually traced square footing faces. Not visual acceptance or FPS."},"  "));f.close()
 print("EAST_FORT_FOUNDATION_CONTRACT checks=",checks," failures=",failures," before=",before)
 quit(1 if failures else 0)
