extends RefCounted
## One wafer-scale processor on its liquid-cooled backing plate. All parts
## share the facility's unshaded vertex-color material and one mesh surface.

const GRAPHITE := Color("#344857")
const CAST := Color("#84a8ac")
const ENAMEL := Color("#177c88")
const COPPER := Color("#c18c5e")
const GASKET := Color("#233941")
const NICKEL := Color("#d4d4b9")
const LIGHT := Vector3(-0.42, 0.78, 0.46)
const WAFER_RADIUS := 0.70
const DIE_PITCH := 0.168
const ORIGIN := Vector3(0, 0.865, -0.04)
const TILT := -0.37

var faces := SurfaceTool.new()
var wafer_space := Transform3D(Basis(Vector3.RIGHT, TILT), ORIGIN)


static func build() -> ArrayMesh:
	var assembly := new()
	assembly.faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	assembly._manifold()
	assembly._processor()
	assembly._stack_mount()
	assembly._cooling_lines()
	assembly.faces.index()
	return assembly.faces.commit()


# Lit like the voxel art. Curved faces get their own changing normals, while
# flat castings hold a single value across the complete face.
func _lit(pigment: Color, normal: Vector3) -> Color:
	var gain := 0.62 + 0.39 * maxf(0.0, normal.dot(LIGHT))
	return Color(pigment.r * gain, pigment.g * gain, pigment.b * gain)


func _vertex(position: Vector3, tint: Color) -> void:
	faces.set_color(tint)
	faces.add_vertex(position)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for p: Vector3 in [a, b, c, a, c, d]:
		_vertex(p, color)


func _flat_cap(outline: PackedVector2Array, depth: float, pose: Transform3D, color: Color) -> void:
	for i in Geometry2D.triangulate_polygon(outline):
		var p := outline[i]
		_vertex(pose * Vector3(p.x, p.y, depth), color)


# Extrude a single cut profile with an inset lip. Concave regions stay open.
func _casting(outline: PackedVector2Array, back: float, front: float, bevel: float,
		pose: Transform3D, color: Color) -> void:
	if Geometry2D.is_polygon_clockwise(outline):
		outline = outline.duplicate()
		outline.reverse()
	var inset := PackedVector2Array()
	for i in outline.size():
		var entering := (outline[i] - outline[i - 1]).normalized()
		var leaving := (outline[(i + 1) % outline.size()] - outline[i]).normalized()
		var bisector := (entering.orthogonal() + leaving.orthogonal()).normalized()
		inset.append(outline[i] - bisector * bevel / maxf(0.2, bisector.dot(leaving.orthogonal())))
	_flat_cap(inset, front, pose, _lit(color, pose.basis.z))
	_flat_cap(outline, back, pose, _lit(color, -pose.basis.z))
	for i in outline.size():
		var j := (i + 1) % outline.size()
		var edge := (outline[j] - outline[i]).normalized().orthogonal()
		var n := pose.basis * Vector3(edge.x, edge.y, 0)
		var a := Vector3(outline[i].x, outline[i].y, back)
		var b := Vector3(outline[j].x, outline[j].y, back)
		var c := Vector3(outline[j].x, outline[j].y, front - bevel)
		var d := Vector3(outline[i].x, outline[i].y, front - bevel)
		var e := Vector3(inset[j].x, inset[j].y, front)
		var f := Vector3(inset[i].x, inset[i].y, front)
		_quad(pose * a, pose * b, pose * c, pose * d, _lit(color, n))
		_quad(pose * d, pose * c, pose * e, pose * f, _lit(color, (n + pose.basis.z).normalized()))


