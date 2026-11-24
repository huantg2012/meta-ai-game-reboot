extends MultiMeshInstance3D
## Weighted sampling groups logical seats into a bounded set of visible units.
## Nearby figures yield with a spatial grid, so the stream can swell without rigid bodies.
const Units = preload("res://preview/argus/crowd_units.gd")
const MAX_PAID := 900
# L01–L07 use these first seven admission scales. The last three keep the same
# mapping usable for full-range stress previews.
const SEATS_PER_UNIT := [1, 4, 40, 1_000, 12_000, 140_000, 1_500_000, 4_000_000, 7_500_000, 12_000_000]
const MAX_DISTANT := 2600
const RingShader = preload("res://preview/argus/distant_crowd.gdshader")
const HumanShader = preload("res://preview/argus/near_crowd.gdshader")
const Salute = preload("res://preview/crowd_salute.gd")
const MAX_WAITING := 132
const NEAR_MIN_SCALE := 0.49
const NEAR_MAX_SCALE := 0.65
const CELL_SIZE := 0.55
const FLOOR := -1.65
const ADMISSION := Vector3(-3.85,FLOOR,1.35)
const PHI := 0.61803398875
const PALETTE := [Color("#62a99b"),Color("#c59669"),Color("#a286b8"),Color("#8aa2bb"),
	Color("#e6d6ad"),Color("#769a7a"),Color("#aa7f73"),Color("#65b6ba")]
const WAITING := Color("#d2a367")
const STOPPED := Color("#ce7961")

var paid := 0
var waiting := 0
var stopped := false
var displayed_paid := 0.0
var displayed_waiting := 0.0
var admission_start := 0.0
var joining_from := MAX_PAID
var last_time := 0.0
var travel_time := 0.0
var waiting_start := 0.0
var waiting_from := MAX_WAITING
var distant: Array[MultiMeshInstance3D] = []
var distant_materials: Array[ShaderMaterial] = []
var live_sample: Dictionary = {}
var current_level := -1
var current_grade := -1
var human_meshes: Dictionary = {}
var distant_count := 0
var radius := Vector2(8.8,6.2)
var target_radius := Vector2(8.8,6.2)
var outer_width := Vector2(3.8,2.9)
var target_outer_width := Vector2(3.8,2.9)
var outer_bands := 1
var airborne := 0
var offsets := PackedVector2Array()
var centers := PackedVector2Array()
var grid: Dictionary = {}

func build(material: Material) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = Units.human(2)
	multimesh.instance_count = MAX_PAID + MAX_WAITING
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-60,-4,-60),Vector3(120,16,120))
	var human_material := ShaderMaterial.new()
	human_material.shader = HumanShader
	material_override = human_material
	for i in multimesh.instance_count:
		multimesh.set_instance_custom_data(i,Color(fposmod((i+1)*0.754877666,1.0),fposmod(i*PHI,1.0),0,0))
	offsets.resize(multimesh.instance_count)
	centers.resize(multimesh.instance_count)
	for kind in 3:
		var band := MultiMeshInstance3D.new()
		var pool := MultiMesh.new()
		pool.transform_format = MultiMesh.TRANSFORM_3D
		pool.use_custom_data = true
		pool.use_colors = true
		pool.mesh = Units.distant_human() if kind == 0 else Units.agent(kind)
		pool.instance_count = MAX_DISTANT
		pool.visible_instance_count = 0
		pool.custom_aabb = multimesh.custom_aabb
		for i in MAX_DISTANT:
			var seed := i + kind*3841
			pool.set_instance_transform(i,Transform3D.IDENTITY)
			pool.set_instance_color(i,Color.WHITE)
			pool.set_instance_custom_data(i,Color(fposmod(seed*PHI,1.0),fposmod(seed*0.7548777,1.0),
				fposmod(seed*0.4384472,1.0),fposmod(seed*0.311313,1.0)))
		band.multimesh = pool
		var shader := ShaderMaterial.new()
		shader.shader = RingShader
		shader.set_shader_parameter("unit_kind",kind)
		band.material_override = shader
		add_child(band)
		distant.append(band)
		distant_materials.append(shader)


