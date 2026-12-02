extends RefCounted
## Late compute modules share a 0.05-unit grid with the factory. The voids
## and active cores are intentionally large enough to read from orbit.
const Sculpt = preload("res://preview/objects/voxel_part.gd")

const FOOT := Color("#354b59")
const GUNMETAL := Color("#476472")
const METAL := Color("#91aeac")
const PORCELAIN := Color("#b9c9c6")
const BRASS := Color("#cc9861")
const DEEP := Color("#254a51")
const CYAN := Color("#61cfcb90")
const LIGHT := Color("#c2f5e1bb")


static func build(generation: int, coarse_step := 1) -> ArrayMesh:
	var v := Sculpt.new()
	match generation:
		5: _talos(v)
		6: _hydra(v)
		7: _themis(v)
	return v.coarse_mesh(coarse_step) if coarse_step > 1 else v.mesh()


# A stepped rounded solid has a single coherent body. The taper gives each
# component a deliberate profile without adding unattached rectangular strips.
static func _oval(v: Sculpt, cx: int, cz: int, y0: int, height: int,
		rx: int, rz: int, tint: Color, taper := 0) -> void:
	for y in range(y0,y0+height):
		var inset := floori(float(taper) * (1.0-float(mini(y-y0,y0+height-1-y)) / maxf(1.0,float(height)*0.30)))
		inset = maxi(inset,0)
		var ax := maxi(rx-inset,1)
		var az := maxi(rz-inset,1)
		for z in range(-az,az+1):
			var w := floori(float(ax)*sqrt(maxf(0.0,1.0-pow(float(z)/float(az+1),2))))
			v.fill(cx-w,y,cz+z,w*2+1,1,1,tint)


# Contact pads at the four corners mate with the underside of the next module.
# Their sides curve into the feet, making one structural object.
static func _feet(v: Sculpt) -> void:
	for z in [-12, 9]:
		v.fill(-17,0,z,34,3,4,FOOT)
		v.fill(-16,3,z,32,2,4,GUNMETAL)
		v.fill(-7,2,z if z < 0 else z+3,14,1,1,CYAN)


static func _talos(v: Sculpt) -> void:
	_feet(v)
	# Machine sole and a deep, largely exposed heat sink.
	_oval(v,0,0,3,4,17,13,GUNMETAL,2)
	_oval(v,0,0,7,20,7,8,DEEP,2)
	_oval(v,0,0,10,14,5,7,CYAN,1)
	# A pair of wide swept cooling wings meet the core along their length.
	# Broad connected shapes replace a stack of discrete slats.
	for side in [-1,1]:
		for y in range(7,28):
			var outer := 17 - absi(y-16)/3
			var inner := 8 + absi(y-17)/7
			var x := inner if side>0 else -outer
			v.fill(x,y,-7,outer-inner,1,12,METAL)
		# Top return on the back edge, visibly connected to the wing.
		v.fill(8 if side>0 else -16,24,-10,8,3,3,BRASS)
	# The broad coolant aperture stays visible on both ends of the central body.
	for side: int in [-1,1]:
		v.fill(-5,11,side*8,11,12,1,CYAN)
		v.fill(-3,14,side*8,7,6,1,LIGHT)
	_oval(v,0,0,27,3,9,9,PORCELAIN,1)
	for x in [-9,6]:
		v.fill(x,29,-7,3,3,3,GUNMETAL)


static func _hydra(v: Sculpt) -> void:
	_feet(v)
	# Separate, deep vertical process cores meet through one shared low rail.
	# The air gap between them remains visible on both faces and from above.
	v.fill(-16,3,-8,32,4,16,GUNMETAL)
	for side in [-1,1]:
		var x: int = side * 10
		_oval(v,x,0,7,20,7,10,DEEP,2)
		_oval(v,x,0,9,16,6,9,CYAN,2)
		_oval(v,x,0,12,10,4,8,LIGHT,1)
		# Both of the opposite faces expose a large coherent coolant window.
		for z in [-11,10]:
			v.fill(x-3,12,z,6,10,1,CYAN)
			v.fill(x-2,14,z,4,6,1,LIGHT)
		_oval(v,x,0,25,4,7,10,METAL,1)
		# A power collar wraps around each core; it is part of its body.
		_oval(v,x,0,7,3,8,11,FOOT,1)
		_oval(v,x,0,29,2,6,8,PORCELAIN,1)
	# Link only below the cores, keeping the top and rear unblocked.
	v.fill(-4,8,-2,8,3,4,BRASS)
	for x in [-13,10]:
		v.fill(x,29,-6,3,3,3,METAL)


static func _themis(v: Sculpt) -> void:
	_feet(v)
	# Three dark field generators stand around a genuinely empty centre.
	# Their broad chamfered faces stay visible even from a distant camera.
	var points := [Vector2i(-13,6), Vector2i(13,6), Vector2i(0,-11)]
	for p: Vector2i in points:
		_oval(v,p.x,p.y,3,7,5,5,GUNMETAL,1)
		_oval(v,p.x,p.y,10,14,4,4,CYAN,1)
		_oval(v,p.x,p.y,13,8,3,3,LIGHT,0)
		for z in [p.y-4,p.y+4]:
			v.fill(p.x-2,13,z,4,8,1,LIGHT)
		_oval(v,p.x,p.y,24,4,5,5,METAL,1)
	# Forks reach inward at the feet and leave the centre fully open.
	for x in range(-13,14):
		if absi(x)>7:
			v.fill(x,5,5,1,3,3,METAL)
	for z in range(-11,-5):
		v.fill(-1,5,z,3,3,1,METAL)
	# One suspended point of activity, small enough for the central void to
	# remain the dominant shape from the default and reverse views.
	_oval(v,0,0,13,5,3,3,LIGHT,1)
	# Each crown provides a contact point for the next tier.
	for p: Vector2i in points:
		v.fill(p.x-2,28,p.y-2,4,4,4,GUNMETAL)
