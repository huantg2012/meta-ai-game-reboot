extends SceneTree
## Runs the presentation scene in memory, pressing the same controls used during a playtest.
const EventPalette = preload("res://ui/event_palette.gd")
const Scene := preload("res://preview/studio.tscn")
const Crowd := preload("res://preview/argus/crowd.gd")
const OrbitCamera := preload("res://preview/argus/orbit_camera.gd")
const Models := preload("res://preview/objects/models.gd")
const CrystalGlass := preload("res://preview/objects/crystal_glass.gdshader")
const ComputeLoad := preload("res://preview/compute_load.gd")
const Salute := preload("res://preview/crowd_salute.gd")
const Murmurs := preload("res://preview/crowd_murmurs.gd")
const Dialogue := preload("res://preview/crowd_dialogue.gd")
const Economy := preload("res://core/economy.gd")

var studio
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	studio = Scene.instantiate()
	root.add_child(studio)
	if not studio.has_method("_order") or studio.get("live") == null or studio.live.is_empty():
		printerr("Studio preview failed to load the playable scene")
		quit(1)
		return
	studio.set_process(false)
	_capacity_scale()
	_echo()
	_research_capacity_threshold()
	if failures.is_empty():
		_combined_expansion()
	if failures.is_empty():
		_agents_and_return()
	if failures.is_empty():
		_publish()
	if failures.is_empty():
		_late_publication_cue()
		_shared_voxel_view()
	if failures.is_empty():
		_scene_resize()
		_rack_growth()
		_prometheus_expansion()
	_compute_banks()
	_orbital_installations()
	_murmur_pool()
	_idle_murmur()
	_jump_text_layout()
	_salute_variation()
	_dialogue_rotation()
	_purchase_layout()
	_system_notice()
	_crowd_speed()
	_crowd_orbits()
	_crowd_spread()
	_full_crowd_arrivals()
	await _notice_layout()
	studio.free()
	if not failures.is_empty():
		for problem in failures:
			printerr("studio preview: " + problem)
		quit(1)
		return
	print("Studio preview verified: admission, visible equipment expansion, research and single slot, A2/A5 payment, retained visits and natural publication.")
	quit(0)


func _crowd_speed() -> void:
	studio._jump(0)
	var crowd: Crowd = studio.argus.crowd
	var phase := crowd.travel_time
	var scene_time: float = studio.argus.time
	studio._advance_argus(0.5)
	_check(is_equal_approx(crowd.travel_time, phase + 0.30), "crowd motion runs at 60% by default")
	studio.crowd_speed_scale = 0.25
	studio._advance_argus(0.5)
	_check(is_equal_approx(crowd.travel_time, phase + 0.425), "live speed changes preserve accumulated motion")
	_check(is_equal_approx(studio.argus.time, scene_time + 1.0), "crowd speed leaves the workshop clock unchanged")
	for material in crowd.distant_materials:
		_check(is_equal_approx(float(material.get_shader_parameter("travel_time")), crowd.travel_time),
			"the far ring shader shares the updated motion phase")


func _crowd_orbits() -> void:
	var crowd := Crowd.new()
	root.add_child(crowd)
	crowd.build()
	crowd.update_count(3,12_012_800,800_000,200_000,0,false,true)
	crowd.animate(0.0,0.0,-1.0,0.0,Vector2.ZERO,0.6)
	# Sample near humans, outer humans and both Agent kinds by their stable IDs.
	var ordinals := PackedInt32Array()
	var first := 0
	var groups := PackedInt32Array([crowd.near_payer_count()])
	for n in crowd.live_sample.far: groups.append(n)
	for group_count in groups:
		var samples := mini(group_count,32)
		for i in samples: ordinals.append(first+floori(float(i)*group_count/samples))
		first += group_count
	var previous := PackedVector2Array()
	var travel := PackedFloat32Array()
	var quiet := PackedFloat32Array()
	var standing_height := PackedFloat32Array()
	travel.resize(ordinals.size())
	quiet.resize(ordinals.size())
	standing_height.resize(ordinals.size())
	standing_height.fill(-INF)
	for ordinal in ordinals:
		previous.append(_procession_point(crowd,ordinal))
	var paces: Array[PackedFloat32Array] = [PackedFloat32Array(),PackedFloat32Array()]
	var resumed := [false,false]
	var staggered := false
	var bowed := [false,false]
	var fastest := 0.0
	const STEP := 0.05
	for tick in range(1,661):
		var clock_rate := 0.6 if tick <= 640 else 3.0
		crowd.animate(tick*STEP,STEP,-1.0,0.0,Vector2.ZERO,clock_rate)
		var resting := 0
		for i in ordinals.size():
			var ordinal := ordinals[i]
			var group := int(ordinal >= crowd.near_payer_count())
			var at := _procession_point(crowd,ordinal)
			var speed := at.distance_to(previous[i])/STEP
			travel[i] += angle_difference(previous[i].angle(),at.angle())
			previous[i] = at
			if tick <= 6: continue
			fastest = maxf(fastest,speed)
			if tick > 640: continue
			if speed < 0.12:
				quiet[i] += STEP
				if quiet[i] >= 0.25: resting += 1
				if group == 0 and crowd.near_bows[ordinal] > 0.55:
					var yaw := crowd.near_poses[ordinal].z
					var facing := Vector2(sin(yaw),cos(yaw))
					if facing.dot(-at.normalized()) > 0.90: bowed[0] = true
				elif group == 1 and crowd.payer(ordinal).head.y < standing_height[i]-0.075:
					bowed[1] = true
			else:
				if quiet[i] >= 0.25: resumed[group] = true
				quiet[i] = 0.0
				if speed > 0.55:
					paces[group].append(speed)
					if group == 1: standing_height[i] = maxf(standing_height[i],crowd.payer(ordinal).head.y)
		if resting > 0 and resting < ordinals.size()/3: staggered = true
	_check(fastest <= 2.41, "the maximum world-space walking speed is respected at normal and accelerated clock rates")
	_check(bowed[0] and bowed[1] and staggered and resumed[0] and resumed[1],
		"individual near and distant pilgrims stop, bow toward the model, and resume while others keep moving")
	var medians := PackedFloat32Array()
	for moving in paces:
		moving.sort()
		if moving.is_empty():
			_check(false,"both the near and distant cohorts contain moving pilgrims")
			continue
		medians.append(moving[moving.size()/2])
		var spread := moving[floori(moving.size()*0.9)]-moving[floori(moving.size()*0.1)]
		_check(spread < 0.65,"most walking speeds stay close together without matching angular velocity")
	if medians.size() == 2:
		_check(absf(medians[0]-0.99)<0.2 and absf(medians[0]-medians[1])<0.20,
			"near and outer pilgrims walk at a comparable ground pace at the default clock rate")
	var continued := 0
	for angle in travel:
		if absf(angle)>0.24: continued += 1
	_check(continued>ordinals.size()*0.93, "pilgrims progress around the workshop over time")
	crowd.free()


func _procession_point(crowd: Crowd, ordinal: int) -> Vector2:
	var position: Vector3 = crowd.near_payer_feet[ordinal] if ordinal < crowd.near_payer_count() else crowd.payer(ordinal).head
	return Vector2(position.x,position.z)