func _manifold() -> void:
	# Top view of the cast coolant reservoir. Its flat nose also backs the
	# existing in-game load lamp. The narrow heel leaves both returns exposed.
	var foot := PackedVector2Array([Vector2(-0.86,-0.835), Vector2(0.76,-0.835),
		Vector2(0.94,-0.60), Vector2(0.94,0.13), Vector2(0.66,0.835),
		Vector2(-0.52,0.835), Vector2(-0.95,0.27), Vector2(-0.95,-0.62)])
	var horizontal := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
	_casting(foot, 0.0, 0.32, 0.035, horizontal, GRAPHITE)
	# A recessed glass strip receives the existing 0.93-wide live load lamp.
	var window := PackedVector2Array([Vector2(-0.33,0.245),Vector2(-0.28,0.175),
		Vector2(0.65,0.175),Vector2(0.71,0.245),Vector2(0.68,0.304),Vector2(-0.30,0.304)])
	_flat_cap(window, 0.836, Transform3D.IDENTITY, GASKET)
	# Two inset bus contacts remain visible to the left of the status window.
	for i in 2:
		var x := -0.73 + i * 0.14
		var pad := PackedVector2Array([Vector2(x,0.13),Vector2(x+0.055,0.13),
			Vector2(x+0.13,0.235),Vector2(x+0.075,0.235)])
		_flat_cap(pad, 0.836, Transform3D.IDENTITY, COPPER)
	var saddle := PackedVector2Array([Vector2(-0.89,0.13), Vector2(-0.77,0.16),
		Vector2(-0.70,-0.12), Vector2(-0.57,-0.37), Vector2(-0.35,-0.55),
		Vector2(-0.12,-0.62), Vector2(0.16,-0.62), Vector2(0.41,-0.52),
		Vector2(0.62,-0.32), Vector2(0.73,-0.10), Vector2(0.84,-0.12),
		Vector2(0.87,-0.32), Vector2(0.73,-0.54), Vector2(0.55,-0.76),
		Vector2(-0.55,-0.76), Vector2(-0.86,-0.42), Vector2(-0.93,-0.09)])
	_casting(saddle, -0.39, 0.20, 0.035, wafer_space, CAST)
	for seat: Vector2 in [Vector2(-0.843,0.073),Vector2(0.795,-0.175)]:
		var socket := PackedVector2Array()
		for i in 6:
			socket.append(seat + Vector2.from_angle(TAU*i/6) * 0.031)
		_flat_cap(socket, 0.202, wafer_space, GASKET)
		for i in socket.size():
			socket[i] = seat + (socket[i]-seat)*0.60
		_flat_cap(socket, 0.204, wafer_space, _lit(NICKEL,wafer_space.basis.z))
	# The back of the saddle continues into the manifold under the wafer.
	var spine := PackedVector2Array([Vector2(-0.68,-0.73), Vector2(0.55,-0.73),
		Vector2(0.64,-0.48), Vector2(0.58,-0.23), Vector2(-0.61,-0.23)])
	_casting(spine, -0.48, -0.26, 0.025, wafer_space, ENAMEL)


# The rear manifold is also a structural riser. The next module rests on
# its wide head, above the silicon, using the 1.64-unit vertical rack pitch.
func _stack_mount() -> void:
	var riser := PackedVector2Array([Vector2(-0.55,0.23),Vector2(0.54,0.23),
		Vector2(0.54,0.42),Vector2(0.37,0.57),Vector2(0.37,1.30),
		Vector2(0.49,1.40),Vector2(0.49,1.618),Vector2(-0.48,1.618),
		Vector2(-0.48,1.40),Vector2(-0.36,1.30),Vector2(-0.36,0.55),Vector2(-0.55,0.41)])
	var pose := Transform3D.IDENTITY
	_casting(riser, -0.79, -0.48, 0.028, pose, GRAPHITE)
	# Finned inspection face on the rear: actual folded relief catches light.
	var cooler := PackedVector2Array([Vector2(-0.30,0.58),Vector2(0.31,0.58),
		Vector2(0.31,1.28),Vector2(0.25,1.34),Vector2(-0.25,1.34),Vector2(-0.30,1.28)])
	pose = Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	_casting(cooler, 0.78, 0.804, 0.012, pose, GASKET)
	for i in 8:
		var y := 0.64 + i * 0.082
		var fin := PackedVector2Array([Vector2(-0.26,y),Vector2(0.22,y),
			Vector2(0.27,y+0.035),Vector2(-0.22,y+0.035)])
		_casting(fin, 0.802, 0.824, 0.006, pose, CAST)
	var top := Transform3D(Basis(Vector3.RIGHT,-PI/2), Vector3.ZERO)
	# The docking lands are part of the riser, with clearance for the wafer.
	for side: float in [-1.0, 1.0]:
		var x := side * 0.31
		var shoe := PackedVector2Array([Vector2(x-0.105,0.49),Vector2(x+0.105,0.49),
			Vector2(x+0.105,0.72),Vector2(x+0.063,0.77),Vector2(x-0.105,0.77)])
		_casting(shoe, 1.615, 1.64, 0.01, top, CAST)


