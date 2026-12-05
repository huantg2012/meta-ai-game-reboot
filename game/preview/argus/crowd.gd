extends MultiMeshInstance3D
## Weighted sampling groups logical seats into a bounded set of visible units.
## Nearby figures yield with a spatial grid, so the stream can swell without rigid bodies.
const Orbits = preload("res://preview/argus/crowd_orbits.gd")
const Arrivals = preload("res://preview/argus/crowd_arrivals.gd")
const Units = preload("res://preview/argus/crowd_units.gd")
const MAX_PAID := 900
# L01–L07 use these first seven admission scales. The last three keep the same
# mapping usable for full-range stress previews.
const SEATS_PER_UNIT := [1, 4, 40, 1_000, 12_000, 140_000, 1_500_000, 4_000_000, 7_500_000, 12_000_000]
const MAX_DISTANT := Orbits.CAPACITY-MAX_PAID
const RingShader = preload("res://preview/argus/distant_crowd.gdshader")
const HumanShader = preload("res://preview/argus/near_crowd.gdshader")
const Salute = preload("res://preview/crowd_salute.gd")
const MAX_WAITING := 132
const NEAR_MIN_SCALE := 0.49
const NEAR_MAX_SCALE := 0.65
const CELL_SIZE := 0.55
const GRID_SIDE := 128
const STEERING_STEP := 0.05
const STEERING_GROUPS := 3
const WALK_ACCELERATION := 4.2
const NATURAL_BOW := -2.0
const BOW_DURATION := 2.45
const YIELD_LIMIT := 0.30
const FLOOR := -1.65
const ADMISSION := Vector3(-3.85,FLOOR,1.35)
const PHI := 0.61803398875
const ARRIVAL_STAGGER := 0.30
const ARRIVAL_BOUNCE := 0.20
const NEAR_ARRIVAL_DURATION := Arrivals.MAX_FLIGHT + ARRIVAL_STAGGER + ARRIVAL_BOUNCE
# Longest fall in distant_crowd.gdshader, including the outer lane's delay.
const DISTANT_ARRIVAL_DURATION := 0.42 + Arrivals.MAX_FLIGHT
const ENTRANCE_STREAM := 1.85
const ENTRANCE_DURATION := ENTRANCE_STREAM + maxf(NEAR_ARRIVAL_DURATION,DISTANT_ARRIVAL_DURATION)
const ENTRANCE_SPEECH_HEIGHT := FLOOR + 0.88

var paid := 0
var waiting := 0
var stopped := false
var displayed_paid := 0.0
var displayed_waiting := 0.0
var arrivals := Arrivals.new()
var actual_counts := PackedInt64Array([0,0,0,0])
var near_birth := PackedFloat64Array()
var queue_birth := PackedFloat64Array()
var near_rain_until := -1.0
var entrance_started := -1.0
var last_time := 0.0
var travel_time := 0.0
# Four windows cover a full distant fall. Purchases less than half a second
# apart can join the same window without lifting figures already descending.
var rain_starts: Array[Vector4] = []
var rain_times: Array[Vector4] = []
var rain_ends: Array[Vector4] = []
var rain_counts := PackedInt32Array([0,0,0])
var distant: Array[MultiMeshInstance3D] = []
var distant_materials: Array[ShaderMaterial] = []
var live_sample: Dictionary = {}
var current_level := -1
var current_grade := -1
var human_meshes: Dictionary = {}
var distant_count := 0
var orbits := Orbits.new()
var workshop_radius := Orbits.BASE_RADIUS
var band_buffers: Array[PackedFloat32Array] = []
var airborne := 0
var offsets := PackedVector2Array()
var grid_points := PackedVector2Array()
var grid_heads := PackedInt32Array()
var grid_next := PackedInt32Array()
var grid_cells := PackedInt32Array()
var near_paths := PackedVector4Array()
var near_motion := PackedVector3Array()
var near_events := PackedVector2Array()
var near_bows := PackedFloat32Array()
var near_previous := PackedVector4Array()
var near_poses := PackedVector4Array()
var near_prepared := 0
var grid_at := -1.0
var steering_at := PackedFloat64Array([0.0,0.0,0.0])
var steering_due := PackedFloat64Array([0.0,0.0,0.0])
var steering_phase := PackedFloat64Array([0.0,0.0,0.0])
var motion_random := RandomNumberGenerator.new()
var near_payer_feet := PackedVector3Array()
# A 3x4 identity transform, neutral instance tint and four stable orbit seeds.
# The GPU orbits are evaluated in the shader. All three species reuse this
# immutable layout, with distinct angular phases and radial preferences.
const ORBIT_STRIDE := 20
const ORBIT_SEED_OFFSET := 16
# GL Compatibility packs instance custom data as half floats. Exact grid
# values keep long-running GPU phases and the CPU speech anchor in step.
const SEED_STEP := 1.0/2048.0
static var orbit_buffer := PackedFloat32Array()

