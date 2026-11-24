extends Node3D
## Mount the approved standalone instruments in the research bay. A carrier
## always belongs to one visible station. The economy supplies the total.
const Models = preload("res://preview/objects/models.gd")
const Installation = preload("res://preview/objects/intelligence_installation.gd")
const SIGNAL_HZ := 0.52
const BANKS := 3
const SLOTS := 7
const LIMIT := BANKS * SLOTS
const UNIT_SCALE := [0.55, 0.67, 0.88, 0.96, 1.05, 1.0, 1.0]

var frames: Array[MeshInstance3D] = []
var carriers: Array[MeshInstance3D] = []
var poses: Array[Transform3D] = []
var bounds := AABB()
var generation := 0
var _bank_for_carrier := PackedInt32Array()
var _hardware := {}
var _support := MeshInstance3D.new()
var _station_cache := {}
var _count := -1
var _active_banks := 0
var _routes: Array[Curve3D] = []
var _signals: Array[MeshInstance3D] = []
var _signal_mesh := SphereMesh.new()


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
	_signal_mesh.material = light
	_signal_mesh.radius = 0.083
	_signal_mesh.height = 0.14
	_signal_mesh.radial_segments = 6
	_signal_mesh.rings = 2


func _mount(bank: int) -> Transform3D:
	var size: float = UNIT_SCALE[generation - 1]
	var yaw := 0.0
	var at: Vector3
	match generation:
		6:
			# Two synchronised columns. A full pair feeds a third one out front.
			at = [Vector3(-1.15,0.34,0.42), Vector3(1.10,0.35,0.30), Vector3(0.92,0.14,1.73)][bank]
		7:
			# The higher central pole and two lower receivers enclose a field.
			at = [Vector3(0,1.02,0.29), Vector3(-1.08,0.05,1.82), Vector3(2.05,0.06,0.58)][bank]
			size = 1.18 if bank == 0 else 0.80
			yaw = [0.0, -0.24, 0.28][bank]
		_:
			var spacing := 1.62 * size + 0.12
			at = [Vector3(0,0.03,0.31), Vector3(spacing,0.03,0.63), Vector3(-spacing,0.03,0.90)][bank]
			if bank > 0:
				size *= 0.78
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)


# X is the station and Y the physical slot in its instrument.
func _address(i: int) -> Vector2i:
	if generation == 7:
		return Vector2i(i % BANKS, i / BANKS)
	if generation == 6 and i < 2 * SLOTS:
		return Vector2i(i % 2, i / 2)
	return Vector2i(i / SLOTS, i % SLOTS)


func install(next_generation: int, count: int) -> void:
	if next_generation == generation:
		show_count(count)
		return
	generation = next_generation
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
	_bank_for_carrier.resize(LIMIT)
	for i in LIMIT:
		var address := _address(i)
		var carrier := carriers[i]
		var frame := frames[address.x]
		if carrier.get_parent() != frame:
			carrier.reparent(frame, false)
		carrier.mesh = parts.sections[address.y]
		carrier.position = Models.archive_offset(generation, address.y)
		carrier.scale = Vector3.ONE
		_bank_for_carrier[i] = address.x
	_active_banks = -1
	_count = -1
	show_count(count)


func show_count(count: int) -> void:
	count = clampi(count, 0, LIMIT)
	if count == _count:
		return
	_count = count
	var bank_count := 0
	for i in LIMIT:
		carriers[i].visible = i < count
		if i < count:
			bank_count = maxi(bank_count, _bank_for_carrier[i] + 1)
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
		_station_cache[key] = Installation.build(generation, active_poses)
	_support.mesh = _station_cache[key]
	bounds = _support.get_aabb()
	for i in bank_count:
		bounds = bounds.merge(poses[i] * frames[i].get_aabb())
	_set_routes(Installation.routes(generation, active_poses))


func _set_routes(paths: Array[PackedVector3Array]) -> void:
	_routes.clear()
	for path in paths:
		var curve := Curve3D.new()
		for point in path:
			curve.add_point(point)
		_routes.append(curve)
	while _signals.size() < _routes.size():
		var signal_bead := MeshInstance3D.new()
		signal_bead.mesh = _signal_mesh
		_signals.append(signal_bead)
		add_child(signal_bead)
	for bead in _signals:
		bead.visible = false


func animate(time: float, serving: bool, writing: bool, reveal: float, first_new: int) -> void:
	for i in _count:
		var growing := reveal if i >= first_new else 0.0
		carriers[i].scale = Vector3.ONE * (1.0 - 0.85 * growing * growing)
	for i in _routes.size():
		var response := writing or reveal > 0 or (serving and generation >= 5)
		if generation <= 5 and (writing or reveal > 0):
			response = i == _bank_for_carrier[_count - 1]
		var bead := _signals[i]
		bead.visible = response
		if response:
			var phase := fposmod(time * SIGNAL_HZ, 1.0)
			if reveal > 0:
				phase = 1.0 - reveal
			if generation == 6:
				phase = fposmod(phase + float(i) / _routes.size(), 1.0)
			bead.position = _routes[i].sample_baked(_routes[i].get_baked_length() * phase)
