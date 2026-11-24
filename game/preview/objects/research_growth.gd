extends RefCounted
## Open research fixtures for the common work seat. The central workpiece
## remains clear above the tray for the live clamp and research pulse.
const Vox = preload("res://preview/argus/voxels.gd")
const DARK := Color("#263c48")
const STEEL := Color("#626773")
const PALE := Color("#c1bfc7")
const COPPER := Color("#92766f")
const WARM_METAL := Color("#a69891")
const LILAC := Color("#d2b3df")
const VIOLET := Color("#9275b3")
const BRIGHT_LILAC := Color("#e5c8f3")
const PINK := Color("#be91d2")


static func fixture(generation: int) -> ArrayMesh:
	var v := Vox.new()
	# Open work tray shared with the animated clamp, which descends at z=-0.44.
	v.fill(-0.75,0,-0.625,1.5,0.125,1.25,DARK)
	v.fill(-0.625,0.125,-0.5,1.25,0.125,1.0,STEEL)
	v.fill(-0.375,0.25,-0.5,0.75,0.125,0.625,DARK)
	v.fill(-0.25,0.375,-0.375,0.5,0.125,0.375,LILAC.darkened(0.18))
	match generation:
		1: _press(v)
		2: _flywheel(v)
		3: _scanner(v)
		4: _prism_reader(v)
		5: _single_projection(v)
		6: _dual_projection(v)
		7: _field_projection(v)
	return v.mesh()


# A cutout wheel occupies an entire side, with solid axle and a readable rim.
static func _wheel(v: Vox, cx: float, cy: float, z: float, radius: int, color: Color) -> void:
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var d := maxi(absi(x),absi(y)) + mini(absi(x),absi(y))/2
			if d > radius: continue
			if d >= radius-1 or (absi(x)<=1 and absi(y)<=1):
				v.fill(cx+x*0.125,cy+y*0.125,z,0.125,0.125,0.125,color)


# Old mechanical press: a weight and cam sit on the side of the work area.
static func _press(v: Vox) -> void:
	v.fill(-0.75,0.25,-0.25,0.25,0.875,0.375,COPPER)
	v.fill(-0.75,1.0,-0.25,0.625,0.25,0.375,PALE)
	v.fill(-0.375,0.875,-0.25,0.25,0.125,0.375,WARM_METAL)
	v.fill(-0.75,1.25,-0.125,0.75,0.125,0.125,COPPER)
	v.fill(-0.875,1.125,-0.25,0.25,0.25,0.375,WARM_METAL)
	v.fill(0.375,0.25,-0.375,0.25,0.375,0.375,WARM_METAL)
	v.fill(0.375,0.625,-0.375,0.25,0.125,0.375,PALE)


# The cam and flywheel expose the mechanism instead of enclosing a machine.
static func _flywheel(v: Vox) -> void:
	v.fill(-0.75,0.25,-0.25,0.25,0.75,0.25,STEEL)
	_wheel(v,-0.625,0.875,0.125,3,COPPER)
	v.fill(-0.625,0.875,-0.125,0.875,0.125,0.25,PALE)
	v.fill(0.0,0.75,-0.125,0.25,0.125,0.375,WARM_METAL)
	v.fill(0.375,0.25,-0.375,0.25,0.375,0.375,STEEL)
	v.fill(0.375,0.625,-0.375,0.25,0.125,0.375,VIOLET)


# Pivoting instrument with a broad horizontal scanning head.
static func _scanner(v: Vox) -> void:
	v.fill(-0.75,0.25,-0.25,0.375,0.875,0.375,STEEL)
	v.fill(-0.75,1.125,-0.25,0.375,0.125,0.375,PALE)
	v.fill(-0.375,1.0,-0.25,0.875,0.125,0.375,PALE)
	v.fill(0.125,0.875,-0.25,0.375,0.125,0.375,VIOLET)
	v.fill(0.25,0.75,-0.125,0.125,0.125,0.125,LILAC)
	v.fill(0.5,0.25,-0.375,0.125,0.375,0.375,BRIGHT_LILAC)


