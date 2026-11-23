extends MultiMeshInstance3D
## Density sampling keeps the number of 3D figures independent of the economic count.
## Nearby figures yield with a spatial grid, so the stream can swell without rigid bodies.
const MAX_PAID := 900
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
var offsets := PackedVector2Array()
var centers := PackedVector2Array()
var grid: Dictionary = {}

func build(shape: Mesh, material: Material) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape
	multimesh.instance_count = MAX_PAID + MAX_WAITING
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-9,-3,-8),Vector3(18,5,16))
	material_override = material
	offsets.resize(multimesh.instance_count)
	centers.resize(multimesh.instance_count)

func update_count(actual_paid: int, actual_waiting: int, paused: bool, immediate: bool) -> void:
	var next_paid := density(actual_paid, MAX_PAID, 0.35)
	if next_paid > paid and not immediate:
		joining_from = paid
		admission_start = last_time
	paid = next_paid
	waiting = density(actual_waiting, MAX_WAITING, 0.42)
	stopped = paused
	if immediate:
		displayed_paid = paid
		displayed_waiting = waiting
		offsets.fill(Vector2.ZERO)
		joining_from = MAX_PAID
		last_time = 0.0

static func density(count: int, limit: int, exponent: float) -> int:
	if count <= 0: return 0
	return mini(limit, ceili(limit * pow(count / 150_000.0, exponent)))

func animate(time: float, dt: float) -> void:
	last_time = time
	displayed_paid = move_toward(displayed_paid,paid,dt*260)
	displayed_waiting = move_toward(displayed_waiting,waiting,dt*175)
	var onscreen := roundi(displayed_paid)
	var held := roundi(displayed_waiting)
	multimesh.visible_instance_count = onscreen+held
	grid.clear()
	for index in onscreen+held:
		var motion := _subscriber(index,time) if index < onscreen else _queue(index-onscreen,time)
		var spot: Vector2 = motion[0] + offsets[index]
		if index < onscreen and index >= joining_from:
			var arrival := clampf((time-admission_start) / (1.15+fposmod(index*PHI,1)*0.55),0,1)
			if arrival < 1:
				var normalized := Vector2(spot.x,(spot.y-0.45)/0.65)
				var phase := lerp_angle(2.80,normalized.angle(),smoothstep(0,1,arrival))
				var radius := lerpf(5.03+(index%11)*0.13,normalized.length(),arrival)
				spot = Vector2(cos(phase)*radius,0.45+sin(phase)*radius*0.65)+offsets[index]
		centers[index] = spot
		var key := _cell(spot)
		if not grid.has(key): grid[key] = []
		grid[key].append(index)
		var scale := 0.49 + 0.16 * fposmod(index*PHI,1)
		var facing := Basis(Vector3.UP,motion[1]).scaled(Vector3.ONE*scale)
		var bob := absf(sin(time*8+index*0.77))*0.050 if index < onscreen else 0.009
		var pose := Transform3D(facing,Vector3(spot.x,FLOOR+bob,spot.y))
		multimesh.set_instance_transform(index,pose)
		var tint: Color = PALETTE[(index*7+index/19)%PALETTE.size()]
		if index >= onscreen: tint = STOPPED if stopped else WAITING
		multimesh.set_instance_color(index,tint)
	_resolve(onscreen+held,dt)

func _subscriber(i: int, time: float) -> Array:
	var lane := i%9
	var radius := 5.13 + lane*0.265
	var phase := (i / 9) * TAU * PHI + lane * 0.53 + time*(0.25+lane*0.012)
	var ripple := 0.30*sin(phase*3.0-time*0.7+lane*0.81) + 0.13*cos(phase*5.0+i)
	return [Vector2(cos(phase)*(radius+ripple),sin(phase)*(radius*0.65+ripple)+0.45), -phase]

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
