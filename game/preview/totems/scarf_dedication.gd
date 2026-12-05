extends "res://preview/totems/dedication_geometry.gd"

const SILK := Color("#e84e56")
const FOLD := Color("#ad3047")
const SELVEDGE := Color("#ffde94")
var collar := Curve3D.new()
var berth: Vector3
var outward: Vector3
var length: float
var half_width: float

func prepare(count: int) -> void:
	# The first extension berth includes solid-fill corrections made by the layout.
	berth = Layout.socket("penguin",count).origin + Vector3.UP*Layout.MACHINE.size.y
	outward = Layout.scarf_growth_direction()
	var body := Layout.bounds("penguin",count)
	length = maxf(body.size.x,body.size.z)*0.92
	half_width = maxf(1.0,body.size.y*0.074)
	var row := PackedVector2Array()
	var center := Vector2(body.get_center().x,body.get_center().z)
	for index in count:
		var p := Layout.socket("penguin",index).origin
		if absf(p.y + Layout.MACHINE.size.y - berth.y) < Layout.PITCH.y*0.6:
			row.append(Vector2(p.x,p.z))
	var hull := Geometry2D.convex_hull(row)
	var ring := PackedVector3Array()
	var closest := 0
	for i in maxi(0,hull.size()-1):
		var edge := hull[i]+center.direction_to(hull[i])*2.3
		ring.append(Vector3(edge.x,berth.y,edge.y))
		if ring[i].distance_squared_to(berth) < ring[closest].distance_squared_to(berth): closest = i
	for i in ring.size():
		collar.add_point(ring[(closest+i+1)%ring.size()])
	collar.add_point(berth)

func pose(age: float,camera: Camera3D) -> void:
	surface.clear_surfaces()
	var alpha := 1.0-smoothstep(3.45,4.48,age)
	if alpha <= 0.0: return
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	var wrap := smoothstep(-0.05,0.90,age)
	var path := collar.get_baked_length()
	if path > 0.01:
		var prev := collar.sample_baked(0)
		for i in range(1,49):
			var p := collar.sample_baked(path*wrap*i/48.0)
			var width := Vector3.UP*half_width*0.39
			band(prev,p,width,width,Color(FOLD,alpha),Color(SILK,alpha))
			band(prev+width,p+width,width*0.16,width*0.16,Color(SELVEDGE,alpha),Color(SELVEDGE,alpha))
			prev = p
	var reach := smoothstep(0.85,1.90,age)*(1.0-smoothstep(2.62,3.82,age))
	if reach > 0.0:
		var side := outward.cross(Vector3.UP).normalized()
		var prev := berth
		var old_w := Vector3.UP * half_width*0.56
		for i in range(1,49):
			var u := i/48.0 * reach
			var phase := u*6.0-age*3.0
			var p := berth+outward*length*u + side*length*u*0.12*sin(phase)
			p.y += length*(0.25*sin(PI*u)+0.13*u*sin(phase))
			var twist := 0.32+1.15*sin(phase)*u
			var w := (Vector3.UP*cos(twist)+side*sin(twist))*half_width*lerpf(0.56,1.08,smoothstep(0.0,0.30,u))
			band(prev,p,old_w,w,FOLD,SILK)
			quad(prev,prev+old_w,p+w,p,SILK,Color("#ff7470"))
			for edge in [-1.0,1.0]:
				band(prev+edge*old_w,p+edge*w,old_w*0.065,w*0.065,SELVEDGE,SELVEDGE)
			prev = p
			old_w = w
	if age >= 0.8:
		var pin := berth + Vector3.UP*0.36
		var v := camera.basis.y*half_width*(0.68+0.17*sin(age*12.0))
		var h := camera.basis.x*half_width*0.40
		quad(pin-v,pin+h,pin+v,pin-h,Color(SELVEDGE,alpha),Color(Color.WHITE,alpha))
	surface.surface_end()
