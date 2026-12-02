extends RefCounted
## An exposed immersion-cooled compute core on a hollow stackable socket.
## Coordinates are in twentieths of one world unit.
const Part = preload("res://preview/objects/voxel_part.gd")
const FRAME := Color("#627f86")
const EDGE := Color("#a5b9b0")
const DARK := Color("#253b47")
const CORE := Color("#347c80")
const CORE_LIGHT := Color("#63bab186")
const CORE_DARK := Color("#2c5863")
const COPPER := Color("#c18b5c")
const COOLANT := Color("#84dfc8ab")


static func build(coarse_step := 1) -> ArrayMesh:
	var v := Part.new()
	_cold_foot(v)
	_core(v)
	_cooling_cage(v)
	return v.coarse_mesh(coarse_step) if coarse_step > 1 else v.mesh()


# Octagonal cross section cut from whole voxel cells. This keeps every face
# on the same lattice and the profile coherent from all camera directions.
static func _octagon(v: Part, y: int, height: int, radius: int, color: Color) -> void:
	for z in range(-radius,radius):
		for x in range(-radius,radius):
			if maxi(absi(2*x+1),absi(2*z+1)) + mini(absi(2*x+1),absi(2*z+1))/2 <= radius*2:
				v.fill(x,y,z,1,height,1,color)


static func _ring(v: Part, y: int, height: int, radius: int, inside: int, color: Color) -> void:
	_octagon(v,y,height,radius,color)
	for z in range(-inside,inside):
		for x in range(-inside,inside):
			if maxi(absi(2*x+1),absi(2*z+1)) + mini(absi(2*x+1),absi(2*z+1))/2 <= inside*2:
				v.erase(x,y,z,1,height,1)


static func _cold_foot(v: Part) -> void:
	# The load bearing socket is a U-shaped casting, with an open centre.
	_octagon(v,0,3,18,DARK)
	_ring(v,3,3,18,10,FRAME)
	# The side pads pass weight to the next module without closing the top.
	for side in [-1,1]:
		var x := -16 if side < 0 else 12
		var z := -16 if side < 0 else 12
		v.fill(x,3,-3,4,3,6,EDGE)
		v.fill(-3,3,z,6,3,4,EDGE)
	v.fill(-6,2,17,19,2,1,Color(COOLANT,0.48))
	# Power rails run inward from the base to the underside of the core.
	for x in [-10,8]:
		v.fill(x,4,-8,2,3,16,COPPER)


static func _core(v: Part) -> void:
	# A single enclosed processor body is bathed from all sides. Its broad
	# cyan sides and copper crown, rather than etched details, carry the read.
	_octagon(v,5,19,9,CORE_DARK)
	_octagon(v,7,14,9,CORE)
	_octagon(v,22,3,8,COPPER)
	_octagon(v,25,2,7,EDGE)
	_octagon(v,27,1,5,CORE_LIGHT)
	# A restrained horizontal colour break shows its operating surface.
	for x in [-8,7]:
		v.fill(x,11,-4,1,7,8,CORE_LIGHT)
	for z in [-8,7]:
		v.fill(-4,11,z,8,7,1,CORE_LIGHT)


static func _cooling_cage(v: Part) -> void:
	# A pair of broad octagonal collars define the heat exchanger. Large
	# aligned cutouts leave the processor and space between collars visible.
	_ring(v,7,3,17,12,FRAME)
	_ring(v,21,3,17,12,EDGE)
	# Four tapered channel housings flow between the two collars. Each has a
	# recessed coolant window. Corners are open to the inner core.
	for side in [-1,1]:
		var x := -16 if side < 0 else 12
		var z := -16 if side < 0 else 12
		v.fill(x,9,-5,4,13,10,FRAME)
		v.fill(-5,9,z,10,13,4,FRAME)
		v.fill(x,10,-3,4,10,6,CORE_DARK)
		v.fill(-3,10,z,6,10,4,CORE_DARK)
		var face_x := -16 if side < 0 else 15
		var face_z := -16 if side < 0 else 15
		v.fill(face_x,12,-2,1,6,4,COOLANT)
		v.fill(-2,12,face_z,4,6,1,COOLANT)
	# Four standing shoulders seat the next stacked unit. The top remains
	# open and the copper crown sits well below the next base.
	for side in [-1,1]:
		var x := -15 if side < 0 else 12
		var z := -15 if side < 0 else 12
		v.fill(x,23,-2,3,10,4,FRAME)
		v.fill(-2,23,z,4,10,3,FRAME)
		v.fill(x,31,-2,3,2,4,EDGE)
		v.fill(-2,31,z,4,2,3,EDGE)