static func sample(level: int, humans: int, a1: int, a2: int, pending: int) -> Dictionary:
	var base: int = SEATS_PER_UNIT[clampi(level,0,SEATS_PER_UNIT.size()-1)]
	var near := mini(MAX_PAID,ceili(float(humans)/base))
	var demand := PackedInt64Array([
		ceili(float(maxi(0,humans-near*base))/base),
		ceili(float(a1)/base),
		ceili(float(a2)/base),
	])
	var far := demand.duplicate()
	var wanted := demand[0]+demand[1]+demand[2]
	if wanted > MAX_DISTANT:
		var groups := int(demand[0]>0)+int(demand[1]>0)+int(demand[2]>0)
		var distributed := 0
		var prefix := 0
		for i in demand.size():
			if demand[i] <= 0: continue
			prefix += demand[i]-1
			var assigned := floori(float(prefix)*(MAX_DISTANT-groups)/(wanted-groups))
			far[i] = 1 + assigned-distributed
			distributed = assigned
	return {"base":base,"near":near,"far":far,"waiting":mini(MAX_WAITING,ceili(float(pending)/base)),
		"paid":near+far[0]+far[1]+far[2]}


static func spread(level: int, paid_seats: int) -> float:
	var base: int = SEATS_PER_UNIT[clampi(level,0,SEATS_PER_UNIT.size()-1)]
	return clampf(log(1.0+float(paid_seats)/(base*300.0))*0.57,0,4.0)


func footprint() -> Vector2:
	var envelope := radius.max(target_radius) + Vector2(2.14,1.47)
	if distant_count>0: envelope += outer_width.max(target_outer_width) + Vector2(0.25,0.25)
	return envelope


func update_count(level: int, actual_paid: int, a1: int, a2: int, actual_waiting: int, paused: bool, immediate: bool, fee := 0.0) -> void:
	var next := sample(level,actual_paid,a1,a2,actual_waiting)
	var load := float(actual_paid+a1+a2)/float(next.base*(MAX_PAID+MAX_DISTANT))
	var widening := minf(4.0,log(1.0+load)*1.5) if level >= 3 else 0.0
	target_outer_width = Vector2(3.8,2.9) + Vector2(1.65,1.12)*widening
	outer_bands = 1 if level <= 2 else (3 if load >= 2.0 else 2)
	var grade := 2 if fee >= 24.0 else (1 if fee >= 8.0 else 0)
	if level != current_level or grade != current_grade:
		var key := Vector2i(level,grade)
		if not human_meshes.has(key):
			human_meshes[key] = Units.human(level,grade)
		multimesh.mesh = human_meshes[key]
		current_level = level
		current_grade = grade
	if next.near > paid and not immediate:
		joining_from = paid
		admission_start = last_time
	paid = next.near
	if next.waiting > waiting and not immediate:
		waiting_from = waiting
		waiting_start = last_time
	waiting = next.waiting
	distant_count = 0
	for kind in distant.size():
		var next_count: int = next.far[kind]
		var last_count: int = live_sample.far[kind] if not live_sample.is_empty() else 0
		var shader := distant_materials[kind]
		if immediate:
			shader.set_shader_parameter("falling_from",MAX_DISTANT)
		elif next_count > last_count:
			shader.set_shader_parameter("falling_from",last_count)
			shader.set_shader_parameter("falling_since",last_time)
		distant_count += next_count
	live_sample = next
	stopped = paused
	if immediate:
		displayed_paid = paid
		displayed_waiting = waiting
		offsets.fill(Vector2.ZERO)
		joining_from = MAX_PAID
		waiting_from = MAX_WAITING
		last_time = 0.0
		travel_time = 0.0
		radius = target_radius
		outer_width = target_outer_width