func _crowd_spread() -> void:
	studio._jump(3)
	var yard = studio.argus
	var state: Dictionary = yard.state.duplicate(true)
	state.capacity = 30_832_800.0
	state.cash = 8.439e9
	state.agent_counts = [0,0]
	state.pending = 0
	state.humans = 240_000
	yard.clear()
	yard.apply(state)
	yard.advance(0.0)
	var crowd: Crowd = yard.crowd
	var starting_radii := _orbital_distances(crowd,0,crowd.payer_count())
	starting_radii.sort()
	_check(starting_radii[starting_radii.size()/2] >= 2.0 and starting_radii[starting_radii.size()/2] <= 6.5,
		"the first customers join the preferred procession at a moderate distance from the workshop")
	var expanded := state.duplicate()
	expanded.humans = 12_012_800
	yard.apply(expanded)
	yard.advance(0.05)
	var first_new_head: Vector3 = crowd.payer(starting_radii.size()).head
	var distant_head: Vector3 = crowd.payer(crowd.payer_count()-1).head
	_check(first_new_head.y > Crowd.FLOOR+25.0 and distant_head.y > Crowd.FLOOR+25.0,
		"near and distant recruits start high above the existing procession")
	# Let the last batch of near walkers reach the ground before measuring its density.
	for i in 100: yard.advance(0.05)
	var early := _orbital_distances(crowd,0,starting_radii.size())
	early.sort()
	_check(absf(early[early.size()/2]-starting_radii[starting_radii.size()/2]) < 0.75,
		"a bulk admission fills vacancies without displacing the existing procession")
	var arrivals := _orbital_distances(crowd,crowd.payer_count()-500,crowd.payer_count())
	arrivals.sort()
	_check(arrivals[arrivals.size()/2] > early[early.size()/2]+1.0,
		"once the preferred layers fill, new arrivals use outer ground")
	var bins := PackedInt32Array()
	var occupancy := PackedByteArray()
	occupancy.resize(24)
	for i in crowd.payer_count():
		var head: Vector3 = crowd.payer(i).head
		var at := Vector2(head.x,head.z)/crowd.orbits.AXES
		var gap: float = at.length()-crowd.orbits.base_radius
		if gap < -Crowd.YIELD_LIMIT/crowd.orbits.AXES.y-0.01:
			_check(false,"grounded customers keep the workshop footprint clear")
			break
		var band := maxi(0,floori(gap))
		if band >= bins.size(): bins.resize(band+1)
		bins[band] += 1
		occupancy[posmod(floori(at.angle()/TAU*occupancy.size()),occupancy.size())] = 1
	_check(not occupancy.has(0), "the procession continues around all sides of the workshop")
	var density := PackedFloat32Array()
	var reserved := PackedInt32Array()
	reserved.resize(crowd.orbits.band_count)
	for cohort in crowd.orbits.slots:
		for slot in cohort: reserved[crowd.orbits.bands[slot]] += 1
	var peak := 0
	for band in reserved.size():
		var inner: float = crowd.orbits.base_radius+band
		var area: float = PI*crowd.orbits.AXES.y*(2.0*inner+1.0)
		_check(reserved[band] <= area*crowd.orbits.PEAK_DENSITY,
			"each metre-wide annulus reserves only as many places as its area permits")
		if band >= bins.size(): continue
		density.append(bins[band]/area)
		if density[band] > density[peak]: peak = band
	_check(peak>=2 and peak<=6 and peak+2<density.size(), "the highest number of models per square metre occurs at a middle radius")
	if peak>=2 and peak+2<density.size():
		_check(density[0] < density[peak]*0.70 and density[-1] < density[peak]*0.70,
			"surface density tapers toward the workshop and the outer edge")
	var capped := expanded.duplicate()
	capped.humans = 25_000_000
	yard.apply(capped)
	yard.advance(2.5)
	var stable := _orbital_distances(crowd,0,crowd.payer_count())
	capped = capped.duplicate()
	capped.humans = 150_000_000
	yard.apply(capped)
	yard.advance(0.0)
	var after := _orbital_distances(crowd,0,crowd.payer_count())
	_check(after.size() == stable.size() and is_equal_approx(after[-1],stable[-1]),
		"additional logical seats leave the full resident procession in place")


func _orbital_distances(crowd: Crowd, first: int, limit: int) -> PackedFloat32Array:
	var distances := PackedFloat32Array()
	for i in range(first,limit):
		var head: Vector3 = crowd.payer(i).head
		distances.append((Vector2(head.x,head.z)/crowd.orbits.AXES).length()-crowd.orbits.base_radius)
	return distances


func _full_crowd_arrivals() -> void:
	var crowd := Crowd.new()
	root.add_child(crowd)
	crowd.build()
	for kind in 4:
		var counts := PackedInt64Array([0,0,0,0])
		counts[kind] = 80_000_000_000
		crowd.update_count(6,counts[0],counts[1],counts[2],counts[3],kind == 3,true)
		crowd.animate(0.0,0.0,-1.0,0.0,Vector2.ZERO,0.6)
		var settled := crowd.payer_count()
		_check(crowd.arrivals.active_count(kind) == 0, "loading a full crowd clears previous arrival feedback")
		counts[kind] += 479_200
		crowd.update_count(6,counts[0],counts[1],counts[2],counts[3],kind == 3,false)
		var arriving: int = crowd.arrivals.active_count(kind)
		_check(arriving > 0 and crowd.payer_count() == settled,
			"actual admissions and waiting-list additions stay visible when their standing population is capped")
		if arriving > 0:
			var mesh: MultiMesh = crowd.arrivals.pools[kind].multimesh
			var top := Crowd.FLOOR+Crowd.Arrivals.height(1.0,1.0)+1.0
			_check(mesh.custom_aabb.end.y >= top, "overflow recruits have vertical clearance at their highest point")
		crowd.update_count(6,counts[0],counts[1],counts[2],counts[3],kind == 3,false)
		_check(crowd.arrivals.active_count(kind) == arriving, "refreshing the same snapshot does not replay arrivals")
		if kind < 3 and arriving > 0:
			var previous: Vector2 = crowd.arrivals.pools[kind].feet[0]
			var fastest := 0.0
			for tick in range(1,44):
				crowd.animate(tick*0.05,0.05,-1.0,0.0,Vector2.ZERO,3.0)
				var current: Vector2 = crowd.arrivals.pools[kind].feet[0]
				# Sample ground motion only after the complete flight window.
				if tick*0.05 >= Crowd.Arrivals.MAX_FLIGHT+Crowd.Arrivals.LAUNCH_DELAY+0.05:
					fastest = maxf(fastest,current.distance_to(previous)/0.05)
				previous = current
			_check(fastest <= 2.41,"temporary recruits also respect the horizontal ground-speed limit as they land and join the ring")
		crowd.animate(8.0,8.0,-1.0,0.0,Vector2.ZERO,0.6)
		_check(crowd.arrivals.active_count(kind) == 0, "transient arrivals settle and release their slots")
		counts[kind] -= 479_200
		crowd.update_count(6,counts[0],counts[1],counts[2],counts[3],kind == 3,false)
		_check(crowd.arrivals.active_count(kind) == 0, "a drop in customers or waiting seats produces no newcomers")
	crowd.update_count(6,80_000_000_000,80_000_000_000,0,0,false,true)
	var mixed_humans: int = crowd.live_sample.far[0]
	crowd.update_count(6,80_000_000_000,0,0,0,false,false)
	_check(crowd.live_sample.far[0] > mixed_humans and crowd.rain_counts[0] == 0 and crowd.arrivals.active_count(0) == 0,
		"reallocating GPU slots after Agent churn does not make existing humans fall from the sky")
	for batch in range(1,9):
		crowd.update_count(6,80_000_000_000+batch*1_000_000_000,0,0,0,false,false)
	var pool := crowd.arrivals.pools[0]
	_check(pool.multimesh.visible_instance_count == pool.multimesh.instance_count and pool.pending > 0,
		"repeated full-cap admissions fill one bounded pool and retain feedback for the following wave")
	crowd.animate(3.0,3.0,-1.0,0.0,Vector2.ZERO,0.6)
	_check(crowd.arrivals.active_count(0) > 0 and pool.pending == 0, "queued arrivals take released slots")
	crowd.update_count(6,80_000_000_000,0,0,0,false,true)
	_check(crowd.arrivals.active_count(0) == 0 and pool.multimesh.visible_instance_count == 0, "reloading clears an active arrival wave")
	crowd.free()


