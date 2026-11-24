extends Node3D
## Mount the current generation of instruments in the research bay. A carrier
## always belongs to one visible station. The economy supplies the total.
const Models = preload("res://preview/objects/models.gd")
const Installation = preload("res://preview/objects/intelligence_installation.gd")
const SIGNAL_HZ := 0.52
const BANKS := 3
const SLOTS := 7
const LIMIT := BANKS * SLOTS
const UNIT_SCALE := [0.55, 0.67, 0.88, 0.96, 1.05, 1.15, 1.28]

var frames: Array[MeshInstance3D] = []
var carriers: Array[MeshInstance3D] = []
var poses: Array[Transform3D] = []
var bounds := AABB()
var generation := 0
var feed: Curve3D
var _hardware := {}
var _support := MeshInstance3D.new()
var _station_cache := {}
var _count := -1
var _active_banks := 0
var _routes: Array[Curve3D] = []
var _signals: Array[MeshInstance3D] = []
var _signal_mesh := SphereMesh.new()
var _line_mesh := BoxMesh.new()


func _ready() -> void:
	add_child(_support)
	for bank in BANKS:
		var frame := MeshInstance3D.new()
		frames.append(frame)
		add_child(frame)
		for slot in SLOTS:
			var carrier := MeshInstance3D.new()
			carriers.append(carrier)
			frame.add_child(carrier)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color("#f6d9ff")
	_line_mesh.material = light
	_signal_mesh.material = light
	_signal_mesh.radius = 0.083
	_signal_mesh.height = 0.14
	_signal_mesh.radial_segments = 6
	_signal_mesh.rings = 2


func _mount(bank: int) -> Transform3D:
	var size: float = UNIT_SCALE[generation - 1]
	var spacing := 1.62 * size + 0.12
	var height := 0.03
	var depth := 0.31
	if generation == 3 or generation >= 6:
		spacing = 1.90 * size
		height = 0.22 if generation == 3 else 0.46
		depth = 0.72
	var at: Vector3 = [Vector3(0,height,depth), Vector3(spacing,height,depth+0.32),
		Vector3(-spacing,height,depth+0.59)][bank]
	if generation == 7 and bank == 2:
		at.x += 0.30
	if bank > 0:
		size *= 0.78
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at)


func install(next_generation: int, count: int) -> void:
	if next_generation == generation:
		show_count(count)
		return
	generation = next_generation
	feed = Installation.feed_cable(generation)
	if not _hardware.has(generation):
		var sections: Array[ArrayMesh] = []
		for slot in SLOTS:
			sections.append(Models.archive_plate(generation, slot))
		_hardware[generation] = {"frame":Models.archive(generation,false), "sections":sections}
	var parts: Dictionary = _hardware[generation]
	poses.clear()
	for bank in BANKS:
		poses.append(_mount(bank))
		frames[bank].transform = poses[bank]
		frames[bank].mesh = parts.frame
	for i in LIMIT:
		var slot := i % SLOTS
		carriers[i].mesh = parts.sections[slot]
		carriers[i].position = Models.archive_offset(generation, slot)
		carriers[i].scale = Vector3.ONE
	_active_banks = -1
	_count = -1
	show_count(count)


func show_count(count: int) -> void:
	count = clampi(count, 0, LIMIT)
	if count == _count:
		return
	_count = count
	var bank_count := ceili(float(count) / SLOTS)
	for i in LIMIT:
		carriers[i].visible = i < count
	if _active_banks == bank_count:
		return
	_active_banks = bank_count
	for i in BANKS:
		frames[i].visible = i < bank_count
	if bank_count == 0:
		_support.visible = false
		bounds = AABB()
		_set_routes([])
		return
	_support.visible = true
	var key := Vector2i(generation, bank_count)
	var active_poses: Array[Transform3D] = poses.slice(0, bank_count)
	if not _station_cache.has(key):
		_station_cache[key] = Installation.build(generation, active_poses, feed)
	_support.mesh = _station_cache[key]
	bounds = _support.get_aabb()
	for i in bank_count:
		bounds = bounds.merge(poses[i] * frames[i].get_aabb())
	_set_routes(Installation.routes(generation, active_poses))


func _set_routes(paths: Array[PackedVector3Array]) -> void:
	_routes.clear()
	for path in paths:
		var curve := Curve3D.new()
		curve.up_vector_enabled = false
		for point in path:
			curve.add_point(point)
		_routes.append(curve)
	while _signals.size() < _routes.size():
		var signal_bead := MeshInstance3D.new()
		_signals.append(signal_bead)
		add_child(signal_bead)
	for bead in _signals:
		bead.visible = false
		bead.transform = Transform3D.IDENTITY
		bead.mesh = _line_mesh if generation in [3, 7] else _signal_mesh


func animate(time: float, serving: bool, writing: bool, reveal: float, first_new: int) -> void:
	for i in _count:
		var growing := reveal if i >= first_new else 0.0
		carriers[i].scale = Vector3.ONE * (1.0 - 0.85 * growing * growing)
	var phase := 1.0 - reveal if reveal > 0 else fposmod(time * SIGNAL_HZ, 1.0)
	for i in _routes.size():
		var bead := _signals[i]
		var bank := i / 2 if generation >= 6 else i
		var recording := (writing or reveal > 0) and bank == (_count - 1) / SLOTS
		var active := serving and generation >= 5
		if generation <= 5 and (writing or reveal > 0):
			active = false
		bead.visible = active or recording
		if not bead.visible:
			continue
		var route := _routes[i]
		if generation == 7:
			_expose_volume(bead, route.get_point_position(0), bank, phase, recording)
		else:
			bead.position = route.sample_baked(route.get_baked_length() * phase)
			if generation == 3:
				bead.scale = poses[i].basis.get_scale() * Vector3(1.64,0.037,0.058)


func _expose_volume(beam: MeshInstance3D, aperture: Vector3, bank: int, phase: float, writing: bool) -> void:
	var occupied := mini(SLOTS, _count - bank * SLOTS)
	var slot := occupied - 1 if writing else mini(floori(phase * occupied), occupied - 1)
	var aim := poses[bank] * carriers[bank * SLOTS + slot].position
	var travel := phase if writing else fposmod(phase * occupied, 1.0)
	var ray := (aim - aperture) * clampf(travel * 2.4, 0.04, 1.0)
	var basis := Basis(Quaternion(Vector3.UP, ray.normalized()))
	beam.transform = Transform3D(basis * Basis.from_scale(Vector3(0.044,ray.length(),0.044)), aperture + ray * 0.5)
