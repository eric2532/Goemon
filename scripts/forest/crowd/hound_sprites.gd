@static_unload
extends RefCounted
## Prepared indexed pixels and one camera-facing mesh shared by the native batches.
const Roles=preload("res://scripts/forest/forest_enemy_roles.gd")
const ROOT="res://assets/characters/crossgate/hounds/"
const Dimensions=preload("res://scripts/forest/crowd/pet_dimensions.gd")
const SUMMON_SOUND=preload("res://assets/audio/crossgate/hounds/cgbtl03.wav")
const RECALL_SOUND=preload("res://assets/audio/crossgate/hounds/cgbtl04.wav")
const SUMMON_PIXEL_SIZE=Roles.HOUND_PIXEL_SIZE*Roles.HOUND_SCALE
const SUMMON_CENTER=Vector2(.5,140)*SUMMON_PIXEL_SIZE
const SUMMON_LIFE=51.0/60.0
const SOUNDS={
 101:preload("res://assets/audio/crossgate/hounds/cgply00a.wav"),
 131:preload("res://assets/audio/crossgate/kazi/cgply10a.wav"),
 132:preload("res://assets/audio/crossgate/kazi/cgply10b.wav"),
 176:preload("res://assets/audio/crossgate/hounds/cgmon03a.wav"),
 264:preload("res://assets/audio/crossgate/kazi/cgefc13.wav"),
 267:preload("res://assets/audio/crossgate/hounds/cgefc16.wav"),
 288:preload("res://assets/audio/crossgate/hounds/cgefc37a.wav"),
 289:preload("res://assets/audio/crossgate/hounds/cgefc37b.wav"),
 290:preload("res://assets/audio/crossgate/hounds/cgefc37c.wav"),
}
static var manifest:Dictionary={}
static var meshes:Dictionary={}
static func apply_world_scale(node:MultiMeshInstance3D,model:RefCounted)->void:
 var mesh=node.multimesh.mesh
 if not mesh is QuadMesh or not mesh.material is ShaderMaterial:return
 if mesh.material.shader not in [preload("res://assets/materials/hound_crowd.gdshader"),preload("res://assets/materials/hound_afterimage.gdshader")]:return
 # Per-batch sizing keeps shared sprite materials and the survival arena unchanged.
 node.set_instance_shader_parameter("use_world_pet_sizes",Dimensions.exploring(model))
static func motions()->Dictionary:
 if manifest.is_empty():manifest=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"motions.json"))
 return manifest
static func timelines()->PackedFloat32Array:return PackedFloat32Array(motions().timelines)
static func profile_texture(scales:PackedFloat32Array,origins:PackedVector3Array)->ImageTexture:
 assert(scales.size()>0 and scales.size()==origins.size())
 var profiles=PackedFloat32Array();profiles.resize(scales.size()*4)
 for skin in scales.size():
  profiles[skin*4]=scales[skin]
  profiles[skin*4+1]=origins[skin].x;profiles[skin*4+2]=origins[skin].y;profiles[skin*4+3]=origins[skin].z
 return ImageTexture.create_from_image(Image.create_from_data(scales.size(),1,false,Image.FORMAT_RGBAF,profiles.to_byte_array()))
static func summon_mesh()->QuadMesh:
 var material=ShaderMaterial.new()
 material.shader=preload("res://assets/characters/recovered_skullpion/effects/volley.gdshader")
 material.set_shader_parameter("atlas",preload("res://assets/characters/crossgate/hounds/summon.png"))
 material.set_shader_parameter("frames",7.0)
 material.set_shader_parameter("playback_fps",20.0)
 material.set_shader_parameter("instanced",true)
 material.set_shader_parameter("instance_alpha",true)
 material.set_shader_parameter("opacity_scale",1.0)
 var mesh=QuadMesh.new()
 mesh.size=Vector2(223,302)*SUMMON_PIXEL_SIZE
 mesh.material=material
 return mesh

