extends SceneTree
## Run from the repository root with Godot 4:
## godot --path game --script ../design/presentation/totems/eye-hover/preview.gd -- --level 4

const Models = preload("res://preview/objects/models.gd")
const Power = preload("res://preview/argus/compute_power.gdshader")
const Finish = preload("res://preview/argus/pixel_finish.gdshader")
const Orbit = preload("res://preview/argus/orbit_camera.gd")
const Ground = preload("res://preview/argus/ground.gdshader")
const TotemLayout = preload("res://preview/totems/totem_layout.gd")

var camera := Camera3D.new()
var orbit := Vector2(32, 12)
var focus := Vector3.ZERO
var extent := Vector3.ONE
var ready_to_orbit := false


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var generation := 4
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		if args.size() != 2 or args[0] != "--level" or args[1] not in ["1", "2", "3", "4", "5", "6", "7", "8"]:
			printerr("使用 --level 1 到 --level 8 选择主算力设备。")
			quit(1)
			return
		generation = int(args[1])

	var directory: String = get_script().resource_path.get_base_dir()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("l04-sockets.json")))
	var shader_source := FileAccess.get_file_as_string(directory.path_join("preview.gdshader"))
	if not data is Dictionary or not data.has("eye_focus_xyz") or shader_source.is_empty():
		push_error("巨瞳预览缺少点位快照、光轴数据或着色器。")
		quit(1)
		return

	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var model := Node3D.new()
	root.add_child(model)
	var columns: Array = data.shared_device_basis_columns
	var frame := Basis(_vector(columns[0]), _vector(columns[1]), _vector(columns[2]))
	focus = _vector(data.eye_focus_xyz)
	var hardware := MultiMesh.new()
	hardware.transform_format = MultiMesh.TRANSFORM_3D
	hardware.use_colors = generation <= 7
	hardware.use_custom_data = generation <= 7
	var device: ArrayMesh
	if generation == 8:
		var mimir := load(directory.path_join("mimir_compute.gd")) as GDScript
		if mimir == null:
			push_error("无法载入 MIMIR 刀片模型。")
			quit(1)
			return
		device = mimir.build()
	else:
		device = Models.compute(generation)
	var socket_size := _vector(data.machine_aabb.size)
	if generation not in [1, 2, 4]:
		socket_size.y = 1.6
	hardware.mesh = Models.fit_socket(device, socket_size, generation <= 7)
	hardware.instance_count = int(data.base_device_count)
	var rack_bounds := hardware.mesh.get_aabb()
	var inverse := frame.inverse()
	var local_bounds := AABB()
	for i in hardware.instance_count:
		var position := _vector(data.slot_origins_xyz[i])
		hardware.set_instance_transform(i, Transform3D(frame, position))
		var local := inverse * (position - focus)
		var rack := AABB(local + rack_bounds.position, rack_bounds.size)
		local_bounds = rack if i == 0 else local_bounds.merge(rack)
	extent = local_bounds.size
	var material := ShaderMaterial.new()
	var machine_size := rack_bounds.size
	if generation <= 7:
		material.shader = Power
		material.set_shader_parameter("first_batched_slot", 0.0)
		material.set_shader_parameter("eye_units", float(hardware.instance_count))
		material.set_shader_parameter("eye_load", Vector2(0.40, 0.70))
		var ranks := TotemLayout.eye_load_ranks(hardware.instance_count)
		for i in ranks.size():
			hardware.set_instance_color(i, Color.WHITE)
			hardware.set_instance_custom_data(i, TotemLayout.pack_eye_rank(ranks[i]))
		material.set_shader_parameter("rack_top", machine_size.y)
		var optics := ShaderMaterial.new()
		optics.shader = Finish
		var plate := ColorRect.new()
		plate.material = optics
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(plate)
		plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		var shader := Shader.new()
		shader.code = shader_source
		material.shader = shader
		material.set_shader_parameter("eye_focus", focus)
		material.set_shader_parameter("shell_center", local_bounds.get_center())
		material.set_shader_parameter("shell_extent", extent)
		material.set_shader_parameter("rack_height", machine_size.y)
	var mount := (_vector(data.grid_pitch) / machine_size).clamp(Vector3.ONE, Vector3(1.32, 1.12, 1.18))
	material.set_shader_parameter("mount_scale", mount)
	var eye := MultiMeshInstance3D.new()
	eye.multimesh = hardware
	eye.material_override = material
	model.add_child(eye)

	_build_ground(model, float(data.ground_y), frame)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#14202b")
	root.world_3d.environment = environment
	model.add_child(camera)
	Orbit.configure(camera)
	camera.fov = data.comparison_camera.vertical_fov
	camera.far = 1000.0
	camera.current = true
	var front: Array = data.comparison_camera.views_yaw_pitch_degrees["low-front"]
	orbit = Vector2(front[0], front[1])
	root.title = "L%02d 巨瞳  ·  拖动或按左右方向键转动" % generation
	root.window_input.connect(_orbit_input)
	root.size_changed.connect(_place_camera)
	ready_to_orbit = true
	_place_camera()


func _build_ground(model: Node3D, ground_y: float, frame: Basis) -> void:
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	var footprint := Vector2(extent.x, maxf(extent.z, extent.x * 0.68))
	var material := ShaderMaterial.new()
	material.shader = Ground
	material.set_shader_parameter("footprint", footprint)
	material.set_shader_parameter("suspended_racks", true)
	material.set_shader_parameter("rack_shadow", Vector4(0, 0, extent.x * 0.49, extent.z * 0.49))
	material.set_shader_parameter("contact_weight", Vector2(1, 0))
	floor_mesh.material_override = material
	floor_mesh.transform = Transform3D(frame.scaled_local(Vector3(footprint.x * 1.14, 1, footprint.y * 1.14)),
		Vector3(focus.x, ground_y, focus.z))
	model.add_child(floor_mesh)


func _orbit_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		orbit.x -= event.relative.x * 0.35
		orbit.y = clampf(orbit.y + event.relative.y * 0.25, 3.0, 80.0)
		_place_camera()


func _process(delta: float) -> bool:
	var turn := Input.get_axis("ui_left", "ui_right")
	if ready_to_orbit and turn != 0:
		orbit.x += turn * delta * 75.0
		_place_camera()
	return false


func _place_camera() -> void:
	var viewport_size := root.get_visible_rect().size
	var aspect := viewport_size.x / maxf(1.0, viewport_size.y)
	var span := maxf(extent.x / aspect, extent.y + extent.z * 0.55)
	var distance := span * 0.64 / tan(deg_to_rad(camera.fov * 0.5)) + extent.z * 0.5
	Orbit.place(camera, focus, orbit, distance)


func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])
