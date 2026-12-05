extends RefCounted
const House=preload("res://scripts/forest/forest_venoa_buildings.gd")
const Tina=preload("res://scripts/forest/forest_tina_building_details.gd")
const Beams=preload("res://scripts/forest/forest_il_laruka_buildings.gd")
const IDS=[11276,11279,11280,11283,11284]
const FRAMES={11279:[
 {"face":"left","window":true,"pixels":[Vector2(55,276),Vector2(80,293),Vector2(80,333),Vector2(55,315)]},
 {"face":"right","window":true,"pixels":[Vector2(184,306),Vector2(206,290),Vector2(206,335),Vector2(184,351)]},
 {"face":"right","window":true,"pixels":[Vector2(286,240),Vector2(307,225),Vector2(307,268),Vector2(286,283)]},
 {"face":"right","window":false,"pixels":[Vector2(224,374),Vector2(224,289),Vector2(228,282),Vector2(234,273),Vector2(241,265),Vector2(247,259),Vector2(252,254),Vector2(258,256),Vector2(263,265),Vector2(263,357)],"inner":[Vector2(233,367),Vector2(233,297),Vector2(237,290),Vector2(242,282),Vector2(247,275),Vector2(250,271),Vector2(252,270),Vector2(253,271),Vector2(254,275),Vector2(254,353)]}],
11276:[
 {"face":"left","window":true,"pixels":[Vector2(51,248),Vector2(70,261),Vector2(70,295),Vector2(51,282)]},
 {"face":"left","window":true,"pixels":[Vector2(143,323),Vector2(164,339),Vector2(164,375),Vector2(143,359)]},
 {"face":"right","window":true,"pixels":[Vector2(202,337),Vector2(218,325),Vector2(218,362),Vector2(202,376)]},
 {"face":"right","window":true,"pixels":[Vector2(291,273),Vector2(310,259),Vector2(310,302),Vector2(291,316)]}],
11280:[
 {"face":"left","window":true,"pixels":[Vector2(61,237),Vector2(82,253),Vector2(82,286),Vector2(61,271)]},
 {"face":"left","window":true,"pixels":[Vector2(111,279),Vector2(131,293),Vector2(131,325),Vector2(111,311)]},
 {"face":"right","window":true,"pixels":[Vector2(259,305),Vector2(280,290),Vector2(280,327),Vector2(259,342)]}],
11283:[
 {"face":"left","window":true,"pixels":[Vector2(33,240),Vector2(61,260),Vector2(61,295),Vector2(33,276)]},
 {"face":"left","window":false,"kind":"wood_door","pixels":[Vector2(78,288),Vector2(109,310),Vector2(109,389),Vector2(78,369)],"inner":[Vector2(83,299),Vector2(104,314),Vector2(104,380),Vector2(83,365)]},
 {"face":"right","window":true,"gable":true,"pixels":[Vector2(253,226),Vector2(295,200),Vector2(295,254),Vector2(253,281)]}],
11284:[
 {"face":"left","window":true,"pixels":[Vector2(83,338),Vector2(97,348),Vector2(97,369),Vector2(83,359)]},
 {"face":"left","window":true,"pixels":[Vector2(119,410),Vector2(137,423),Vector2(137,458),Vector2(119,444)]},
 {"face":"right","window":true,"pixels":[Vector2(328,347),Vector2(348,361),Vector2(348,377),Vector2(328,391)]},
 {"face":"right","window":true,"pixels":[Vector2(523,205),Vector2(543,218),Vector2(543,232),Vector2(523,247)]}]}


const HASHES={11276:"b55da302c17b21462921568f1ecb3754c7a2b8e258e6c8a00355114fe5addfcf",11279:"54aef8f3eb8b1669d0c4da50a6b609240d661e2150170e4bf853171f94893b9f",11280:"8a87d0fd24bbbbf02188d6420d15440d7e458fb9a3ab4f8c7f810b231f97bfb9",11283:"11915434e5c5d2bd31dea8a2c3051598f84b738e063a5c89a2dea09f33c933ac",11284:"770843e612aab1a9e9bd115f09a2960912ceaeed5e1a2ca77ca85bc2d417cce7"}
static var meshes={}
static func solid_quad(skin,points:Array,centre:Vector3):
 var normal:Vector3=(points[2]-points[0]).cross(points[1]-points[0]);var middle:Vector3=(points[0]+points[1]+points[2]+points[3])*.25
 if normal.dot(middle-centre)<0:points.reverse()
 skin.quad(points[0],points[1],points[2],points[3])
static func attachment(pixel:Vector2,line:Array,origin:Vector2)->Vector3:
 return House.on_plane(pixel,line[0],line[1],origin)
