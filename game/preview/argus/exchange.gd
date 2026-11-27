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
const Startup = preload("res://preview/workshop_startup.gd")
const CAMERA_HOME := OrbitCamera.HOME
const CAMERA_REFERENCE := Vector2(400,230)
const PAYER_VIEW := Rect2(27,24,346,180)
const DEFAULT_CROWD_SPEED_SCALE := 0.60
const RACK_COLUMNS := 4
const RACK_PITCH_Y := 1.64
const RACK_ROWS := 4
const RACK_FLOORS := 6
const TOWER_SLOTS := RACK_COLUMNS * RACK_ROWS * RACK_FLOORS
const RACK_OPENING: Array[Vector3i] = [
	Vector3i(1,0,1), Vector3i(2,0,1), Vector3i(1,0,2), Vector3i(2,0,2),
	Vector3i(1,1,2), Vector3i(2,1,2),
	Vector3i(0,0,1), Vector3i(3,0,1), Vector3i(0,0,2), Vector3i(3,0,2),
]
const RACK_FLASH_SECONDS := 0.28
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
var array_load := ComputeLoad.new()
var well_body: MeshInstance3D
var cashier_body: MeshInstance3D
var service_deck: MeshInstance3D
var gate_lane: MeshInstance3D
var rack_footings: Array[MeshInstance3D] = []
var rack_cells: Array[Vector3i] = []
var occupied_footings := PackedByteArray()
var rack_bounds := AABB()
var vaults: Array[MeshInstance3D] = []
var visible_stock := 0
var tower_loads: Array[ComputeLoad] = []
var tower_heights := PackedFloat32Array()
var rack_flashes := PackedFloat32Array()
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
	for row in RACK_ROWS:
		for col in RACK_COLUMNS:
			for lift in RACK_FLOORS:
				rack_cells.append(Vector3i(col,lift,row))
	rack_cells.sort_custom(func(a: Vector3i,b: Vector3i) -> bool: return _rack_priority(a)<_rack_priority(b))
	var footing := Art.rack_base()
	occupied_footings.resize(RACK_COLUMNS*RACK_ROWS)
	for row in RACK_ROWS:
		for col in RACK_COLUMNS:
			rack_footings.append(_piece(footing,_slot_position(Vector3i(col,0,row))))
	tower_heights.resize(TOWER_SLOTS)
	rack_flashes.resize(TOWER_SLOTS)
	for i in TOWER_SLOTS:
		var tower := _piece(null,_rack_position(i))
		tower.visible = false
		_install_power_material(tower,fposmod(i*0.618,1.0))
		towers.append(tower)
		tower_loads.append(ComputeLoad.new())
	knowledge.position = INTELLIGENCE
	add_child(knowledge)
	for i in VAULT_BAYS:
		var origin := _vault_origin(i)
		vaults.append(_piece(null,origin))
		for j in BONDS_PER_BAY:
			inventory.append(_piece(null,origin))

func _vault_origin(index: int) -> Vector3:
	return VAULT+Vector3((index/2)*1.86,0.04*(index%2),(index%2)*1.65)

func _rack_priority(cell: Vector3i) -> int:
	var opening := RACK_OPENING.find(cell)
	if opening >= 0: return opening
	# Grow the deeper rows in height and depth together. The service edge
	# (row 0) fills late and stays one or more tiers shorter through most expansion.
	var depth := [13,4,0,3]
	var across := [2,0,1,2]
	var tier_cost := 5 if cell.z == 0 else 4
	var band: int = depth[cell.z]+across[cell.x]+cell.y*tier_cost
	var tie := (cell.y*RACK_ROWS+cell.z)*RACK_COLUMNS+cell.x
	return RACK_OPENING.size()+band*TOWER_SLOTS+tie