func animate(time: float, dt: float, salute_age: float, variation: float, target: Vector2) -> void:
	last_time = time
	var slow := smoothstep(0.0,0.42,salute_age)*(1.0-smoothstep(1.08,1.68,salute_age))
	travel_time += dt*(1.0-0.88*slow)
	radius = radius.lerp(target_radius,1.0-exp(-dt*2.7))
	outer_width = outer_width.lerp(target_outer_width,1.0-exp(-dt*2.7))
	if live_sample.is_empty(): return
	_update_salute(material_override, salute_age, variation, target)
	for kind in distant.size():
		distant[kind].multimesh.visible_instance_count = live_sample.far[kind]
		distant_materials[kind].set_shader_parameter("phase_time",time)
		distant_materials[kind].set_shader_parameter("travel_time",travel_time)
		distant_materials[kind].set_shader_parameter("inner_radius",radius+Vector2(2.06,1.36))
		distant_materials[kind].set_shader_parameter("ring_width",outer_width)
		distant_materials[kind].set_shader_parameter("bands",outer_bands)
		_update_salute(distant_materials[kind], salute_age, variation, target)
	airborne = 0
	displayed_paid = move_toward(displayed_paid,paid,dt*260)
	displayed_waiting = move_toward(displayed_waiting,waiting,dt*175)
	var onscreen := roundi(displayed_paid)
	var held := roundi(displayed_waiting)
	multimesh.visible_instance_count = onscreen+held
	grid.clear()
	for index in onscreen+held:
		var motion := _subscriber(index,travel_time) if index < onscreen else _queue(index-onscreen,travel_time)
		var spot: Vector2 = motion[0] + offsets[index]
		var height := 0.0
		var subscribed := index < onscreen
		var rank := index if subscribed else index-onscreen
		var first := joining_from if subscribed else waiting_from
		var began := admission_start if subscribed else waiting_start
		if rank >= first:
			var seed := fposmod(rank*PHI,1.0)
			var flight := 0.72 + seed*0.58
			var progress := clampf((time-began-seed*0.30) / flight,0,1)
			if progress < 1:
				height = (4.5+seed*2.25)*(1.0-progress*progress)
				spot += Vector2(-2.1*seed,1.3*seed)*(1.0-progress)
				airborne += 1
			elif time-began < flight+seed*0.30+0.20:
				var bounce := (time-began-flight-seed*0.30)/0.20
				height = sin(clampf(bounce,0,1)*PI)*0.19
		centers[index] = spot
		var key := _cell(spot)
		if not grid.has(key): grid[key] = []
		grid[key].append(index)
		var scale := lerpf(NEAR_MIN_SCALE,NEAR_MAX_SCALE,fposmod(index*PHI,1))
		var facing := Basis(Vector3.UP,motion[1]).scaled(Vector3.ONE*scale)
		var bob := absf(sin(travel_time*8+index*0.77))*0.050 if index < onscreen else 0.009
		var pose := Transform3D(facing,Vector3(spot.x,FLOOR+bob+height,spot.y))
		multimesh.set_instance_transform(index,pose)
		var tint: Color = PALETTE[(index*7+index/19)%PALETTE.size()]
		if index >= onscreen: tint = STOPPED if stopped else WAITING
		multimesh.set_instance_color(index,tint)
	_resolve(onscreen+held,dt)

func _update_salute(material: ShaderMaterial, age: float, variation: float, target: Vector2) -> void:
	material.set_shader_parameter("salute_age",age)
	if age >= 0.0:
		material.set_shader_parameter("salute_variation",variation)
		material.set_shader_parameter("salute_target",target)

func payer_count() -> int:
	var count := near_payer_count()
	for band in distant:
		count += band.multimesh.visible_instance_count
	return count

func near_payer_count() -> int:
	return mini(paid,roundi(displayed_paid))