func build() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = Units.human(2)
	multimesh.instance_count = MAX_PAID + MAX_WAITING
	multimesh.visible_instance_count = 0
	near_payer_feet.resize(MAX_PAID)
	near_birth.resize(MAX_PAID)
	queue_birth.resize(MAX_WAITING)
	multimesh.custom_aabb = AABB(Vector3(-60,-4,-60),Vector3(120,Arrivals.height(1.0,1.0)+5.0,120))
	var human_material := ShaderMaterial.new()
	human_material.shader = HumanShader
	material_override = human_material
	for i in multimesh.instance_count:
		var seeds := _near_seeds(i)
		multimesh.set_instance_color(i,Color.WHITE)
		multimesh.set_instance_custom_data(i,Color(seeds.x,seeds.y,0,0))
	var random := RandomNumberGenerator.new()
	random.seed = 51721
	for i in MAX_PAID:
		var angle := TAU*fposmod(i*PHI,1.0)+random.randf_range(-0.16,0.16)
		var direction := -1.0 if fposmod(i*0.754877666,1.0)<0.13 else 1.0
		var pace := Orbits.WALK_PACE*random.randf_range(0.88,1.12)*direction
		near_paths.append(Vector4(angle,0.0,pace,TAU*random.randf()))
	offsets.resize(MAX_PAID)
	grid_points.resize(MAX_PAID)
	grid_heads.resize(GRID_SIDE*GRID_SIDE)
	grid_next.resize(MAX_PAID)
	grid_cells.resize(MAX_PAID)
	near_motion.resize(MAX_PAID)
	near_events.resize(MAX_PAID)
	near_bows.resize(MAX_PAID)
	near_previous.resize(MAX_PAID)
	near_poses.resize(MAX_PAID)
	if orbit_buffer.is_empty():
		_build_orbit_buffer()
	for kind in 3:
		var band := MultiMeshInstance3D.new()
		var pool := MultiMesh.new()
		pool.transform_format = MultiMesh.TRANSFORM_3D
		pool.use_colors = true
		pool.use_custom_data = true
		pool.mesh = Units.orbit_unit(kind)
		pool.instance_count = MAX_DISTANT
		pool.buffer = orbit_buffer
		band_buffers.append(orbit_buffer.duplicate())
		pool.visible_instance_count = 0
		pool.custom_aabb = multimesh.custom_aabb
		band.multimesh = pool
		var shader := ShaderMaterial.new()
		shader.shader = RingShader
		shader.set_shader_parameter("unit_kind",kind)
		shader.set_shader_parameter("fall_profile",Arrivals.FALL_PROFILE)
		shader.set_shader_parameter("orbit",Vector4(orbits.base_radius,Orbits.AXES.y,Orbits.WALK_PACE,Orbits.LANE_ENCODING))
		band.material_override = shader
		add_child(band)
		distant.append(band)
		distant_materials.append(shader)
		rain_starts.append(Vector4.ONE*MAX_DISTANT)
		rain_times.append(Vector4.ZERO)
		rain_ends.append(Vector4.ZERO)
	add_child(arrivals)
	arrivals.build(multimesh.mesh,ADMISSION,multimesh.custom_aabb)


static func _build_orbit_buffer() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 78487
	orbit_buffer.resize(MAX_DISTANT*ORBIT_STRIDE)
	for i in MAX_DISTANT:
		var at := i*ORBIT_STRIDE
		orbit_buffer[at] = 1.0
		orbit_buffer[at+5] = 1.0
		orbit_buffer[at+10] = 1.0
		for channel in range(12,ORBIT_SEED_OFFSET): orbit_buffer[at+channel] = 1.0
		orbit_buffer[at+ORBIT_SEED_OFFSET] = snappedf(fposmod(i*PHI+rng.randf_range(-0.055,0.055),1.0),SEED_STEP)
		orbit_buffer[at+ORBIT_SEED_OFFSET+1] = rng.randf()
		orbit_buffer[at+ORBIT_SEED_OFFSET+2] = snappedf(rng.randf(),SEED_STEP)
		orbit_buffer[at+ORBIT_SEED_OFFSET+3] = snappedf(rng.randf(),SEED_STEP)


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