func _slot_position(cell: Vector3i) -> Vector3:
	return Vector3(-4.25+cell.x*2.36,-0.825+cell.y*RACK_PITCH_Y,-0.90-cell.z*2.22)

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
	var desired := _bay_count(float(next.capacity))
	var has_new_extent := desired!=active_slots or first
	var old_stock := visible_stock
	visible_stock = _stock_count(float(next.cash))
	if has_new_extent or changing_level:
		_rebuild_footprint(desired)
		if desired > 0 and hardware_level >= 4:
			var array_width := minf(6.0,rack_bounds.size.x)
			var array_half_width := array_width*0.5+0.75
			array_structure.mesh = ArrayStructure.build(hardware_level,array_width)
			var highest := _rack_position(0)
			for i in desired:
				var at := _rack_position(i)
				if at.y > highest.y: highest = at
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
	if first:
		time = 0.0
		pulses.clear()
		last_event = int(next.get("visual_event",-1))
		tower_heights.fill(0.0)
		for i in rack_flashes.size():
			if rack_flashes[i] > 0.0: _set_rack_flash(i,0.0)
		archive_reveal = 0
	elif desired > active_slots and release_age < 0.0:
		for i in range(active_slots,desired):
			tower_heights[i] = 1.30+0.14*float(mini(i-active_slots,9))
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
	var visible_volume := minf(TOWER_SLOTS,_bay_units(float(next.capacity))) if desired>0 else 0.0
	_update_compute_load(ComputeLoad.fractions(next),visible_volume,desired,first,changing_level)
	active_slots = desired
	tip_scale = clampf(visible_volume-active_slots+1,0.15,1.0)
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
		occupied_footings[cell.z*RACK_COLUMNS+cell.x] = 1
		var at := _rack_position(i)
		rack_bounds = rack_bounds.expand(at-Vector3(1.3,0,0.95))
		rack_bounds = rack_bounds.expand(at+Vector3(1.15,1.65,0.95))
	var center := rack_bounds.get_center()
	var extent := rack_bounds.size
	floor_material.set_shader_parameter("rack_shadow", Vector4(center.x,center.z,extent.x*0.49,extent.z*0.53))

func _plate_count(view: Dictionary) -> int:
	var grown := float(view.iq) / maxf(1,float(view.base_iq)) - 1
	return clampi(3+ceili(grown*16.0),3,KnowledgeBay.LIMIT)

func _bay_units(value: float) -> float:
	if use_live_resource_scale:
		return 0.55+4.3*log(1.0+maxf(0,value)/400.0)
	return 1.0+13.0*log(1.0+maxf(0,value)/210_000.0)

func _bay_count(value: float) -> int:
	if value <= 0: return 0
	return mini(TOWER_SLOTS,ceili(_bay_units(value)))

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
		"rack":
			var index := _bay_count(state.capacity)-1
			if index >= 0 and index < active_slots and tower_heights[index] == 0.0:
				_flash_rack(index)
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
		tower_heights.fill(0.0)
	elif at < 0.0 and release_pose_applied:
		_apply_release_pose()
		release_pose_applied = false

func _apply_release_pose() -> void:
	var assembling := release_age >= 0.0
	for i in towers.size():
		if i >= active_slots and assembling: break
		var cell := rack_cells[i]
		var delay := 0.027*cell.z+0.014*cell.y+0.012*cell.x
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
		_install_group(rack_footings+towers,Startup.RACK,5.2,_rack_position(0),Art.ICE)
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
	var desired_focus := Vector3(0.20,(rack_bounds.end.y-2.7)*0.27-1.05,rack_bounds.position.z*0.15+0.35)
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
	OrbitCamera.place(camera,camera_focus,orbit,distance)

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
		var delay := cell.y*0.024+cell.x*0.020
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

func _equipment(dt: float) -> void:
	for i in rack_footings.size():
		rack_footings[i].visible = occupied_footings[i]!=0
	if array_structure.visible and array_load.advance(dt):
		array_structure.material_override.set_shader_parameter("transfer",array_load.progress())
	for i in towers.size():
		var machine := towers[i]
		machine.visible = i < active_slots
		if rack_flashes[i] > 0.0:
			_set_rack_flash(i,move_toward(rack_flashes[i],0.0,dt/RACK_FLASH_SECONDS))
		if not machine.visible: continue
		if tower_loads[i].advance(dt):
			machine.material_override.set_shader_parameter("transfer",tower_loads[i].progress())
		var was_lifting := tower_heights[i] > 0
		tower_heights[i] = move_toward(tower_heights[i],0,dt*(4.2+tower_heights[i]*1.2))
		machine.position = _rack_position(i) + Vector3(0,tower_heights[i],0)
		machine.scale.y = lerpf(0.86,1.0,tip_scale) if i == active_slots-1 else 1.0
		if was_lifting and tower_heights[i] == 0:
			_flash_rack(i)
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
	var count := 0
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
			spark_pool.multimesh.set_instance_transform(count,Transform3D(Basis().scaled(Vector3.ONE*size),from+offset))
			var color: Color = burst.color
			spark_pool.multimesh.set_instance_color(count,color)
			count+=1
	spark_pool.multimesh.visible_instance_count = count

func _bought(id: String) -> bool:
	for order: Dictionary in state.purchases:
		if str(order.id).ends_with("/"+id): return int(order.count)>0
	return false
