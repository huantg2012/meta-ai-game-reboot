extends Node3D
## Presentation-only scene. All economic data comes from the ordinary studio snapshot.
const Art = preload("res://preview/argus/assets.gd")
const Crowd = preload("res://preview/argus/crowd.gd")
const OrbitCamera = preload("res://preview/argus/orbit_camera.gd")
const Models = preload("res://preview/objects/models.gd")
const ArrayStructure = preload("res://preview/argus/array_structure.gd")
const Ground = preload("res://preview/argus/ground.gdshader")
const Finish = preload("res://preview/argus/pixel_finish.gdshader")
const CAMERA_HOME := OrbitCamera.HOME
const CAMERA_REFERENCE := Vector2(400,230)
const RACK_COLUMNS := 4
const RACK_PITCH_Y := 1.64
const RACK_ROWS := 4
const RACK_FLOORS := 6
const TOWER_SLOTS := RACK_COLUMNS * RACK_ROWS * RACK_FLOORS
const ARCHIVE_COLUMNS := 3
const PLATES_PER_COLUMN := 7
const VAULT_BAYS := 8
const BONDS_PER_BAY := 10
const INTELLIGENCE := Vector3(2.35,-0.02,3.26)
const WELL := Vector3(0.3,0.0,2.15)
const CASH := Vector3(4.65,-0.6,2.45)
const VAULT := Vector3(5.70,-1.30,0.90)
const GATE := Vector3(-4.85,-1.50,1.45)
const SCAN := Vector3(2.60,0.31,0.02)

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
var time := 0.0
var state: Dictionary = {}
var towers: Array[MeshInstance3D] = []
var hardware_level := -1
var hardware: Dictionary = {}
var archive_hardware: Dictionary = {}
var array_structure: MeshInstance3D
var well_body: MeshInstance3D
var cashier_body: MeshInstance3D
var rack_footings: Array[MeshInstance3D] = []
var rack_cells: Array[Vector3i] = []
var occupied_footings := PackedByteArray()
var rack_bounds := AABB()
var archives: Array[MeshInstance3D] = []
var vaults: Array[MeshInstance3D] = []
var visible_stock := 0
var status_lights: Array[MeshInstance3D] = []
var tower_heights := PackedFloat32Array()
var archive: Array[MeshInstance3D] = []
var inventory: Array[MeshInstance3D] = []
var slips: Array[MeshInstance3D] = []
var cargo: Array[MeshInstance3D] = []
var spark_pool: MultiMeshInstance3D
var pulses: Array[Dictionary] = []
var gate: MeshInstance3D
var clamp_head: MeshInstance3D
var scanner_light: MeshInstance3D
var contract: MeshInstance3D
var finish: CanvasLayer
var research_trace: Array[MeshInstance3D] = []
var research_progress: MeshInstance3D
var crane: MeshInstance3D
var last_event := -1
var active_slots := 0
var tip_scale := 0.0
var earn_heat := 0.0
var cash_heat := 0.0
var door_height := 0.0
var archive_reveal := 0.0
var previous_plate_count := 0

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
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(58,48)
	ground.mesh = plane
	floor_material = ShaderMaterial.new()
	floor_material.shader = Ground
	ground.material_override = floor_material
	ground.position.y = -1.70
	add_child(ground)
	_piece(Art.frame(),Vector3.ZERO)
	_piece(Art.rigging(),Vector3.ZERO)
	_piece(Art.scanner(),SCAN)
	well_body = _piece(Art.well(),WELL)
	cashier_body = _piece(Art.cashier(),CASH)
	_piece(Art.terminal(),GATE)
	var terminals := Art.terminal()
	for i in 3:
		var t := _piece(terminals, Vector3(-4.4+i*1.2,-0.56,3.2))
		t.rotation.y = -0.12
	_build_storage()
	array_structure = _piece(ArrayStructure.build(4,3.0),Vector3.ZERO)
	array_structure.visible = false
	var slip := Art.slip()
	for i in 22:
		slips.append(_piece(slip,Vector3.ZERO))
	for i in 8:
		cargo.append(_piece(slip,Vector3.ZERO))
	gate = _block(Vector3(0.95,0.14,0.15),Color("#e6a36f"),GATE+Vector3(0.65,0.20,0))
	clamp_head = _block(Vector3(0.77,0.21,0.68),Color("#c5a0d0"),WELL+Vector3(0,-0.65,0.04))
	scanner_light = _block(Vector3(0.07,0.08,1.29),Color("#d1ffd8"),SCAN+Vector3(0,0.77,0))
	contract = _block(Vector3(0.52,0.12,0.42),Color("#f3ce78"),CASH+Vector3(0.59,0.52,0.34))
	contract.visible = false
	_build_marks()
	research_progress = _block(Vector3(2.15,0.065,0.065),Art.LILAC,WELL+Vector3(-1.20,-1.185,0.84))
	crane = _block(Vector3(0.18,1.24,0.18),Art.JADE,Vector3(-3.08,4.15,-1.05))
	for i in 10:
		research_trace.append(_block(Vector3(0.13,0.095,0.10),Art.LILAC,Vector3.ZERO))
	add_child(crowd)
	crowd.build(matte)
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
			rack_footings.append(_piece(footing,_slot_position(Vector3i(col,0,row))-Vector3(0,0.24,0)))
	var rack := Art.rack()
	tower_heights.resize(TOWER_SLOTS)
	for i in TOWER_SLOTS:
		towers.append(_piece(rack,_rack_position(i)))
		towers[i].visible = false
		status_lights.append(_block(Vector3(0.93,0.10,0.08),Art.JADE,Vector3.ZERO))
	var plate := Art.plate()
	var spindle := Art.archive_spindle()
	for i in ARCHIVE_COLUMNS:
		archives.append(_piece(spindle,_archive_origin(i)))
		for j in PLATES_PER_COLUMN:
			archive.append(_piece(plate,_archive_origin(i)-Vector3(0,0.19+j*0.26,0)))
	var housing := Art.vault()
	var money := Art.bond()
	for i in VAULT_BAYS:
		var origin := _vault_origin(i)
		vaults.append(_piece(housing,origin))
		for j in BONDS_PER_BAY:
			var stack := j / 2
			inventory.append(_piece(money,origin+Vector3(-0.33+(j%2)*0.65,0.13+stack*0.2,0.21)))

