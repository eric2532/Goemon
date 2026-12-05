extends RefCounted
## Setup-only composition of original banks; the existing native army renders and fights.
const ROOT="res://assets/characters/crossgate/survival_wave/"
const Base=preload("res://scripts/forest/crowd/falan_frontier_sprites.gd")
const Dimensions=preload("res://scripts/forest/crowd/pet_dimensions.gd")
const Hound=preload("res://scripts/forest/crowd/hound_sprites.gd")
const BODY=Base.BODY
const STATS=Base.STATS
static var records:Array=[]
static var indices:Dictionary={}
static var manifest:Dictionary={}
static var sounds:Dictionary={}
static var mesh:QuadMesh
static var fitted:PackedFloat32Array
static var rules:PackedInt32Array
static var chase:PackedFloat32Array
static var profiles:PackedFloat32Array
static var entries:Array=[]
static var kits:PackedFloat32Array

static func key(bank:Script,floor_:int,skin:int)->String:return "%s:%d:%d"%[bank.resource_path,floor_,skin]
static func skin(bank:Script,floor_:int,original:int)->int:return indices[key(bank,floor_,original)]
static func source(index:int)->Script:return records[index].bank
static func motions()->Dictionary:return manifest
static func timelines()->PackedFloat32Array:return PackedFloat32Array(manifest.timelines)
static func make_mesh()->QuadMesh:return mesh