func footprint() -> Vector2:
	return Orbits.AXES*(orbits.base_radius+orbits.outer_band+1.8)

func reserve_workshop(radius: float, immediate: bool) -> void:
	if not is_equal_approx(radius,workshop_radius):
		var reach := maxf(60.0,maxf(radius,orbits.base_radius)+Orbits.band_count+4.0)
		var height := Arrivals.height(1.0,1.0)+5.0
		var bounds := AABB(Vector3(-reach,-4,-reach),Vector3(reach*2,height,reach*2))
		multimesh.custom_aabb = bounds
		for band in distant: band.multimesh.custom_aabb = bounds
		for pool in arrivals.pools: pool.multimesh.custom_aabb = bounds
	workshop_radius = radius
	if immediate: _move_procession(radius)

func _move_procession(radius: float) -> void:
	if is_equal_approx(radius,orbits.base_radius): return
	orbits.base_radius = radius
	var lanes := Vector4(radius,Orbits.AXES.y,Orbits.WALK_PACE,Orbits.LANE_ENCODING)
	for shader in distant_materials: shader.set_shader_parameter("orbit",lanes)

func update_count(level: int, actual_paid: int, a1: int, a2: int, actual_waiting: int, paused: bool, immediate: bool, fee := 0.0) -> void:
	var next := sample(level,actual_paid,a1,a2,actual_waiting)
	var counts := PackedInt32Array([next.near,next.far[0],next.far[1],next.far[2]])
	orbits.assign(counts,immediate)
	var retained_near := 0 if immediate else paid
	for i in range(retained_near,next.near):
		var path := near_paths[i]
		path.y = orbits.lane_offset(orbits.slots[0][i],fposmod((i+1)*0.754877666,1.0))
		near_paths[i] = path
	var grade := 2 if fee >= 24.0 else (1 if fee >= 8.0 else 0)
	if level != current_level or grade != current_grade:
		var key := Vector2i(level,grade)
		if not human_meshes.has(key):
			human_meshes[key] = Units.human(level,grade)
		multimesh.mesh = human_meshes[key]
		arrivals.set_human_mesh(multimesh.mesh)
		current_level = level
		current_grade = grade
	var current := PackedInt64Array([actual_paid,a1,a2,actual_waiting])
	var added_models := PackedInt32Array([maxi(0,next.near-paid),0,0,maxi(0,next.waiting-waiting)])
	paid = next.near
	if next.waiting != waiting or paused != stopped:
		arrivals.set_queue_state(next.waiting,paused)
	waiting = next.waiting
	distant_count = 0
	for kind in distant.size():
		var next_count: int = next.far[kind]
		var last_count: int = live_sample.far[kind] if not live_sample.is_empty() else 0
		_seat_distant(kind,0 if immediate else last_count,next_count)
		if immediate:
			_reset_distant_rain(kind)
		else:
			# A shrinking cohort can release budget to another without a sale.
			var grew := current[kind] > actual_counts[kind]
			added_models[kind] += _adjust_distant_rain(kind,last_count,next_count,grew,last_time)
		distant_count += next_count
	if immediate:
		arrivals.reset()
		_finish_entrance()
	elif not live_sample.is_empty():
		arrivals.record(current,actual_counts,added_models,next.base,last_time,travel_time,orbits)
	actual_counts = current
	live_sample = next
	stopped = paused
	material_override.set_shader_parameter("stopped",stopped)
	if immediate:
		grid_at = -1.0
		near_prepared = 0
		motion_random.seed = 84211
		displayed_paid = paid
		displayed_waiting = waiting
		offsets.fill(Vector2.ZERO)
		near_birth.fill(-INF)
		queue_birth.fill(-INF)
		near_rain_until = -1.0
		last_time = 0.0
		travel_time = 0.0


func _reset_distant_rain(kind: int) -> void:
	rain_counts[kind] = 0
	rain_starts[kind] = Vector4.ONE*MAX_DISTANT
	distant_materials[kind].set_shader_parameter("falling_starts",rain_starts[kind])