static func make_mesh(root:String=ROOT,data:Dictionary={},size:float=Roles.HOUND_SCALE,pixel_size:float=Roles.HOUND_PIXEL_SIZE)->QuadMesh:
 if meshes.has(root):return meshes[root]
 if data.is_empty():data=motions()
 var images:Array[Image]=[]
 if data.has("skin_pages"):images.append(Image.create(int(data.get("page_size",2048)),int(data.get("page_size",2048)),false,Image.FORMAT_R8))
 else:
  for page in int(data.pages):
   var image:Image=load(data.atlas_paths[page] if data.has("atlas_paths") else root+"atlas-%d.png"%page).get_image()
   image.convert(Image.FORMAT_R8);images.append(image)
 var pixels=Texture2DArray.new()
 var error=pixels.create_from_images(images)
 assert(error==OK,"Cannot create the Cross Gate sprite atlas")
 var bytes=FileAccess.get_file_as_bytes(root+"frames.bin")
 var width=int(data.table_width)
 var lookup=ImageTexture.create_from_image(Image.create_from_data(width,bytes.size()/(width*16),false,Image.FORMAT_RGBAF,bytes))
 var material=ShaderMaterial.new()
 material.shader=preload("res://assets/materials/hound_crowd.gdshader")
 material.set_shader_parameter("enemy_size",size)
 # Keep roster data out of the shader's fixed-size uniform block.
 material.set_shader_parameter("pet_profiles",profile_texture(Dimensions.scales(root,data),Dimensions.origin_offsets(root,data)))
 material.set_shader_parameter("canonical_enemy_role_scale",Dimensions.enemy_role_scale())
 material.set_shader_parameter("companion_pet_sizes",root.trim_suffix("/").get_file()=="guard_pets")
 material.set_shader_parameter("pixel_size",pixel_size)
 material.set_shader_parameter("clip_rows",int(data.clip_count))
 var actions:Array=data.get("actions",[0,3,5,8,10,1])
 material.set_shader_parameter("actions_per_skin",actions.size())
 material.set_shader_parameter("guard_clip",maxi(0,actions.find(9)))
 material.set_shader_parameter("pet_guard_clip_offset",int(data.get("guard_clip_offset",-1)))
 material.set_shader_parameter("pet_cast_clip_offset",int(data.get("cast_clip_offset",-1)))
 var guards:Dictionary=data.get("snow_guards",{})
 if guards.size()==2:
  var skins=PackedInt32Array()
  var holds=PackedInt32Array()
  for id in guards:
   skins.append(int(id))
   holds.append_array(PackedInt32Array(guards[id]))
  material.set_shader_parameter("snow_guard_skins",skins)
  material.set_shader_parameter("snow_guard_frames",holds)
  material.set_shader_parameter("has_snow_guards",true)
 material.set_shader_parameter("pixels",pixels);material.set_shader_parameter("frames",lookup)
 if data.has("skin_pages"):
  var mapping=PackedFloat32Array();mapping.resize(data.pages)
  material.set_shader_parameter("page_indices",ImageTexture.create_from_image(Image.create_from_data(data.pages,1,false,Image.FORMAT_RF,mapping.to_byte_array())))
  material.set_shader_parameter("remap_pages",true)
 material.set_shader_parameter("palette",load(root+"palette.png"))
 var mesh=QuadMesh.new();mesh.material=material;meshes[root]=mesh
 return mesh

static func prepare_pages(root:String,data:Dictionary,pages:Array)->void:
 var mesh:QuadMesh=meshes[root]
 pages.sort()
 if mesh.has_meta("prepared_pages") and mesh.get_meta("prepared_pages")==pages:return
 var images:Array[Image]=[Image.create(int(data.get("page_size",2048)),int(data.get("page_size",2048)),false,Image.FORMAT_R8)]
 var mapping=PackedFloat32Array();mapping.resize(data.pages)
 for page in pages:
  var image:Image=load(data.atlas_paths[page]).get_image();image.convert(Image.FORMAT_R8)
  mapping[page]=images.size();images.append(image)
 var pixels:Texture2DArray=mesh.material.get_shader_parameter("pixels")
 var error=pixels.create_from_images(images)
 assert(error==OK,"Cannot prepare the selected pet atlas pages")
 var indices:ImageTexture=mesh.material.get_shader_parameter("page_indices")
 indices.update(Image.create_from_data(data.pages,1,false,Image.FORMAT_RF,mapping.to_byte_array()))
 mesh.set_meta("prepared_pages",pages.duplicate())