func _purchase_layout() -> void:
	studio._jump(0)
	var covered := 0
	var first_rows: Dictionary = {}
	for item: Dictionary in studio.rows:
		var effects: Array = studio._purchase_effects(item)
		covered += 1
		_check(effects.size() in [1,2], "each purchase fits the two-line effect area: "+item.id)
		if item.id.begins_with("L1/"): first_rows[item.id] = effects
		for effect: Array in effects:
			var width: float = studio.heavy.get_string_size(effect[1],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
			var title: float = studio.main_font.get_string_size(effect[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
			_check(width+title+7 <= studio.PURCHASE_ACTION.size.x, "a purchase effect shows its entire label and value: "+item.id)
			_check(not effect[1].contains("+") and not effect[1].contains("-") and not effect[1].contains("−"),
				"purchase effects use words for the direction of change: "+item.id)
	_check(covered > 100 and first_rows["L1/BUY/rack"] == [["扩容","116",false]]
		and first_rows["L1/BUY/fee"] == [["全体单客订阅费","提高 6.5%",false]]
		and first_rows["L1/BUY/compress"] == [["全体单客算力","降低 4.5%",false]],
		"the purchase sheet keeps the exact amounts and the direction of change")


func _murmur_pool() -> void:
	var murmurs := Murmurs.new()
	for stage in Murmurs.BY_STAGE.size():
		var entries: Array = Murmurs.BY_STAGE[stage]
		var seen := {}
		var last := ""
		for i in entries.size():
			last = murmurs.peek(stage)
			_check(murmurs.peek(stage) == last, "a murmur keeps its line until it is displayed")
			murmurs.consume()
			seen[last] = true
		_check(seen.size() == entries.size() and seen.keys().all(func(line): return line in entries)
			and murmurs.peek(stage) != last, "each stage shuffles all its murmurs without repeating across the seam")


func _workshop_murmur_overlap() -> void:
	var last_speaker := -1
	var overlaps := 0
	for tick in 180:
		studio._advance_argus(0.1)
		var line: Dictionary = studio.murmur
		if line.is_empty() or line.age > 0: continue
		var previous: Dictionary = studio.previous_murmur
		if not previous.is_empty():
			overlaps += 1
			var old_bounds: Rect2 = studio._speech_bounds(studio._scene_pixel(previous.head), previous.layout.size, previous.offset)
			var new_bounds: Rect2 = studio._speech_bounds(studio._scene_pixel(line.head), line.layout.size, line.offset)
			_check(studio.last_murmur_speaker != last_speaker and not studio._jump_reservation(old_bounds).intersects(studio._jump_reservation(new_bounds)),
				"simultaneous murmurs come from different speakers and leave room for the jump")
		last_speaker = studio.last_murmur_speaker
	_check(overlaps > 0, "a busy procession can answer before the previous line has faded")
	studio._reset_murmur()
	_check(studio.murmur.is_empty() and studio.previous_murmur.is_empty(), "interruptions clear both ambient lines")


func _idle_murmur() -> void:
	studio._jump(3)
	var crowd: Crowd = studio.argus.crowd
	crowd.update_count(3,0,0,0,5_000,true,true)
	crowd.animate(0.0,0.0,-1.0,0.0,Vector2.ZERO,0.6)
	_check(studio._murmur_crowd_size() == 0, "waiting customers alone have no subscriber to speak")
	crowd.update_count(3,1_000,0,0,5_000,true,true)
	crowd.animate(0.0,0.0,-1.0,0.0,Vector2.ZERO,0.6)
	_check(studio._murmur_crowd_size() == 6, "admission can close while six drawn models and one speaker remain")
	studio.murmur_quiet_left = 4.0
	studio._advance_murmur(0.5)
	var remaining: float = studio.murmur_quiet_left
	crowd.update_count(3,12_012_800,0,0,0,false,true)
	crowd.animate(0.0,0.0,-1.0,0.0,Vector2.ZERO,0.6)
	studio._advance_murmur(0.5)
	_check(studio._murmur_crowd_size() == 12_013 and remaining-studio.murmur_quiet_left > 4.0-remaining,
		"new models accelerate the pending countdown without discarding elapsed progress")
	_check(studio._murmur_clock_rate(1) == 1.0 and studio._murmur_clock_rate(3_500) < studio._murmur_clock_rate(12_013)
		and studio._murmur_clock_rate(200) > 1.7 and studio._murmur_clock_rate(20_000) <= studio.MURMUR_MAX_RATE,
		"workshop chatter picks up within a few hundred drawn models and has a hard ceiling")
	_workshop_murmur_overlap()
	studio._jump(7)
	# A rendered MIMIR frame registers its visible representatives in this list.
	studio.world.payment_level = 7
	studio.world.payer_heads.clear()
	studio.world.drawn_payer_count = 0
	studio.murmur_quiet_left = 3.0
	studio._advance_argus(0.25)
	_check(studio.murmur.is_empty() and is_equal_approx(studio.murmur_quiet_left,3.0),
		"an empty scene accumulates no overdue speech")
	studio.world.record_payer(Vector2(95,132))
	studio._advance_argus(0.25)
	_check(studio.murmur.is_empty() and is_equal_approx(studio.murmur_quiet_left,2.75),
		"a drawn MIMIR representative starts the solo clock")
	studio._advance_argus(studio.murmur_quiet_left)
	_check(studio.murmur.get("text","") in Murmurs.BY_STAGE[7], "an idle MIMIR user speaks without a purchase or evolution")
	var quiet: float = studio.murmur_quiet_left
	studio._advance_argus(studio.MURMUR_LIFETIME*0.95)
	_check(not studio.murmur.is_empty() and is_equal_approx(studio.murmur_quiet_left,quiet),
		"one visible line keeps its entire reading time")
	studio._advance_argus(20.0)
	_check(studio.murmur.is_empty() and is_equal_approx(studio.murmur_quiet_left,quiet)
		and quiet/studio._murmur_clock_rate(20_000) >= 2.0, "even a long frame leaves quiet time after the line disappears")
	studio.world.record_payer(Vector2(2,132),1)
	_check(studio._murmur_crowd_size() == 2 and studio.world.payer_heads.size() == 1,
		"a pixel character outside the label margin contributes to the crowd size")
	var next_line := "录音里明明有我"
	studio.murmur_pool._remaining.assign([next_line])
	var layout: Dictionary = studio._speech_layout(next_line)
	var head: Vector2 = studio._scene_pixel(Vector2(95,132))
	var direct: Rect2 = studio._speech_bounds(head,layout.size)
	var reservation: Rect2 = studio._jump_reservation(direct)
	studio.payout_occupied = Rect2(Vector2(reservation.position.x,reservation.end.y-5.0),Vector2(reservation.size.x,5.0))
	studio.payout_age = 1.0
	_check(studio._launch_murmur() and studio.murmur.get("offset",Vector2.ZERO) != Vector2.ZERO,
		"the same speaker uses a nearby spot when income covers the default position")
	studio.payout_age = 0.0
	studio.payout_occupied = Rect2()
	studio.world.salute.enqueue("L8/BUY/fee")
	_check(studio.murmur.is_empty(), "a salute clears visible ambient speech")
	var delay: float = studio.murmur_quiet_left
	studio._advance_argus(Salute.DURATION)
	_check(studio.murmur.is_empty() and is_equal_approx(studio.murmur_quiet_left,delay), "ambient speech waits until the salute is over")


func _jump_text_layout() -> void:
	studio._jump(0)
	var life := 1.45
	var start: Vector3 = studio._jump_pose(0.0,life)
	var apex: Vector3 = studio._jump_pose(studio.JUMP_LAUNCH,life)
	var land: Vector3 = studio._jump_pose(studio.JUMP_LAND,life)
	var finish: Vector3 = studio._jump_pose(life,life)
	_check(start.y > land.y and land.y > apex.y and apex.x > land.x and land.x > start.x and finish.z == 0.0,
		"floating feedback jumps, lands, and fades")
	var layout: Dictionary = studio._speech_layout("要不让它先试试？先留一点算力给它，看看这一轮到底能跑出什么。")
	var field := Rect2(Vector2.ZERO,studio.overlay.size)
	var edge := Vector2(0.0,field.size.y*0.70)
	var text: Rect2 = studio._speech_bounds(edge,layout.size)
	var reserved: Rect2 = studio._jump_reservation(text)
	var motion_fits := true
	for i in 72:
		var pose: Vector3 = studio._jump_pose(i*life/71.0,life)
		var size := text.size*pose.x
		var ink := Rect2(text.get_center()+Vector2(0,pose.y)-size*0.5,size).grow(studio.JUMP_STROKE*pose.x)
		ink = ink.grow_side(SIDE_BOTTOM,studio.JUMP_SHADOW.y*pose.x)
		motion_fits = motion_fits and reserved.encloses(ink)
	_check(field.encloses(reserved) and motion_fits,"wrapped speech reserves its full jump at the left edge")
	var occupied: Array[Rect2] = [reserved]
	var payout: Rect2 = studio._payout_bounds(Vector2(field.end.x,field.end.y),Vector2(220,29),occupied)
	var payout_jump: Rect2 = studio._jump_reservation(payout)
	_check(payout.has_area() and studio._callout_fits(payout_jump) and not payout_jump.intersects(reserved),
		"the amount reserves its jump without overlapping speech or leaving the scene")


func _salute_variation() -> void:
	var single := Salute._jump_and_bow(0.95,Vector2(0.5,0.0),0.0)
	var double := Salute._jump_and_bow(0.95,Vector2.ZERO,0.0)
	var taller := Salute._jump_and_bow(0.95,Vector2(0.2,0.0),0.0)
	var landing := Salute._jump_and_bow(0.76,Vector2.ZERO,0.0)
	_check(is_zero_approx(single.x) and double.x > 0.0 and taller.x > double.x and is_zero_approx(landing.x),
		"salute seeds select one or two jumps with independent heights and a landing between them")


func _dialogue_rotation() -> void:
	var lines := Dialogue.new()
	for level in 10:
		for release in [false,true]:
			if level == 0 and release: continue
			var count := 4 if release else 6
			var draws: Array[int] = []
			for i in count*3:
				draws.append(lines._take(level,release,count))
			if release: _check(draws[0] == 0, "first publication uses the main reading")
			for i in range(1,draws.size()):
				_check(draws[i] != draws[i-1], "dialogue never repeats at the shuffle boundary")
			for first in range(0,count*3,count):
				var cycle := draws.slice(first,first+count)
				cycle.sort()
				_check(cycle == range(count), "every dialogue variant appears once per cycle")


func _shared_voxel_view() -> void:
	for level in [0,1,2,3,4,5,6]:
		studio._jump(level)
		if studio.argus == null or not studio.argus.visible:
			failures.append("The shared facility is missing at level "+str(level+1))
			return
		_check(studio.argus.hardware_level == level and not studio.world.visible, "a stage installs its own workshop without a pixel fallback")
		var rack: MeshInstance3D = studio.argus.towers[0]
		var faces := rack.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = faces[Mesh.ARRAY_COLOR]
		var indices := PackedInt32Array(range(vertices.size())) if faces[Mesh.ARRAY_INDEX] == null else faces[Mesh.ARRAY_INDEX] as PackedInt32Array
		var ports := Vector2.ZERO
		for i in range(0,indices.size(),3):
			var a := indices[i]
			if colors[a].a < 0.94:
				var cross := (vertices[indices[i+1]]-vertices[a]).cross(vertices[indices[i+2]]-vertices[a])
				ports += Vector2(maxf(0,cross.z),maxf(0,-cross.z))*0.5
		_check(ports.x > 0.015 and ports.y > 0.015, "L%02d has power surfaces on both sides" % (level+1))
		_check_knowledge_installation(level + 1)
		_check(Models.cash_unit(level + 1).get_aabb().size.length() > 0, "each generation has visible funds")
		_check(studio.argus.camera.projection == Camera3D.PROJECTION_PERSPECTIVE and studio.argus.camera.fov == OrbitCamera.FOV,
			"all seven live stages use the ARGUS projection")
	var small := Crowd.sample(0,300,0,0,35)
	_check(small.paid == 300 and small.near == 300 and small.waiting == 35, "early seats each have a representative")
	for level in range(1,7):
		var earlier := Crowd.sample(level-1,150_000,0,0,0)
		var later := Crowd.sample(level,150_000,0,0,0)
		_check(later.base > earlier.base and later.paid <= earlier.paid, "each evolution increases the sampling scale")
	var prometheus := Crowd.sample(3,12_012_800,0,0,0)
	_check(prometheus.paid == 12_013 and prometheus.near == 900 and prometheus.far[0] == 11_113,
		"twelve million PROMETHEUS subscribers fill the outer flow at their normal sampling rate")
	var large := Crowd.sample(6,30_000_000_000,3_200_000_000,2_000_000_000,680_000_000)
	_check(large.near == 900 and large.paid == 17_284 and large.waiting == 132,
		"the full-scale workshop shares its GPU budget and keeps near and waiting simulation bounded")
	_check(large.far[0] > large.far[1] and large.far[1] > large.far[2] and large.far[2] > 0, "GPU budget represents each paying kind in proportion")
	var rare := Crowd.sample(6,80_000_000_000,1,1,0)
	_check(rare.far[1] == 1 and rare.far[2] == 1, "rare Agent kinds stay visible in a full human crowd")
	for kind in 3:
		var pool: MultiMesh = studio.argus.crowd.distant[kind].multimesh
		_check(pool.use_colors and pool.use_custom_data, "the orbit seeds have a separate channel from the crowd tint")
		var surface := pool.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
		var axes := 0
		for i in range(0,indices.size(),3):
			var a := points[indices[i]]
			var normal := (points[indices[i+1]]-a).cross(points[indices[i+2]]-a)
			if normal.length_squared() > 0.0:
				axes |= 1 << normal.abs().max_axis_index()
		var blocks := 5 if kind == 0 else 4
		_check(axes == 7 and points.size() <= blocks*7 and indices.size() <= blocks*18,
			"each distant silhouette retains faces on all three axes within its vertex and triangle budget")


func _scene_resize() -> void:
	studio.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT,Control.PRESET_MODE_KEEP_SIZE)
	for desk_size in [Vector2(944,560),Vector2(1152,900),Vector2(1920,648)]:
		studio.size = desk_size
		var area: Rect2 = studio.scene_area
		var viewport: Vector2 = Vector2(studio.frame.size)
		var overlay_scale: Vector2 = studio.overlay.scale
		_check(studio.image.get_rect().is_equal_approx(area) and viewport.is_equal_approx(area.size),
			"the 3D camera texture fills the entire scene area at %s" % desk_size)
		_check(studio.overlay.position.is_equal_approx(area.position) and is_equal_approx(overlay_scale.x,overlay_scale.y)
			and (studio.overlay.size*overlay_scale).is_equal_approx(area.size),
			"the overlay covers the resized frame with uniform text scale")
		var hint: Control = studio.camera_hint
		_check(hint.visible and hint.get_parent() == studio and hint.scale == Vector2.ONE
			and area.encloses(hint.get_rect()) and hint.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"the camera hint stays on the HUD and passes mouse input through")
		var border: Rect2 = studio.scene_panel
		var shop: Rect2 = studio.shop_area
		var status: Rect2 = studio.status_panel
		var admission: Rect2 = studio.buttons.admission.get_rect()
		var speed: Rect2 = studio.buttons.speed.get_rect()
		var gap: float = studio.PANEL_GAP
		_check(border.position.x == status.position.x and border.end.x == status.end.x
			and border.end.y+gap == status.position.y and border.end.x+gap == shop.position.x
			and studio.header_panel.end.y+gap == border.position.y
			and studio.header_panel.position == Vector2.ONE*studio.UI_MARGIN
			and desk_size.x-studio.header_panel.end.x == studio.UI_MARGIN
			and desk_size.y-status.end.y == studio.UI_MARGIN,
			"the four visible panel edges keep the same gutter")
		_check(admission.end.x == studio.status_area.end.x and speed.position.x == shop.position.x and speed.end.x == shop.end.x
			and shop.end.y+gap+studio.PANEL_RIM == speed.position.y,
			"each action uses the edges of its own column")
		var research: Rect2 = studio.research_marker
		var evolve: Rect2 = studio.evolve_marker
		_check(area.encloses(research) and area.encloses(evolve) and not research.intersects(evolve),
			"both actions and their text remain distinct inside the scene")
		_check(studio.buttons.research.size == studio.buttons.evolve.size,
			"research and evolution have the same hit area across window sizes")
	studio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _rack_growth() -> void:
	var yard = studio.argus
	yard.rack_layout.ensure(1_200)
	var layout: Array[Vector3i] = yard.rack_cells
	_check(layout.slice(0,6) == [Vector3i(1,0,1),Vector3i(2,0,1),Vector3i(1,0,2),Vector3i(2,0,2),Vector3i(1,1,2),Vector3i(2,1,2)],
		"compute growth opens a central square and raises its far row first")
	var occupied := {}
	for cell in layout:
		_check(cell.y == 0 or occupied.has(cell-Vector3i.UP), "an upper rack only arrives once its support is installed")
		occupied[cell] = true
	_check(occupied.size() == layout.size(), "the expanding campus uses every socket once")
	for cell in layout.slice(0,24):
		_check(cell.z > 0, "early growth leaves the service edge clear")

	yard.use_live_resource_scale = true
	yard.clear()
	var view: Dictionary = studio.world_view.duplicate()
	view.erase("compute_installations")
	view.capacity = 400.0
	view.used = 0.0
	view.locked = 0.0
	yard.apply(view)
	yard.advance(0.5)
	var expanded := view.duplicate()
	expanded.capacity = 850.0
	yard.apply(expanded)
	yard.advance(0.02)
	_check(yard.active_slots == 6 and yard.tower_heights[4] > 0.0 and yard.rack_flashes[4] == 0.0,
		"the new rear tier falls into place before its flash")
	for i in 35: yard.advance(0.02)
	_check(yard.tower_heights[4] == 0.0 and yard.rack_flashes[4] > 0.0 and yard.rack_flashes[5] > 0.0
		and yard.rack_flashes[0] == 0.0, "only the newly seated racks flash")
	yard.advance(0.5)
	_check(yard.rack_flashes[4] == 0.0 and yard.tower_loads[4].target == Vector2.ZERO,
		"the seating flash fades back to real utilization")

func _prometheus_expansion() -> void:
	var yard = studio.argus
	yard.clear()
	var economy := Economy.new(studio.session.catalog)
	var example: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/playtest-checkpoints.json")).presets.expanded.L4
	example.state.cash = 1e15
	example.state.capacity = 90_000_000.0
	_check(economy.restore(example), "the PROMETHEUS campus opens a save from before installations were counted")
	var view: Dictionary = studio.world_view.duplicate()
	view.merge(economy.view(),true)
	yard.apply(view)
	var first_bounds: AABB = yard.rack_bounds
	var first_count: int = yard.active_slots
	_check(yard.rack_drops.is_empty(), "loading a developed company keeps its installed racks on the ground")
	for i in 9:
		var before: int = yard.active_slots
		yard.apply(view.duplicate())
		_check(yard.rack_drops.is_empty(), "refreshing a quote alone does not stage a rack delivery")
		_check(economy.command({"type":"purchase","id":"L4/BUY/rack"}).ok, "the benchmark purchases a real capacity pack")
		view = view.duplicate()
		view.merge(economy.view(),true)
		yard.apply(view)
		var flight: MeshInstance3D = yard._flight_rack(before)
		_check(yard.active_slots-before == 4 and yard.rack_drops.size() == 4
			and flight.mesh == yard.towers[0].mesh and flight.visible
			and flight.position.y-yard._rack_position(before).y > 7.0,
			"each real PROMETHEUS delivery launches four of the same complete cylinders")
		yard.advance(1.3)
		_check(yard.settled_racks.multimesh.visible_instance_count == yard.active_slots-yard.INDIVIDUAL_RACKS,
			"all four cylinders become part of the permanent campus")
	_check(yard.active_slots == first_count+36, "nine purchases accumulate 36 permanent main devices")
	var reopened := Economy.new(studio.session.catalog)
	_check(reopened.restore(economy.export_state()) and reopened.view().compute_installations == yard.active_slots,
		"loading the save restores the installed fleet without replaying deliveries")
	var flooded := view.duplicate()
	flooded.compute_installations = 2_400
	yard.apply(flooded)
	_check(yard.active_slots == 2_400 and yard.rack_drops.size() == yard.RACK_WAVE_SIZE,
		"the campus grows past the former limit while bounding simultaneous flights")
	_check(yard.rack_bounds.size.x > first_bounds.size.x and yard.rack_bounds.size.y > first_bounds.size.y
		and yard.rack_bounds.size.z > first_bounds.size.z, "large campuses expand along all three dimensions")
	var first_drop := int(yard.rack_drops[0].slot)
	_check(yard._flight_rack(first_drop).visible and not yard._flight_rack(yard.active_slots-1).visible,
		"the active delivery wave reveals its cylinders in flight order")
	yard.advance(2.0)
	var further := flooded.duplicate()
	further.compute_installations += 4
	yard.apply(further)
	_check(yard.active_slots == 2_404 and yard._flight_rack(2_400).mesh == yard.towers[0].mesh,
		"deliveries still add complete main devices to a campus already containing thousands")
	yard.clear()
	yard.use_live_resource_scale = false

func _research_capacity_threshold() -> void:
	var desk = Scene.instantiate()
	root.add_child(desk)
	desk.set_process(false)
	var economy: Economy = desk.session.economy
	var save := economy.export_state()
	save.state.merge({"seats":1356,"capacity":1432,"cash":900.0,"pending":0,"paused":true},true)
	_check(economy.restore(save), "the reported ECHO capacity state is a valid save")
	desk.buttons.labtab.pressed.emit()
	var product: Dictionary = desk.rows[0]
	_check(desk.live.free == 76 and product.capacity == 61 and product.running_capacity == 1417
		and product.migration_capacity == 1601 and product.required_capacity == 1601 and desk.buttons.row0.disabled,
		"the product is blocked by post-research subscription load despite idle capacity covering its lock")
	_check(desk._scene_action_blocker(product) == "完工需总算力 1601 · 差 169"
		and desk.buttons.row0.tooltip_text.contains("锁定 61 算力")
		and desk.buttons.row0.tooltip_text.contains("当前总算力 1432 · 还差 169 算力"),
		"both research entry points explain the missing compute")
	save.state.seats = 1410
	_check(economy.restore(save), "the running-capacity fixture restores")
	desk._refresh()
	var engine := economy._job_quote("research","L1/RES/engine")
	_check(desk._scene_action_blocker(engine) == "开工需总算力 1448 · 差 16",
		"the UI distinguishes a lock that does not fit from the post-research requirement")
	save.state.seats = 1356
	for capacity in [1600,1601]:
		save.state.capacity = capacity
		_check(economy.restore(save), "the capacity-boundary fixture restores")
		desk._refresh()
		_check(desk.buttons.row0.disabled == (capacity == 1600),
			"the minimum total capacity is enforced without changing the lock")
	desk.free()

func _orbital_installations() -> void:
	var fleet := preload("res://preview/orbital_installations.gd").new()
	root.add_child(fleet)
	for level in range(7,10):
		var standard := [5,6,8][level-7] as int
		fleet.apply({"level":level,"compute_installations":260})
		var before: int = fleet.multimesh.visible_instance_count
		fleet.apply({"level":level,"compute_installations":260+standard})
		_check(fleet.multimesh.visible_instance_count == before, "orbital orders reveal new devices in flight order")
		fleet.advance(0.01,Vector2.ONE)
		var pose: Transform2D = fleet._flight_pose(before,0.01/fleet.FLIGHT)
		_check(fleet.multimesh.visible_instance_count > before and pose.origin.y < fleet.positions[before].origin.y-40.0,
			"the actual new orbital device enters well above its berth")
		fleet.advance(2.0,Vector2.ONE)
		_check(fleet.multimesh.visible_instance_count == before+standard and fleet.seated == before+standard,
			"all delivered orbital devices remain in their permanent banks")
	fleet.free()

func _compute_banks() -> void:
	# L08's three grounds, L09's uneven ring and L10's two stellar tracks.
	for counts in [Vector3i(21,21,21),Vector3i(29,23,21),Vector3i(14,14,24)]:
		var total: int = counts.x+counts.y+counts.z
		var load := ComputeLoad.new()
		load.retarget(Vector2(1.0,2.0)/total,true)
		var channels := {}
		var first_colors: Array[Color] = []
		for bank in 3:
			for slot in counts[bank]:
				var index := ComputeLoad.bank_index(counts,bank,slot)
				channels[index] = true
				if slot == 0: first_colors.append(load.pixel_light(index,total,0.5))
		_check(channels.size() == total and channels.has(total-1), "each installed blade has a distinct slot in the shared load")
		_check(first_colors[0].is_equal_approx(ComputeLoad.SERVICE)
			and first_colors[1].is_equal_approx(ComputeLoad.RESEARCH)
			and first_colors[2].is_equal_approx(ComputeLoad.IDLE), "small loads are counted once across the three banks")


func _check_knowledge_installation(generation: int) -> void:
	var plant = studio.argus.knowledge
	var label := "L%02d knowledge storage" % generation
	if plant.frames.size() != 3 or plant.carriers.size() != 21:
		failures.append(label + " requires three frames and 21 carriers")
		return
	var tube: MeshInstance3D = plant.frames[0]
	var shell := tube.get_active_material(1) as ShaderMaterial
	_check(shell != null and shell.shader == CrystalGlass, label + " retains the transparent envelope")
	var seen_nodes := {}
	var seen_slots := {}
	for core: MeshInstance3D in plant.carriers:
		_check(core.get_aabb().has_volume() and core.get_active_material(0) is StandardMaterial3D,
			label + " has solid charge geometry")
		var frame_index: int = plant.frames.find(core.get_parent())
		var socket := [frame_index, core.mesh, core.transform.origin]
		if frame_index < 0 or seen_nodes.has(core) or seen_slots.has(socket):
			failures.append(label + " has a detached or duplicate carrier")
			return
		seen_nodes[core] = true
		seen_slots[socket] = true

	var distributions := [[3,0,0], [7,0,0], [7,1,0], [7,7,0], [7,7,1], [7,7,7]]
	distributions.append(distributions[0]) # After saturation, return to opening stock.
	var live_count: int = studio.argus._plate_count(studio.world_view)
	for expected: Array in distributions:
		var count: int = expected[0] + expected[1] + expected[2]
		plant.show_count(count)
		var observed := [0, 0, 0]
		for i in plant.carriers.size():
			var core: MeshInstance3D = plant.carriers[i]
			var visible := core.is_visible_in_tree()
			_check(visible == (i < count), "%s at %d carriers: visibility of #%d" % [label, count, i])
			if visible:
				observed[plant.frames.find(core.get_parent())] += 1
		_check(observed == expected, "%s at %d carriers: expected %s, saw %s" % [label, count, expected, observed])
	if generation in [3, 6, 7]:
		_check_optical_motion(plant, generation)
	plant.show_count(live_count)


func _check_optical_motion(plant, generation: int) -> void:
	plant.show_count(3)
	plant.animate(0, false, false, 0, 0)
	for ray in plant._signals:
		_check(not ray.visible, "optics are idle without service or research")
	var test_phase := 0.89 / float(plant.SIGNAL_HZ)
	plant.animate(test_phase, true, generation == 3, 0, 0)
	var first: MeshInstance3D = plant._signals[0]
	_check(first.visible, "the installed instrument responds to its work state")
	if generation == 3:
		var end := first.position
		plant.animate(0.0, true, true, 0, 0)
		_check(first.position.distance_to(end) > 0.4, "the reader sweeps the fiche surface")
	elif generation == 6:
		var second: MeshInstance3D = plant._signals[1]
		_check(second.visible and second.position.distance_to(first.position) > 1.0,
			"both branches carry the split pulse to separate outputs")
	else:
		var addressed: Vector3 = plant.poses[0] * plant.carriers[2].position
		for i in 2:
			var beam: MeshInstance3D = plant._signals[i]
			var end := beam.transform * (Vector3.UP * 0.5)
			_check(beam.visible and end.is_equal_approx(addressed), "both beams meet in the addressed layer")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)


func _press(key: String) -> bool:
	var button: Button = studio.buttons.get(key)
	if button == null or button.disabled:
		failures.append("Expected available control " + key)
		return false
	button.pressed.emit()
	return true


func _capacity_scale() -> void:
	var yard = studio.argus
	var original: bool = yard.use_live_resource_scale
	yard.use_live_resource_scale = true
	for sample in [[0.0,0],[40.0,1],[156.0,2],[400.0,4],[850.0,6],[10000.0,15]]:
		_check(yard._bay_count(sample[0]) == sample[1], "the current workshop maps capacity %s to its expected rack count" % sample[0])
	yard.use_live_resource_scale = original


func _echo() -> void:
	_check(studio.live.model.name == "ECHO" and studio.live.pending == 25 and studio.live.cash == 840, "staged opening state")
	_check(studio.live.pending_reason == "capacity" and studio.buttons.research.disabled, "initial compute bottleneck")
	_check(studio._order_level(studio.rows[0]) == 0 and studio._order_level(studio.rows[1]) == 1
		and studio._order_level(studio.rows[2]) == 0, "purchase levels use existing purchases independently of list position")
	_check(studio.buttons.row0.tooltip_text.contains("购入后总算力 40 → 156"),
		"the capacity tooltip projects the result of the quoted purchase")
	_check(studio._header_value([76.8],1.0) == "76.8", "the income rate has no redundant positive sign")
	_check(studio._status_text().begins_with("营业中") and studio._status_text().contains("算力不足"),
		"an open business still names its state when users wait for compute")
	_press("admission")
	_check(studio.live.paused and studio.live.pending_reason == "paused", "pause changes waiting reason")
	_check(studio._status_text().begins_with("已停业") and studio._status_text().contains("现有订阅照常结算"),
		"the closure status describes the effect on existing subscribers")
	_press("row0")
	_check(studio.live.cash == 725 and studio.live.capacity == 156 and studio.live.free == 116, "rack payment and free capacity")
	_check(studio._order_level(studio.rows[0]) == 1 and studio._order_level(studio.rows[1]) == 1,
		"a purchase raises only that item's level")
	_check(studio.receipt.begins_with("支出 ¥115") and studio.popup == "扩容 116"
		and studio.buttons.row0.tooltip_text.contains("购入后总算力 156 → 272"),
		"purchase feedback names the paid amount and the next quote uses the expanded capacity")
	_check(studio.live.pending == 25 and studio.live.humans == 40 and studio.live.revenue == 128, "paused customers do not pay after expansion")
	_press("admission")
	_check(not studio.live.paused and studio.live.pending == 0 and studio.live.humans == 65 and studio.live.revenue == 208, "reopening admits 25 humans")
	_check(studio._status_text().begins_with("营业中") and studio._status_text().contains("新增付费用户"),
		"the action receipt remains secondary to the business state")

	_press("labtab")
	_check(studio.research_tab and studio.order_scroll.scroll_vertical == 0 and studio.rows[0].name == "三句连续问答", "research catalog starts with the current product")
	var first: Dictionary = studio.rows[0].duplicate(true)
	_check(first.cash == 178 and first.capacity == 61 and first.duration == 37, "research row carries the actual quote")
	_check(studio._order_level(first) == 0, "uncompleted research starts at level zero")
	_check(studio.order_content.custom_minimum_size.y == studio.rows.size()*studio.ROW_H, "the scroll surface contains all research orders")
	_check(studio.buttons.row3.tooltip_text.begins_with(studio.rows[3].description), "the lower row describes its actual project")
	_press("row0")
	_check(studio.live.job.get("id") == first.id and studio.live.locked == 61 and studio.world_view.running, "research button opens the one lab")
	_check(studio._order_level(studio.rows[0]) == 0, "starting research keeps its current level")
	var notes: Array = studio.event_feed.notices
	_check(notes.is_empty() and studio.event_strip.card_count() == 0 and studio.popup.is_empty(),
		"starting research leaves its progress on the action control")
	_check(studio.buttons.research.disabled and studio.buttons.evolve.disabled, "busy slot blocks a second action and publication")
	if not failures.is_empty(): return
	var finish: float = studio.live.job.ends - studio.live.time
	studio._process(finish / 2)
	_check(not studio.live.job.is_empty() and studio.live.cash > 547, "subscribers keep paying during research")
	_check(is_equal_approx(studio._action_progress(studio.live.job),0.5), "the scene button uses the actual elapsed research time")
	_check(notes.is_empty(), "ongoing research leaves the event strip empty")
	studio._process(finish / 2)
	_check(studio.live.job.is_empty() and studio.live.locked == 0 and not studio.world_view.running, "natural completion unlocks the drawing and UI")
	_check(studio._order_level(studio.rows[0]) == 1, "completed research reaches level one")
	_check(studio._action_progress(studio.live.job) == 0.0, "the completed research clears its button fill")
	_check(studio.live.iq == 13 and studio.live.humans == 132 and studio.live.pending == 12, "completion gives the actual workload and demand")
	studio._refresh()
	_check(notes.size() == 1 and notes[0].tags == {"研究完成": EventPalette.Tone.COMPLETION} and notes[0].title == "三句连续问答"
		and notes[0].timer.is_empty() and notes[0].detail == "智能 10 → 13 · 释放算力 61",
		"research posts one result at completion")
	var dismiss: Button = studio.event_strip.find_child("Dismiss", true, false)
	_check(dismiss != null and studio.event_strip.size.x <= 222 and studio.event_strip.size.y == studio.scene_area.size.y-24,
		"a completed result can be dismissed from the narrow full-height list")
	if dismiss != null:
		dismiss.pressed.emit()
	studio._refresh()
	_check(notes.is_empty() and studio.event_strip.card_count() == 0, "closing the last result keeps it dismissed")


func _system_notice() -> void:
	studio._jump(1)
	var state: Dictionary = studio.session.economy.export_state()
	state.state.cash = 1e6
	_check(studio.session.economy.restore(state), "fund the recovery policy")
	studio._reset_view()
	studio._refresh()
	var egg: Dictionary
	for item: Dictionary in studio.live.purchases:
		if item.id == "L2/BUY/egg": egg = item
	if egg.is_empty():
		_check(false, "the recovery policy is listed")
		return
	studio._act(egg,"purchase")
	var notes: Array = studio.event_feed.notices
	_check(notes.size() == 1 and notes[0].tags == {"订阅恢复中": EventPalette.Tone.RISK}
		and notes[0].timer.end-notes[0].timer.start == 180.0, "the system recovery has its own countdown")
	_check(studio.event_strip.find_child("Dismiss", true, false) == null, "a live recovery cannot be closed")
	studio.event_feed.dismiss("recovery")
	studio._process(60.0)
	_check(notes.size() == 1 and studio.event_strip.find_child("Dismiss", true, false) == null,
		"recovery stays non-dismissible as the timer advances")
	studio._process(30.0)
	_check(studio.event_strip.card_count() == 1 and not studio.live.policy.is_empty(), "closing the recovery cannot bypass the UI rule")
	studio._process(90.0)
	studio._refresh()
	_check(notes.size() == 1 and notes[0].tags == {"订阅已恢复": EventPalette.Tone.OPPORTUNITY} and notes[0].timer.is_empty()
		and notes[0].detail == "全体单客订阅费提高 5%" and studio.event_strip.find_child("Dismiss",true,false) != null,
		"the system settles the timer as a dismissible text notice")
	studio._jump(2)
	_check(notes.is_empty() and studio.event_strip.card_count() == 0, "a trial jump starts a fresh notice stack")


func _notice_layout() -> void:
	var feed = studio.event_feed
	var strip = studio.event_strip
	var toggle: Button = strip.find_child("EventListToggle",true,false)
	feed.clear()
	feed._post("brief",0,{"研究完成": EventPalette.Tone.COMPLETION},"短标题","智能 10 → 13",{})
	feed._post("long",3,EventPalette.WORLD_TAGS[EventPalette.Tone.RISK],"某个很长很长的世界事件标题需要显示完整",
		"这条事件通知包含一段很长的正文，换行后仍然可以阅读最后一句，采购报价也会在当前条件得到更新。",
		{"start":0.0,"end":300.0},EventPalette.Tone.RISK,"",
		{"story":"这个测试背景应该与数值分开。","effect_lines":[
			{"impact":EventPalette.World.Impact.RISK,"text":"人类订阅收入降低 6%"},
			{"impact":EventPalette.World.Impact.OPPORTUNITY,"text":"工程研究价格降低 12%"},
		]})
	strip.sync(feed,0.0)
	for frame in 4: await process_frame
	var mixed: Dictionary = strip._cards.long
	_check(mixed.tags == {"风险":EventPalette.Tone.RISK} and mixed.losses.text.contains("降低 6%")
		and mixed.gains.text.contains("降低 12%") and mixed.story.text.begins_with("背景"),
		"mixed events keep their risk label and separate impacts from story")
	var compact_height: float = mixed.panel.size.y
	_check(compact_height < 82 and mixed.clock.visible and not mixed.story.visible
		and not mixed.losses.visible and not mixed.gains.visible and not mixed.detail.visible,
		"collapsed world cards keep the clock and reserve economic effects for details")
	mixed.details.pressed.emit()
	for frame in 4: await process_frame
	_check(mixed.story.visible and mixed.losses.visible and mixed.gains.visible and mixed.panel.size.y > compact_height, "expansion reveals background and the full effects")
	mixed.details.pressed.emit()
	for frame in 4: await process_frame
	_check(toggle.text.contains("2") and strip.occupied_rect().size.y > toggle.size.y, "expanded label counts both cards")
	toggle.button_pressed = false
	_check(toggle.text.contains("2") and strip.occupied_rect().size == toggle.size, "collapse keeps the count and just the label")
	feed.dismiss("brief")
	strip.sync(feed,0.0)
	_check(toggle.text.contains("1") and strip.card_count() == 1, "closed notices leave the count even while collapsed")
	toggle.button_pressed = true
	feed._post("closing",3,EventPalette.WORLD_TAGS[EventPalette.Tone.RISK],"限时事件","报价窗口",
		{"start":0.0,"end":300.0},EventPalette.Tone.RISK)
	strip.sync(feed,0.0)
	_check(strip._header_flash.visible and strip._cards.closing.flash.visible, "new world events animate in the list and the header")
	for frame in 4: await process_frame
	feed._remove("closing")
	strip.sync(feed,300.0)
	_check(not strip._cards.has("closing") and strip._ending.size() == 1,
		"expiry removes the interactive card and leaves a brief closing notice")
	await create_timer(0.9).timeout
	_check(strip._ending.is_empty(), "closing notices disappear after their animation")
	for index in 12:
		feed._post("stack:%d" % index,0,{"研究完成": EventPalette.Tone.COMPLETION},"研究结果","智能 1300 → 1690 · 释放算力 8.12万",{})
	strip.sync(feed,0.0)
	for frame in 4: await process_frame
	_check(is_equal_approx(strip.occupied_rect().end.y,studio.scene_area.end.y-12),
		"long event lists extend to the bottom of the workshop")
	_check(strip._scroll.get_v_scroll_bar().visible, "overflow is scrollable")


func _combined_expansion() -> void:
	# TALOS recruits users and adds capacity with one order; its new equipment must appear too.
	studio._jump(4)
	for idx in studio.rows.size():
		var item: Dictionary = studio.rows[idx]
		if not str(item.id).ends_with("/escrow"): continue
		if not _fund(item.cash): return
		var capacity: float = studio.live.capacity
		var installed: int = studio.argus.active_slots
		if not _press("row" + str(idx)): return
		_check(studio.live.capacity > capacity and studio.argus.active_slots > installed, "combined capacity order installs visible equipment")
		studio._jump(0)
		return
	failures.append("Missing TALOS combined capacity order")


func _agents_and_return() -> void:
	var echo_cash: float = studio.live.cash
	for pair in [[5, 1], [9, 4]]:
		var level: int = pair[0]
		var generation: int = pair[1]
		studio.buttons.model.pressed.emit()
		studio.model_menu.find_child("Model%d" % level, true, false).pressed.emit()
		_check(studio.live.level == level and studio.world_view.level == level, "menu switches to the chosen scale")
		_check(studio.rows[1].id.ends_with("/agent" + str(generation + 1)), "the current generation's agent affordance is near the top")
		var previous_count := int(studio.live.agents[generation].count)
		var previous_humans := int(studio.live.humans)
		var previous_revenue := float(studio.live.revenue)
		_press("row1")
		_check(previous_count == 0 and studio.live.agents[generation].count > 0, "first paying A" + str(generation + 1))
		_check(studio.live.humans == previous_humans and studio.live.revenue > previous_revenue, "agent payment increases income while human count holds")
		_check(studio.world_view.agent_counts[generation] == studio.live.agents[generation].count and studio.event_kind == "agent", "published world receives actual paying population")
		if generation == 4:
			_check(studio.live.humans > 8_000_000_000 and studio.buttons.evolve.disabled, "terminal model supports human growth past the former global limit")
	studio.buttons.model.pressed.emit()
	studio.model_menu.find_child("Model5", true, false).pressed.emit()
	_check(studio.live.agents[1].count > 0, "purchased A2 contract survives revisiting HYDRA")
	studio.buttons.model.pressed.emit()
	studio.model_menu.find_child("Model0", true, false).pressed.emit()
	_check(studio.live.cash == echo_cash and studio.live.iq == 13 and studio.live.pending == 12, "ECHO resumes its last transaction")


func _fund(cost: float) -> bool:
	if cost > studio.live.cash:
		if studio.live.revenue <= 0:
			failures.append("expected a paying company while preparing evolution")
			return false
		studio._process(ceilf((cost - float(studio.live.cash)) * 60.0 / float(studio.live.revenue)) + 1.0)
	return true


func _publish() -> void:
	# Finish enough separate studies to publish without a permit.
	for slot in [1, 2, 3]:
		if not _expand_while_paused(): return
		_press("labtab")
		if not _fund(studio.rows[slot].cash) or not _press("row" + str(slot)): return
		if not _finish_job(): return
	if not _expand_while_paused(): return
	if not _fund(studio.live.evolution.cash): return
	var evolution: Dictionary = studio.live.evolution
	var previous_iq: float = studio.live.iq
	_check(studio.buttons.evolve.tooltip_text.contains(studio._n(evolution.required_capacity)),
		"evolution exposes the separate total compute requirement before starting")
	var cues: Array[String] = []
	var on_salute := func(id: String, _level: int): cues.append(id)
	studio.crowd_salute_started.connect(on_salute)
	var notes: Array = studio.event_feed.notices
	var completed_research := notes.duplicate(true)
	if not _press("evolve"): return
	_check(notes == completed_research and studio.popup.is_empty(),
		"starting evolution adds no notice to the existing completions")
	_check(studio.live.locked > 0 and studio.live.model.name == "ECHO", "publication locks the laboratory and keeps ECHO online")
	_check(studio.buttons.research.disabled and studio.buttons.evolve.disabled, "publication blocks both scene buttons while running")
	var remaining: float = studio.live.job.ends-studio.live.time
	studio._process(remaining/2.0)
	_check(is_equal_approx(studio._action_progress(studio.live.job),0.5), "publication fills its scene button using elapsed job time")
	_check(notes == completed_research, "ongoing evolution adds no notice")
	_check(cues.is_empty(), "starting evolution does not celebrate its completion")
	if not _finish_job(): return
	_check(notes.size() == completed_research.size() + 1 and notes.slice(0, -1) == completed_research
		and notes.back().tags == {"进化完成": EventPalette.Tone.COMPLETION} and notes.back().timer.is_empty()
		and str(notes.back().title).begins_with("HERMES"), "publication appends one notice at completion")
	_check(notes.back().detail == "智能 %s → %s · 释放算力 %s" % [
		studio._n(previous_iq), studio._n(studio.live.iq), studio._n(evolution.capacity),
	], "model publication names the old and new intelligence and the freed capacity")
	_check(studio.live.model.name == "HERMES" and studio.world_view.level == 1 and studio.event_kind == "evolve", "publication refits the shared facility")
	_check(cues.is_empty() and studio.release.waiting_for_startup() and studio.argus.hardware_level == 0,
		"publication keeps the old hardware on screen for its rundown")
	studio._advance_argus(0.8)
	_check(studio.argus.hardware_level == 0 and studio.argus.towers[0].scale.y < 0.1,
		"the old rack folds into its socket before the new model is installed")
	studio._advance_argus(0.11)
	_check(not studio.world.visible and studio.argus.hardware_level == 1 and studio.argus.towers[0].scale.y < 0.1,
		"the new rack enters from the same socket and keeps the open 3D view")
	studio._advance_argus(0.99)
	_check(studio.release.boot_strength() > 0.0 and studio.argus.towers[0].scale.y > 0.8 and cues.is_empty(),
		"the new rack reaches full size and lights before the crowd reacts")
	studio._advance_argus(0.35)
	_check(cues == [evolution.id] and studio.world.salute.is_release, "publication gives the new model a single release salute")
	studio.crowd_salute_started.disconnect(on_salute)
	var words: Array[String] = []
	var speakers: Array[int] = []
	for i in 68:
		studio._advance_argus(0.025)
		for line: Dictionary in studio.dialogue.lines:
			if words.has(line.text): continue
			words.append(line.text)
			speakers.append(line.id)
	_check(words == ["“好！”","“再来一句！”"] and speakers[0] != speakers[1],
		"natural HERMES release plays the main exchange with two different actors")
	studio._process(2)
	_check(studio.world.view.level == 1 and not studio.release.active(), "the new scene remains visible after its transition")
	var close_buttons: Array[Node] = studio.event_strip.find_children("Dismiss", "Button", true, false)
	_check(close_buttons.size() == notes.size(), "each result can be dismissed independently")
	if close_buttons.size() == notes.size() and not close_buttons.is_empty():
		close_buttons.back().pressed.emit()
	studio._refresh()
	_check(notes == completed_research, "dismissing an evolution leaves earlier research results visible")


func _late_publication_cue() -> void:
	var cues: Array[String] = []
	var on_salute := func(id: String, _level: int): cues.append(id)
	studio.crowd_salute_started.connect(on_salute)
	studio._jump(6)
	var release_id: String = studio.live.evolution.id
	# A live query can first observe the new model outside the regular tick.
	studio.session.visit(7)
	studio._refresh()
	_check(cues.is_empty() and studio.release.orbital() and int(studio.world.view.level)==6 and not studio.dialogue.busy(),
		"late publication waits for the destination scene")
	studio.world.salute.enqueue("purchase during transition")
	studio._process(0.8)
	_check(cues.is_empty(), "a purchase during the cut waits behind the release")
	studio._process(0.6)
	_check(cues.is_empty() and studio.world.visible and int(studio.world.view.level)==7,
		"the optical handoff reveals the destination before playing the salute")
	studio._process(1.35)
	_check(cues == [release_id] and studio.world.salute.is_release, "the release starts after the destination powers up")
	studio._process(Salute.DURATION)
	_check(cues == [release_id,"purchase during transition"] and not studio.world.salute.is_release,
		"queued purchases resume with purchase dialogue")
	studio._jump(8)
	studio.session.visit(9)
	studio._refresh()
	_check(studio.release.orbital() and studio.image.material != null, "late release installs its own optical pass")
	studio._advance_argus(0.55)
	studio._jump(2)
	_check(cues.size() == 2 and studio.world.salute.age < 0 and not studio.release.active() and studio.image.material == null
		and studio.argus.hardware_level == 2,
		"a preset jump clears the optical transition and starts no release cue")
	studio.crowd_salute_started.disconnect(on_salute)


func _expand_while_paused() -> bool:
	if not studio.live.paused and not _press("admission"):
		return false
	_press("buytab")
	return _fund(studio.rows[0].cash) and _press("row0")


func _finish_job() -> bool:
	if studio.live.job.is_empty():
		failures.append("Order did not start its research job")
		return false
	studio._process(float(studio.live.job.ends) - float(studio.live.time))
	return true