func _adjust_distant_rain(kind: int, previous: int, current: int, grew: bool, time: float) -> int:
	if previous == current: return 0
	var starts := rain_starts[kind]
	var ends := rain_ends[kind]
	var times := rain_times[kind]
	var count := 0
	for slot in rain_counts[kind]:
		if starts[slot] < current and time-times[slot] < DISTANT_ARRIVAL_DURATION:
			starts[count] = starts[slot]
			ends[count] = minf(ends[slot],current)
			times[count] = times[slot]
			count += 1
	var added := 0
	if grew and current > previous:
		if count > 0 and ends[count-1] == previous and time-times[count-1] < 0.5:
			ends[count-1] = current
			added = current-previous
		elif count < 4:
			starts[count] = previous
			ends[count] = current
			times[count] = time
			count += 1
			added = current-previous
	for slot in range(count,4): starts[slot] = MAX_DISTANT
	rain_counts[kind] = count
	rain_starts[kind] = starts
	rain_times[kind] = times
	rain_ends[kind] = ends
	distant_materials[kind].set_shader_parameter("falling_starts",starts)
	distant_materials[kind].set_shader_parameter("falling_times",times)
	distant_materials[kind].set_shader_parameter("falling_ends",ends)
	return added


func stage_entrance() -> void:
	_finish_entrance()
	hide()
	displayed_paid = 0.0
	displayed_waiting = 0.0
	airborne = 0
	arrivals.reset()
	multimesh.visible_instance_count = 0
	for band in distant:
		band.multimesh.visible_instance_count = 0


func start_entrance(time: float) -> void:
	entrance_started = time
	near_rain_until = time+ENTRANCE_DURATION
	for kind in distant.size():
		_reset_distant_rain(kind)
		var step := ENTRANCE_STREAM/float(maxi(1,live_sample.far[kind]))
		distant_materials[kind].set_shader_parameter("entrance_timing",Vector2(time,step))
	show()


func _finish_entrance() -> void:
	if entrance_started < 0.0: return
	entrance_started = -1.0
	for material in distant_materials:
		material.set_shader_parameter("entrance_timing",Vector2(-1.0,0.0))


static func _entrance_count(total: int, elapsed: float) -> int:
	# Visible prefixes and birth times use the same spacing on CPU and GPU.
	return clampi(floori(elapsed*total/ENTRANCE_STREAM)+1,0,total)