static func configure(selected:Array,model:RefCounted,game:Node):
	entries=selected
	records=[];indices={};sounds={};mesh=null
	for entry in entries:
		if entry.row.role!=20:continue
		var identity=key(entry.bank,entry.floor,entry.row.skin)
		if indices.has(identity):continue
		indices[identity]=records.size();records.append(entry)
	assert(not records.is_empty() and records.size()<=Dimensions.CAVE_SKINS,"Mixed wave exceeds prepared native skin capacity")
	var source_data={};var source_frames={};var geometry={};var source_times={}
	var original_context=model.get_meta("survival_combat",{})
	var source_kits={}
	kits=PackedFloat32Array();kits.resize(Dimensions.CAVE_SKINS*26)
	var page_ids={};var images:Array[Image]=[];var palettes={};var palette_images=[]
	var clips=PackedFloat32Array();var frames=PackedFloat32Array();var times=PackedFloat32Array();var variants=[]
	var factors=PackedFloat32Array();var origins=PackedVector3Array()
	fitted=Dimensions.geometry(Base,true,1.38)
	rules=PackedInt32Array();rules.resize(Dimensions.CAVE_SKINS*3)
	chase=PackedFloat32Array();chase.resize(Dimensions.CAVE_SKINS)
	profiles=PackedFloat32Array()
	for i in Dimensions.CAVE_SKINS:
		for field in ["hp","speed","damage","range","turn_speed","stride"]:profiles.append(Base.STATS.get(field,6.0))
	var max_page=1
	for entry in records:
		var bank:Script=entry.bank
		if not source_data.has(bank):
			var data:Dictionary=bank.motions();source_data[bank]=data
			source_frames[bank]=FileAccess.get_file_as_bytes(bank.ROOT+"frames.bin").to_float32_array()
			geometry[bank]=Dimensions.geometry(bank,true,1.38)
			var stride=int(data.get("timeline_stride",data.timelines.size()/(data.variants.size()*8)))
			source_times[bank]=load("res://scripts/forest/crowd/army_kit_data.gd").expanded_timelines(bank.timelines(),stride,Dimensions.CAVE_SKINS)
			bank.make_mesh()
			var palette:Image=load(bank.ROOT+"palette.png").get_image();palette.convert(Image.FORMAT_RGBA8)
			palettes[bank]=palette_images.size()
			for y in palette.get_height():
				for x in palette.get_width()/256:
					palette_images.append(palette.get_region(Rect2i(x*256,y,256,1)))
		var data:Dictionary=source_data[bank]
		var original=int(entry.row.skin);var index=variants.size()
		variants.append(data.variants[original])
		var context=bank.resource_path+":"+str(entry.floor)
		if not source_kits.has(context):
			model.set_meta("survival_combat",{"bank":bank,"floor":entry.floor})
			var original_kit=load("res://scripts/forest/crowd/army_kit_data.gd").from_model(model,1.0,game)
			var slot=Array(original_kit.soldier_kinds).find(20)
			source_kits[context]=original_kit.enemy_kits.slice(slot*26,(slot+1)*26)
		for i in 26:kits[index*26+i]=source_kits[context][i]
		for i in 6:profiles[index*6+i]=bank.STATS.get(["hp","speed","damage","range","turn_speed","stride"][i],6.0)
		var from=Dimensions.offset(20,original);var to=Dimensions.offset(20,index)
		for i in 7:fitted[to+i]=geometry[bank][from+i]
		var scale=Dimensions.scales(bank.ROOT,data)[original]
		factors.append(scale);origins.append(Dimensions.origin_offsets(bank.ROOT,data)[original])
		var bytes:PackedFloat32Array=source_frames[bank]
		for clip in 8:
			var source_clip=clip if clip<6 else maxi(0,data.actions.find(9)) if clip==6 else (7 if data.actions.size()==8 else 2)
			for direction in 8:
				var timing=(original*data.actions.size()+source_clip)*8+direction
				var row=bytes.slice(timing*4,timing*4+4)
				var first=int(row[0]);var count_=int(row[1]);row[0]=frames.size()/8
				clips.append_array(row)
				for frame in range(first,first+count_):
					var value=bytes.slice(data.clip_count*4+frame*8,data.clip_count*4+frame*8+8)
					var page=int(value[6]);var page_key=bank.ROOT+str(page)
					if not page_ids.has(page_key):
						var path:String=data.atlas_paths[page] if data.has("atlas_paths") else bank.ROOT+"atlas-%d.png"%page
						var image_:Image=load(path).get_image();image_.convert(Image.FORMAT_R8)
						max_page=maxi(max_page,maxi(image_.get_width(),image_.get_height()))
						page_ids[page_key]=images.size();images.append(image_)
					value[6]=page_ids[page_key];value[7]+=palettes[bank];frames.append_array(value)
		times.append_array(source_times[bank].slice(original*8*42,(original+1)*8*42))
		var flags=0;var guardian=0
		var family=bank.resource_path.get_file().get_basename()
		if family=="habaru_sprites" and entry.floor==bank.ROOM:flags|=1
		if family=="zombie_sprites" and entry.floor==bank.FINAL:flags|=2
		if family=="grave_sprites" and entry.floor==bank.ROOM:flags|=4
		if family=="ruby_boss_sprites" and entry.floor==bank.ROOM:flags|=8
		if family=="falken_sprites" and entry.floor==bank.ROOM:flags|=16
		if family=="undersea_sprites" and entry.floor==bank.SOKIA:flags|=32
		if family not in ["zombie_sprites","captain_sprites","grave_sprites","ruby_boss_sprites","falken_sprites","beast_maze_sprites","cursed_maze_sprites"]:flags|=64
		if family=="cursed_maze_sprites":
			var floor_index=load("res://scripts/forest/forest_frostpass.gd").Decree.GUARDIAN_FLOORS.find(entry.floor)+1
			guardian=(floor_index if original==2 else 0) if floor_index<=5 else (6 if original==3 else 7 if original==4 else 0)
		rules[index*3]=flags;rules[index*3+1]=original;rules[index*3+2]=guardian
		var speeds=load("res://scripts/forest/east_gate_survival.gd").bank_speeds(bank,{"phases":[[entry.row]],"reinforcements":[]})
		chase[index]=speeds[original]
		for cue in bank.sounds:
			if str(cue).begins_with(str(original)+":"):sounds[str(index)+":"+str(cue).get_slice(":",1)]=bank.sounds[cue]
	while times.size()<Dimensions.CAVE_SKINS*8*42:times.append_array(times.slice(0,8*42))
	manifest={"variants":variants,"actions":[0,3,5,8,10,1,9,6],"clip_count":clips.size()/4,"timelines":times,"timeline_stride":42}
	var packed=clips;packed.append_array(frames)
	while packed.size()%(512*4)!=0:packed.append(0)
	var table=ImageTexture.create_from_image(Image.create_from_data(512,packed.size()/(512*4),false,Image.FORMAT_RGBAF,packed.to_byte_array()))
	var palette=Image.create(256,maxi(1,palette_images.size()),false,Image.FORMAT_RGBA8)
	for i in palette_images.size():palette.blit_rect(palette_images[i],Rect2i(0,0,256,1),Vector2i(0,i))
	for i in images.size():
		if images[i].get_size()!=Vector2i(max_page,max_page):
			var padded=Image.create(max_page,max_page,false,Image.FORMAT_R8);padded.blit_rect(images[i],Rect2i(Vector2i.ZERO,images[i].get_size()),Vector2i.ZERO);images[i]=padded
	var pixels=Texture2DArray.new();assert(pixels.create_from_images(images)==OK)
	var material=ShaderMaterial.new();material.shader=preload("res://assets/materials/hound_crowd.gdshader")
	var settings={"pixels":pixels,"frames":table,"palette":ImageTexture.create_from_image(palette),"clip_rows":manifest.clip_count,"actions_per_skin":8,"guard_clip":6,"pixel_size":1.0,"enemy_size":1.0,"canonical_enemy_role_scale":Dimensions.enemy_role_scale(),"pet_profiles":Hound.profile_texture(factors,origins)}
	for setting in settings:material.set_shader_parameter(setting,settings[setting])
	mesh=QuadMesh.new();mesh.material=material
	model.set_meta("survival_combat",original_context)