func _vault_origin(index: int) -> Vector3:
	return VAULT+Vector3((index/2)*1.86,0.04*(index%2),(index%2)*1.65)

func _archive_origin(index: int) -> Vector3:
	var offsets := [0.0,1.76,-1.76]
	return INTELLIGENCE+Vector3(offsets[index],-0.02*(index%2),0.30*(index%2))

func _rack_priority(cell: Vector3i) -> float:
	var across := [1.0,0.0,1.6,3.1]
	return across[cell.x] + cell.z*2.25 + cell.y*3.02 + (cell.x+cell.z*4+cell.y*16)*0.0001

func _slot_position(cell: Vector3i) -> Vector3:
	return Vector3(-4.25+cell.x*2.36,0.37+cell.y*RACK_PITCH_Y,-1.91-cell.z*2.22)

func _block(extent: Vector3, color: Color, at: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = extent
	var out := _piece(box,at)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	out.material_override = material
	return out

func _build_marks() -> void:
	var vox := Art.Vox.new()
	for i in 72:
		var angle := i*TAU/72
		var x := 5.17*cos(angle)
		var z := 3.27*sin(angle)+0.44
		vox.fill(x,-1.68,z,0.25,0.125,0.125,Color("#56636c"))
	for i in 5:
		vox.fill(-5.75+i*0.27,-1.65,1.325,0.125,0.125,0.675,Color("#b07b58"))
	_piece(vox.mesh(),Vector3.ZERO)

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
	for tower in towers: tower.mesh = parts.rack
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
	if not archive_hardware.has(generation):
		var plates: Array[ArrayMesh] = []
		for slot in PLATES_PER_COLUMN:
			plates.append(Models.archive_plate(generation, slot))
		archive_hardware[generation] = {"frame": Models.archive(generation, false), "plates": plates}
	var parts: Dictionary = archive_hardware[generation]
	for spindle in archives:
		spindle.mesh = parts.frame
		spindle.material_override = null
	for index in archive.size():
		var slot := index % PLATES_PER_COLUMN
		archive[index].mesh = parts.plates[slot]
		archive[index].material_override = null
		archive[index].position = _archive_origin(index / PLATES_PER_COLUMN) + Models.archive_offset(generation, slot)

func apply(next: Dictionary) -> void:
	var first := state.is_empty()
	var old := state
	state = next
	var level := int(next.get("level",2))
	var changing_level := level != hardware_level
	_equip_generation(clampi(level,0,6))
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
	var paid_spread := Crowd.spread(level,humans+a1+a2)
	var vault_end := _vault_origin(maxi(0,ceili(float(visible_stock)/BONDS_PER_BAY)-1))
	crowd.target_radius = Vector2(maxf(8.95,maxf(vault_end.x+2.05,-rack_bounds.position.x+2.5))+paid_spread*0.9,
		maxf(6.05,-rack_bounds.position.z+1.15)+paid_spread*0.65)
	if first:
		time = 0.0
		pulses.clear()
		last_event = int(next.get("visual_event",-1))
		tower_heights.fill(0.0)
		door_height = float(next.paused)
		archive_reveal = 0
	elif desired > active_slots:
		for i in range(active_slots,desired):
			tower_heights[i] = 1.30+0.14*float(mini(i-active_slots,9))
		_burst(_rack_position(desired-1)+Vector3(0,1.0,0.7),Art.ICE,46,1.35)
	if not first and changing_level:
		_burst(_archive_origin(0)-Vector3(0,0.85,0),Art.LILAC,64,1.1)
		_burst(vault_end+Vector3(0,0.55,0),Art.GOLD,64,1.1)
	if not first and int(next.humans) > int(old.humans):
		_burst(GATE+Vector3(0.15,0.3,0),Art.GOLD,39,0.80)
	if not first and float(next.iq) > float(old.iq):
		previous_plate_count = _plate_count(old)
		archive_reveal = 1.0
		_burst(_archive_origin((_plate_count(next)-1)/PLATES_PER_COLUMN)-Vector3(0,0.92,0),Art.LILAC,92,1.7)
	if not first and old.paused != next.paused:
		_burst(GATE,Color("#dc886e") if next.paused else Art.ICE,22,0.8)
	if not first and visible_stock>old_stock and visible_stock%BONDS_PER_BAY==1:
		_burst(vault_end+Vector3(0,0.78,0),Art.GOLD,18,0.74)
	var event := int(next.get("visual_event",-1))
	if not first and event != last_event:
		_perform(str(next.get("pulse_kind","")),str(next.get("visual_item","")))
		last_event = event
	active_slots = desired
	tip_scale = clampf(_bay_units(float(next.capacity))-active_slots+1,0.15,1.0)
	crowd.update_count(level,humans,a1,a2,int(next.pending),bool(next.paused),first or changing_level,float(next.get("fee",0)))

func _rebuild_footprint(active: int) -> void:
	occupied_footings.fill(0)
	rack_bounds = AABB(Vector3(-4.25,0,-2.75),Vector3(4.0,1.0,2.0))
	for i in active:
		var cell := rack_cells[i]
		occupied_footings[cell.z*RACK_COLUMNS+cell.x] = 1
		var at := _rack_position(i)
		rack_bounds = rack_bounds.expand(at-Vector3(1.3,0,0.95))
		rack_bounds = rack_bounds.expand(at+Vector3(1.15,1.65,0.95))

func _plate_count(view: Dictionary) -> int:
	var grown := float(view.iq) / maxf(1,float(view.base_iq)) - 1
	return clampi(3+ceili(grown*16.0),3,archive.size())

static func _bay_units(value: float) -> float:
	return 1.0+13.0*log(1.0+maxf(0,value)/210_000.0)

static func _bay_count(value: float) -> int:
	if value <= 0: return 0
	return mini(TOWER_SLOTS,ceili(_bay_units(value)))

static func _stock_count(cash: float) -> int:
	if cash <= 0: return 0
	return mini(VAULT_BAYS*BONDS_PER_BAY,ceili(9.0*log(1.0+cash/145_000.0)))

func _perform(kind: String, item: String) -> void:
	if state.spending:
		cash_heat = 1.0
	match kind:
		"rack":
			_burst(_rack_position(_bay_count(state.capacity)-1)+Vector3(0,0.7,0.8),Art.ICE,32,1.0)
		"research":
			_burst(WELL+Vector3(0,-0.7,0.45),Art.LILAC,32,0.90)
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
	state = {}
	pulses.clear()
	cash_heat = 0.0
	earn_heat = 0.0

func drag(delta: Vector2) -> void:
	target_orbit.x = fposmod(target_orbit.x-delta.x*0.38+180.0,360.0)-180.0
	target_orbit.y = clampf(target_orbit.y+delta.y*0.34,12.0,70.0)

func zoom(direction: float) -> void:
	target_zoom = clampf(target_zoom*pow(0.86,direction),0.57,1.65)

func home() -> void:
	target_orbit = CAMERA_HOME
	target_zoom = 1.0

func anchor(kind: String) -> Vector2:
	var target := CASH+Vector3(0,1.25,0)
	match kind:
		"rack": target = _rack_position(maxi(0,active_slots-1))+Vector3(0,1.2,0)
		"research": target = WELL+Vector3(0,-0.2,0)
		"market": target = GATE+Vector3(0,0.7,0)
	return camera.unproject_position(target)/Vector2(render_size)*CAMERA_REFERENCE

func advance(dt: float) -> void:
	if state.is_empty(): return
	time += dt
	_update_camera(1.0-exp(-dt*4.6))
	floor_material.set_shader_parameter("footprint",crowd.footprint()+Vector2(0.6,0.25))
	door_height = move_toward(door_height,float(state.paused),dt*2.0)
	gate.position.y = GATE.y+0.20+door_height*0.59
	cash_heat = move_toward(cash_heat,0.,dt*0.85)
	archive_reveal = move_toward(archive_reveal,0.0,dt*1.15)
	earn_heat = lerpf(earn_heat,clampf(log(1+float(state.revenue))/14.0,0.0,1.8),minf(1,dt*3))
	crowd.animate(time,dt)
	_equipment(dt)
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
	var envelope := crowd.footprint().max(crowd.target_radius + Vector2(2.0,1.35))
	# Fit the equipment on both axes and the actual elliptical lanes. Empty corners stay free.
	var width := horizontal * 0.88
	var height := vertical * 0.84
	var required := 17.5
	for sample in 24:
		var phase := TAU*sample/24.0
		var outer := Vector3(cos(phase)*envelope.x,-1.2,sin(phase)*envelope.y)
		required = _distance_for(outer-desired_focus,direction,right,up,width,height,required)
	var fitting_boxes := [rack_bounds, AABB(Vector3(-5.9,-2.15,-2.4),Vector3(12.8,5.0,7.4))]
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

func _equipment(dt: float) -> void:
	for i in rack_footings.size():
		rack_footings[i].visible = occupied_footings[i]!=0
	var capacity := maxf(1,float(state.capacity))
	var service := float(state.used) / capacity
	var locked := float(state.locked) / capacity
	for i in towers.size():
		var machine := towers[i]
		machine.visible = i < active_slots
		var lamp := status_lights[i]
		lamp.visible = machine.visible
		if not machine.visible: continue
		var was_lifting := tower_heights[i] > 0
		tower_heights[i] = move_toward(tower_heights[i],0,dt*(4.2+tower_heights[i]*1.2))
		machine.position = _rack_position(i) + Vector3(0,tower_heights[i],0)
		machine.scale.y = lerpf(0.86,1.0,tip_scale) if i == active_slots-1 else 1.0
		if was_lifting and tower_heights[i] == 0:
			_burst(machine.position+Vector3(0,0.24,0.65),Art.ICE,38,0.55)
		lamp.position = machine.position + Vector3(0.20,0.25,0.83)
		var portion := (i+0.5) / float(active_slots)
		lamp.material_override.albedo_color = Art.ICE if portion<=service else (Art.LILAC if portion<=service+locked else Art.EDGE.darkened(0.30))
	var tip := maxi(0,active_slots-1)
	var lifting := active_slots>0 and tower_heights[tip] > 0.025
	crane.visible = lifting
	if lifting:
		crane.position = towers[tip].position+Vector3(0,1.57+crane.mesh.size.y*0.5,0)
	var progress := 0.0
	if state.running:
		progress = clampf((state.time-state.job.started)/(state.job.ends-state.job.started),0,1)
	research_progress.visible = state.running
	research_progress.scale.x = maxf(0.015,progress)
	research_progress.position.x = WELL.x-1.20+progress*1.075
	for index in research_trace.size():
		var bead := research_trace[index]
		bead.visible = state.running
		if bead.visible:
			var progress_along := fposmod(time*0.74+index*0.10,1.0)
			var origin := SCAN+Vector3(-0.6,0.6,0.65)
			var end := WELL+Vector3(0.15,-0.79,0.11)
			bead.position = origin.lerp(end,progress_along)
	var plate_count := _plate_count(state)
	for i in archives.size(): archives[i].visible = i*PLATES_PER_COLUMN<plate_count
	for i in archive.size():
		archive[i].visible = i < plate_count
		if not archive[i].visible: continue
		var settling := archive_reveal * archive_reveal if i >= previous_plate_count else 0.0
		archive[i].scale = Vector3.ONE * (1.0 - 0.85 * settling)
	clamp_head.position.y = lerpf(clamp_head.position.y,WELL.y-0.55-0.22*float(state.running),minf(1,dt*7))
	clamp_head.scale.x = 1+0.30*progress
	clamp_head.visible = state.running
	scanner_light.position.x = SCAN.x+1.27*sin(time*2.3)
	scanner_light.visible = state.humans > 0 or state.running
	contract.visible = _bought("strike") or _bought("permit")
	for i in vaults.size():
		vaults[i].visible = i==0 or i*BONDS_PER_BAY<visible_stock
	for i in inventory.size(): inventory[i].visible = i<visible_stock
	for i in cargo.size():
		var offset := fposmod(time*(0.62 if state.product_learned else 0.41)+i/4.0,1)
		cargo[i].position = SCAN+Vector3(-1.6+offset*3.2,0.73,0.45 if i%2 else -0.28)
		cargo[i].visible = state.humans > 0 or state.running

func _tickets() -> void:
	var visible_count := 3+roundi(earn_heat*10)
	for i in slips.size():
		var slip := slips[i]
		slip.visible = (i<visible_count and state.revenue>0) or (i>=18 and cash_heat>0)
		if not slip.visible: continue
		var f := fposmod(time*(0.43+earn_heat*0.12)+i*0.21,1.0)
		if i >= 18:
			f = clampf(1-cash_heat+(i-18)*0.05,0,1)
			slip.position = VAULT.lerp(SCAN,f)+Vector3(0,0.8+sin(f*PI)*1.1,0)
		elif i%3==0:
			slip.position = CASH.lerp(_vault_origin(maxi(0,ceili(float(visible_stock)/BONDS_PER_BAY)-1)),f)+Vector3(0,0.55+sin(f*PI)*0.45,0)
		else:
			var source := Vector3(4.3*cos(i*2.189),-1.12,3.1*sin(i*2.189)+0.8)
			slip.position = source.lerp(CASH,f)+Vector3(0,sin(f*PI)*0.67,0)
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
