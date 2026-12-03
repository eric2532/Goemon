extends RefCounted
## Reuse the canopy prepared from this exact source graphic, with its full depth.
const Native=preload("res://scripts/forest/forest_east_native_trees.gd")
const Base=Native.Base
const ROOT="res://build/Other Files/Asset Toolkit/East Gate Region/Runtime Audit/Matching Woodland10085 Candidate/"
static var result:Mesh
static func mesh(serial:int)->Mesh:
 assert(serial==10085)
 if result!=null:return result
 Base.Art.load_east()
 var record:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"source.json"));var spec:Dictionary=record.spec;var g:Dictionary=Base.Art.data().graphics[str(serial)]
 assert(spec.source_rgba_sha256==g.rgba_sha256 and int(record.master_source)==serial)
 var master:Mesh
 for part:Dictionary in Base.Meadow.source(spec.asset):
  if part.name=="Canopy":master=Base.transformed_existing(part.mesh,part.transform,part.material)
 assert(master!=null and master.get_surface_count()==1)
 # The saved canopy'sX/Y axes are native pictureX/up. Rotate its front into the
 # source owner's diagonal; retain the authored depth, rather than moving cards on a view ray.
 var unit=float(record.metres_per_source_pixel);var horizontal=1./(sqrt(2.)*Base.Fit.HORIZONTAL)/unit
 var scale_=Vector3(horizontal,Base.OWNER_HEIGHT_PER_PIXEL/unit,horizontal)
 var pose=Transform3D(Basis(Vector3.UP,-PI*.25)*Basis.from_scale(scale_),Vector3(-float(spec.ground_offset)/16.,float(spec.ground_offset)*Base.OWNER_HEIGHT_PER_PIXEL,float(spec.ground_offset)/16.))
 var canopy:Mesh=Base.transformed_existing(master,pose);var mean=Vector3.ZERO;var count_=0
 for arrays:Array in master.get_meta("east_cpu_arrays"):
  for color:Color in arrays[Mesh.ARRAY_COLOR]:mean+=Vector3(color.r,color.g,color.b);count_+=1
 mean/=count_
 var sample:Array=record.paint_mean_linear;var tone:Array=spec.native_leaf_mean_linear
 var tint=Vector3(tone[0]/sample[0],tone[1]/sample[1],tone[2]/sample[2])/mean
 var image=Image.load_from_file(ROOT+"10085-rounded-leaf.png");image.generate_mipmaps()
 var material=ShaderMaterial.new();material.shader=Base.Meadow.WIND;material.set_shader_parameter("tree",true);material.set_shader_parameter("canopy",true);material.set_shader_parameter("strength",.025)
 material.set_shader_parameter("use_source_paint",true);material.set_shader_parameter("source_cutout",true);material.set_shader_parameter("source_paint",ImageTexture.create_from_image(image));material.set_shader_parameter("foliage_tint",tint);canopy.surface_set_material(0,material)
 var wood:Mesh=Base.owner_frame(Native.Traced.native_branches(g,spec))
 result=Base.combine([wood,canopy]);result.set_meta("exact_master_source",serial);result.set_meta("master_vertices_uv_indices_reused",true);result.set_meta("native_fork_paths",spec.branches.size());result.set_meta("source_coordinate_pose",pose)
 return result
