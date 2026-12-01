extends Node3D
## Presentation-only scene. All economic data comes from the ordinary studio snapshot.
const Art = preload("res://preview/argus/assets.gd")
const Crowd = preload("res://preview/argus/crowd.gd")
const OrbitCamera = preload("res://preview/argus/orbit_camera.gd")
const Models = preload("res://preview/objects/models.gd")
const KnowledgeBay = preload("res://preview/argus/knowledge_bay.gd")
const ArrayStructure = preload("res://preview/argus/array_structure.gd")
const Ground = preload("res://preview/argus/ground.gdshader")
const Finish = preload("res://preview/argus/pixel_finish.gdshader")
const ComputeLoad = preload("res://preview/compute_load.gd")
const ComputePower = preload("res://preview/argus/compute_power.gdshader")
const Release = preload("res://preview/model_release.gd")
const ReleaseSound = preload("res://preview/model_release_sound.gd")
const Startup = preload("res://preview/workshop_startup.gd")
const CAMERA_HOME := OrbitCamera.HOME
const CAMERA_REFERENCE := Vector2(400,230)
const PAYER_VIEW := Rect2(27,24,346,180)
const DEFAULT_CROWD_SPEED_SCALE := 0.60
const RACK_PITCH_Y := 1.64
const RACK_COLUMNS := 8
# Preserve the opening four columns, then fork the yard around the service floor.
const RACK_ROW_SPANS := [Vector2i(0,3),Vector2i(-1,4),Vector2i(-2,5),
	Vector2i(-2,5),Vector2i(-1,4),Vector2i(0,3)]
const TOWER_SLOTS := 176 # 36 four-storey sockets, with two additional tiers on the 16 core sockets.
const RACK_OPENING: Array[Vector3i] = [
	Vector3i(1,0,1), Vector3i(2,0,1), Vector3i(1,0,2), Vector3i(2,0,2),
	Vector3i(1,1,2), Vector3i(2,1,2),
	Vector3i(0,0,1), Vector3i(3,0,1), Vector3i(0,0,2), Vector3i(3,0,2),
]
const RACK_FLASH_SECONDS := 0.28
const RACK_FALL := 0.64
const RACK_WAVE_SIZE := 8
const RACK_STAGGER := 0.068
const RACK_CABLE_LIMIT := RACK_COLUMNS * 6 * 2
const BREAKER_SOCKETS := [Vector3i(4,0,2),Vector3i(-1,0,3),Vector3i(1,0,5)]
const BREAKER_ANGLES := [0.0,PI,PI*0.5]
# Capacity never resets on evolution. Use continuous bands so the footprint does not reset either.
# The L04 band covers up to fifty standard packs, with at least one new socket per complete pack.
const RACK_CAPACITY_BANDS := [1_650_000.0,82_500_000.0,640_000_000.0,5_600_000_000.0,56_000_000_000.0]
const CAPACITY_PER_RACK := [1_320_000.0,32_850_000.0,355_550_000.0,2_285_700_000.0]
const VAULT_BAYS := 8
const BONDS_PER_BAY := 10
const INTELLIGENCE := Vector3(2.35,-0.02,3.26)
const WELL := Vector3(0.3,0.0,2.15)
const CASH := Vector3(4.65,-1.02,2.45)
const VAULT := Vector3(5.70,-1.65,0.90)
const GATE := Crowd.ADMISSION

var use_live_resource_scale := false
var camera := Camera3D.new()
var matte := StandardMaterial3D.new()
var crowd := Crowd.new()
var orbit := CAMERA_HOME
var target_orbit := CAMERA_HOME
var distance := 33.0
var target_zoom := 1.0
var camera_focus := Vector3.ZERO
var fit_distance := 33.0
var render_size := Vector2i(800,460)
var viewport_plate: ColorRect
var floor_material: ShaderMaterial
var ground := MeshInstance3D.new()
var time := 0.0
var state: Dictionary = {}
var towers: Array[MeshInstance3D] = []
var hardware_level := -1
var hardware: Dictionary = {}
var knowledge := KnowledgeBay.new()
var array_structure: MeshInstance3D
var array_anchor := 0
var array_mesh_width := 0.0
var array_load := ComputeLoad.new()
var well_body: MeshInstance3D
var cashier_body: MeshInstance3D
var service_deck: MeshInstance3D
var gate_lane: MeshInstance3D
var foundations: MultiMeshInstance3D
var foundation_meshes: Array[Mesh] = []
var rack_conduits: MultiMeshInstance3D
var rack_breakers: Array[MeshInstance3D] = []
var rack_cells: Array[Vector3i] = []
var occupied_footings := PackedByteArray()
var rack_bounds := AABB()
var required_procession_radius := Crowd.Orbits.BASE_RADIUS
var vaults: Array[MeshInstance3D] = []
var visible_stock := 0
var tower_loads: Array[ComputeLoad] = []
var tower_heights := PackedFloat32Array()
var rack_flashes := PackedFloat32Array()
var rack_drops: Array[Vector2] = [] # x is the slot; y is its scheduled release time.
var rack_impacts: Array[Vector2] = [] # x is the slot; y is its contact time.
var rack_crown: MeshInstance3D
var crown_slot := -1
var crown_start := -1.0
var crown_seated := false
var last_impact := -INF
var last_install_sound := -INF
var install_sound: AudioStreamPlayer
var inventory: Array[MeshInstance3D] = []
var slips: Array[MeshInstance3D] = []
var spark_pool: MultiMeshInstance3D
var pulses: Array[Dictionary] = []
var gate_arm: MeshInstance3D
var gate_lamp: MeshInstance3D
var clamp_head: MeshInstance3D
var contract: MeshInstance3D
var finish: CanvasLayer
var research_trace: Array[MeshInstance3D] = []
var research_progress: MeshInstance3D
var last_event := -1
var active_slots := 0
var tip_scale := 0.0
var cash_heat := 0.0
var gate_extension := 0.12
var spend_source := VAULT
var spend_target := CASH
var archive_reveal := 0.0
var previous_plate_count := 0
var release_age := -1.0
var release_flash := 0.0
var release_pose_applied := false
var startup_installation: Array[Dictionary] = []

func _ready() -> void:
	matte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matte.vertex_color_use_as_albedo = true
	matte.cull_mode = BaseMaterial3D.CULL_DISABLED
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#14202b")
	add_child(world)
	add_child(camera)
	OrbitCamera.configure(camera)
	camera.current = true
	_build()
	_update_camera(1.0)
	_build_finish()

