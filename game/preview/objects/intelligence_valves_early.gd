extends RefCounted
## Bench instruments for the first three generations of knowledge storage.
const Tube = preload("res://preview/objects/crystal_vessel.gd")
const IRON := Color("#57465f")
const VIOLET := Color("#965fb3")
const LAVENDER := Color("#d7b8dc")
const CHARGE := Color("#f2a4ff")
const RELAY_LENGTH := [1.33, 1.05, 1.49]


static func frame(v: Tube, generation: int) -> void:
	match generation:
		1:
			v.metal(PackedVector2Array([Vector2(0,-0.29), Vector2(0.21,-0.29),
				Vector2(0.30,-0.16), Vector2(0.30,0.02), Vector2(0,0.02)]), LAVENDER, Transform3D.IDENTITY, 8)
			# The solid heel and clear belly share one pear profile.
			v.metal(PackedVector2Array([Vector2(0,-1.72), Vector2(0.32,-1.62),
				Vector2(0.55,-1.37), Vector2(0.59,-1.16)]), VIOLET, Transform3D.IDENTITY, 10)
			v.body(PackedVector2Array([Vector2(0.59,-1.16), Vector2(0.58,-1.02),
				Vector2(0.46,-0.79), Vector2(0.28,-0.52), Vector2(0.17,-0.27)]), Transform3D.IDENTITY, 10)
		2:
			v.block(Vector3(0,-0.15,0),Vector3(2.04,0.32,0.55),VIOLET)
			for i in 3:
				var h: float = RELAY_LENGTH[i]
				var p := Transform3D(Basis.IDENTITY, Vector3((i-1)*0.70,-0.29,0))
				v.metal(PackedVector2Array([Vector2(0,-h), Vector2(0.18,-h),
					Vector2(0.255,-h+0.09), Vector2(0.255,-h+0.27)]), LAVENDER, p, 8)
				v.body(PackedVector2Array([Vector2(0.255,-h+0.27), Vector2(0.255,-0.31)]), p, 8)
				v.metal(PackedVector2Array([Vector2(0.255,-0.31), Vector2(0.29,-0.23),
					Vector2(0.29,0.01), Vector2(0,0.01)]), IRON, p, 8)
		3: _comparator(v)


# A dual-film optical comparator. Both slides lie in the same focal plane,
# while the source plates remain visible in the open magazine underneath.
const CHASSIS := Color("#59656e")
const ENAMEL := Color("#c6b9ad")
const BAKELITE := Color("#503f55")
const GLASS_LIGHT := Color("#b18cc9")


static func _table() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, 0.38), Vector3(0, -1.02, 0.12))


static func comparator_window(side: int) -> Vector3:
	return _table() * Vector3(-0.47 if side == 0 else 0.47, 0.17, 0.07)


static func comparator_scan_axis() -> Vector3:
	return _table().basis.z