func _rim(radius: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i in 48:
		var angle := TAU * i / 48
		# A wafer's indexing flat is visible at its upper left.
		var p := Vector2.from_angle(angle) * radius
		var flat := Vector2(-0.72, 0.69).normalized()
		p -= flat * maxf(0, p.dot(flat) - radius * 0.94)
		ring.append(p)
	return ring


func _processor() -> void:
	var carrier := _rim(0.765)
	_casting(carrier, -0.24, -0.055, 0.036, wafer_space, ENAMEL)
	_casting(_rim(0.735), -0.055, -0.027, 0.009, wafer_space, NICKEL)
	_casting(_rim(0.72), -0.027, 0.0, 0.007, wafer_space, GASKET)
	var silicon := _rim(WAFER_RADIUS)
	_casting(silicon, 0.001, 0.018, 0.005, wafer_space, COPPER)
	# All dies lie on one polished face. Etched scribe lanes reveal the
	# continuous silicon underneath even where the round edge cuts a die.
	for y in range(-4, 5):
		for x in range(-4, 5):
			var center := Vector2(x, y) * DIE_PITCH
			_die_face(silicon, center, 0.0, 0.019, 0.22)
			_die_face(silicon, center, 0.002, 0.021, 0.0)
			if center.length() < WAFER_RADIUS - DIE_PITCH * 0.69:
				_die_tracks(center)
	# Bond fingers on the exposed edges land only on the carrier, leaving
	# the patterned face uninterrupted.
	for side: int in [-1, 1]:
		for i in 7:
			var angle := (0.10 + 0.048 * i) if side > 0 else (PI - 0.10 - 0.048 * i)
			var radial := Vector2.from_angle(angle)
			var tangent := radial.orthogonal() * 0.009
			var profile := [Vector2(0.683,0.025), Vector2(0.701,0.025),
				Vector2(0.731,-0.019), Vector2(0.75,-0.053)]
			for j in range(1,profile.size()):
				var start: Vector2 = profile[j-1]
				var end: Vector2 = profile[j]
				var u := radial * start.x
				var v := radial * end.x
				_quad(wafer_space * Vector3(u.x-tangent.x,u.y-tangent.y,start.y),
					wafer_space * Vector3(u.x+tangent.x,u.y+tangent.y,start.y),
					wafer_space * Vector3(v.x+tangent.x,v.y+tangent.y,end.y),
					wafer_space * Vector3(v.x-tangent.x,v.y-tangent.y,end.y), COPPER)


# A single interference band crosses the die boundaries. This remains a
# colored sweep at game scale; the individual reticles appear in close-up.
func _silicon_color(at: Vector2) -> Color:
	var t := at.x * 0.77 + at.y * 0.50
	var c := Color("#315876").lerp(Color("#509ca4"), smoothstep(-0.7,-0.33,t))
	c = c.lerp(Color("#ceb188"), smoothstep(-0.31,-0.01,t))
	c = c.lerp(Color("#b47678"), smoothstep(-0.02,0.18,t))
	c = c.lerp(Color("#6f688d"), smoothstep(0.18,0.41,t))
	return c.lerp(Color("#405a74"), smoothstep(0.40,0.70,t))


func _on_silicon(p: Vector2, depth: float, color: Color) -> void:
	_vertex(wafer_space * Vector3(p.x, p.y, depth), color)


func _die_face(silicon: PackedVector2Array, center: Vector2, margin: float,
		depth: float, shade: float) -> void:
	var half := Vector2.ONE * (DIE_PITCH * 0.5 - margin)
	var tile := PackedVector2Array([center - half, center + Vector2(half.x,-half.y),
		center + half, center + Vector2(-half.x,half.y)])
	var clipped := Geometry2D.intersect_polygons(silicon, tile)
	if clipped.is_empty():
		return
	var die: PackedVector2Array = clipped[0]
	for i in Geometry2D.triangulate_polygon(die):
		_on_silicon(die[i], depth, _silicon_color(die[i]).darkened(shade))


func _etch_rect(at: Vector2, size: Vector2, shade: float) -> void:
	var corners := [at, at+Vector2(size.x,0), at+size, at+Vector2(0,size.y)]
	for i in [0, 1, 2, 0, 2, 3]:
		var p: Vector2 = corners[i]
		_on_silicon(p, 0.023, _silicon_color(p).darkened(shade))


func _die_tracks(center: Vector2) -> void:
	# A reticle contains two memory banks and a processor with its bus lines.
	# Their small tonal step fuses into the silicon at facility distance.
	for i in 2:
		_etch_rect(center+Vector2(-0.068,-0.067+i*0.071),Vector2(0.070,0.057),0.097)
		_etch_rect(center+Vector2(0.018,-0.067+i*0.037),Vector2(0.048,0.028),0.126)
	for i in 3:
		_etch_rect(center+Vector2(0.017,0.024+i*0.014),Vector2(0.05,0.005),0.17)


# Round coolant returns on the right flank. Both plug into the wafer's
# rear cold plate and bend back into the cast reservoir.
func _cooling_lines() -> void:
	for i in 2:
		var height := 0.89 + i * 0.15
		var depth := -0.28 - i * 0.17
		var bend := Curve3D.new()
		var port := wafer_space * Vector3(0.57, 0.02+i*0.20, -0.23)
		var neck := port - wafer_space.basis.z * 0.10
		_pipe(PackedVector3Array([port,neck]), 0.081, NICKEL)
		bend.add_point(neck, Vector3.ZERO, -wafer_space.basis.z * 0.06)
		bend.add_point(Vector3(0.85, height-0.11, depth), Vector3(0,0.11,0), Vector3(0,-0.11,0))
		bend.add_point(Vector3(0.85, 0.61, depth+0.07), Vector3(0,0,-0.08), Vector3(0,0,0.12))
		bend.add_point(Vector3(0.85, 0.45, depth+0.33), Vector3(0,0.14,0), Vector3(0,-0.06,0))
		bend.add_point(Vector3(0.85, 0.24, depth+0.33))
		bend.bake_interval = 0.08
		_pipe(bend.get_baked_points(), 0.050, COPPER if i == 0 else ENAMEL)
		var socket := PackedVector3Array([Vector3(0.85,0.25,depth+0.33),Vector3(0.85,0.39,depth+0.33)])
		_pipe(socket, 0.076, NICKEL)


func _pipe(points: PackedVector3Array, radius: float, color: Color) -> void:
	# Parallel transport keeps the tube section aligned through each elbow.
	var across := Vector3.FORWARD
	var previous := PackedVector3Array()
	for i in points.size():
		var tangent := (points[mini(i+1,points.size()-1)] - points[maxi(0,i-1)]).normalized()
		across = (across - tangent * across.dot(tangent)).normalized()
		var up := tangent.cross(across)
		var ring := PackedVector3Array()
		for j in 10:
			var angle := TAU * j / 10
			ring.append(points[i] + radius * (across*cos(angle) + up*sin(angle)))
		if i > 0:
			for j in ring.size():
				var k := (j+1) % ring.size()
				var outward := ((ring[j]+ring[k])*0.5 - points[i]).normalized()
				_quad(previous[j], previous[k], ring[k], ring[j], _lit(color, outward))
		previous = ring