func animate(time: float, dt: float, salute_age: float, variation: float, target: Vector2, speed_scale: float) -> void:
	last_time = time
	var slow := smoothstep(0.0,0.42,salute_age)*(1.0-smoothstep(1.08,1.68,salute_age))
	# Accumulate the motion phase so a live speed change never repositions the ring.
	travel_time += dt*clampf(speed_scale,0.0,1.15)*(1.0-0.88*slow)
	if live_sample.is_empty() or not visible: return
	_move_procession(move_toward(orbits.base_radius,workshop_radius,dt*0.80))
	var entrance_elapsed := time-entrance_started
	var entering := entrance_started >= 0.0
	arrivals.animate(time,travel_time,orbits)
	_update_salute(material_override, salute_age, variation, target)
	for kind in distant.size():
		if rain_counts[kind] > 0 and time-rain_times[kind][rain_counts[kind]-1] >= DISTANT_ARRIVAL_DURATION:
			_reset_distant_rain(kind)
		var pool := distant[kind].multimesh
		var visible_count: int = live_sample.far[kind]
		if entering: visible_count = _entrance_count(visible_count,entrance_elapsed)
		if pool.visible_instance_count != visible_count:
			pool.visible_instance_count = visible_count
		distant_materials[kind].set_shader_parameter("phase_time",time)
		distant_materials[kind].set_shader_parameter("travel_time",travel_time)
		_update_salute(distant_materials[kind], salute_age, variation, target)
	airborne = 0
	var previous_paid := roundi(displayed_paid)
	var previous_waiting := roundi(displayed_waiting)
	if entering:
		displayed_paid = _entrance_count(paid,entrance_elapsed)
		displayed_waiting = _entrance_count(waiting,entrance_elapsed)
	else:
		displayed_paid = move_toward(displayed_paid,paid,dt*260)
		displayed_waiting = move_toward(displayed_waiting,waiting,dt*175)
	var onscreen := roundi(displayed_paid)
	var held := roundi(displayed_waiting)
	if entering:
		for rank in range(previous_paid,onscreen):
			near_birth[rank] = entrance_started+rank*ENTRANCE_STREAM/maxi(1,paid)
		for rank in range(previous_waiting,held):
			queue_birth[rank] = entrance_started+rank*ENTRANCE_STREAM/maxi(1,waiting)
	else:
		for rank in range(previous_paid,onscreen): near_birth[rank] = time
		for rank in range(previous_waiting,held): queue_birth[rank] = time
		if onscreen > previous_paid or held > previous_waiting:
			near_rain_until = time+NEAR_ARRIVAL_DURATION
	if multimesh.visible_instance_count != onscreen+held:
		multimesh.visible_instance_count = onscreen+held
	material_override.set_shader_parameter("paid_count",onscreen)
	var blends := _advance_steering(onscreen,time,target,salute_age < 0.0)
	for index in onscreen+held:
		var subscribed := index < onscreen
		var rank := index if subscribed else index-onscreen
		var spot: Vector2
		var yaw := PI
		var bob := 0.009
		if subscribed:
			var blend := blends[index%STEERING_GROUPS]
			var start := near_previous[index]
			var end := near_poses[index]
			spot = Vector2(lerpf(start.x,end.x,blend),lerpf(start.y,end.y,blend))
			yaw = lerp_angle(start.z,end.z,blend)
			bob = lerpf(start.w,end.w,blend)
		else:
			spot = Arrivals.queue_spot(ADMISSION,rank,travel_time)
		var height := 0.0
		var began := near_birth[rank] if subscribed else queue_birth[rank]
		if time < near_rain_until and time-began < NEAR_ARRIVAL_DURATION:
			var seed := fposmod(rank*PHI,1.0)
			var flight := Arrivals.flight_time(seed)
			var offset := 0.0 if entering else seed*ARRIVAL_STAGGER
			var progress := clampf((time-began-offset) / flight,0,1)
			if progress < 1:
				height = Arrivals.height(seed,1.0-progress*progress)
				spot += Vector2(-2.1*seed,1.3*seed)*(1.0-progress)
				airborne += 1
			elif time-began < flight+offset+ARRIVAL_BOUNCE:
				var bounce := (time-began-flight-offset)/ARRIVAL_BOUNCE
				height = sin(clampf(bounce,0,1)*PI)*0.19
		var facing := Basis(Vector3.UP,yaw).scaled(Vector3.ONE*_near_scale(index))
		var pose := Transform3D(facing,Vector3(spot.x,FLOOR+bob+height,spot.y))
		if subscribed: near_payer_feet[index] = pose.origin
		multimesh.set_instance_transform(index,pose)
	if entering and entrance_elapsed >= ENTRANCE_DURATION: _finish_entrance()

func _seat_distant(kind: int, first: int, count: int) -> void:
	if first >= count: return
	var pool := distant[kind].multimesh
	var bulk := count-first > 256
	for i in range(first,count):
		var at := i*ORBIT_STRIDE+ORBIT_SEED_OFFSET
		var offset := orbits.lane_offset(orbits.slots[kind+1][i],orbit_buffer[at+1])
		var encoded := snappedf(offset/Orbits.LANE_ENCODING,SEED_STEP)
		band_buffers[kind][at+1] = encoded
		if not bulk:
			pool.set_instance_custom_data(i,Color(orbit_buffer[at],encoded,orbit_buffer[at+2],orbit_buffer[at+3]))
	if bulk: pool.buffer = band_buffers[kind]

func set_bow_wave(wave: Vector3) -> void:
	material_override.set_shader_parameter("bell_wave",wave)
	for material in distant_materials: material.set_shader_parameter("bell_wave",wave)

func _update_salute(material: ShaderMaterial, age: float, variation: float, target: Vector2) -> void:
	material.set_shader_parameter("salute_age",age)
	material.set_shader_parameter("salute_target",target)
	if age >= 0.0:
		material.set_shader_parameter("salute_variation",variation)

func payer_count() -> int:
	var count := near_payer_count()
	for band in distant:
		count += band.multimesh.visible_instance_count
	return count

func near_payer_count() -> int:
	return mini(paid,roundi(displayed_paid))

static func _near_scale(index: int) -> float:
	return lerpf(NEAR_MIN_SCALE,NEAR_MAX_SCALE,fposmod(index*PHI,1))

static func _near_seeds(index: int) -> Vector2:
	return Vector2(fposmod((index+1)*0.754877666,1.0),fposmod(index*PHI,1.0))

