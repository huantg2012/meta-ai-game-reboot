extends RefCounted
## Low-poly vacuum envelopes and their opaque electrodes. Opaque surfaces
## write depth first; the glass surface has its own shared material.
const GLASS_SHADER = preload("res://preview/objects/crystal_glass.gdshader")
static var glass_material: ShaderMaterial
static var electrode_material: StandardMaterial3D

var origin := Vector3.ZERO
var _solid := SurfaceTool.new()
var _glass := SurfaceTool.new()
var _has_glass := false
var _has_solid := false


func _init() -> void:
	_solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	_glass.begin(Mesh.PRIMITIVE_TRIANGLES)


func mesh() -> ArrayMesh:
	if not electrode_material:
		electrode_material = StandardMaterial3D.new()
		electrode_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		electrode_material.vertex_color_use_as_albedo = true
	if not glass_material:
		glass_material = ShaderMaterial.new()
		glass_material.shader = GLASS_SHADER
	var result := ArrayMesh.new()
	if _has_solid:
		_solid.set_material(electrode_material)
		_solid.index()
		_solid.commit(result)
	if _has_glass:
		_glass.set_material(glass_material)
		_glass.generate_normals()
		_glass.index()
		_glass.commit(result)
	return result


func body(profile: PackedVector2Array, pose := Transform3D.IDENTITY, sides := 12) -> void:
	_lathe(profile, pose, sides, true, Color.WHITE)


func metal(profile: PackedVector2Array, tint: Color, pose := Transform3D.IDENTITY, sides := 12) -> void:
	_lathe(profile, pose, sides, false, tint)


func _lathe(profile: PackedVector2Array, pose: Transform3D, sides: int, glass: bool, tint: Color) -> void:
	for band in range(profile.size() - 1):
		var low := profile[band]
		var high := profile[band + 1]
		for side in sides:
			var a := TAU * side / sides
			var b := TAU * ((side + 1) % sides) / sides
			# Clockwise from the outside, including the end caps.
			var p := pose * Vector3(low.x * cos(a), low.y, low.x * sin(a))
			var q := pose * Vector3(low.x * cos(b), low.y, low.x * sin(b))
			var r := pose * Vector3(high.x * cos(b), high.y, high.x * sin(b))
			var s := pose * Vector3(high.x * cos(a), high.y, high.x * sin(a))
			_quad(p, q, r, s, glass, tint)


func loop_shell(radius: float, minor_radius: float, pose: Transform3D, segments := 24) -> void:
	const SIDES := 10
	for section in segments:
		var a := TAU * section / segments
		var b := TAU * ((section + 1) % segments) / segments
		for side in SIDES:
			var c := TAU * side / SIDES
			var d := TAU * ((side + 1) % SIDES) / SIDES
			_quad(pose * _torus_point(a, c, radius, minor_radius),
				pose * _torus_point(b, c, radius, minor_radius),
				pose * _torus_point(b, d, radius, minor_radius),
				pose * _torus_point(a, d, radius, minor_radius), true, Color.WHITE)


func _torus_point(angle: float, section: float, radius: float, minor_radius: float) -> Vector3:
	var radial := radius + minor_radius * cos(section)
	return Vector3(radial * cos(angle), minor_radius * sin(section), radial * sin(angle))


func bar(a: Vector3, b: Vector3, radius: float, tint: Color, sides := 6) -> void:
	var axis := b - a
	var pose := Transform3D(Basis(Quaternion(Vector3.UP, axis.normalized())), a)
	var profile := PackedVector2Array([Vector2.ZERO, Vector2(radius, 0),
		Vector2(radius, axis.length()), Vector2(0, axis.length())])
	metal(profile, tint, pose, sides)


func block(center: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	for axis in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		u[(axis+1)%3] = 0.5 * size[(axis+1)%3]
		v[(axis+2)%3] = 0.5 * size[(axis+2)%3]
		for sign_value in [-1.0, 1.0]:
			var face := Vector3.ZERO
			face[axis] = 0.5 * size[axis] * sign_value
			var du: Vector3 = u * sign_value
			_quad(center + basis * (face - du - v), center + basis * (face - du + v),
				center + basis * (face + du + v), center + basis * (face + du - v), false, tint)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, glass: bool, tint: Color) -> void:
	# One triangle degenerates where a lathed band ends at a point.
	var n1 := (c-a).cross(b-a)
	var n2 := (d-a).cross(c-a)
	var normal := (n1+n2).normalized()
	if normal == Vector3.ZERO:
		return
	var surface := _glass if glass else _solid
	if glass:
		_has_glass = true
	else:
		_has_solid = true
		var light := 0.76 + normal.dot(Vector3(-0.29, 0.84, 0.46)) * 0.24
		surface.set_color(Color(tint.r * light, tint.g * light, tint.b * light))
		surface.set_normal(normal)
	if n1.length_squared() > 1e-15:
		for vertex in [a,b,c]:
			surface.add_vertex(origin + vertex)
	if n2.length_squared() > 1e-15:
		for vertex in [a,c,d]:
			surface.add_vertex(origin + vertex)