# A standing optical prism slides past the workpiece, its pointed tip and
# deep faceted sides separating it from the flat L03 scanning blade.
static func _prism_reader(v: Vox) -> void:
	v.fill(-0.75,0.25,-0.25,0.25,1.0,0.375,STEEL)
	v.fill(-0.75,1.125,-0.25,0.375,0.125,0.375,PALE)
	v.fill(-0.5,1.0,-0.125,0.375,0.125,0.25,PALE)
	v.fill(-0.125,0.875,-0.125,0.375,0.25,0.25,STEEL)
	# Prism is set to the side of the moving clamp with a large lit face.
	v.fill(0.375,0.375,-0.25,0.25,0.625,0.375,VIOLET)
	v.fill(0.375,0.5,0.125,0.25,0.375,0.125,BRIGHT_LILAC)
	v.fill(0.375,1.0,-0.125,0.25,0.125,0.125,LILAC)
	v.fill(0.375,0.25,-0.25,0.25,0.125,0.375,PALE)


# One projected seed above the experimental bed, framed by a cantilever.
# An open gap under the seed keeps the animated clamp legible.
static func _single_projection(v: Vox) -> void:
	v.fill(-0.75,0.25,-0.125,0.25,0.875,0.375,STEEL)
	v.fill(-0.75,1.125,-0.125,0.5,0.125,0.375,PALE)
	v.fill(-0.5,1.25,-0.125,0.75,0.125,0.375,PINK)
	v.fill(0.125,1.125,-0.125,0.125,0.125,0.375,PALE)
	# The core is disconnected from its projector with clear air around it.
	v.fill(-0.125,0.75,-0.125,0.25,0.125,0.25,VIOLET)
	v.fill(-0.25,0.875,-0.125,0.5,0.125,0.25,PINK)
	v.fill(-0.125,1.0,-0.125,0.25,0.125,0.25,LILAC)
	v.fill(0.5,0.25,-0.25,0.125,0.25,0.375,PALE)


# Two free-standing light cores, read by opposing heads. The vacant central
# gap has the same job as the single L05 core and leaves the clamp route free.
static func _dual_projection(v: Vox) -> void:
	for x in [-0.75,0.5]:
		v.fill(x,0.25,-0.25,0.25,0.75,0.375,STEEL)
		v.fill(x,1.0,-0.25,0.25,0.25,0.375,PALE)
		v.fill(x,1.25,-0.125,0.25,0.125,0.25,VIOLET)
	for x in [-0.375,0.125]:
		v.fill(x,0.875,-0.125,0.25,0.125,0.25,VIOLET)
		v.fill(x,1.0,-0.125,0.25,0.125,0.25,LILAC)
		v.fill(x+0.125,1.125,-0.125,0.125,0.125,0.25,BRIGHT_LILAC)
	v.fill(-0.625,0.5,0.125,0.25,0.25,0.125,VIOLET)
	v.fill(0.375,0.5,0.125,0.25,0.25,0.125,VIOLET)


# A segmented horizontal field holds a single projected solid. The opening
# reads from the game's above view and remains open at both the front and rear.
static func _field_projection(v: Vox) -> void:
	for x in [-0.75,0.5]:
		v.fill(x,0.25,-0.375,0.25,0.75,0.5,STEEL)
		v.fill(x,0.875,-0.375,0.25,0.25,0.5,VIOLET)
		v.fill(x,0.375,0.125,0.25,0.25,0.125,LILAC)
	for x in range(-5,6):
		for z in range(-4,5):
			var d := maxi(absi(x),absi(z))+mini(absi(x),absi(z))/2
			if d >= 4 and d <= 5:
				v.fill(x*0.125,1.125,z*0.125-0.125,0.125,0.125,0.125,LILAC)
	# A smaller free core is visible through the field aperture.
	v.fill(-0.125,0.875,-0.125,0.25,0.125,0.25,VIOLET)
	v.fill(-0.25,1.0,-0.125,0.5,0.125,0.25,LILAC)
	v.fill(-0.125,1.125,-0.125,0.25,0.125,0.25,Color("#f0d6ff"))