func _piece(shape: Mesh, at: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.position = at
	item.material_override = matte
	add_child(item)
	return item

func _build() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2,2)
	ground.mesh = plane
	floor_material = ShaderMaterial.new()
	floor_material.shader = Ground
	ground.material_override = floor_material
	ground.position.y = -1.70
	add_child(ground)
	service_deck = _piece(Art.service_floor(),Vector3.UP*ground.position.y)
	well_body = _piece(null,WELL)
	cashier_body = _piece(null,CASH)
	gate_lane = _piece(Art.admission_lane(),GATE)
	gate_arm = _piece(Art.admission_arm(),GATE+Vector3(-0.94,0.50,0))
	gate_lamp = _block(Vector3(0.39,0.20,0.51),Art.JADE,GATE+Vector3(-0.94,0.96,0))
	_build_storage()
	array_structure = _piece(null,Vector3.ZERO)
	_install_power_material(array_structure,0.27)
	array_structure.visible = false
	var slip := Art.slip()
	for i in 4:
		slips.append(_piece(slip,Vector3.ZERO))
	clamp_head = _block(Vector3(0.77,0.21,0.68),Color("#c5a0d0"),WELL+Vector3(0,-0.65,0.04))
	contract = _block(Vector3(0.52,0.12,0.42),Color("#f3ce78"),CASH+Vector3(0.59,0.52,0.34))
	contract.visible = false
	research_progress = _block(Vector3(1.25,0.065,0.065),Art.LILAC,WELL+Vector3(0,-1.40,1.11))
	for i in 3:
		research_trace.append(_block(Vector3.ONE*0.095,Art.LILAC,Vector3.ZERO))
	add_child(crowd)
	crowd.build()
	spark_pool = _build_sparks()

func _build_storage() -> void:
	for row in RACK_ROW_SPANS.size():
		var span: Vector2i = RACK_ROW_SPANS[row]
		for col in range(span.x,span.y+1):
			var floors := 6 if row < 4 and col >= 0 and col < 4 else 4
			for lift in floors:
				rack_cells.append(Vector3i(col,lift,row))
	rack_cells.sort_custom(func(a: Vector3i,b: Vector3i) -> bool: return _rack_priority(a)<_rack_priority(b))
	occupied_footings.resize(RACK_COLUMNS*RACK_ROW_SPANS.size())
	foundation_meshes = [Art.rack_base(),Art.rack_base(true)]
	foundations = _batch_mesh(foundation_meshes[0],occupied_footings.size())
	rack_conduits = _batch_mesh(Art.rack_conduit(),RACK_CABLE_LIMIT)
	var breaker := Art.rack_breaker()
	for i in BREAKER_SOCKETS.size():
		var item := _piece(breaker,_slot_position(BREAKER_SOCKETS[i])+Vector3(0,-0.04,0))
		item.rotation.y = BREAKER_ANGLES[i]
		item.visible = false
		rack_breakers.append(item)
	rack_crown = _piece(Art.rack_crown(),Vector3.ZERO)
	rack_crown.visible = false
	if DisplayServer.get_name() != "headless":
		install_sound = AudioStreamPlayer.new()
		install_sound.stream = ReleaseSound.rack_impact()
		install_sound.volume_db = -16.0
		add_child(install_sound)
	tower_heights.resize(TOWER_SLOTS)
	rack_flashes.resize(TOWER_SLOTS)
	knowledge.position = INTELLIGENCE
	add_child(knowledge)
	for i in VAULT_BAYS:
		var origin := _vault_origin(i)
		vaults.append(_piece(null,origin))
		for j in BONDS_PER_BAY:
			inventory.append(_piece(null,origin))

func _batch_mesh(mesh: Mesh, capacity: int) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.mesh = mesh
	batch.multimesh.instance_count = capacity
	batch.multimesh.visible_instance_count = 0
	batch.material_override = matte
	add_child(batch)
	return batch

func _vault_origin(index: int) -> Vector3:
	return VAULT+Vector3((index/2)*1.86,0.04*(index%2),(index%2)*1.65)

func _rack_priority(cell: Vector3i) -> int:
	var opening := RACK_OPENING.find(cell)
	if opening >= 0: return opening
	# Cross-shaped industrial terraces. The irregular elevation and wing costs
	# leave room for machinery to read in profile as the footprint grows.
	var depth := [24,5,0,4,14,26]
	var across := [31,13,2,0,1,3,12,24]
	var tier_cost := 9 if cell.z in [0,5] else 5+(absi(cell.x+cell.z)%3)
	var band: int = depth[cell.z]+across[cell.x+2]+cell.y*tier_cost
	var tie := (cell.y*RACK_ROW_SPANS.size()+cell.z)*RACK_COLUMNS+cell.x+2
	return RACK_OPENING.size()+band*(RACK_COLUMNS*RACK_ROW_SPANS.size()*6)+tie

func _slot_position(cell: Vector3i) -> Vector3:
	return Vector3(-4.25+cell.x*2.36,-0.825+cell.y*RACK_PITCH_Y,
		-0.90-cell.z*2.22-0.48*maxi(0,cell.z-3))

