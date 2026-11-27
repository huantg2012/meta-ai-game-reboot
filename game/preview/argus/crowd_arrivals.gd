extends Node3D
## Short-lived arrivals cover real population growth that the standing sample
## cannot show. Each type has a small independent pool, including the queue.
const Orbits = preload("res://preview/argus/crowd_orbits.gd")
const Units = preload("res://preview/argus/crowd_units.gd")
const ArrivalShader = preload("res://preview/argus/crowd_arrivals.gdshader")
const PER_KIND := 32
const PER_BATCH := 24
# Base height, height variation, base flight time, and flight time variation.
const FALL_PROFILE := Vector4(30.0,10.0,1.18,0.46)
const MAX_FLIGHT := FALL_PROFILE.z+FALL_PROFILE.w
const LAUNCH_DELAY := 0.28
const LIFETIME := 2.45
const PHI := 0.61803398875

class Pool extends MultiMeshInstance3D:
	# Records are in birth order: time, fixed lane offset, angle, variation.
	var paths := PackedVector4Array()
	var feet := PackedVector2Array()
	var pending := 0

var pools: Array[Pool] = []
var sequence := 0
var gate := Vector3.ZERO
var queue_size := 0
var last_time := 0.0
var last_travel := 0.0

func build(human: Mesh, entrance: Vector3, bounds: AABB) -> void:
	gate = entrance
	for kind in 4:
		var pool := Pool.new()
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.use_custom_data = true
		mesh.mesh = Units.agent(kind) if kind in [1,2] else human
		mesh.instance_count = PER_KIND
		mesh.visible_instance_count = 0
		mesh.custom_aabb = bounds
		var material := ShaderMaterial.new()
		material.shader = ArrivalShader
		material.set_shader_parameter("kind",kind)
		pool.material_override = material
		pool.multimesh = mesh
		add_child(pool)
		pools.append(pool)
	hide()

func set_human_mesh(human: Mesh) -> void:
	pools[0].multimesh.mesh = human
	pools[3].multimesh.mesh = human

func set_queue_state(size: int, paused: bool) -> void:
	queue_size = size
	pools[3].material_override.set_shader_parameter("paused",paused)

static func queue_spot(entrance: Vector3, rank: int, time: float) -> Vector2:
	var col := rank%5
	var row := rank/5
	return Vector2(entrance.x+(col-2)*0.29-sin(float(row)*0.095)*0.65,
		entrance.z+0.57+row*0.156+0.025*sin(time*1.9+rank))

static func flight_time(seed: float) -> float:
	return FALL_PROFILE.z+FALL_PROFILE.w*seed

static func height(seed: float, remaining: float) -> float:
	return (FALL_PROFILE.x+FALL_PROFILE.y*seed)*remaining

func active_count(kind: int) -> int:
	return pools[kind].paths.size()

func reset() -> void:
	for pool in pools:
		pool.paths.clear()
		pool.feet.clear()
		pool.pending = 0
		pool.multimesh.visible_instance_count = 0
	sequence = 0
	hide()

func record(current: PackedInt64Array, previous: PackedInt64Array, added_models: PackedInt32Array, base: int,
		time: float, travel: float, orbits: Orbits) -> void:
	if not visible:
		last_time = time
		last_travel = travel
	for kind in pools.size():
		var pool := pools[kind]
		if current[kind] == 0 and previous[kind] > 0:
			pool.paths.clear()
			pool.feet.clear()
			pool.pending = 0
			pool.multimesh.visible_instance_count = 0
		var increase := current[kind]-previous[kind]
		if increase <= 0: continue
		var wanted := mini(PER_BATCH,ceili(pow(float(increase)/base,0.65)))
		var missing := maxi(0,wanted-added_models[kind])
		if missing == 0: continue
		pool.pending = mini(PER_BATCH,pool.pending+missing)
		_emit(pool,time,orbits)
		show()
	# A purchase can arrive between render frames. Write the starting heights now.
	if visible: animate(time,travel,orbits)

func _emit(pool: Pool, time: float, orbits: Orbits) -> void:
	var count := mini(pool.pending,PER_KIND-pool.paths.size())
	if count == 0: return
	var front := 0.5*PI
	var view := get_viewport().get_camera_3d() if is_inside_tree() else null
	if view != null:
		var at := to_local(view.global_position)
		front = (Vector2(at.x,at.z)/Orbits.AXES).angle()
	for i in count:
		sequence += 1
		var seed := fposmod(sequence*0.754877666,1.0)
		var arc := lerpf(-1.62,1.62,fposmod(sequence*PHI,1.0))
		pool.paths.append(Vector4(time,orbits.peak_offset(seed),front+arc,seed))
		pool.feet.append(Vector2.INF)
	pool.pending -= count

func animate(time: float, travel: float, orbits: Orbits) -> void:
	if not visible: return
	var elapsed_real := maxf(0.0,time-last_time)
	var elapsed_travel := maxf(0.0,travel-last_travel)
	last_time = time
	last_travel = travel
	var remaining := 0
	for kind in pools.size():
		var pool := pools[kind]
		var expired := 0
		while expired < pool.paths.size() and time-pool.paths[expired].x >= LIFETIME:
			expired += 1
		if expired > 0:
			pool.paths = pool.paths.slice(expired)
			pool.feet = pool.feet.slice(expired)
			_emit(pool,time,orbits)
		for i in pool.paths.size():
			var path := pool.paths[i]
			var seed := path.w
			var age := maxf(0.0,time-path.x)
			var span := flight_time(seed)
			var elapsed := age-LAUNCH_DELAY*fposmod(seed*7.7,1.0)
			var progress := clampf(elapsed/span,0.0,1.0)
			var remaining_fall := 1.0-progress*progress
			var lift := height(seed,remaining_fall)
			var landed := maxf(0.0,elapsed-span)
			if landed > 0.0: lift += 0.19*sin(PI*minf(landed/0.22,1.0))
			var direction := -1.0 if seed < 0.24 else 1.0
			var angle := path.z
			var point: Vector2
			if kind == 3:
				point = queue_spot(gate,floori(seed*queue_size),travel)+Vector2(0.085,0.055)
			else:
				var pace := Orbits.WALK_PACE*lerpf(0.88,1.12,seed)
				var distance := minf(pace*elapsed_travel,Orbits.MAX_GROUND_SPEED*minf(age,elapsed_real))
				angle += direction*distance/orbits.tangent_length(angle,path.y)
				path.z = angle
				pool.paths[i] = path
				point = orbits.position_at(angle,path.y)
			point += Vector2(seed-0.5,0.32)*(1.05+0.63*seed)*remaining_fall
			if progress >= 1.0 and pool.feet[i].is_finite():
				point = pool.feet[i].move_toward(point,Orbits.MAX_GROUND_SPEED*elapsed_real)
			pool.feet[i] = point
			var scale_factor := lerpf(0.53,0.72,seed)*(1.0-smoothstep(LIFETIME-0.4,LIFETIME,age))
			var yaw := PI if kind == 3 else atan2(-sin(angle),Orbits.AXES.y*cos(angle))+(PI if direction<0.0 else 0.0)
			var basis := Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_factor)
			pool.multimesh.set_instance_transform(i,Transform3D(basis,Vector3(point.x,gate.y+lift,point.y)))
			if expired > 0 or pool.multimesh.visible_instance_count <= i:
				pool.multimesh.set_instance_custom_data(i,Color(seed,0,0,0))
		if pool.multimesh.visible_instance_count != pool.paths.size():
			pool.multimesh.visible_instance_count = pool.paths.size()
		remaining += pool.paths.size()
	if remaining == 0: hide()