static func mesh(serial:int)->Mesh:
 assert(serial in IDS,"Only source-measured Venoa facade details")
 if meshes.has(serial):return meshes[serial]
 var provenance=JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/falan/venoa_buildings.json"));assert(provenance.graphics[str(serial)].rgba_sha256==HASHES[serial],"Review changed facade source")
 var row:Dictionary=House.Data.FORMS[serial];var r:Array=row.rect;var origin=House.v(row.origin);var front=House.Source.new([Rect2(r[0],r[1],r[2],r[3]),origin,Vector2.ONE,0],House.Data.ATLAS,.045)
 var wood=House.Source.new([],House.Parts.SurfaceAtlas,.045);wood.tiles=House.Parts.Surfaces.TILES;wood.part="timber"
 var stone=House.Source.new([],House.Parts.SurfaceAtlas,.045);stone.tiles=House.Parts.Surfaces.TILES;stone.part="stone"
 var feet=[];var attachments=[];var frame_records=[];var wood_used=false;var stone_used=false
 for pixel in row.floor:feet.append(House.at_height(House.v(pixel),0,origin))
 var specs:Array=FRAMES[serial].duplicate()
 for door in row.get("doorways",[]):
  var pixels=[];var inner=[]
  for point in door.pixels:pixels.append(House.v(point))
  for point in door.inner:inner.append(House.v(point))
  specs.append({"face":"right","window":false,"kind":"wood_door","stair":door.stair,"pixels":pixels,"inner":inner,"depth":.24})
 for spec in specs:
  var line=[feet[0],feet[1]] if spec.face=="left" else [feet[1],feet[2]];var along:Vector3=line[1]-line[0];var normal=Vector3(-along.z,0,along.x).normalized();line=[line[0]+normal*float(House.prepare(serial).get_meta("source_eave_correction").end_offset if spec.get("gable",false) else spec.get("offset",0.)),line[1]+normal*float(House.prepare(serial).get_meta("source_eave_correction").end_offset if spec.get("gable",false) else spec.get("offset",0.))];var pixels:Array=spec.pixels;var centre=Vector2.ZERO
  var front_line=line
  if spec.has("stair"):line=House.door_plane(row,feet,origin,int(spec.stair))
  for pixel:Vector2 in pixels:centre+=pixel
  centre/=pixels.size();var back=[];var inner=[];var inset=[]
  for i in pixels.size():
   var pixel:Vector2=pixels[i];back.append(attachment(pixel,line,origin));inset.append(spec.inner[i] if spec.has("inner") else pixel.lerp(centre,.12));inner.append(attachment(inset[-1],line,origin));attachments.append([pixel,back[-1]])
  var kind:String=spec.get("kind","window" if spec.window else "stone_door");var timber=kind in ["window","wood_door"];var side=wood if timber else stone;wood_used=wood_used or timber;stone_used=stone_used or not timber;var depth:float=spec.get("depth",{"window":.12,"wood_door":.14,"stone_door":.18}[kind])
  for i in pixels.size():
   var j=(i+1)%pixels.size();var a:Vector3=back[i];var b:Vector3=back[j];var ia:Vector3=inner[i];var ib:Vector3=inner[j];var fa=attachment(pixels[i],front_line,origin)+normal*depth;var fb=attachment(pixels[j],front_line,origin)+normal*depth;var fia=attachment(inset[i],front_line,origin)+normal*depth;var fib=attachment(inset[j],front_line,origin)+normal*depth;var midpoint=(a+b+ia+ib+fa+fb+fia+fib)*.125 if spec.has("stair") else (a+b+ia+ib)*.25+normal*depth*.5
   Tina.outward_quad(front,[fa,fia,fib,fb],[pixels[i],inset[i],inset[j],pixels[j]],normal)
   for quad in [[a,b,ib,ia],[a,fa,fb,b],[ia,ib,fib,fia],[a,ia,fia,fa],[b,fb,fib,ib]]:solid_quad(side,quad,midpoint)
  if kind=="window":Beams.bar(wood,back[-1]+normal*.16,back[-2]+normal*.16,.13)
  elif kind=="stone_door":
   var a:Vector3=inner[0];var b:Vector3=inner[-1];a.y=.06;b.y=.06;Beams.bar(stone,a+normal*.14,b+normal*.14,.12)
  frame_records.append({"face":spec.face,"window":spec.window,"kind":kind,"normal":normal,"back":back,"depth":depth})
  if spec.has("stair"):
   var outline=[]
   for pixel:Vector2 in pixels:outline.append(attachment(pixel,front_line,origin)+normal*depth)
   frame_records[-1]["front"]=outline;frame_records[-1]["stair"]=int(spec.stair)
 var result=ArrayMesh.new();var painted:Mesh=front.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,painted.surface_get_arrays(0));result.surface_set_material(0,painted.surface_get_material(0))
 var sides=[]
 if wood_used:sides.append(wood)
 if stone_used:sides.append(stone)
 for skin in sides:
  var raw:Mesh=skin.finish();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,raw.surface_get_arrays(0));var material:ShaderMaterial=raw.surface_get_material(0).duplicate();material.set_shader_parameter("original_palette",false)
  if skin==stone:material.set_shader_parameter("base_color",Color("dacbb0"))
  elif serial==11284:material.set_shader_parameter("base_color",Color("897156"))
  result.surface_set_material(result.get_surface_count()-1,material)
 result.set_meta("source_attachments",attachments);result.set_meta("source_frames",frame_records);result.set_meta("original_graphic",serial);result.set_meta("height_frame","original-owner");meshes[serial]=result;return result
static func apply(root:Node3D):
 for building in root.find_children("BlueCGVillageBuilding_*","MeshInstance3D",true,false):
  if int(building.get_meta("source_graphic",0)) not in IDS or building.has_node("NativeFacadeDetails"):continue
  var node=MeshInstance3D.new();node.name="NativeFacadeDetails";node.mesh=mesh(int(building.get_meta("source_graphic")));building.add_child(node)
