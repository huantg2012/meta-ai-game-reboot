extends RefCounted
## One head, one body and a single high-contrast payment detail at gameplay size.
const Vox = preload("res://preview/argus/voxels.gd")
const Art = preload("res://preview/argus/assets.gd")
const SKIN := Color("#c49d81")
const INK := Color("#172938")
const DENIM := Color("#8497a1")
const SHOES := Color("#796851")
const PAYMENT := Color("#cda163")
## Alpha marks cloth and hair vertices for per-instance coloring in the crowd shaders.
const CLOTH := Color("#b8c5b3d9")
const HAIR_MASK := Color(1.0,1.0,1.0,0.5)
const METALS := [
	Color("#b88756"), Color("#d1a46b"), Color("#76b5a2"), Color("#7fc7eb"),
	Color("#d5d884"), Color("#b0c1fb"), Color("#e5c2dc"), Color("#e5c2dc"),
	Color("#e5c2dc"), Color("#e5c2dc"),
]

static func human(level: int, grade := 0, dynamic_hair := true) -> ArrayMesh:
	var v := Vox.new()
	var kit: Color = METALS[clampi(level,0,METALS.size()-1)]
	_legs(v)
	v.fill(-0.125,0.25,-0.125,0.375,0.125,0.25,DENIM)
	v.fill(-0.25,0.375,-0.125,0.5,0.25,0.25,CLOTH)
	v.fill(-0.125,0.625,-0.125,0.25,0.25,0.25,SKIN)
	v.fill(-0.125,0.875,-0.125,0.25,0.125,0.25,HAIR_MASK if dynamic_hair else Color("#392a22"))
	# Against the sleeve, one voxel reads in the near lane without changing body size.
	if level >= 1:
		v.fill(-0.25,0.375,0.125,0.125,0.125,0.125,kit)
	if level >= 4 or grade >= 1:
		v.fill(0.125,0.5,0.125,0.125,0.125,0.125,kit)
	if grade >= 2:
		v.fill(0.125,0.375,0.25,0.125,0.25,0.125,PAYMENT)
	else:
		v.fill(0.125,0.375,0.125,0.125,0.125,0.125,PAYMENT)
	return v.mesh()

static func distant_human(dynamic_hair := true) -> ArrayMesh:
	return _far_unit(0, dynamic_hair)

static func _legs(v: Vox) -> void:
	# Leave a voxel of daylight between the shins and stagger the feet in depth.
	v.fill(-0.125,0.125,-0.25,0.125,0.125,0.25,DENIM)
	v.fill(0.125,0.125,0,0.125,0.125,0.25,DENIM)
	v.fill(-0.125,0,-0.25,0.125,0.125,0.25,SHOES)
	v.fill(0.125,0,0,0.125,0.125,0.25,SHOES)

static func agent(generation: int) -> ArrayMesh:
	return _far_unit(generation)

static func _far_unit(kind: int, dynamic_hair := true) -> ArrayMesh:
	var v := Vox.new()
	match kind:
		0:
			_legs(v)
			v.fill(-0.25,0.25,-0.125,0.5,0.25,0.25,CLOTH)
			v.fill(-0.125,0.5,-0.125,0.25,0.25,0.25,SKIN)
			v.fill(-0.125,0.75,-0.125,0.25,0.125,0.25,HAIR_MASK if dynamic_hair else Color("#392a22"))
		1:
			for x: float in [-0.375,0.25]:
				v.fill(x,0,-0.25,0.125,0.25,0.5,INK)
			v.fill(-0.375,0.25,-0.25,0.75,0.25,0.5,CLOTH)
			v.fill(-0.125,0.5,-0.125,0.25,0.125,0.25,Art.ICE)
		2:
			for x: float in [-0.25,0.125]:
				v.fill(x,0.125,0,0.125,0.625,0.125,CLOTH)
			v.fill(-0.25,0.75,-0.125,0.5,0.125,0.375,CLOTH)
			v.fill(-0.125,0.375,0.125,0.25,0.25,0.125,Art.LILAC)
	return v.mesh()