func payer(ordinal: int) -> Dictionary:
	var near := near_payer_count()
	if ordinal < near:
		var seeds := _near_seeds(ordinal)
		var material := material_override as ShaderMaterial
		var head := Salute.head_offset(1.0,seeds.x,seeds.y,material)*_near_scale(ordinal)
		var above := Vector3.UP*head
		if near_bows[ordinal] > 0.0 and float(material.get_shader_parameter("salute_age")) < 0.0:
			var yaw := near_poses[ordinal].z
			var tilt := near_bows[ordinal]
			above = Vector3(sin(yaw)*sin(tilt),cos(tilt),cos(yaw)*sin(tilt))*head
		return {"id":ordinal,"head":near_payer_feet[ordinal]+above,"human":true,"seeds":seeds}
	ordinal -= near
	for kind in distant.size():
		var count := distant[kind].multimesh.visible_instance_count
		if ordinal < count:
			var at := ordinal*ORBIT_STRIDE+ORBIT_SEED_OFFSET
			var seeds := Color(orbit_buffer[at],band_buffers[kind][at+1],orbit_buffer[at+2],orbit_buffer[at+3])
			return {"id":MAX_PAID+kind*MAX_DISTANT+ordinal,"head":_distant_head(kind,ordinal,seeds),
				"human":kind==0,"seeds":Vector2(seeds.r,seeds.b)}
		ordinal -= count
	return {}

func payer_by_id(id: int) -> Dictionary:
	var near := near_payer_count()
	if id < MAX_PAID:
		return payer(id) if id >= 0 and id < near else {}
	var kind := (id-MAX_PAID)/MAX_DISTANT
	var index := (id-MAX_PAID)%MAX_DISTANT
	if kind >= distant.size() or index >= distant[kind].multimesh.visible_instance_count: return {}
	for band in kind:
		near += distant[band].multimesh.visible_instance_count
	return payer(near+index)

# Resolve a handful of sampled GPU instances at payout time. Match the
# distant crowd shader's orbit, rain and head scale without a GPU readback.
func _distant_head(kind: int, index: int, data: Color) -> Vector3:
	var seed := data.b
	var offset := data.g*Orbits.LANE_ENCODING
	var radius := orbits.base_radius+offset
	var direction := -1.0 if seed < 0.13 else 1.0
	var period := 29.0+16.0*data.a
	var hold := 2.4+0.9*seed
	var clock := travel_time+period*fposmod(data.a+0.75*seed,1.0)
	var local := fposmod(clock,period)
	var active := clock-floorf(clock/period)*hold-minf(local,hold)
	var pace := Orbits.WALK_PACE*(0.88+0.24*seed)
	var phase := TAU*(data.r+kind*0.381966)+direction*active*pace/(0.90278*radius)
	var angle := phase+0.055*sin(2.0*phase)
	var sway := 0.065*sin(active*0.47+seed*TAU)+0.045*sin(3.0*angle+data.a*TAU)
	var center := orbits.position_at(angle,offset+sway)
	var bow := smoothstep(0.0,0.65,local)*(1.0-smoothstep(hold-0.65,hold,local))
	var material := distant_materials[kind]
	var descent := 0.0
	if entrance_started >= 0.0:
		var step := ENTRANCE_STREAM/float(maxi(1,live_sample.far[kind]))
		var fall := clampf((last_time-entrance_started-index*step)/Arrivals.flight_time(seed),0.0,1.0)
		descent = 1.0-fall*fall
	elif index >= rain_starts[kind].x:
		var slot := rain_counts[kind]-1
		while slot > 0 and index < rain_starts[kind][slot]: slot -= 1
		if index < rain_ends[kind][slot]:
			var since := rain_times[kind][slot]
			var fall := clampf((last_time-since-data.g*0.42)/Arrivals.flight_time(seed),0.0,1.0)
			descent = 1.0-fall*fall
	var head := Salute.head_offset(0.625 if kind == 1 else 0.875,data.r,data.b,material)
	var size := lerpf(0.33,0.59,data.a)
	if bow > 0.0 and float(material.get_shader_parameter("salute_age")) < 0.0:
		var forward := Vector2(-sin(angle),Orbits.AXES.y*cos(angle))*direction
		var target: Vector2 = material.get_shader_parameter("salute_target")
		var toward := target-center
		var yaw := lerp_angle(atan2(forward.x,forward.y),atan2(toward.x,toward.y),bow)
		head *= 1.0-0.15*bow
		center += Vector2(sin(yaw),cos(yaw))*(size*head*sin(bow*0.67))
		head *= cos(bow*0.67)
	var stride := maxf(0.0,sin(active*(4.8+seed*1.5)+seed*TAU)) if local >= hold else 0.0
	var drift := descent*(seed-0.3)*(0.51+0.855*seed)
	return Vector3(center.x-drift,FLOOR+0.05*stride+Arrivals.height(seed,descent)+head*size,center.y)

