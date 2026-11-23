extends Node3D
## Presentation-only scene. All economic data comes from the ordinary studio snapshot.
const Art = preload("res://preview/argus/assets.gd")
const Crowd = preload("res://preview/argus/crowd.gd")
const Ground = preload("res://preview/argus/ground.gdshader")
const Finish = preload("res://preview/argus/pixel_finish.gdshader")
const CAMERA_HOME := Vector2(32,30)
const CAMERA_DISTANCE := 20.9
const TARGET := Vector3(0,0.40,0)
const TOWER_SLOTS := 12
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
var distance := CAMERA_DISTANCE
var target_distance := CAMERA_DISTANCE
var time := 0.0
var state: Dictionary = {}
var towers: Array[MeshInstance3D] = []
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
	camera.fov = 34.0
	camera.near = 0.2
	camera.far = 80.0
	camera.current = true
	_update_camera(1.0)
	_build()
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
	plane.size = Vector2(23,18)
	ground.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = Ground
	ground.material_override = material
	ground.position.y = -1.70
	add_child(ground)
	_piece(Art.frame(),Vector3.ZERO)
	_piece(Art.rigging(),Vector3.ZERO)
	_piece(Art.scanner(),SCAN)
	_piece(Art.well(),WELL)
	_piece(Art.cashier(),CASH)
	_piece(Art.vault(),VAULT)
	_piece(Art.terminal(),GATE)
	var terminals := Art.terminal()
	for i in 3:
		var t := _piece(terminals, Vector3(-4.4+i*1.2,-0.56,3.2))
		t.rotation.y = -0.12
	var rack := Art.rack()
	tower_heights.resize(TOWER_SLOTS)
	for i in TOWER_SLOTS:
		towers.append(_piece(rack,_rack_position(i)))
		towers[i].visible = false
		status_lights.append(_block(Vector3(0.93,0.10,0.08),Art.JADE,Vector3.ZERO))
	var plate := Art.plate()
	for i in 8:
		archive.append(_piece(plate,WELL+Vector3(1.72,-0.25-i*0.20,-0.06)))
	var money := Art.bond()
	for i in 15:
		inventory.append(_piece(money,VAULT+Vector3(-0.5+(i%3)*0.49,0.16+(i/6)*0.5+((i/3)%2)*0.13,0.31-(i%2)*0.35)))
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
	crowd.build(Art.citizen(),matte)
	spark_pool = _build_sparks()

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
	var viewport_plate := ColorRect.new()
	viewport_plate.size = Vector2(400,230)
	viewport_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var finishing_material := ShaderMaterial.new()
	finishing_material.shader = Finish
	viewport_plate.material = finishing_material
	finish.add_child(viewport_plate)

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
	particles.multimesh.custom_aabb = AABB(Vector3(-12,-8,-12),Vector3(24,24,24))
	particles.material_override = matte
	add_child(particles)
	return particles

func _rack_position(index: int) -> Vector3:
	return Vector3(-3.05+(index%3)*2.06,0.37+(index/3)*1.63,-0.95-(index%2)*0.16)

func apply(next: Dictionary) -> void:
	var first := state.is_empty()
	var old := state
	state = next
	var desired := _bay_count(float(next.capacity))
	if first:
		time = 0.0
		pulses.clear()
		last_event = int(next.get("visual_event",-1))
		tower_heights.fill(0.0)
		door_height = float(next.paused)
		archive_reveal = 0
	elif desired > active_slots:
		for i in range(active_slots,desired):
			tower_heights[i] = 1.8+0.6*float(i-active_slots)
		_burst(_rack_position(desired-1)+Vector3(0,1.0,0.7),Art.ICE,46,1.35)
	if not first and int(next.humans) > int(old.humans):
		_burst(GATE+Vector3(0.15,0.3,0),Art.GOLD,39,0.80)
	if not first and float(next.iq) > float(old.iq):
		previous_plate_count = _plate_count(old)
		archive_reveal = 1.0
		_burst(WELL+Vector3(1.10,-0.7,0.29),Art.LILAC,78,1.7)
	if not first and old.paused != next.paused:
		_burst(GATE,Color("#dc886e") if next.paused else Art.ICE,22,0.8)
	var event := int(next.get("visual_event",-1))
	if not first and event != last_event:
		_perform(str(next.get("pulse_kind","")),str(next.get("visual_item","")))
		last_event = event
	active_slots = desired
	tip_scale = clampf(fposmod(log(maxf(1,float(next.capacity)))/log(10.0)*2.5,1.0),0.15,1.0)
	crowd.update_count(int(next.humans),int(next.pending),bool(next.paused),first)

