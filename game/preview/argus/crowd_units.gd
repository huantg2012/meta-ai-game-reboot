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

static func orbit_unit(kind: int) -> ArrayMesh:
	return _far_unit(kind, true, true)

static func _far_unit(kind: int, dynamic_hair := true, compact := false) -> ArrayMesh:
	var v = OrbitBlocks.new() if compact else Vox.new()
	match kind:
		0:
			if compact:
				# At this scale a solid shin and shoe still leave the gap between the feet.
				v.fill(-0.125,0,-0.25,0.125,0.25,0.25,DENIM)
				v.fill(0.125,0,0,0.125,0.25,0.25,SHOES)
			else:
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


# Three faces of each box suffice from any viewpoint. The shader reflects
# them about the box center to select the three that face the camera.
class OrbitBlocks:
	const FACES := [
		1,5,7, 1,7,3, 4,6,7, 4,7,5, 2,3,7, 2,7,6,
	]
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var centers_xy := PackedVector2Array()
	var centers_z := PackedVector2Array()

	func fill(x: float, y: float, z: float, w: float, h: float, d: float, tint: Color) -> void:
		var first := vertices.size()
		for i in range(1,8):
			vertices.append(Vector3(x+w*(i&1),y+h*((i>>1)&1),z+d*(i>>2)))
			colors.append(tint)
			centers_xy.append(Vector2(x+w*0.5,y+h*0.5))
			centers_z.append(Vector2(z+d*0.5,0.0))
		for i in FACES:
			indices.append(first+i-1)

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = centers_xy
		arrays[Mesh.ARRAY_TEX_UV2] = centers_z
		arrays[Mesh.ARRAY_INDEX] = indices
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return result
