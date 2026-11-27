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
# Use the dense part of the near flow for framing. The camera's existing
# padding covers the occasional walkers at the ends of the taper.
const NEAR_ENVELOPE := Vector2(3.45,2.55)
const FAR_START := Vector2(0.65,0.47)
const FAR_WIDTH := Vector2(4.35,3.12)
const FAR_ENVELOPE_MARGIN := Vector2(1.55,1.14)
const CELL_SIZE := 0.55
const GRID_SIDE := 128
const STEERING_STEP := 0.05
const STEERING_GROUPS := 3
const TURN_ACCELERATION := 1.0
const YIELD_LIMIT := 0.30
const FLOOR := -1.65
const ADMISSION := Vector3(-3.85,FLOOR,1.35)
const PHI := 0.61803398875
const ARRIVAL_FLIGHT := 0.72
const ARRIVAL_VARIATION := 0.58
const ARRIVAL_STAGGER := 0.30
const ARRIVAL_BOUNCE := 0.20
const NEAR_ARRIVAL_DURATION := ARRIVAL_FLIGHT + ARRIVAL_VARIATION + ARRIVAL_STAGGER + ARRIVAL_BOUNCE
# Longest fall in distant_crowd.gdshader, including the outer lane's delay.
const DISTANT_ARRIVAL_DURATION := 0.42 + 0.92 + 0.61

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
var outer_width := FAR_WIDTH
var target_outer_width := FAR_WIDTH
var airborne := 0
var offsets := PackedVector2Array()
var grid_points := PackedVector2Array()
var grid_heads := PackedInt32Array()
var grid_next := PackedInt32Array()
var grid_cells := PackedInt32Array()
var near_paths := PackedVector4Array()
var near_motion := PackedVector3Array()
var near_events := PackedVector2Array()
var near_previous := PackedVector4Array()
var near_poses := PackedVector4Array()
var near_prepared := 0
var grid_at := -1.0
var steering_at := PackedFloat64Array([0.0,0.0,0.0])
var steering_due := PackedFloat64Array([0.0,0.0,0.0])
var steering_phase := PackedFloat64Array([0.0,0.0,0.0])
var motion_random := RandomNumberGenerator.new()
var near_payer_feet := PackedVector3Array()

func build() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = Units.human(2)
	multimesh.instance_count = MAX_PAID + MAX_WAITING
	multimesh.visible_instance_count = 0
	near_payer_feet.resize(MAX_PAID)
	multimesh.custom_aabb = AABB(Vector3(-60,-4,-60),Vector3(120,16,120))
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
		var radial := lerpf(-0.52,3.04,random.randf()*0.73+random.randf()*0.27)
		var direction := -1.0 if fposmod(i*0.754877666,1.0)<0.13 else 1.0
		var pace := random.randf_range(0.14,0.45)*direction
		near_paths.append(Vector4(angle,radial,pace,TAU*random.randf()))
	offsets.resize(MAX_PAID)
	grid_points.resize(MAX_PAID)
	grid_heads.resize(GRID_SIDE*GRID_SIDE)
	grid_next.resize(MAX_PAID)
	grid_cells.resize(MAX_PAID)
	near_motion.resize(MAX_PAID)
	near_events.resize(MAX_PAID)
	near_previous.resize(MAX_PAID)
	near_poses.resize(MAX_PAID)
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
			# Two independent samples taper the edges. Agent cohorts favour the
			# outer flow, with the same available span as the human cohorts.
			var radial := random.randf()*0.68+random.randf()*0.32
			radial += float(kind)*0.075*sin(PI*radial)
			var angle := fposmod(seed*PHI+random.randf_range(-0.055,0.055),1.0)
			pool.set_instance_custom_data(i,Color(angle,radial,random.randf(),fposmod(seed*0.311313,1.0)))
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
	var envelope := radius.max(target_radius)+NEAR_ENVELOPE
	if distant_count>0:
		var distant_envelope := radius.max(target_radius)+FAR_START+outer_width.max(target_outer_width)+FAR_ENVELOPE_MARGIN
		envelope = envelope.max(distant_envelope)
	return envelope


func update_count(level: int, actual_paid: int, a1: int, a2: int, actual_waiting: int, paused: bool, immediate: bool, fee := 0.0) -> void:
	var next := sample(level,actual_paid,a1,a2,actual_waiting)
	var load := float(actual_paid+a1+a2)/float(next.base*(MAX_PAID+MAX_DISTANT))
	var widening := minf(4.0,log(1.0+load)*1.5) if level >= 3 else 0.0
	target_outer_width = FAR_WIDTH+Vector2(1.65,1.12)*widening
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
	material_override.set_shader_parameter("stopped",stopped)
	if immediate:
		grid_at = -1.0
		near_prepared = 0
		motion_random.seed = 84211
		displayed_paid = paid
		displayed_waiting = waiting
		offsets.fill(Vector2.ZERO)
		joining_from = MAX_PAID
		waiting_from = MAX_WAITING
		last_time = 0.0
		travel_time = 0.0
		radius = target_radius
		outer_width = target_outer_width


