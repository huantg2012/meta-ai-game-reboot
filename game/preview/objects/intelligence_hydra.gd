extends RefCounted
## An optical Y junction machined into one carrier. The seven charges occupy
## the central splitter and three sections of each outgoing waveguide.
const Tube = preload("res://preview/objects/crystal_vessel.gd")
const JUNCTION := Vector3(0, -1.07, 0.19)
const FERRULE := Color("#756f89")
const CERAMIC := Color("#c5b9d1")
const ALLOY := Color("#9394a3")
const CHANNEL := Color("#8056a2")
const CHARGE := Color("#e5a3ff")
const OUTLINE := [
	Vector2(-0.25, -1.64), Vector2(0.25, -1.64),
	Vector2(0.29, -1.23), Vector2(0.96, -0.29),
	Vector2(0.95, -0.15), Vector2(0.72, -0.01),
	Vector2(0.60, -0.06), Vector2(0, -0.83),
	Vector2(-0.60, -0.06), Vector2(-0.72, -0.01),
	Vector2(-0.95, -0.15), Vector2(-0.96, -0.29),
	Vector2(-0.29, -1.23),
]


static func _pose() -> Transform3D:
	var tilt := Basis(Vector3.UP, 0.47) * Basis(Vector3.RIGHT, -0.27)
	var pivot := Vector3(0, -0.85, 0)
	return Transform3D(tilt, pivot - tilt * pivot)


static func _tip(side: int) -> Vector3:
	return Vector3(side * 0.84, -0.10, 0.19)


static func inlet() -> Vector3:
	return _pose() * Vector3(0, -1.69, 0.19)


static func splitter() -> Vector3:
	return _pose() * JUNCTION


static func outlet(side: int) -> Vector3:
	return _pose() * _tip(side)


static func path(side: int) -> PackedVector3Array:
	# The bright trace travels on the front surface of the crystal.
	var window := _pose().basis * Vector3(0, 0, 0.14)
	return PackedVector3Array([inlet(), splitter() + window, outlet(side) + window, outlet(side)])


static func frame(v: Tube) -> void:
	var pose := _pose()
	var front := PackedVector3Array()
	var bevel := PackedVector3Array()
	var back := PackedVector3Array()
	var pivot := Vector2(0, -0.85)
	for point: Vector2 in OUTLINE:
		var lip := pivot + (point - pivot) * 0.94
		front.append(pose * Vector3(lip.x, lip.y, 0.11))
		bevel.append(pose * Vector3(point.x, point.y, 0.015))
		back.append(pose * Vector3(point.x, point.y, -0.28))
	# One watertight casting, including the large V-shaped cutout.
	var triangles := Geometry2D.triangulate_polygon(PackedVector2Array(OUTLINE))
	for triangle in range(0, triangles.size(), 3):
		var a := triangles[triangle]
		var b := triangles[triangle + 1]
		var c := triangles[triangle + 2]
		v.quad(front[a], front[c], front[b], front[a], false, ALLOY)
		v.quad(back[a], back[b], back[c], back[a], false, FERRULE)
	for i in front.size():
		var j := (i + 1) % front.size()
		v.quad(back[i], bevel[i], bevel[j], back[j], false, FERRULE)
		v.quad(bevel[i], front[i], front[j], bevel[j], false, CERAMIC)

	# The inlet captures the stem. Both outlets carry a ceramic coupling
	# collar and an exposed glass end face, visible also from the rear.
	_guide(v, Vector3(0, -1.69, 0.19), JUNCTION, 0.17)
	for side: int in [-1, 1]:
		var tip := _tip(side)
		var axis := (tip - JUNCTION).normalized()
		_guide(v, JUNCTION, tip, 0.19)
		var mouth := tip - axis * 0.05
		var collar := Transform3D(Basis(Quaternion(Vector3.UP, axis)), mouth)
		v.metal(PackedVector2Array([Vector2(0.16, -0.12), Vector2(0.24, -0.12),
			Vector2(0.25, -0.06), Vector2(0.23, 0.07), Vector2(0.16, 0.07),
			Vector2(0.16, -0.12)]), CERAMIC, pose * collar, 8)
		v.bar(pose * (tip - axis * 0.10), pose * (tip + axis * 0.018), 0.115, CHANNEL, 6)


static func _guide(v: Tube, a: Vector3, b: Vector3, radius: float) -> void:
	var delta := b - a
	var guide := Transform3D(Basis(Quaternion(Vector3.UP, delta.normalized())), a)
	var length := delta.length()
	v.body(PackedVector2Array([Vector2(0, 0), Vector2(radius * 0.81, 0),
		Vector2(radius, 0.055), Vector2(radius, length - 0.055),
		Vector2(radius * 0.81, length), Vector2(0, length)]), _pose() * guide, 8)


static func offset(slot: int) -> Vector3:
	if slot == 0:
		return splitter()
	var side := -1 if slot % 2 == 1 else 1
	var step := floori((slot - 1) / 2.0)
	return _pose() * JUNCTION.lerp(_tip(side), 0.25 + step * 0.275)


static func carrier(v: Tube, slot: int) -> void:
	if slot == 0:
		# An exposed four-facet splitter catches the root signal.
		v.metal(PackedVector2Array([Vector2(0, -0.23), Vector2(0.22, -0.04),
			Vector2(0.21, 0.055), Vector2(0, 0.18)]), CHARGE,
			Transform3D(_pose().basis * Basis(Vector3.UP, PI / 4.0), Vector3.ZERO), 4)
		return
	var side := -1 if slot % 2 == 1 else 1
	var axis := (_pose().basis * (_tip(side) - JUNCTION)).normalized()
	var section := Transform3D(Basis(Quaternion(Vector3.UP, axis)), Vector3.ZERO)
	v.metal(PackedVector2Array([Vector2(0, -0.147), Vector2(0.093, -0.147),
		Vector2(0.145, -0.10), Vector2(0.145, 0.10), Vector2(0.093, 0.147),
		Vector2(0, 0.147)]), CHARGE, section, 8)
