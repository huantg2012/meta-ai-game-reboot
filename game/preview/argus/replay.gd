extends RefCounted
## Replays the ordinary purchase, research, admission and camera inputs against the L3 checkpoint.
const Sampler = preload("res://preview/studio_sampling.gd")
const Session = preload("res://preview/studio_session.gd")
const FPS := 20
const FRACTIONS_PER_CUE := 2

var desk
var helper := Sampler.new()
var folder: String
var sequence: int
var records: Array[Dictionary] = []
var scale_records: Array[Dictionary] = []

func capture(control: Control, path: String) -> bool:
	desk = control
	helper.desk = desk
	folder = path
	if DirAccess.make_dir_recursive_absolute(path.path_join("frames")) != OK:
		return false
	desk._open_argus_shift()
	if not await _trade_sequence():
		push_error("ARGUS art replay failed during purchasing or admission")
		return false
	if not await _research_sequence():
		push_error("ARGUS art replay failed during research or camera operation")
		return false
	if not await _publication_sequence():
		push_error("ARGUS art replay failed during model publication")
		return false
	if not await _scale_sequence():
		push_error("ARGUS art replay failed during scale or large-window acceptance")
		return false
	var file := FileAccess.open(folder.path_join("states.json"),FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"fps":FPS,"frames":sequence,"states":records,"large_window":scale_records},"	")+"
")
	print("ARGUS verified %d key states, %d large-window states, and %d frames." % [records.size(),scale_records.size(),sequence])
	return true

func _trade_sequence() -> bool:
	if not await _beat(24,"01-operating",12): return false
	desk.buttons.admission.pressed.emit()
	if not desk.live.paused or not helper._buy("strike"): return false
	if not await _beat(23,"02-paused",6): return false
	var pending: int = desk.live.pending
	if pending <= 0 or not helper._fund(desk.rows[0].cash): return false
	var capacity: float = desk.live.capacity
	desk._order(0)
	if desk.live.capacity <= capacity or desk.live.pending != pending: return false
	if not await _beat(28,"03-installing",3): return false
	desk.buttons.admission.pressed.emit()
	if desk.live.paused or desk.live.pending >= pending: return false
	if not await _beat(28,"04-admitted",6): return false
	if not helper._fund(desk.rows[2].cash): return false
	var fee: float = desk.live.fee
	desk._order(2)
	if desk.live.fee <= fee: return false
	return await _beat(22,"05-fee",6)

func _research_sequence() -> bool:
	var study: Dictionary = desk._quick_item()
	if not helper._prepare_job(study.id,false,"rack"): return false
	desk.buttons.research.pressed.emit()
	if desk.live.job.get("id") != study.id or desk.live.locked <= 0: return false
	if not await _beat(22,"06-locked",4): return false
	desk.speed = 2
	if not await _beat(48,"07-running",30): return false
	desk.speed = 0
	helper._step(float(desk.live.job.ends)-float(desk.live.time)-0.35)
	if not await _beat(26,"08-delivered",8): return false
	if not desk.world_view.product_learned or desk.live.locked != 0: return false

	var original: Vector2 = desk.argus.target_orbit
	_drag(Vector2(260,23))
	if desk.argus.target_orbit.distance_to(original) < 5: return false
	if not await _beat(21,"09-orbit",17): return false
	_mouse_button(MOUSE_BUTTON_WHEEL_UP,true)
	_mouse_button(MOUSE_BUTTON_WHEEL_UP,false)
	if desk.argus.target_zoom >= 1.0: return false
	if not await _beat(18,"10-zoom",16): return false
	_mouse_button(MOUSE_BUTTON_MIDDLE,true)
	_mouse_button(MOUSE_BUTTON_MIDDLE,false)
	if desk.argus.target_orbit != desk.argus.CAMERA_HOME: return false
	return await _beat(10)

func _publication_sequence() -> bool:
	while desk.live.iq < desk.live.evolution.min_iq:
		var study: Dictionary = desk._quick_item()
		if study.is_empty() or not helper._prepare_job(study.id,false,"rack"): return false
		desk._quick_research()
		if desk.live.job.is_empty(): return false
		helper._finish_job()
	if not helper._prepare_job(desk.live.evolution.id,true,"rack"): return false
	desk.buttons.evolve.pressed.emit()
	if desk.live.job.get("kind") != "evolve": return false
	var runtime := float(desk.live.job.ends)-float(desk.live.time)
	helper._step(runtime*0.77)
	if not await _beat(22,"11-publishing",7): return false
	helper._step(float(desk.live.job.ends)-float(desk.live.time)-0.35)
	if not await _beat(22,"12-published",12): return false
	return desk.live.level == 3 and not desk.argus.visible