# At walking scale, a visitor can interrupt their orbit briefly. At every
# recovery, their own pace and direction pull them back into the circulation.
func _change_gait(event: Vector2, time: float, may_bow: bool) -> Vector2:
	if event.y != 1.0:
		return Vector2(time+motion_random.randf_range(5.5,12.5),1.0)
	var choice := motion_random.randf()
	if may_bow and choice < 0.24:
		return Vector2(time+BOW_DURATION,NATURAL_BOW)
	if choice < 0.42:
		return Vector2(time+motion_random.randf_range(0.85,1.55),0.0)
	if choice < 0.50:
		return Vector2(time+motion_random.randf_range(1.30,2.00),-0.70)
	return Vector2(time+motion_random.randf_range(0.90,2.10),0.78)


func _advance_steering(count: int, time: float, focus: Vector2, may_bow: bool) -> Vector3:
	for index in range(near_prepared,count):
		var path := near_paths[index]
		var motion := Vector3(path.x,path.z,0.0)
		near_motion[index] = motion
		near_events[index] = Vector2(time+motion_random.randf_range(0.9,10.5),1.0)
		_set_near_bow(index,0.0)
		offsets[index] = Vector2.ZERO
		grid_cells[index] = -1
		var spot := _orbital_spot(path,motion)
		var yaw := atan2(-sin(motion.x),Orbits.AXES.y*cos(motion.x))+(PI if motion.y<0.0 else 0.0)
		near_poses[index] = Vector4(spot.x,spot.y,yaw,0.0)
		near_previous[index] = near_poses[index]
	near_prepared = count
	if grid_at < 0.0:
		steering_at.fill(time)
		steering_phase.fill(travel_time)
		for group in STEERING_GROUPS:
			steering_due[group] = time+(group+1)*STEERING_STEP/STEERING_GROUPS
	if grid_at < 0.0 or time+0.000001 >= grid_at+STEERING_STEP:
		_refresh_grid(count,time)
	# Each group runs at 20 Hz. Stagger their neighbor searches across frames.
	var blends := Vector3.ZERO
	for group in STEERING_GROUPS:
		if time+0.000001 >= steering_due[group]:
			var overdue := maxf(0.0,time-steering_due[group])
			steering_due[group] += (1.0+floorf(overdue/STEERING_STEP))*STEERING_STEP
			_steer_group(group,count,time,focus,may_bow)
		blends[group] = clampf((time-steering_at[group])/STEERING_STEP,0.0,1.0)
	return blends


func _orbital_spot(path: Vector4, motion: Vector3) -> Vector2:
	var drift := 0.23*sin(2.0*motion.x+path.w)+0.14*sin(0.32*motion.z+path.x)
	return orbits.position_at(motion.x,maxf(0.0,path.y+drift))


func _set_near_bow(index: int, tilt: float) -> void:
	if is_zero_approx(tilt): tilt = 0.0
	if absf(near_bows[index]-tilt) < 0.00001: return
	near_bows[index] = tilt
	var seeds := _near_seeds(index)
	multimesh.set_instance_custom_data(index,Color(seeds.x,seeds.y,tilt,0.0))


func _refresh_grid(count: int, time: float) -> void:
	grid_at = time
	grid_heads.fill(-1)
	for index in count:
		if time < near_rain_until and time-near_birth[index] < NEAR_ARRIVAL_DURATION:
			grid_cells[index] = -1
			continue
		var pose := near_poses[index]
		var point := Vector2(pose.x,pose.y)
		grid_points[index] = point
		var cell := Vector2i((point/CELL_SIZE).floor())+Vector2i.ONE*(GRID_SIDE/2)
		# Leave a cell of padding for the 3×3 lookup at the edge of the grid.
		if cell.x < 1 or cell.y < 1 or cell.x >= GRID_SIDE-1 or cell.y >= GRID_SIDE-1:
			grid_cells[index] = -1
			continue
		var slot := cell.y*GRID_SIDE+cell.x
		grid_cells[index] = slot
		grid_next[index] = grid_heads[slot]
		grid_heads[slot] = index


