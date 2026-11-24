extends RefCounted
## The suspension, row and flared mouth read from the workshop camera.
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
		3:
			var p := _mouth()
			var neck := p * Vector3(0,-0.64,0)
			v.bar(Vector3(neck.x,0.01,neck.z),neck,0.20,IRON,6)
			# The shell turns back along its inner face, leaving the bore open.
			v.metal(PackedVector2Array([Vector2(0.24,-0.68),Vector2(0.27,-0.37),
				Vector2(0.48,-0.08),Vector2(0.95,0.39),Vector2(0.98,0.49)]),VIOLET,p,8)
			v.metal(PackedVector2Array([Vector2(0.98,0.49),Vector2(0.86,0.53),
				Vector2(0.77,0.47)]),LAVENDER,p,8)
			v.metal(PackedVector2Array([Vector2(0.77,0.47),Vector2(0.37,-0.04),
				Vector2(0.16,-0.36),Vector2(0.16,-0.68),Vector2(0.24,-0.68)]),IRON,p,8)
			v.body(PackedVector2Array([Vector2(0.76,0.43),Vector2(0.65,0.44)]),p,8)


static func _mouth() -> Transform3D:
	var direction := Vector3(-0.25,0.25,0.94).normalized()
	return Transform3D(Basis(Quaternion(Vector3.UP,direction)),Vector3(0,-0.96,0.06))


static func offset(generation: int, slot: int) -> Vector3:
	match generation:
		1: return Vector3(0,-1.17+slot*0.101,0)
		2:
			var h: float = RELAY_LENGTH[slot%3]
			return Vector3(((slot%3)-1)*0.70,-0.29-h+0.32+floori(slot/3.0)*0.19,0)
		3:
			var angle := TAU*slot/7
			return _mouth()*Vector3(0.615*cos(angle),0.34,0.615*sin(angle))
	return Vector3.ZERO


static func carrier(v: Tube, generation: int, slot: int) -> void:
	match generation:
		1:
			var r := 0.335-0.028*slot
			v.bar(Vector3(0,-0.045,0),Vector3(0,0.045,0),r,CHARGE,8)
		2:
			v.bar(Vector3(0,-0.065,0),Vector3(0,0.065,0),0.16,CHARGE,8)
		3:
			var angle := TAU*slot/7
			var arm := _mouth().basis*Vector3(-sin(angle),0,cos(angle))*0.20
			v.bar(-arm,arm,0.075,CHARGE,6)
