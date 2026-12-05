extends RefCounted
const Bench=preload("res://scripts/forest/forest_falan_benches.gd")
const Fit=preload("res://scripts/forest/forest_falan_proportions.gd")
const IDS=[10451]
static var prepared:Mesh
static func mesh(serial:int,g:Dictionary)->Mesh:
 assert(serial==10451 and g.origin==[-33.,-45.] and g.footprint==[1.,1.] and g.rgba_sha256=="c6f3c469e7f941dcf4194b97f64a67127e3edca0f5b4d9ff03b2726f874bf6e1","Review changed original curved-arm seat")
 if prepared!=null:return prepared
 var raw:Mesh=Bench.shape(Bench.short_seat(serial));var bounds:Array=g.bounds
 var target=Rect2(g.origin[0]+bounds[0],g.origin[1]+bounds[1],bounds[2]-bounds[0],bounds[3]-bounds[1])
 # The complete city seat is unfitted: calibrate once, then change to the native map's axes/height frame.
 var fitted=Fit.measure(Fit.mesh_points(raw),"",Basis(Vector3.UP,Bench.yaw(serial)),target)
 var native=Fit.native_coastal_frame().affine_inverse()*Transform3D(Basis(Vector3.UP,-PI*.5),Vector3.ZERO)
 prepared=Fit.transformed(raw,native*fitted*Transform3D(Basis(Vector3.UP,Bench.yaw(serial)),Vector3.ZERO))
 prepared.set_meta("height_frame","original-owner");prepared.set_meta("source_footprint",g.footprint)
 return prepared
