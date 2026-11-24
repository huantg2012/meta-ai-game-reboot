extends RefCounted
## Each mount carries its full silhouette before any of the seven charges arrive.
const Tube = preload("res://preview/objects/crystal_vessel.gd")
const BODY := Color("#9e79b0")
const CERAMIC := Color("#c8add6")
const SHADE := Color("#755387")
const CORE := Color("#e6a3fb")
const Hydra = preload("res://preview/objects/intelligence_hydra.gd")
const Themis = preload("res://preview/objects/intelligence_themis.gd")


static func frame(v: Tube, generation: int) -> void:
	match generation:
		4: _clamp(v)
		5: _delay_loop(v)
		6: Hydra.frame(v)
		7: Themis.frame(v)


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


static func offset(generation: int, slot: int) -> Vector3:
	match generation:
		4: return Vector3(0.12,-1.22+slot*0.094,0)
		5:
			var angle := -PI*0.5 + TAU*slot/7.0
			return _loop_pose()*Vector3(0.72*cos(angle),0.21,0.72*sin(angle))
		6: return Hydra.offset(slot)
		7: return Themis.offset(slot)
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
		6: Hydra.carrier(v, slot)
		7: Themis.carrier(v, slot)
