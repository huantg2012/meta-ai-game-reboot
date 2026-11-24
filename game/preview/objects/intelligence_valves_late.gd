extends RefCounted
## Each mount carries its full silhouette before any of the seven charges arrive.
const Tube = preload("res://preview/objects/crystal_vessel.gd")
const BODY := Color("#9e79b0")
const CERAMIC := Color("#c8add6")
const SHADE := Color("#755387")
const CORE := Color("#e6a3fb")
const FEET := [Vector3(0.31,-1.70,0.78), Vector3(-0.93,-1.70,-0.03), Vector3(0.66,-1.70,-0.70)]
const ROOT := Vector3(-0.18,-1.63,0.02)
const TIPS := [Vector3(-0.85,-0.14,0.35),Vector3(0.85,-0.56,-0.43)]


static func frame(v: Tube, generation: int) -> void:
	match generation:
		4: _clamp(v)
		5: _delay_loop(v)
		6: _fork(v)
		7: _crown(v)


static func _clamp(v: Tube) -> void:
	var upper := Vector3(0.12,-0.38,0)
	var lower := Vector3(0.12,-1.48,0)
	v.bar(Vector3(-0.36,0,0),upper,0.24,SHADE)
	v.bar(upper,Vector3(-0.74,-0.48,-0.05),0.25,BODY)
	v.bar(Vector3(-0.74,-0.48,-0.05),Vector3(-0.79,-1.34,-0.06),0.24,SHADE)
	v.bar(Vector3(-0.79,-1.34,-0.06),lower,0.25,BODY)
	var jaw := PackedVector2Array([
		Vector2(0,-0.20),Vector2(0.47,-0.20),Vector2(0.70,-0.06),
		Vector2(0.69,0.13),Vector2(0.49,0.24),Vector2(0,0.24)])
	v.metal(jaw,CERAMIC,Transform3D(Basis.IDENTITY,upper),8)
	v.metal(jaw,BODY,Transform3D(Basis(Vector3.RIGHT,PI),lower),8)
	v.body(PackedVector2Array([Vector2(0.23,-1.27),Vector2(0.32,-1.18),
		Vector2(0.32,-0.69),Vector2(0.23,-0.59)]),Transform3D(Basis.IDENTITY,Vector3(0.12,0,0)),8)


static func _loop_pose() -> Transform3D:
	return Transform3D(Basis(Vector3.UP,0.25) * Basis(Vector3.RIGHT,1.27),Vector3(0,-0.92,0))


static func _delay_loop(v: Tube) -> void:
	var pose := _loop_pose()
	# Closed annular cross section with a large through-hole. The transparent
	# channel sits on the face, so an empty ring still has a solid silhouette.
	v.metal(PackedVector2Array([
		Vector2(0.54,-0.14),Vector2(0.81,-0.14),Vector2(0.95,-0.04),
		Vector2(0.95,0.08),Vector2(0.84,0.15),Vector2(0.57,0.15),
		Vector2(0.51,0.05),Vector2(0.54,-0.14)]),BODY,pose,12)
	v.loop_shell(0.72,0.13,pose.translated_local(Vector3.UP*0.21),18)
	v.block(Vector3(0,-0.04,-0.18),Vector3(0.48,0.22,0.40),SHADE)


static func _fork(v: Tube) -> void:
	v.bar(ROOT-Vector3.UP*0.14,ROOT+Vector3.UP*0.17,0.29,SHADE,8)
	for tip: Vector3 in TIPS:
		var dir := tip-ROOT
		var pose := Transform3D(Basis(Quaternion(Vector3.UP,dir.normalized())),ROOT)
		var length := dir.length()
		# A solid spar runs along the back of each tapering chamber.
		v.bar(ROOT-Vector3.BACK*0.12,tip-Vector3.BACK*0.12,0.17,BODY,6)
		v.body(PackedVector2Array([Vector2(0.11,0.06),Vector2(0.23,0.39),
			Vector2(0.21,length-0.19),Vector2(0.14,length)]),pose,8)
		v.bar(tip-dir.normalized()*0.18,tip+dir.normalized()*0.06,0.24,CERAMIC,8)
	v.bar(TIPS[0],Vector3(-0.85,0.01,0.35),0.18,SHADE)


static func _crown(v: Tube) -> void:
	# Three haunches sweep out, then down. Their feet define a triangle in
	# plan, leaving arched openings through the whole lower half of the rig.
	for foot: Vector3 in FEET:
		var out := Vector3(foot.x,0,foot.z)
		var shoulder := out*0.44 + Vector3.DOWN*0.58
		var knee := out*0.9 + Vector3.DOWN*0.91
		v.bar(shoulder,knee,0.23,CERAMIC,6)
		v.bar(knee,foot,0.175,BODY,6)
		v.bar(foot+Vector3.UP*0.04,foot-Vector3.UP*0.09,0.21,SHADE,6)
	v.metal(PackedVector2Array([Vector2(0,-0.80),Vector2(0.40,-0.77),
		Vector2(0.64,-0.62),Vector2(0.60,-0.50),Vector2(0,-0.50)]),BODY,Transform3D.IDENTITY,8)
	v.body(PackedVector2Array([Vector2(0.50,-0.54),Vector2(0.59,-0.40),
		Vector2(0.51,-0.24),Vector2(0.34,-0.18)]),Transform3D.IDENTITY,8)
	v.metal(PackedVector2Array([Vector2(0,-0.25),Vector2(0.58,-0.25),
		Vector2(0.49,-0.12),Vector2(0.23,0.03),Vector2(0,0.03)]),CERAMIC,Transform3D.IDENTITY,8)


static func offset(generation: int, slot: int) -> Vector3:
	match generation:
		4: return Vector3(0.12,-1.22+slot*0.094,0)
		5:
			var angle := -PI*0.5 + TAU*slot/7.0
			return _loop_pose()*Vector3(0.72*cos(angle),0.21,0.72*sin(angle))
		6:
			var arm := slot%2
			var tip: Vector3 = TIPS[arm]
			var count := 4 if arm == 0 else 3
			return ROOT.lerp(tip,0.13+(floori(slot/2.0)+0.5)*0.72/count)+Vector3.BACK*0.065
		7:
			if slot == 0: return Vector3(0,-0.39,0)
			var angle := TAU*(slot-1)/6.0
			return Vector3(0.31*cos(angle),-0.39,0.31*sin(angle))
	return Vector3.ZERO


static func carrier(v: Tube, generation: int, slot: int) -> void:
	match generation:
		4: v.bar(Vector3.DOWN*0.04,Vector3.UP*0.04,0.23,CORE,8)
		5:
			var angle := -PI*0.5+TAU*slot/7.0
			var mid := Vector3(cos(angle),0,sin(angle))*0.72
			for side: float in [-1.0,1.0]:
				var edge := angle+side*0.42
				var arm := Vector3(cos(edge),0,sin(edge))*0.72-mid
				v.bar(Vector3.ZERO,_loop_pose().basis*arm,0.09,CORE)
		6:
			var tip: Vector3 = TIPS[slot%2]
			var dir := (tip-ROOT).normalized()
			v.bar(-dir*0.15,dir*0.15,0.13,CORE,6)
		7: v.bar(Vector3.DOWN*0.09,Vector3.UP*0.09,0.17,CORE,6)