func _steer_group(group: int, count: int, time: float, focus: Vector2, may_bow: bool) -> void:
	var elapsed := minf(0.10,time-steering_at[group])
	var phase_step := travel_time-steering_phase[group]
	var prior_blend := clampf(elapsed/STEERING_STEP,0.0,1.0)
	var max_step := Orbits.MAX_GROUND_SPEED*minf(elapsed,STEERING_STEP)
	steering_at[group] = time
	steering_phase[group] = travel_time
	for index in range(group,count,STEERING_GROUPS):
		var path := near_paths[index]
		var motion := near_motion[index]
		var event := near_events[index]
		if time >= event.x or (event.y == NATURAL_BOW and not may_bow):
			var grounded := time-near_birth[index] >= NEAR_ARRIVAL_DURATION
			event = _change_gait(event,time,may_bow and grounded)
			near_events[index] = event
		var bowing := event.y == NATURAL_BOW
		var desired := 0.0 if bowing else path.z*event.y
		var new_rate := move_toward(motion.y,desired,WALK_ACCELERATION*elapsed)
		var distance := clampf((motion.y+new_rate)*0.5*phase_step,-max_step,max_step)
		# Convert ground distance into angle using the local elliptical tangent.
		var tangent := orbits.tangent_length(motion.x,path.y)
		motion = Vector3(fposmod(motion.x+distance/tangent,TAU),new_rate,motion.z+absf(distance))
		near_motion[index] = motion
		var offset := _yield_offset(index,new_rate,minf(elapsed,phase_step))
		offsets[index] = offset
		var spot := _orbital_spot(path,motion)+offset
		var previous := near_poses[index]
		# Staggered ticks can arrive slightly early. Start the next interpolation
		# at the current rendered point instead of jumping to the old endpoint.
		if prior_blend < 0.99999:
			var start := near_previous[index]
			var current_yaw := lerp_angle(start.z,previous.z,prior_blend)
			previous = start.lerp(previous,prior_blend)
			previous.z = current_yaw
		var yaw := previous.z
		var origin := Vector2(previous.x,previous.y)
		var displacement := (spot-origin).limit_length(max_step)
		spot = origin+displacement
		if bowing:
			var inward := focus-spot
			yaw = rotate_toward(yaw,atan2(inward.x,inward.y),elapsed*5.8)
			var age := BOW_DURATION-(event.x-time)
			var nod := smoothstep(0.70,1.24,age)*(1.0-smoothstep(1.61,2.24,age))
			_set_near_bow(index,nod*0.90)
		elif absf(new_rate)>0.008 and displacement.length_squared()>0.000001:
			yaw = rotate_toward(yaw,atan2(displacement.x,displacement.y),elapsed*6.2)
		if not bowing and near_bows[index] > 0.0: _set_near_bow(index,0.0)
		var step_phase := motion.z*(3.0+path.w*0.08)+path.w
		var bob := absf(sin(step_phase))*0.038*minf(absf(new_rate),1.0)
		near_previous[index] = previous
		near_poses[index] = Vector4(spot.x,spot.y,yaw,bob)


func _yield_offset(index: int, pace: float, dt: float) -> Vector2:
	var cell := grid_cells[index]
	var offset := offsets[index]
	# A stopped visitor holds their ground as other visitors walk around them.
	if cell < 0 or absf(pace)<0.008: return offset
	var at := grid_points[index]
	var outward := at.normalized()
	var force := Vector2.ZERO
	var cohesion := 0.0
	var followers := 0
	var checked := 0
	for y in range(-1,2):
		for x in range(-1,2):
			var other := grid_heads[cell+y*GRID_SIDE+x]
			while other >= 0 and checked < 18:
				if other != index:
					var delta := at-grid_points[other]
					var square := delta.length_squared()
					if square > 0.0001 and square < 0.090:
						var distance := sqrt(square)
						force += delta*((0.30-distance)/distance)
					elif square < 0.32 and pace*near_motion[other].y > 0.020:
						cohesion -= delta.dot(outward)
						followers += 1
					checked += 1
				other = grid_next[other]
			if checked >= 18: break
		if checked >= 18: break
	# Following nudges a neighboring lane; it never averages angular speeds.
	var lateral := outward*clampf(cohesion/maxi(1,followers),-0.25,0.25)
	var wanted := (offset*maxf(0.0,1.0-dt*2.7)+force*dt*5.2+lateral*dt*0.75).limit_length(YIELD_LIMIT)
	return offset.move_toward(wanted,dt*minf(0.50,absf(pace)*0.36))