static func _comparator(v: Tube) -> void:
	var table := _table()
	v.block(table.origin, Vector3(2.06, 0.17, 1.04), ENAMEL, table.basis)
	for side in 2:
		var x := -0.47 if side == 0 else 0.47
		var well := table.translated_local(Vector3(x, 0.09, 0.07))
		v.block(well.origin, Vector3(0.86, 0.045, 0.80), BAKELITE, well.basis)
		v.block(well * Vector3(0, 0.035, 0),
				Vector3(0.73, 0.029, 0.66), GLASS_LIGHT, well.basis)
		var surface := well.translated_local(Vector3.UP * 0.056)
		# A photographic frame and two text exposures survive the clear cover.
		if side == 0:
			v.block(surface.origin, Vector3(0.43, 0.014, 0.34), VIOLET, surface.basis)
		else:
			for line in 2:
				v.block(surface * Vector3(-0.03 * line, 0, -0.075 + 0.16 * line),
						Vector3(0.50 - 0.12 * line, 0.014, 0.065), VIOLET, surface.basis)
		v.quad(surface * Vector3(-0.36, 0.014, -0.34), surface * Vector3(0.36, 0.014, -0.34),
				surface * Vector3(0.36, 0.014, 0.34), surface * Vector3(-0.36, 0.014, 0.34), true, Color.WHITE)

	# The pearlescent neck is one continuous folded casting. It holds the
	# reader above the left film window, with open sightlines on three sides.
	var yz := PackedVector2Array([Vector2(-1.61,-0.41), Vector2(-0.40,-0.44),
			Vector2(-0.16,-0.25), Vector2(-0.16,0.17), Vector2(-0.34,0.17),
			Vector2(-0.38,-0.16), Vector2(-0.52,-0.23), Vector2(-1.61,-0.22)])
	_cast_neck(v, yz)
	var lens := Transform3D(Basis.IDENTITY, Vector3(-0.47,-0.32,0.15))
	v.metal(PackedVector2Array([Vector2(0,-0.31), Vector2(0.25,-0.31),
			Vector2(0.29,-0.24), Vector2(0.30,-0.06), Vector2(0.18,0.05),
			Vector2(0,0.05)]), BAKELITE, lens, 8)
	v.body(PackedVector2Array([Vector2(0,-0.34), Vector2(0.14,-0.35),
			Vector2(0.21,-0.30)]), lens, 8)

	# An open drawer with room for the seven photographic masters.
	v.block(Vector3(0,-1.87,0.12), Vector3(1.63,0.13,0.97), CHASSIS)
	for x in [-0.68, 0.63]:
		v.block(Vector3(x,-1.47,-0.33), Vector3(0.18,0.76,0.26), CHASSIS)


static func _cast_neck(v: Tube, profile: PackedVector2Array) -> void:
	# Extrude the concave side profile, triangulating its two flat cheeks.
	var tris := Geometry2D.triangulate_polygon(profile)
	for side in [-1, 1]:
		var x: float = -0.47 + side * 0.135
		for i in range(0, tris.size(), 3):
			var a := profile[tris[i]]
			var b := profile[tris[i+2 if side > 0 else i+1]]
			var c := profile[tris[i+1 if side > 0 else i+2]]
			var end := Vector3(x,c.x,c.y)
			v.quad(Vector3(x,a.x,a.y), Vector3(x,b.x,b.y), end, end, false, ENAMEL)
	for i in profile.size():
		var a := profile[i]
		var b := profile[(i+1) % profile.size()]
		v.quad(Vector3(-0.605,a.x,a.y), Vector3(-0.335,a.x,a.y),
				Vector3(-0.335,b.x,b.y), Vector3(-0.605,b.x,b.y), false, ENAMEL)


static func offset(generation: int, slot: int) -> Vector3:
	match generation:
		1: return Vector3(0,-1.17+slot*0.101,0)
		2:
			var h: float = RELAY_LENGTH[slot%3]
			return Vector3(((slot%3)-1)*0.70,-0.29-h+0.32+floori(slot/3.0)*0.19,0)
		3: return Vector3(0, -1.77 + slot * 0.073, 0.235 - slot * 0.025)
	return Vector3.ZERO


static func carrier(v: Tube, generation: int, slot: int) -> void:
	match generation:
		1:
			var r := 0.335-0.028*slot
			v.bar(Vector3(0,-0.045,0),Vector3(0,0.045,0),r,CHARGE,8)
		2:
			v.bar(Vector3(0,-0.065,0),Vector3(0,0.065,0),0.16,CHARGE,8)
		3:
			# Each plate is a whole photographic master with an exposed index edge.
			v.block(Vector3.ZERO, Vector3(1.32,0.064,0.86), VIOLET)
			var tab_x := -0.39 if slot % 2 == 0 else 0.39
			v.block(Vector3(tab_x,0,0.428), Vector3(0.48,0.056,0.10), CHARGE)