func _plate_count(view: Dictionary) -> int:
	var grown := float(view.iq) / maxf(1,float(view.base_iq)) - 1
	return clampi(3+floori(grown*12.0),3,archive.size())

static func _bay_count(value: float) -> int:
	if value <= 0: return 0
	return clampi(ceili((log(maxf(1,value))/log(10.0)-2.7)*2.5),1,TOWER_SLOTS)

func _perform(kind: String, item: String) -> void:
	if state.spending:
		cash_heat = 1.0
	match kind:
		"rack":
			_burst(_rack_position(_bay_count(state.capacity)-1)+Vector3(0,0.7,0.8),Art.ICE,32,1.0)
		"research":
			_burst(WELL+Vector3(0,-0.7,0.45),_study_color(item),32,0.90)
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

func _study_color(key: String) -> Color:
	match key:
		"signal", "bridge": return Art.ICE
		"value", "mandate": return Art.GOLD
		"reason", "engine": return Art.VIOLET
		_: return Art.LILAC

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
	target_distance = clampf(target_distance-direction*1.6,15.5,32)

func home() -> void:
	target_orbit = CAMERA_HOME
	target_distance = CAMERA_DISTANCE

func anchor(kind: String) -> Vector2:
	var target := CASH+Vector3(0,1.25,0)
	match kind:
		"rack": target = _rack_position(maxi(0,active_slots-1))+Vector3(0,1.2,0)
		"research": target = WELL+Vector3(0,-0.2,0)
		"market": target = GATE+Vector3(0,0.7,0)
	return camera.unproject_position(target)

func advance(dt: float) -> void:
	if state.is_empty(): return
	time += dt
	_update_camera(1.0-exp(-dt*14.0))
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
	distance = lerpf(distance,target_distance,weight)
	var yaw := deg_to_rad(orbit.x)
	var tilt := deg_to_rad(orbit.y)
	var direction := Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt))
	var growth_clearance := maxf(0.0, float(active_slots-9)) * 0.65
	var side_clearance := 2.6 * pow(absf(sin(yaw)),4) * maxf(1,orbit.y/30.0)
	camera.position = TARGET + direction * (distance+growth_clearance+side_clearance)
	camera.look_at(TARGET)

func _equipment(dt: float) -> void:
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
	for i in archive.size():
		archive[i].visible = i < plate_count
		archive[i].position.x = WELL.x+1.74+(0.10*sin(time*2+i*0.58) if state.running else 0.0)
		var settling := archive_reveal * archive_reveal if i >= previous_plate_count else 0.0
		archive[i].position.y = WELL.y-0.25-i*0.20+settling*(0.7+i*0.08)
		archive[i].position.z = WELL.z-0.06+settling*0.43
	clamp_head.position.y = lerpf(clamp_head.position.y,WELL.y-0.78-0.22*float(state.running),minf(1,dt*7))
	clamp_head.scale.x = 1+0.30*progress
	scanner_light.position.x = SCAN.x+1.27*sin(time*2.3)
	scanner_light.visible = state.humans > 0 or state.running
	contract.visible = _bought("strike") or _bought("permit")
	var stock := clampi(ceili(log(1.0+float(state.cash))/log(10.0)*1.65),0,inventory.size())
	for i in inventory.size(): inventory[i].visible = i<stock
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
			slip.position = CASH.lerp(VAULT,f)+Vector3(0,0.55+sin(f*PI)*0.45,0)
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