func _scale_sequence() -> bool:
	# Start a separate real run and use the same renderer at a common desktop size.
	desk.get_window().size = Vector2i(1920,1080)
	desk.session = Session.new()
	if not desk.session.open(): return false
	desk._refresh()
	desk._open_argus_shift()
	for i in 8: await desk.get_tree().process_frame
	if desk.get_window().size != Vector2i(1920,1080) or desk.frame.size.x < 1400: return false
	desk.argus.home()
	_settle(2.0)
	var first_distance: float = desk.argus.distance
	var first_slots: int = desk.argus.active_slots
	var first_stock: int = desk.argus.visible_stock
	var first_archive: int = desk.argus._plate_count(desk.world_view)
	if not await _large_shot("large-opening"): return false
	desk._order(0)
	_settle(2.0)
	if desk.argus.visible_stock >= first_stock: return false
	if not await _large_shot("large-spent"): return false
	for i in 23:
		if not helper._buy("rack"): return false
	for key in ["strike","civic","civic","civic","market"]:
		if desk.live.humans>=150_000: break
		if not helper._buy(key): return false
	for key in ["product","signal","reason","value"]:
		var study := helper._quote(key,true)
		if not helper._prepare_job(study.id,false,"rack"): return false
		desk._act(helper._quote(key,true),"research")
		if desk.live.job.is_empty(): return false
		helper._finish_job()
	if not helper._fund(48_000_000): return false
	_settle(2.6)
	if desk.live.humans < 150_000 or desk.argus.distance <= first_distance or desk.argus.active_slots <= first_slots: return false
	if desk.argus.rack_bounds.size.z < 4 or desk.argus.rack_bounds.size.y < 5: return false
	if desk.argus._plate_count(desk.world_view) <= first_archive or desk.argus.visible_stock <= first_stock: return false
	var crowd = desk.argus.crowd
	var expected := crowd.sample(desk.live.level,desk.live.humans,0,0,desk.live.pending) as Dictionary
	if crowd.airborne != 0 or expected.paid <= expected.near or crowd.payer_count() != expected.paid: return false
	if not await _large_shot("large-expanded"): return false
	_drag(Vector2(440,70))
	_settle(2.0)
	return await _large_shot("large-rotated")

func _settle(seconds: float) -> void:
	for i in ceili(seconds*20):
		desk._advance_argus(0.05)

func _large_shot(name: String) -> bool:
	if not await desk._save_frame(folder.path_join(name+".png")): return false
	scale_records.append(_describe(name+".png"))
	return true

func _beat(frames: int, label: String = "", keyframe: int = 0) -> bool:
	var elapsed := 1.0/FPS
	for i in frames*FRACTIONS_PER_CUE:
		desk.clock += elapsed
		desk._tick(elapsed)
		desk._advance_argus(elapsed)
		var filename := "%03d.png" % sequence
		if not await desk._save_frame(folder.path_join("frames").path_join(filename)): return false
		sequence += 1
		if i == keyframe*FRACTIONS_PER_CUE and not label.is_empty():
			if DirAccess.copy_absolute(folder.path_join("frames").path_join(filename),folder.path_join(label+".png")) != OK:
				return false
			records.append(_describe(label+".png"))
	return true

func _describe(filename: String) -> Dictionary:
	var row := {"file":filename,"model":desk.live.model.name,"viewport":[desk.frame.size.x,desk.frame.size.y]}
	for key in ["cash","fee","revenue","humans","pending","paused","capacity","used","locked","iq","job"]:
		row[key] = desk.live[key]
	if desk.argus.visible:
		var art: Node3D = desk.argus
		row["crowd"] = art.crowd.multimesh.visible_instance_count
		row["distant"] = art.crowd.distant_count
		row["airborne"] = art.crowd.airborne
		row["yaw"] = art.orbit.x
		row["distance"] = art.distance
		row["racks"] = art.active_slots
		row["stock_units"] = art.visible_stock
		row["archive_plates"] = art._plate_count(desk.world_view)
	return row

func _center() -> Vector2:
	return desk.get_window().get_final_transform() * desk.image.get_global_rect().get_center()

func _mouse_button(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = _center()
	event.global_position = event.position
	desk.get_window().push_input(event)

func _drag(delta: Vector2) -> void:
	_mouse_button(MOUSE_BUTTON_LEFT,true)
	var move := InputEventMouseMotion.new()
	move.position = _center()+delta
	move.global_position = move.position
	move.relative = delta
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	desk.get_window().push_input(move)
	_mouse_button(MOUSE_BUTTON_LEFT,false)