func payer(ordinal: int) -> Dictionary:
	var near := near_payer_count()
	if ordinal < near:
		var pose := multimesh.get_instance_transform(ordinal)
		var seeds := multimesh.get_instance_custom_data(ordinal)
		var material := material_override as ShaderMaterial
		var head := Salute.head_offset(1.0,seeds.r,seeds.g,material)
		return {"id":ordinal,"head":pose*Vector3(0,head,0)}
	ordinal -= near
	for kind in distant.size():
		var count := distant[kind].multimesh.visible_instance_count
		if ordinal < count:
			return {"id":MAX_PAID+kind*MAX_DISTANT+ordinal,"head":_distant_head(kind,ordinal)}
		ordinal -= count
	return {}

# Resolve a handful of sampled GPU instances at payout time. Match the
# distant crowd shader's orbit, rain and head scale without a GPU readback.
func _distant_head(kind: int, index: int) -> Vector3:
	var data := distant[kind].multimesh.get_instance_custom_data(index)
	var lane := data.g
	if kind == 1: lane = lerpf(0.22,0.77,lane)
	if kind == 2: lane = lerpf(0.52,0.98,lane)
	var radial := lane
	if outer_bands > 1:
		var packed_lane := lane*outer_bands
		radial = (floorf(packed_lane)+lerpf(0.10,0.68,fposmod(packed_lane,1.0)))/outer_bands
	var direction := 1.0 if lane < 0.54 else -1.0
	var angle := TAU*data.r + travel_time*(0.12+data.b*0.105)*direction
	var ripple := 0.44*sin(5.0*angle+lane*10.0)+0.18*sin(11.0*angle)
	var center := Vector2.from_angle(angle)*(radius+Vector2(2.06,1.36)+outer_width*radial+Vector2.ONE*ripple)
	var material := distant_materials[kind]
	var rain := 0.0
	if index >= int(material.get_shader_parameter("falling_from")):
		var since := float(material.get_shader_parameter("falling_since"))
		var fall := clampf((last_time-since-lane*0.42)/(0.92+data.b*0.61),0.0,1.0)
		rain = (1.7+data.b*2.85)*(1.0-fall*fall)
	var head := Salute.head_offset(0.625 if kind == 1 else 0.875,data.r,data.b,material)
	var stride := maxf(0.0,sin(travel_time*6.3+data.b*TAU))
	return Vector3(center.x-rain*(data.b-0.3)*0.3,FLOOR+0.05*stride+rain+head*lerpf(0.33,0.59,data.a),center.y)

func _subscriber(i: int, time: float) -> Array:
	var lane := i%9
	var lane_width := lane*0.225
	var phase := (i / 9) * TAU * PHI + lane * 0.53 + time*(0.25+lane*0.012)
	var ripple := 0.30*sin(phase*3.0-time*0.7+lane*0.81) + 0.13*cos(phase*5.0+i)
	return [Vector2(cos(phase)*(radius.x+lane_width+ripple),sin(phase)*(radius.y+lane_width*0.69+ripple)), -phase]

func _queue(i: int, time: float) -> Array:
	var col := i%5
	var row := i/5
	var x := ADMISSION.x+(col-2)*0.29-sin(float(row)*0.095)*0.65
	var z := ADMISSION.z+0.57+row*0.156+0.025*sin(time*1.9+i)
	return [Vector2(x,z),PI]

func _cell(pos: Vector2) -> Vector2i:
	return Vector2i((pos / CELL_SIZE).floor())

func _resolve(count: int, dt: float) -> void:
	for index in count:
		var at := centers[index]
		var grid_at := _cell(at)
		var force := Vector2.ZERO
		var checked := 0
		for y in range(-1,2):
			for x in range(-1,2):
				var neighbors: Array = grid.get(grid_at+Vector2i(x,y),[])
				for other: int in neighbors:
					if other == index: continue
					var delta := at-centers[other]
					var distance := delta.length_squared()
					if distance > 0.0001 and distance < 0.069:
						force += delta.normalized() * (0.27-sqrt(distance))
					checked += 1
					if checked >= 18: break
				if checked >= 18: break
			if checked >= 18: break
		offsets[index] = (offsets[index]*maxf(0,1-dt*2.6)+force*dt*5.5).limit_length(0.21)
