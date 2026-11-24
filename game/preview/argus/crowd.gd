extends MultiMeshInstance3D
## Density sampling keeps the number of 3D figures independent of the economic count.
## Nearby figures yield with a spatial grid, so the stream can swell without rigid bodies.
const MAX_PAID := 900
const MAX_DISTANT := 2600
const RingShader = preload("res://preview/argus/distant_crowd.gdshader")
const MAX_WAITING := 132
const CELL_SIZE := 0.55
const FLOOR := -1.65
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
var waiting_start := 0.0
var waiting_from := MAX_WAITING
var distant := MultiMeshInstance3D.new()
var distant_material := ShaderMaterial.new()
var distant_count := 0
var radius := Vector2(8.8,6.2)
var target_radius := Vector2(8.8,6.2)
var airborne := 0
var offsets := PackedVector2Array()
var centers := PackedVector2Array()
var grid: Dictionary = {}

func build(shape: Mesh, material: Material, distant_shape: Mesh) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape
	multimesh.instance_count = MAX_PAID + MAX_WAITING
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-30,-4,-30),Vector3(60,16,60))
	material_override = material
	offsets.resize(multimesh.instance_count)
	centers.resize(multimesh.instance_count)
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_custom_data = true
	pool.mesh = distant_shape
	pool.instance_count = MAX_DISTANT
	pool.visible_instance_count = 0
	pool.custom_aabb = multimesh.custom_aabb
	for i in MAX_DISTANT:
		pool.set_instance_transform(i,Transform3D.IDENTITY)
		pool.set_instance_custom_data(i,Color(fposmod(i*PHI,1.0), fposmod(i*0.7548777,1.0),
			fposmod(i*0.4384472,1.0),fposmod(i*0.311313,1.0)))
	distant.multimesh = pool
	distant_material.shader = RingShader
	distant.material_override = distant_material
	add_child(distant)

func footprint() -> Vector2:
	var envelope := radius + Vector2(2.0,1.35)
	if distant_count>0: envelope += Vector2(3.6,2.9)
	return envelope

func update_count(actual_paid: int, actual_waiting: int, paused: bool, immediate: bool) -> void:
	var next_paid := density(actual_paid, MAX_PAID, 0.35)
	if next_paid > paid and not immediate:
		joining_from = paid
		admission_start = last_time
	paid = next_paid
	var next_waiting := density(actual_waiting, MAX_WAITING, 0.42)
	if next_waiting > waiting and not immediate:
		waiting_from = waiting
		waiting_start = last_time
	waiting = next_waiting
	# Farther bands open when there is sustained density, with a lighter GPU-only silhouette.
	var next_distant := ceili(MAX_DISTANT*pow(clampf((actual_paid-22_000)/128_000.0,0,1),0.65))
	if immediate:
		distant_material.set_shader_parameter("falling_from",MAX_DISTANT)
	elif next_distant > distant_count:
		distant_material.set_shader_parameter("falling_from",distant_count)
		distant_material.set_shader_parameter("falling_since",last_time)
	distant_count = next_distant
	stopped = paused
	if immediate:
		displayed_paid = paid
		displayed_waiting = waiting
		offsets.fill(Vector2.ZERO)
		joining_from = MAX_PAID
		waiting_from = MAX_WAITING
		last_time = 0.0
		radius = target_radius

static func density(count: int, limit: int, exponent: float) -> int:
	if count <= 0: return 0
	return mini(limit, ceili(limit * pow(count / 150_000.0, exponent)))

func animate(time: float, dt: float) -> void:
	last_time = time
	radius = radius.lerp(target_radius,1.0-exp(-dt*2.7))
	distant.multimesh.visible_instance_count = distant_count
	distant_material.set_shader_parameter("phase_time",time)
	distant_material.set_shader_parameter("inner_radius",radius+Vector2(2.06,1.36))
	airborne = 0
	displayed_paid = move_toward(displayed_paid,paid,dt*260)
	displayed_waiting = move_toward(displayed_waiting,waiting,dt*175)
	var onscreen := roundi(displayed_paid)
	var held := roundi(displayed_waiting)
	multimesh.visible_instance_count = onscreen+held
	grid.clear()
	for index in onscreen+held:
		var motion := _subscriber(index,time) if index < onscreen else _queue(index-onscreen,time)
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
		var scale := 0.49 + 0.16 * fposmod(index*PHI,1)
		var facing := Basis(Vector3.UP,motion[1]).scaled(Vector3.ONE*scale)
		var bob := absf(sin(time*8+index*0.77))*0.050 if index < onscreen else 0.009
		var pose := Transform3D(facing,Vector3(spot.x,FLOOR+bob+height,spot.y))
		multimesh.set_instance_transform(index,pose)
		var tint: Color = PALETTE[(index*7+index/19)%PALETTE.size()]
		if index >= onscreen: tint = STOPPED if stopped else WAITING
		multimesh.set_instance_color(index,tint)
	_resolve(onscreen+held,dt)

func _subscriber(i: int, time: float) -> Array:
	var lane := i%9
	var lane_width := lane*0.225
	var phase := (i / 9) * TAU * PHI + lane * 0.53 + time*(0.25+lane*0.012)
	var ripple := 0.30*sin(phase*3.0-time*0.7+lane*0.81) + 0.13*cos(phase*5.0+i)
	return [Vector2(cos(phase)*(radius.x+lane_width+ripple),sin(phase)*(radius.y+lane_width*0.69+ripple)), -phase]

func _queue(i: int, time: float) -> Array:
	var col := i%5
	var row := i/5
	var x := -5.0+col*0.29 - sin(float(row)*0.18)*0.90
	var z := 0.1+row*0.156+0.025*sin(time*1.9+i)
	return [Vector2(x,z),1.8]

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