func stage_entrance() -> void:
	hide()
	displayed_paid = 0.0
	displayed_waiting = 0.0
	airborne = 0
	multimesh.visible_instance_count = 0
	for band in distant:
		band.multimesh.visible_instance_count = 0


func start_entrance(time: float) -> void:
	# Start every sample in the same arrival window, including a full near pool.
	displayed_paid = paid
	displayed_waiting = waiting
	joining_from = 0
	waiting_from = 0
	admission_start = time
	waiting_start = time
	for shader in distant_materials:
		shader.set_shader_parameter("falling_from",0)
		shader.set_shader_parameter("falling_since",time)
	show()


func animate(time: float, dt: float, salute_age: float, variation: float, target: Vector2, speed_scale: float) -> void:
	last_time = time
	var slow := smoothstep(0.0,0.42,salute_age)*(1.0-smoothstep(1.08,1.68,salute_age))
	# Accumulate the motion phase so a live speed change never repositions the ring.
	travel_time += dt*maxf(0.0,speed_scale)*(1.0-0.88*slow)
	radius = radius.lerp(target_radius,1.0-exp(-dt*2.7))
	outer_width = outer_width.lerp(target_outer_width,1.0-exp(-dt*2.7))
	if live_sample.is_empty() or not visible: return
	_update_salute(material_override, salute_age, variation, target)
	for kind in distant.size():
		var pool := distant[kind].multimesh
		if pool.visible_instance_count != live_sample.far[kind]:
			pool.visible_instance_count = live_sample.far[kind]
		distant_materials[kind].set_shader_parameter("phase_time",time)
		distant_materials[kind].set_shader_parameter("travel_time",travel_time)
		distant_materials[kind].set_shader_parameter("inner_radius",radius+FAR_START)
		distant_materials[kind].set_shader_parameter("ring_width",outer_width)
		_update_salute(distant_materials[kind], salute_age, variation, target)
	airborne = 0
	displayed_paid = move_toward(displayed_paid,paid,dt*260)
	displayed_waiting = move_toward(displayed_waiting,waiting,dt*175)
	var onscreen := roundi(displayed_paid)
	var held := roundi(displayed_waiting)
	if multimesh.visible_instance_count != onscreen+held:
		multimesh.visible_instance_count = onscreen+held
	material_override.set_shader_parameter("paid_count",onscreen)
	var blends := _advance_steering(onscreen,time)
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
			spot = _queue(rank,travel_time)
		var height := 0.0
		var first := joining_from if subscribed else waiting_from
		var began := admission_start if subscribed else waiting_start
		if rank >= first:
			var seed := fposmod(rank*PHI,1.0)
			var flight := ARRIVAL_FLIGHT + seed*ARRIVAL_VARIATION
			var offset := seed*ARRIVAL_STAGGER
			var progress := clampf((time-began-offset) / flight,0,1)
			if progress < 1:
				height = (4.5+seed*2.25)*(1.0-progress*progress)
				spot += Vector2(-2.1*seed,1.3*seed)*(1.0-progress)
				airborne += 1
			elif time-began < flight+offset+ARRIVAL_BOUNCE:
				var bounce := (time-began-flight-offset)/ARRIVAL_BOUNCE
				height = sin(clampf(bounce,0,1)*PI)*0.19
		var facing := Basis(Vector3.UP,yaw).scaled(Vector3.ONE*_near_scale(index))
		var pose := Transform3D(facing,Vector3(spot.x,FLOOR+bob+height,spot.y))
		if subscribed: near_payer_feet[index] = pose.origin
		multimesh.set_instance_transform(index,pose)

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
		return {"id":ordinal,"head":near_payer_feet[ordinal]+Vector3.UP*head,"human":true,"seeds":seeds}
	ordinal -= near
	for kind in distant.size():
		var count := distant[kind].multimesh.visible_instance_count
		if ordinal < count:
			var seeds := distant[kind].multimesh.get_instance_custom_data(ordinal)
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
	var lane := data.g
	var seed := data.b
	var direction := 1.0 if seed < 0.54 else -1.0
	var frequency := lerpf(0.32,0.69,data.a)
	var tempo := travel_time*frequency+seed*TAU
	var cycle := sin(tempo)
	var variation := lerpf(0.33,0.97,lane)
	var clock := travel_time+variation*cycle/frequency
	var angle := TAU*data.r+clock*(0.091+seed*0.16)*direction
	var ripple := 0.50*sin(3.0*angle+0.25)+0.36*sin(7.0*angle+seed*TAU)+0.34*cycle
	var center := Vector2.from_angle(angle)*(radius+FAR_START+outer_width*lane+Vector2(1.0,0.73)*ripple)
	var material := distant_materials[kind]
	var rain := 0.0
	if index >= int(material.get_shader_parameter("falling_from")):
		var since := float(material.get_shader_parameter("falling_since"))
		var fall := clampf((last_time-since-lane*0.42)/(0.92+data.b*0.61),0.0,1.0)
		rain = (1.7+data.b*2.85)*(1.0-fall*fall)
	var head := Salute.head_offset(0.625 if kind == 1 else 0.875,data.r,data.b,material)
	var cadence := smoothstep(0.04,0.70,1.0+variation*cos(tempo))
	var stride := maxf(0.0,sin(travel_time*(4.8+seed*2.7)+seed*TAU))*cadence
	return Vector3(center.x-rain*(data.b-0.3)*0.3,FLOOR+0.05*stride+rain+head*lerpf(0.33,0.59,data.a),center.y)

