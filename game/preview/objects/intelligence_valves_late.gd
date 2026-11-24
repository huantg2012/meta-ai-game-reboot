extends RefCounted
## Each mount carries its full silhouette before any of the seven charges arrive.
const Tube = preload("res://preview/objects/crystal_vessel.gd")
const BODY := Color("#9e79b0")
const CERAMIC := Color("#c8add6")
const SHADE := Color("#755387")
const CORE := Color("#e6a3fb")
# The split runs diagonally through both machined crystal poles and the carrier.
const FAULT_YAW := 0.44
const HALF_SECTION := [Vector2(0, -0.37), Vector2(0.42, -0.51),
		Vector2(0.78, -0.23), Vector2(0.78, 0.17), Vector2(0.46, 0.53), Vector2(0, 0.40)]
const LEFT_SHOULDER := -0.72
const RIGHT_SHOULDER := -0.88
const LEFT_TIP := -0.13
const RIGHT_TIP := -0.32
const CRYSTAL_ORDER := [0,-1,1,-2,2,-3,3]

const HELIX_RADIUS := 0.58


static func frame(v: Tube, generation: int) -> void:
	match generation:
		4: _clamp(v)
		5: _delay_loop(v)
		6: _double_helix(v)
		7: _split_crystal(v)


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


static func _helix_axis(strand: int, t: float) -> Vector3:
	var angle := -0.52 + t * TAU * 1.03 + strand * PI
	return Vector3(cos(angle), 0, sin(angle))


# Lean the spindle into its mounting rail so the live elevated view can
# look through the spaces between the two windings.
static func _spindle_point(point: Vector3) -> Vector3:
	var pivot := Vector3.DOWN*0.95
	return pivot + (point-pivot).rotated(Vector3(-0.85,0,0.53).normalized(), 0.37)


static func _ribbon_slice(strand: int, t: float, inner: float, outer: float,
		height: float, local_origin: Vector3) -> PackedVector3Array:
	var radial := _helix_axis(strand, t)
	var center := Vector3.UP * lerpf(-1.72, -0.22, t)
	return PackedVector3Array([_spindle_point(center + radial*inner - Vector3.UP*height) - local_origin,
		_spindle_point(center + radial*outer - Vector3.UP*height) - local_origin,
		_spindle_point(center + radial*outer + Vector3.UP*height) - local_origin,
		_spindle_point(center + radial*inner + Vector3.UP*height) - local_origin])


# Both the permanent ceramic and the stored charge follow the same two paths.
static func _ribbon(v: Tube, strand: int, start: float, end: float, inner: float, outer: float,
		height: float, tint: Color, glass := false, local_origin := Vector3.ZERO) -> void:
	var steps := maxi(1, ceili((end - start) * 16))
	var previous := _ribbon_slice(strand, start, inner, outer, height, local_origin)
	v.quad(previous[0],previous[1],previous[2],previous[3],glass,tint)
	for step in range(1, steps + 1):
		var t := lerpf(start, end, float(step) / steps)
		var current := _ribbon_slice(strand, t, inner, outer, height, local_origin)
		for side in 4:
			var next := (side+1)%4
			v.quad(previous[side],current[side],current[next],previous[next],glass,tint)
		previous = current
	v.quad(previous[3],previous[2],previous[1],previous[0],glass,tint)


static func _double_helix(v: Tube) -> void:
	var socket := Vector3(0,-0.12,0)
	v.bar(Vector3.ZERO, socket, 0.23, SHADE, 8)
	for strand in 2:
		var pole := _spindle_point(_helix_axis(strand, 1.0) * HELIX_RADIUS + Vector3.DOWN * 0.22)
		v.bar(socket, pole, 0.13, SHADE, 6)
		var pigment := Color("#dbc3ed") if strand == 0 else Color("#9161bd")
		_ribbon(v,strand,0,1,0.45,0.67,0.125,pigment)
		_ribbon(v,strand,0,1,0.67,0.77,0.088,Color.WHITE,true)


static func _fault_axis(y: float) -> Vector3:
	return Vector3(-0.30 * (y + 0.96), y, -0.44 * (y + 0.96)).rotated(Vector3.UP, FAULT_YAW)