func _block(extent: Vector3, color: Color, at: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = extent
	var out := _piece(box,at)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	out.material_override = material
	return out

func _build_finish() -> void:
	finish = CanvasLayer.new()
	finish.layer = 1
	add_child(finish)
	viewport_plate = ColorRect.new()
	viewport_plate.size = Vector2(render_size)
	viewport_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var finishing_material := ShaderMaterial.new()
	finishing_material.shader = Finish
	viewport_plate.material = finishing_material
	finish.add_child(viewport_plate)

func resize_view(new_size: Vector2i) -> void:
	if new_size == render_size: return
	render_size = new_size
	viewport_plate.size = Vector2(new_size)
	if not state.is_empty(): _update_camera(1.0)

func show_view(active: bool) -> void:
	visible = active
	finish.visible = active

func _build_sparks() -> MultiMeshInstance3D:
	var particles := MultiMeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	particles.multimesh = MultiMesh.new()
	particles.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	particles.multimesh.use_colors = true
	particles.multimesh.instance_count = 240
	particles.multimesh.mesh = mesh
	particles.multimesh.visible_instance_count = 0
	particles.multimesh.custom_aabb = AABB(Vector3(-30,-8,-30),Vector3(60,38,60))
	particles.material_override = matte
	add_child(particles)
	return particles

func _rack_position(index: int) -> Vector3:
	return _slot_position(rack_cells[index])

func _equip_generation(level: int) -> void:
	if level == hardware_level: return
	var gen := level+1
	if not hardware.has(level):
		var rack_height := RACK_PITCH_Y if gen in [1,2,4] else 1.6
		hardware[level] = {
			"rack":Models.fit_socket(Models.compute(gen),Vector3(2.18,rack_height,1.87)),
			"well":Models.fit_socket(Models.fixture(gen),Vector3(1.90,1.4,1.80)),
			"cashier":Models.fit_socket(Models.register(gen),Vector3(1.75,1.7,1.37)),
			"vault":Models.fit_socket(Models.storage(gen,false),Vector3(1.75,1.13,1.25)),
			"stock":Models.cash_unit(gen),
		}
	var parts: Dictionary = hardware[level]
	var rack: ArrayMesh = parts.rack
	var top := rack.get_aabb().end.y
	for tower in towers:
		tower.mesh = rack
		tower.material_override.set_shader_parameter("rack_top",top)
	install_archive_generation(gen)
	for vault in vaults: vault.mesh = parts.vault
	for index in inventory.size():
		var item := inventory[index]
		item.mesh = parts.stock
		item.position = _vault_origin(index / BONDS_PER_BAY) + Models.cash_offset(gen, index % BONDS_PER_BAY)
	well_body.mesh = parts.well
	well_body.position = WELL + Vector3(0,-1.38,0.48)
	cashier_body.mesh = parts.cashier
	cashier_body.position = CASH - Vector3(0,0.60,0)
	hardware_level = level

func _allocate_racks(count: int) -> void:
	var rack: Mesh = hardware[hardware_level].rack
	var top := rack.get_aabb().end.y
	for i in range(towers.size(),count):
		var tower := _piece(rack,_rack_position(i))
		_install_power_material(tower,fposmod(i*0.618,1.0))
		tower.material_override.set_shader_parameter("rack_top",top)
		towers.append(tower)
		tower_loads.append(ComputeLoad.new())

# The comparison board swaps this one assembly on the ordinary ARGUS set.
func install_archive_generation(generation: int) -> void:
	knowledge.install(generation, _plate_count(state))

func apply(next: Dictionary) -> void:
	var first := state.is_empty()
	var old := state
	state = next
	var level := int(next.get("level",2))
	var changing_level := level != hardware_level
	_equip_generation(clampi(level,0,6))
	knowledge.show_count(_plate_count(next))
	var visible_volume := _visible_rack_volume(float(next.capacity))
	var desired := ceili(visible_volume)
	_allocate_racks(desired)
	var has_new_extent := desired!=active_slots or first
	var old_stock := visible_stock
	visible_stock = _stock_count(float(next.cash))
	if has_new_extent or changing_level:
		_rebuild_footprint(desired)
		crowd.reserve_workshop(required_procession_radius,first or changing_level)
		if desired > 0 and hardware_level >= 4:
			var array_width := minf(6.0,rack_bounds.size.x)
			var array_half_width := array_width*0.5+0.75
			if changing_level or not is_equal_approx(array_width,array_mesh_width):
				array_structure.mesh = ArrayStructure.build(hardware_level,array_width)
				array_mesh_width = array_width
			array_anchor = 0
			for i in desired:
				if rack_cells[i].y > rack_cells[array_anchor].y: array_anchor = i
			var highest := _rack_position(array_anchor)
			var top: float = highest.y+towers[0].mesh.get_aabb().end.y
			array_structure.position = Vector3(highest.x,top-0.125,highest.z)
			array_structure.visible = true
			var array_height: float = [0.125,0.125,0.875,1.375,1.875,1.625,2.1][hardware_level]
			rack_bounds = rack_bounds.expand(array_structure.position+Vector3(array_half_width,array_height,0))
			rack_bounds = rack_bounds.expand(array_structure.position+Vector3(-array_half_width,0,-0.5))
		else:
			array_structure.visible = false
	var agent_counts: Array = next.get("agent_counts",[])
	var a1 := int(agent_counts[0]) if agent_counts.size() > 0 else 0
	var a2 := int(agent_counts[1]) if agent_counts.size() > 1 else 0
	var humans := int(next.humans)
	var vault_end := _vault_origin(maxi(0,ceili(float(visible_stock)/BONDS_PER_BAY)-1))
	if first or desired < active_slots:
		for i in towers.size(): towers[i].visible = i < desired
	else:
		for i in range(active_slots,desired): towers[i].visible = true
	if first:
		time = 0.0
		pulses.clear()
		last_event = int(next.get("visual_event",-1))
		_reset_construction()
		archive_reveal = 0
	elif changing_level or desired < active_slots:
		_reset_construction()
	elif release_age < 0.0:
		if desired > active_slots:
			_schedule_racks(desired)
		elif desired > 0 and float(next.capacity) > float(old.capacity):
			crown_slot = desired-1
			crown_start = time
			crown_seated = false
	if not first and changing_level and release_age < 0.0:
		_burst(knowledge.frames[0].to_global(Vector3(0,-0.85,0)),Art.LILAC,64,1.1)
		_burst(vault_end+Vector3(0,0.55,0),Art.GOLD,64,1.1)
	if not first and int(next.humans) > int(old.humans):
		_burst(GATE+Vector3(0.15,0.3,0),Art.GOLD,39,0.80)
	if not first and not changing_level and float(next.iq) > float(old.iq):
		previous_plate_count = _plate_count(old)
		archive_reveal = 1.0
		_burst(knowledge.carriers[_plate_count(next)-1].global_position,Art.LILAC,92,1.7)
	if not first and old.paused != next.paused:
		_burst(GATE,Color("#dc886e") if next.paused else Art.ICE,22,0.8)
	if not first and visible_stock>old_stock and visible_stock%BONDS_PER_BAY==1:
		_burst(vault_end+Vector3(0,0.78,0),Art.GOLD,18,0.74)
	var event := int(next.get("visual_event",-1))
	if not first and event != last_event:
		if next.spending and old_stock > 0:
			spend_source = inventory[old_stock-1].position
		_perform(str(next.get("pulse_kind","")),str(next.get("visual_item","")))
		last_event = event
	_update_compute_load(ComputeLoad.fractions(next),visible_volume,desired,first,changing_level)
	if has_new_extent:
		if active_slots > 0 and active_slots <= towers.size(): towers[active_slots-1].scale.y = 1.0
	active_slots = desired
	tip_scale = clampf(visible_volume-active_slots+1,0.15,1.0)
	if active_slots > 0 and not release_pose_applied:
		towers[active_slots-1].scale.y = lerpf(0.86,1.0,tip_scale)
	# Capacity pressure is reported by the same snapshot as the admission HUD.
	var waiting_for_capacity: bool = next.get("pending_reason", "") == "capacity"
	gate_extension = 1.0 if next.paused or waiting_for_capacity else 0.12
	var lamp_color := Art.JADE
	if next.paused:
		lamp_color = Color("#ed876d")
	elif waiting_for_capacity:
		lamp_color = Art.GOLD
	gate_lamp.material_override.albedo_color = lamp_color
	if first or changing_level:
		gate_arm.scale.x = gate_extension
	crowd.update_count(level,humans,a1,a2,int(next.pending),bool(next.paused),first or changing_level,float(next.get("fee",0)))
	if first:
		_equipment(0.0)
		_tickets()

func _rebuild_footprint(active: int) -> void:
	occupied_footings.fill(0)
	rack_bounds = AABB(_rack_position(0)-Vector3(1.125,0.875,1.0),Vector3(2.25,0.875,2.0))
	for i in active:
		var cell := rack_cells[i]
		occupied_footings[_footing_index(cell.x,cell.z)] = 1
		var at := _rack_position(i)
		rack_bounds = rack_bounds.expand(at-Vector3(1.27,0,1.13))
		rack_bounds = rack_bounds.expand(at+Vector3(1.27,1.65,1.13))
	_layout_foundations()
	for i in rack_breakers.size():
		var socket: Vector3i = BREAKER_SOCKETS[i]
		var breaker := rack_breakers[i]
		breaker.visible = hardware_level >= 3 and occupied_footings[_footing_index(socket.x,socket.z)] != 0
		if not breaker.visible: continue
		var bounds := breaker.transform*breaker.get_aabb()
		rack_bounds = rack_bounds.merge(bounds)
		_reserve_corner(Vector2(maxf(absf(bounds.position.x),absf(bounds.end.x)),
			maxf(absf(bounds.position.z),absf(bounds.end.z))))
	var center := rack_bounds.get_center()
	var extent := rack_bounds.size
	floor_material.set_shader_parameter("rack_shadow", Vector4(center.x,center.z,extent.x*0.49,extent.z*0.53))

func _footing_index(column: int, row: int) -> int:
	return row*RACK_COLUMNS+column+2

func _layout_foundations() -> void:
	var extended := hardware_level >= 3
	var pads := foundations.multimesh
	var links := rack_conduits.multimesh
	pads.mesh = foundation_meshes[int(extended)]
	var pad_count := 0
	var link_count := 0
	required_procession_radius = Crowd.Orbits.BASE_RADIUS
	for row in RACK_ROW_SPANS.size():
		var span: Vector2i = RACK_ROW_SPANS[row]
		for col in range(span.x,span.y+1):
			if occupied_footings[_footing_index(col,row)] == 0: continue
			var at := _slot_position(Vector3i(col,0,row))
			pads.set_instance_transform(pad_count,Transform3D(Basis.IDENTITY,at))
			pad_count += 1
			_reserve_corner(Vector2(absf(at.x),absf(at.z))+Vector2(1.27,1.13))
			if not extended: continue
			if row > 0 and occupied_footings[_footing_index(col,row-1)] != 0:
				var near := _slot_position(Vector3i(col,0,row-1))
				links.set_instance_transform(link_count,Transform3D(Basis.IDENTITY,at.lerp(near,0.5)))
				link_count += 1
			if col < span.y and occupied_footings[_footing_index(col+1,row)] != 0 and (row+col)%3 == 0:
				var across := Basis(Vector3.UP,PI*0.5)
				links.set_instance_transform(link_count,Transform3D(across,at+Vector3(1.18,0,0)))
				link_count += 1
	pads.visible_instance_count = pad_count
	links.visible_instance_count = link_count

func _reserve_corner(corner: Vector2) -> void:
	required_procession_radius = maxf(required_procession_radius,(corner/Crowd.Orbits.AXES).length()+0.63)

func _plate_count(view: Dictionary) -> int:
	var grown := float(view.iq) / maxf(1,float(view.base_iq)) - 1
	return clampi(3+ceili(grown*16.0),3,KnowledgeBay.LIMIT)

func _bay_units(value: float) -> float:
	if use_live_resource_scale:
		var volume := 0.55+4.3*log(1.0+clampf(value,0.0,RACK_CAPACITY_BANDS[0])/400.0)
		for i in CAPACITY_PER_RACK.size():
			var low: float = RACK_CAPACITY_BANDS[i]
			var high: float = RACK_CAPACITY_BANDS[i+1]
			volume += (clampf(value,low,high)-low)/CAPACITY_PER_RACK[i]
		var last: float = RACK_CAPACITY_BANDS.back()
		return volume+9.0*log(maxf(last,value)/last)
	return 1.0+13.0*log(1.0+maxf(0,value)/210_000.0)

func _visible_rack_volume(value: float) -> float:
	return minf(TOWER_SLOTS,_bay_units(value)) if value > 0 else 0.0

func _bay_count(value: float) -> int:
	return ceili(_visible_rack_volume(value))

func _stock_count(cash: float) -> int:
	if cash <= 0: return 0
	if use_live_resource_scale:
		return mini(VAULT_BAYS*BONDS_PER_BAY,ceili(0.4+2.8*log(1.0+cash/145.0)))
	return mini(VAULT_BAYS*BONDS_PER_BAY,ceili(9.0*log(1.0+cash/145_000.0)))

func _perform(kind: String, item: String) -> void:
	if state.spending:
		cash_heat = 1.0
		spend_target = _operation_position("rack" if item == "compress" else kind)
	match kind:
		"research":
			_burst(WELL+Vector3(0,-0.7,0.45),Art.LILAC,32,0.90)
		"evolve":
			pass # The release controls the install and first startup.
		"market":
			_burst(GATE+Vector3(0,0.15,0.25),Art.GOLD,42,1.15)
		"fee":
			_burst(CASH+Vector3(0,0.65,0.4),Art.GOLD,55,1.20)
		_:
			_burst(CASH,Art.JADE,26,0.85)
	if item in ["strike","wholesale","permit"]:
		_burst(CASH+Vector3(0,0.75,0.1),Art.GOLD,21,0.7)
	elif item == "compress":
		_burst(_rack_position(maxi(0,active_slots-1)),Art.JADE,36,1.1)

func _burst(at: Vector3, color: Color, particles: int, duration: float) -> void:
	while pulses.size() >= 7: pulses.pop_front()
	pulses.append({"at":at,"color":color,"n":particles,"until":time+duration,"length":duration})

func clear() -> void:
	for group in startup_installation:
		for part: Node3D in group.rest:
			part.position = group.rest[part]
			part.visible = true
	startup_installation.clear()
	crowd.show()
	state = {}
	pulses.clear()
	_reset_construction()
	spark_pool.multimesh.visible_instance_count = 0
	cash_heat = 0.0
	set_release_pose(-1.0,0.0)

func prime_startup_effects() -> void:
	_burst(GATE,Art.GOLD,1,0.4)
	_sparks()

func drag(delta: Vector2) -> void:
	target_orbit.x = fposmod(target_orbit.x-delta.x*0.38+180.0,360.0)-180.0
	target_orbit.y = clampf(target_orbit.y+delta.y*0.34,12.0,70.0)

func zoom(direction: float) -> void:
	target_zoom = clampf(target_zoom*pow(0.86,direction),0.57,1.65)

func home() -> void:
	target_orbit = CAMERA_HOME
	target_zoom = 1.0

func _operation_position(kind: String) -> Vector3:
	match kind:
		"rack": return _rack_position(maxi(0,_bay_count(state.capacity)-1))+Vector3(0,0.7,0)
		"research": return WELL+Vector3(0,-0.65,0.45)
		"market","agent": return GATE+Vector3(0,0.7,0)
	return CASH+Vector3(0,0.35,0)

func anchor(kind: String) -> Vector2:
	var target := _operation_position(kind)+Vector3.UP*0.7
	return project(target)

func action_anchor(research: bool) -> Vector2:
	var bounds := global_transform*rack_bounds
	if research:
		bounds = well_body.global_transform*well_body.get_aabb()
	var center := bounds.get_center()
	var point := Vector3(center.x,bounds.end.y+0.16,center.z)
	if camera.is_position_behind(point): return Vector2.INF
	if research and (global_transform*rack_bounds).intersects_segment(camera.global_position,point) != null:
		for i in active_slots:
			var tower := towers[i]
			if (tower.global_transform*tower.get_aabb()).intersects_segment(camera.global_position,point) != null:
				return Vector2.INF
	if research:
		point.y = bounds.position.y
	return project(point)

func project(point: Vector3) -> Vector2:
	return camera.unproject_position(point)/Vector2(render_size)*CAMERA_REFERENCE

func funds_point() -> Vector3:
	return _vault_origin(0)+Vector3(0,0.63,0.18)

func release_path() -> PackedVector2Array:
	var center := rack_bounds.get_center()
	var start := Vector3(center.x,-0.52,rack_bounds.position.z+0.48)
	return PackedVector2Array([
		project(start), project(Vector3(center.x,-1.11,0.64)),
		project(Vector3(INTELLIGENCE.x,-1.11,0.64)),
		project(INTELLIGENCE+Vector3(0,-1.0,0.46)),
	])

func release_wave(at: float) -> PackedVector2Array:
	var spread := Vector2(1.7,0.9).lerp(crowd.footprint(),smoothstep(Release.WORKSHOP_BOOT,2.36,at))
	var points := PackedVector2Array()
	for index in 65:
		var p := Vector2.from_angle(TAU*index/64.0)*spread
		points.append(project(Vector3(p.x,-1.65,p.y)))
	return points

func set_release_pose(at: float, flash: float) -> void:
	release_age = at
	release_flash = flash
	if at >= 0.0 and not release_pose_applied:
		release_pose_applied = true
		pulses.clear()
		cash_heat = 0.0
		_reset_construction()
	elif at < 0.0 and release_pose_applied:
		_apply_release_pose()
		release_pose_applied = false

func _apply_release_pose() -> void:
	var assembling := release_age >= 0.0
	for i in active_slots:
		var cell := rack_cells[i]
		var delay := 0.027*cell.z+0.014*cell.y+0.012*absf(cell.x)
		var amount := Release.workshop_shape(release_age,delay) if assembling else Vector3.ONE
		var tower := towers[i]
		tower.scale = amount*Vector3(1.0,lerpf(0.86,1.0,tip_scale) if i == active_slots-1 else 1.0,1.0)
		_release_power(tower,delay)
	array_structure.scale = Release.workshop_shape(release_age,0.15) if assembling else Vector3.ONE
	_release_power(array_structure,0.12)
	var lab := Release.workshop_shape(release_age,0.03) if assembling else Vector3.ONE
	well_body.scale = lab
	for i in knowledge.poses.size():
		knowledge.frames[i].scale = knowledge.poses[i].basis.get_scale()*lab
	var vault := Release.workshop_shape(release_age,0.08) if assembling else Vector3.ONE
	cashier_body.scale = vault
	for i in vaults.size(): vaults[i].scale = vault
	for i in visible_stock: inventory[i].scale = vault
	if not assembling:
		for i in range(visible_stock,inventory.size()): inventory[i].scale = Vector3.ONE

func _release_power(machine: MeshInstance3D, delay: float) -> void:
	var power := 1.0
	var flash := release_flash
	if release_age >= 0.0:
		power = 1.0-smoothstep(0.07+delay,0.42+delay,release_age)
		if release_age >= Release.WORKSHOP_SWAP:
			power = smoothstep(Release.WORKSHOP_BOOT,Release.WORKSHOP_BOOT+0.12,release_age)
			var fitting := smoothstep(1.06+delay,1.58+delay,release_age)
			flash = maxf(flash,sin(fitting*PI)*0.36)
	machine.material_override.set_shader_parameter("release_power",power)
	machine.material_override.set_shader_parameter("release_flash",flash)

func present_company_setup(previous: float, age: float) -> void:
	if startup_installation.is_empty():
		_install_group([service_deck],Startup.DECK,3.0,Vector3(0,-1.4,1.4),Art.STEEL)
		_install_group([foundations,rack_conduits]+rack_breakers+towers,Startup.RACK,5.2,_rack_position(0),Art.ICE)
		if array_structure.visible:
			_install_group([array_structure],Startup.ARRAY,5.2,array_structure.position,Art.ICE)
		_install_group([knowledge],Startup.ARCHIVE,4.4,INTELLIGENCE,Art.LILAC)
		_install_group([well_body],Startup.LAB,4.8,well_body.position,Art.LILAC)
		_install_group(vaults,Startup.VAULT,4.1,VAULT,Art.GOLD)
		_install_group([cashier_body],Startup.TILL,4.6,cashier_body.position,Art.GOLD)
		_install_group([gate_lane,gate_arm,gate_lamp],Startup.GATE,3.8,GATE,Art.JADE)
		crowd.stage_entrance()
		_update_camera(1.0)
	var rack_contact := Startup.RACK + Startup.DROP
	var deck_contact := Startup.DECK + Startup.DROP
	floor_material.set_shader_parameter("contact_weight", Vector2(
		smoothstep(rack_contact-0.10,rack_contact+0.08,age),
		smoothstep(deck_contact-0.10,deck_contact+0.08,age)))
	for group in startup_installation:
		var start: float = group.start
		var height := Startup.lift(age,start,group.height)
		for part: Node3D in group.rest:
			part.visible = age >= start
			part.position = group.rest[part] + Vector3.UP*height
		if previous < start+Startup.DROP and age >= start+Startup.DROP:
			if start == Startup.RACK:
				for i in active_slots: _flash_rack(i)
			else:
				_burst(group.contact,group.ink,24,0.38)
	var power := smoothstep(Startup.CUSTOMERS-0.24,Startup.CUSTOMERS,age)
	for i in active_slots:
		towers[i].material_override.set_shader_parameter("release_power",power)
	array_structure.material_override.set_shader_parameter("release_power",power)
	var research_ready: bool = state.running and age >= Startup.LAB+Startup.DROP
	research_progress.visible = research_ready
	clamp_head.visible = research_ready
	for bead in research_trace: bead.visible = research_ready
	contract.visible = age >= Startup.TILL+Startup.DROP and (_bought("strike") or _bought("permit"))
	var stock := ceili(visible_stock*Startup.count_fraction(age))
	for i in visible_stock: inventory[i].visible = i < stock
	var impact := age-(Startup.RACK+Startup.DROP)
	var kick := 0.0
	if impact >= 0.0 and impact < 0.24:
		kick = sin(impact*45.0)*exp(-impact*16.0)*0.42
	var intro_zoom := lerpf(0.80,1.0,smoothstep(2.0,9.0,rack_bounds.size.y))
	var framing := lerpf(intro_zoom,1.0,smoothstep(Startup.LAB,Startup.CUSTOMERS+0.19,age))
	OrbitCamera.place(camera,camera_focus+Vector3.UP*kick,orbit,distance*framing)
	if age >= Startup.READY:
		startup_installation.clear()

func _install_group(nodes: Array, start: float, height: float, contact: Vector3, ink: Color) -> void:
	var rest := {}
	for node: Node3D in nodes:
		if node.visible: rest[node] = node.position
	startup_installation.append({"rest":rest,"start":start,"height":height,"contact":contact,"ink":ink})

func pick_payer(previous: int) -> Dictionary:
	var count := crowd.payer_count()
	var fallback := {}
	if count == 0: return fallback
	var start := randi_range(0,count-1)
	for offset in mini(count,48):
		var candidate: Dictionary = crowd.payer((start+offset)%count)
		if not _payer_in_view(candidate.head): continue
		if candidate.id != previous: return candidate
		fallback = candidate
	return fallback

func murmur_crowd_size() -> int:
	if not crowd.visible: return 0
	var far := 0
	for band in crowd.distant: far += band.multimesh.visible_instance_count
	if far + crowd.near_payer_count() == 0: return 0
	var count := far + crowd.multimesh.visible_instance_count
	if crowd.arrivals.visible:
		for pool in crowd.arrivals.pools: count += pool.multimesh.visible_instance_count
	return count

func speech_payers(actor: int, across_crowd := false, airborne_only := false) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	if actor >= 0:
		var speaker := crowd.payer_by_id(actor)
		if not speaker.is_empty() and (not airborne_only or speaker.head.y > Crowd.ENTRANCE_SPEECH_HEIGHT) \
				and _payer_in_view(speaker.head):
			candidates.append(speaker)
		return candidates
	var count := crowd.payer_count()
	if count == 0: return candidates
	var start := randi_range(0,count-1)
	var samples := mini(count,48)
	for i in samples:
		var offset := floori(float(i)*count/samples) if across_crowd else i
		var speaker := crowd.payer((start+offset)%count)
		if airborne_only and speaker.head.y <= Crowd.ENTRANCE_SPEECH_HEIGHT: continue
		if _payer_in_view(speaker.head): candidates.append(speaker)
	return candidates

func _payer_in_view(head: Vector3) -> bool:
	# The near half of the customer ring stays legible in front of the machinery.
	var center := rack_bounds.get_center()
	var view_side := Vector2(camera.position.x-center.x,camera.position.z-center.z)
	return Vector2(head.x-center.x,head.z-center.z).dot(view_side) >= 0.0 \
		and not camera.is_position_behind(head) and PAYER_VIEW.has_point(project(head))

func advance(dt: float, salute_age := -1.0, salute_variation := 0.0, crowd_speed_scale := DEFAULT_CROWD_SPEED_SCALE) -> void:
	if state.is_empty(): return
	time += dt
	if release_age < 0.0 or release_age >= Release.WORKSHOP_SWAP:
		_update_camera(1.0-exp(-dt*4.6))
	var floor_extent := crowd.footprint()+Vector2(2.0,1.6)
	floor_material.set_shader_parameter("footprint",floor_extent)
	ground.scale = Vector3(floor_extent.x*1.14,1.0,floor_extent.y*1.14)
	gate_arm.scale.x = move_toward(gate_arm.scale.x,gate_extension,dt*3.0)
	cash_heat = move_toward(cash_heat,0.,dt*0.85)
	archive_reveal = move_toward(archive_reveal,0.0,dt*1.15)
	var model_center := rack_bounds.get_center()
	crowd.animate(time,dt,salute_age,salute_variation,Vector2(model_center.x,model_center.z),crowd_speed_scale)
	_equipment(dt)
	if release_pose_applied: _apply_release_pose()
	_tickets()
	_sparks()

func _update_camera(weight: float) -> void:
	orbit.x = rad_to_deg(lerp_angle(deg_to_rad(orbit.x),deg_to_rad(target_orbit.x),weight))
	orbit.y = lerpf(orbit.y,target_orbit.y,weight)
	var direction := OrbitCamera.direction(orbit)
	var center := rack_bounds.get_center()
	var desired_focus := Vector3(lerpf(0.20,center.x,0.32),(rack_bounds.end.y-2.7)*0.27-1.05,
		rack_bounds.position.z*0.15+0.35)
	var right := Vector3.UP.cross(direction).normalized()
	var up := direction.cross(right)
	var vertical := tan(deg_to_rad(camera.fov*0.5))
	var horizontal := vertical * float(render_size.x)/maxf(1,render_size.y)
	var envelope := Crowd.Orbits.AXES*(crowd.orbits.base_radius+crowd.orbits.framing_band+1.4)
	# Fit the equipment on both axes and the crowd's elliptical envelope.
	var width := horizontal * 0.88
	var height := vertical * 0.84
	var required := 17.5
	for sample in 24:
		var phase := TAU*sample/24.0
		var outer := Vector3(cos(phase)*envelope.x,-1.2,sin(phase)*envelope.y)
		required = _distance_for(outer-desired_focus,direction,right,up,width,height,required)
	var archive_at_rest := Transform3D(knowledge.basis,INTELLIGENCE)
	var fitting_boxes := [rack_bounds, archive_at_rest * knowledge.bounds, AABB(Vector3(-5.1,-1.70,-0.25),Vector3(11.25,1.80,3.70))]
	var vault_end := _vault_origin(maxi(0,ceili(float(visible_stock)/BONDS_PER_BAY)-1))
	fitting_boxes.append(AABB(VAULT-Vector3.ONE,Vector3(vault_end.x-VAULT.x+2.1,2.25,3.35)))
	for box: AABB in fitting_boxes:
		for i in 8:
			required = _distance_for(box.get_endpoint(i)-desired_focus,direction,right,up,width,height,required)
	fit_distance = required
	camera_focus = camera_focus.lerp(desired_focus,weight)
	distance = lerpf(distance,required*target_zoom,weight)
	var impact := time-last_impact
	var kick := sin(impact*51.0)*exp(-impact*13.0)*0.22 if impact < 0.27 else 0.0
	var compression := 1.0-0.035*sin(PI*clampf(impact/0.42,0.0,1.0))
	OrbitCamera.place(camera,camera_focus+Vector3.UP*kick,orbit,distance*compression)

func _distance_for(point: Vector3, orbit_direction: Vector3, right: Vector3, up: Vector3,
		width: float, height: float, minimum: float) -> float:
	var clearance := maxf(absf(point.dot(right))/width,absf(point.dot(up))/height)
	return maxf(minimum,point.dot(orbit_direction)+clearance)

func _install_power_material(machine: MeshInstance3D, phase_offset: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = ComputePower
	material.set_shader_parameter("phase_offset",phase_offset)
	machine.material_override = material

func _update_compute_load(load: Vector2, volume: float, slots: int, first: bool, refit: bool) -> void:
	for i in slots:
		var motion := tower_loads[i]
		var next := ComputeLoad.slice(load,i,volume)
		if not first and (refit or i>=active_slots):
			_retarget_power(towers[i],motion,Vector2.ZERO,true,0.0)
		var cell := rack_cells[i]
		var delay := cell.y*0.024+absf(cell.x)*0.020
		if next.y < motion.target.y: delay = 0.18-delay
		_retarget_power(towers[i],motion,next,first,delay)
	if array_structure.visible:
		if refit and not first: _retarget_power(array_structure,array_load,Vector2.ZERO,true,0.0)
		_retarget_power(array_structure,array_load,load,first,0.10)

func _retarget_power(machine: MeshInstance3D, motion: ComputeLoad, next: Vector2, immediate: bool, delay: float) -> void:
	if not motion.retarget(next,immediate,delay): return
	var material := machine.material_override as ShaderMaterial
	material.set_shader_parameter("load_profile",Vector4(motion.from.x,motion.from.y,next.x,next.y))
	material.set_shader_parameter("transfer",motion.progress())

func _set_rack_flash(index: int, strength: float) -> void:
	rack_flashes[index] = strength
	towers[index].material_override.set_shader_parameter("seating_flash",strength)

func _flash_rack(index: int) -> void:
	_set_rack_flash(index,1.0)
	var rack := towers[index]
	var top := rack.mesh.get_aabb().end.y*rack.scale.y
	_burst(_rack_position(index)+Vector3.UP*top,Art.ICE,20,0.46)

func _schedule_racks(desired: int) -> void:
	var first_drop := maxi(active_slots,desired-RACK_WAVE_SIZE)
	for i in range(active_slots,first_drop):
		towers[i].position = _rack_position(i)
	# Reserve the tail so an upper module always lands after its support.
	while rack_drops.size() > RACK_WAVE_SIZE-(desired-first_drop):
		var seated := int(rack_drops.pop_front().x)
		tower_heights[seated] = 0.0
		towers[seated].position = _rack_position(seated)
		towers[seated].rotation = Vector3.ZERO
		towers[seated].visible = true
	var after := time
	if not rack_drops.is_empty():
		# When more deliveries arrive before this wave has started, keep its
		# remaining slots in order without pushing their approach into the future.
		var waiting := maxf(0.0,rack_drops[0].y-time)
		for i in rack_drops.size(): rack_drops[i].y -= waiting
		after = maxf(after,rack_drops.back().y+RACK_STAGGER)
	for i in range(first_drop,desired):
		var launch := after+RACK_STAGGER*(i-first_drop)
		rack_drops.append(Vector2(i,launch))
		tower_heights[i] = _drop_height(i)
		towers[i].position = _rack_position(i)+Vector3.UP*tower_heights[i]
		towers[i].visible = launch <= time

func _drop_height(index: int) -> float:
	return 7.2+fposmod(index*0.618,1.0)*1.8

func _reset_construction() -> void:
	for drop in rack_drops:
		var index := int(drop.x)
		towers[index].position = _rack_position(index)
		towers[index].rotation = Vector3.ZERO
	rack_drops.clear()
	rack_impacts.clear()
	crown_slot = -1
	rack_crown.visible = false
	last_impact = -INF
	last_install_sound = -INF
	if install_sound != null: install_sound.stop()
	tower_heights.fill(0.0)
	for i in towers.size():
		if rack_flashes[i] > 0.0: _set_rack_flash(i,0.0)

func _advance_construction() -> void:
	for drop in rack_drops:
		var index := int(drop.x)
		var at := _rack_position(index)
		var progress := clampf((time-drop.y)/RACK_FALL,0.0,1.0)
		var remaining := 1.0-progress*progress
		tower_heights[index] = _drop_height(index)*remaining
		var lean := -1.0 if index%2 == 0 else 1.0
		var drift := Vector3(lean*0.95,0,0.55)*remaining
		var rack := towers[index]
		rack.visible = time >= drop.y and index < active_slots
		rack.position = at+drift+Vector3.UP*tower_heights[index]
		rack.rotation = Vector3(0.11,-lean*0.20,lean*0.15)*remaining
	while not rack_drops.is_empty() and time-rack_drops[0].y >= RACK_FALL:
		var drop: Vector2 = rack_drops.pop_front()
		var index := int(drop.x)
		if index < active_slots: _rack_contact(index,drop.y+RACK_FALL)
	if crown_slot >= 0 and crown_slot < active_slots:
		var age := time-crown_start
		var progress := clampf(age/RACK_FALL,0.0,1.0)
		var at := _rack_position(crown_slot)+Vector3.UP*float(towers[crown_slot].mesh.get_aabb().end.y)
		rack_crown.position = at+Vector3.UP*6.4*(1.0-progress*progress)
		rack_crown.rotation.y = (1.0-progress)*PI*0.54
		rack_crown.scale = Vector3.ONE*(1.0-smoothstep(0.89,1.17,age)*0.22)
		rack_crown.visible = age < 1.17
		if age >= RACK_FALL and not crown_seated:
			crown_seated = true
			_rack_contact(crown_slot,crown_start+RACK_FALL)
		if not rack_crown.visible: crown_slot = -1
	while not rack_impacts.is_empty() and time-rack_impacts[0].y > 0.73: rack_impacts.pop_front()

func _rack_contact(index: int, contact: float) -> void:
	last_impact = maxf(last_impact,contact)
	rack_impacts.append(Vector2(index,contact))
	_flash_rack(index)
	_burst(_rack_position(index)+Vector3.UP*0.19,Art.GOLD,16,0.47)
	if install_sound != null and time-last_install_sound >= 0.23:
		install_sound.pitch_scale = 0.87+fposmod(index*0.618,1.0)*0.24
		install_sound.play()
		last_install_sound = time

func _equipment(dt: float) -> void:
	_advance_construction()
	if hardware_level >= 4 and active_slots > 0:
		if array_load.advance(dt):
			array_structure.material_override.set_shader_parameter("transfer",array_load.progress())
		array_structure.position.y = towers[array_anchor].position.y+towers[array_anchor].mesh.get_aabb().end.y-0.125
		array_structure.visible = towers[array_anchor].visible
	for i in active_slots:
		if rack_flashes[i] > 0.0:
			_set_rack_flash(i,move_toward(rack_flashes[i],0.0,dt/RACK_FLASH_SECONDS))
		if tower_loads[i].advance(dt):
			towers[i].material_override.set_shader_parameter("transfer",tower_loads[i].progress())
	var progress := 0.0
	if state.running:
		progress = clampf((state.time-state.job.started)/(state.job.ends-state.job.started),0,1)
	research_progress.visible = state.running
	research_progress.scale.x = maxf(0.015,progress)
	research_progress.position.x = WELL.x-0.625+progress*0.625
	for index in research_trace.size():
		var bead := research_trace[index]
		bead.visible = state.running
		if bead.visible:
			var progress_along := fposmod(time*0.74+float(index)/research_trace.size(),1.0)
			bead.position = knowledge.position + knowledge.feed.sample_baked(knowledge.feed.get_baked_length()*progress_along)
	knowledge.animate(time, state.revenue > 0, state.running, archive_reveal, previous_plate_count)
	clamp_head.position.y = lerpf(clamp_head.position.y,WELL.y-0.55-0.22*float(state.running),minf(1,dt*7))
	clamp_head.scale.x = 1+0.30*progress
	clamp_head.visible = state.running
	contract.visible = _bought("strike") or _bought("permit")
	for i in vaults.size():
		vaults[i].visible = i==0 or i*BONDS_PER_BAY<visible_stock
	for i in inventory.size(): inventory[i].visible = i<visible_stock

func _tickets() -> void:
	for i in slips.size():
		var slip := slips[i]
		slip.visible = cash_heat>0
		if not slip.visible: continue
		var f := clampf(1-cash_heat+i*0.05,0,1)
		slip.position = spend_source.lerp(spend_target,f)+Vector3.UP*sin(f*PI)*1.1
		slip.rotation = Vector3(0.1+f*0.35,f*4,0.3*sin(time*7+i))
		slip.scale = Vector3.ONE*(0.30+0.36*(1-f))

func _sparks() -> void:
	while not pulses.is_empty() and pulses[0].until<=time: pulses.pop_front()
	var count := _construction_lights()
	for burst in pulses:
		var progress := 1.0-(float(burst.until)-time)/float(burst.length)
		if progress >= 1: continue
		for i in int(burst.n):
			if count >= spark_pool.multimesh.instance_count: break
			var phi := i*2.39996
			var speed := 0.5+fposmod(i*0.618,1.0)*1.2
			var spread := progress*speed*1.7
			var from: Vector3 = burst.at
			var offset := Vector3(cos(phi)*spread,progress*(1.45*(1-progress*0.56)+speed)*0.72,sin(phi)*spread)
			var size := (0.056+0.093*fposmod(i*0.777,1.0))*(1.0-progress)
			var color: Color = burst.color
			count = _spark_box(count,from+offset,Vector3.ONE*size,color)
	spark_pool.multimesh.visible_instance_count = count

func _construction_lights() -> int:
	var count := 0
	for drop in rack_drops:
		var index := int(drop.x)
		var age := time-drop.y
		if age < -0.22: continue
		var at := _rack_position(index)
		var ink := Art.LIGHT if fposmod(maxf(0.0,age)*8.0,1.0) < 0.62 else Art.BRASS
		for x in [-1.0,1.0]:
			for z in [-1.0,1.0]:
				var edge := at+Vector3(x*1.12,0.052,z*0.97)
				count = _spark_box(count,edge-Vector3(x*0.21,0,0),Vector3(0.43,0.085,0.12),ink)
				count = _spark_box(count,edge-Vector3(0,0,z*0.18),Vector3(0.12,0.085,0.35),ink)
		if age >= 0.0:
			var rack_at := towers[index].position
			for i in 3:
				var trail := rack_at+Vector3(0.71*(i-1),1.7+i*0.41,0.63)
				count = _spark_box(count,trail,Vector3(0.075,0.62+0.37*i,0.075),Art.ICE.lerp(Art.JADE,i*0.35))
	for hit in rack_impacts:
		var age := clampf((time-hit.y)/0.73,0.0,1.0)
		var index := int(hit.x)
		var at := _rack_position(index)
		var radius := 0.85+2.4*sqrt(age)
		var ink := Art.LIGHT.lerp(Art.JADE,age)
		for direction: Vector3 in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
			var extent := Vector3(0.16,0.10,0.16)+direction.abs()*1.10
			count = _spark_box(count,at+direction*radius+Vector3.UP*(0.10+0.13*sin(age*PI)),
				extent*(1.0-age*age),ink)
		if age < 0.48:
			var flare := 1.0-smoothstep(0.0,0.48,age)
			for side in [-1.0,1.0]:
				for rung in 3:
					var y := 0.38+rung*0.48
					var x: float = side*(1.13+(rung%2)*0.28+age*1.1)
					count = _spark_box(count,at+Vector3(x,y,0.70),
						Vector3(0.15*flare,0.50,0.15*flare),Art.LIGHT)
		if hardware_level >= 3:
			var cell := rack_cells[index]
			var base := _slot_position(Vector3i(cell.x,0,cell.z))
			var tail := Vector3(1.32,0.06,1.12)*(1.0+age*0.58)
			for side in [-1.0,1.0]:
				var stripe := base+Vector3(side*tail.x,-0.29,tail.z)
				count = _spark_box(count,stripe,Vector3(0.22,0.12,0.58)*(1.0-age),
					Art.LIGHT.lerp(Art.BRASS,age))
	return count

func _spark_box(index: int, at: Vector3, extent: Vector3, ink: Color) -> int:
	if index >= spark_pool.multimesh.instance_count: return index
	spark_pool.multimesh.set_instance_transform(index,Transform3D(Basis.from_scale(extent),at))
	spark_pool.multimesh.set_instance_color(index,ink)
	return index+1

func _bought(id: String) -> bool:
	for order: Dictionary in state.purchases:
		if str(order.id).ends_with("/"+id): return int(order.count)>0
	return false