# At walking scale, a visitor can interrupt their orbit briefly. At every
# recovery, their own pace and direction pull them back into the circulation.
func _change_gait(event: Vector2) -> Vector2:
	if event.y != 1.0:
		return Vector2(travel_time+motion_random.randf_range(2.4,6.6),1.0)
	var choice := motion_random.randf()
	if choice < 0.42:
		return Vector2(travel_time+motion_random.randf_range(0.75,1.55),0.0)
	if choice < 0.56:
		return Vector2(travel_time+motion_random.randf_range(0.95,1.80),-motion_random.randf_range(0.55,0.85))
	var changed_pace := 0.65 if choice < 0.76 else 1.38
	return Vector2(travel_time+motion_random.randf_range(0.90,2.40),changed_pace)


func _advance_steering(count: int, time: float) -> Vector3:
	for index in range(near_prepared,count):
		var path := near_paths[index]
		var motion := Vector3(fposmod(path.x+travel_time*path.z,TAU),path.z,0.0)
		near_motion[index] = motion
		near_events[index] = Vector2(travel_time+motion_random.randf_range(0.9,7.1),1.0)
		offsets[index] = Vector2.ZERO
		grid_cells[index] = -1
		var spot := _orbital_spot(path,motion)
		var yaw := -motion.x+(PI if motion.y<0.0 else 0.0)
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
			_steer_group(group,count,time)
		blends[group] = clampf((time-steering_at[group])/STEERING_STEP,0.0,1.0)
	return blends


func _orbital_spot(path: Vector4, motion: Vector3) -> Vector2:
	var angle := motion.x
	var ripple := 0.30*sin(3.0*angle+0.25)+0.19*sin(7.0*angle+path.w)
	ripple += 0.42*sin(motion.z*1.63+path.x)
	var lane := clampf(path.y+ripple,-1.10,3.38)
	return Vector2.from_angle(angle)*(radius+Vector2(1.0,0.73)*lane)


func _refresh_grid(count: int, time: float) -> void:
	grid_at = time
	grid_heads.fill(-1)
	for index in count:
		if index >= joining_from and time-admission_start < NEAR_ARRIVAL_DURATION:
			grid_cells[index] = -1
			continue
		var pose := near_poses[index]
		var point := Vector2(pose.x,pose.y)
		grid_points[index] = point
		var cell := Vector2i((point/CELL_SIZE).floor())+Vector2i.ONE*(GRID_SIDE/2)
		# Leave a cell of padding for the 3×3 lookup at the edge of the grid.
		cell = cell.clamp(Vector2i.ONE,Vector2i.ONE*(GRID_SIDE-2))
		var slot := cell.y*GRID_SIDE+cell.x
		grid_cells[index] = slot
		grid_next[index] = grid_heads[slot]
		grid_heads[slot] = index


func _steer_group(group: int, count: int, time: float) -> void:
	var elapsed := minf(0.10,time-steering_at[group])
	var phase_step := travel_time-steering_phase[group]
	steering_at[group] = time
	steering_phase[group] = travel_time
	for index in range(group,count,STEERING_GROUPS):
		var path := near_paths[index]
		var motion := near_motion[index]
		var event := near_events[index]
		if travel_time >= event.x:
			event = _change_gait(event)
			near_events[index] = event
		var new_rate := move_toward(motion.y,path.z*event.y,TURN_ACCELERATION*phase_step)
		var step := (motion.y+new_rate)*0.5*phase_step
		motion = Vector3(fposmod(motion.x+step,TAU),new_rate,motion.z+absf(step))
		near_motion[index] = motion
		var offset := _yield_offset(index,new_rate,elapsed)
		offsets[index] = offset
		var spot := _orbital_spot(path,motion)+offset
		var previous := near_poses[index]
		var yaw := previous.z
		var displacement := spot-Vector2(previous.x,previous.y)
		if absf(new_rate)>0.008 and displacement.length_squared()>0.000001:
			yaw = rotate_toward(yaw,atan2(displacement.x,displacement.y),elapsed*6.2)
		var step_phase := motion.z*(23.0+path.w*0.7)+path.w
		var bob := absf(sin(step_phase))*0.044*minf(absf(new_rate)*3.0,1.0)
		near_previous[index] = previous
		near_poses[index] = Vector4(spot.x,spot.y,yaw,bob)


func _queue(i: int, time: float) -> Vector2:
	var col := i%5
	var row := i/5
	var x := ADMISSION.x+(col-2)*0.29-sin(float(row)*0.095)*0.65
	var z := ADMISSION.z+0.57+row*0.156+0.025*sin(time*1.9+i)
	return Vector2(x,z)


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
	return (offset*maxf(0.0,1.0-dt*2.7)+force*dt*5.2+lateral*dt*0.75).limit_length(YIELD_LIMIT)