static func _pole_slice(side: int, y: float, width: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for uv: Vector2 in HALF_SECTION:
		var p := Vector3(side * (0.32 + width * uv.x), 0, width * uv.y)
		points.append(_fault_axis(y) + p.rotated(Vector3.UP, FAULT_YAW))
	if side < 0:
		points.reverse()
	return points


static func _crystal_pole(v: Tube, side: int, profile: Array[Vector2]) -> void:
	var ring := _pole_slice(side, profile[0].y, profile[0].x)
	for i in range(1, ring.size() - 1):
		v.quad(ring[0], ring[i+1], ring[i], ring[0], false, SHADE)
	for layer in range(1, profile.size()):
		var upper := _pole_slice(side, profile[layer].y, profile[layer].x)
		for i in ring.size():
			var next := (i + 1) % ring.size()
			var tint := BODY if side < 0 else Color("#9275ba")
			if layer == 2:
				tint = Color("#594c71")
			elif layer >= 3:
				tint = CERAMIC if side < 0 else Color("#bba1da")
			v.quad(ring[i], ring[next], upper[next], upper[i], false, tint)
		ring = upper
	for i in range(1, ring.size() - 1):
		v.quad(ring[0], ring[i], ring[i+1], ring[0], false, CERAMIC)


static func _split_crystal(v: Tube) -> void:
	# Offset the two shoulders as well as the tips. The dark slit through
	# their full height remains visible when the central channel is full.
	_crystal_pole(v, -1, [Vector2(0.08,-1.64), Vector2(0.94,LEFT_SHOULDER-0.09),
		Vector2(0.97,LEFT_SHOULDER), Vector2(0.12,LEFT_TIP)])
	_crystal_pole(v, 1, [Vector2(0.05,-1.86), Vector2(0.98,RIGHT_SHOULDER-0.09),
		Vector2(1.0,RIGHT_SHOULDER), Vector2(0.18,RIGHT_TIP)])
	var top := _fault_axis(-0.16)
	var base := _fault_axis(-1.76)
	v.bar(top, Vector3(top.x,0.035,top.z), 0.235, SHADE, 8)
	var pose := Transform3D(Basis(Quaternion(Vector3.UP,(top-base).normalized())), base)
	var length := top.distance_to(base)
	v.body(PackedVector2Array([Vector2(0,0),Vector2(0.18,length*0.18),
		Vector2(0.33,length*0.51),Vector2(0.19,length*0.79),Vector2(0.07,length)]),pose,6)



static func offset(generation: int, slot: int) -> Vector3:
	match generation:
		4: return Vector3(0.12,-1.22+slot*0.094,0)
		5:
			var angle := -PI*0.5 + TAU*slot/7.0
			return _loop_pose()*Vector3(0.72*cos(angle),0.21,0.72*sin(angle))
		6:
			var strand := slot%2
			var count := 4 if strand == 0 else 3
			var t := (floori(slot/2.0) + 0.5) / count
			return _spindle_point(_helix_axis(strand, t)*0.70 + Vector3.UP*lerpf(-1.72,-0.22,t))
		7: return _fault_axis(-0.96 + 0.178 * CRYSTAL_ORDER[slot])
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
			var strand := slot%2
			var count := 4 if strand == 0 else 3
			var start := (floori(slot/2.0) + 0.08) / count
			var end := (floori(slot/2.0) + 0.92) / count
			_ribbon(v,strand,start,end,0.685,0.735,0.072,CORE,false,offset(6,slot))
		7:
			var axis := (_fault_axis(-0.35) - _fault_axis(-1.35)).normalized()
			var pose := Transform3D(Basis(Quaternion(Vector3.UP,axis)),Vector3.ZERO)
			var radius := 0.264 - absf(CRYSTAL_ORDER[slot]) * 0.047
			v.metal(PackedVector2Array([Vector2(0,-0.10),Vector2(radius*0.81,-0.10),
				Vector2(radius,-0.02),Vector2(radius,0.045),Vector2(radius*0.82,0.097),
				Vector2(0,0.097)]),Color("#df97ff"),pose,6)
