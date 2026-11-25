extends RefCounted
## Each chapter is an independent, memory-only replay through the ordinary catalog and controls.
const Session = preload("res://preview/studio_session.gd")

var desk
var folder: String
var prefix: String
var records: Array[Dictionary] = []

func capture(studio: Control, path: String) -> bool:
	desk = studio
	folder = path
	if DirAccess.make_dir_recursive_absolute(path) != OK: return false
	for level in desk.models.size():
		if not _open_chapter(level): return false
		var success: bool = await _chapter(level)
		if not success:
			push_error("Sampling stopped at " + prefix)
			return false
	var file := FileAccess.open(path.path_join("samples.json"), FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(records, "\t", false) + "\n")
	print("Captured %d playable states across ten generations." % records.size())
	return true

func _open_chapter(level: int) -> bool:
	desk.session = Session.new()
	if not desk.session.open(): return false
	if level > 0 and not desk.session.visit(level): return false
	desk.research_tab = false
	desk.order_scroll.scroll_vertical = 0
	desk.shutter = 0
	desk.speed = 0
	desk.clock = 1.0
	_clear_feedback()
	desk._refresh()
	prefix = "%02d-%s" % [level + 1, str(desk.live.model.name).to_lower()]
	return true

func capture_workplaces(studio: Control, path: String) -> bool:
	desk = studio
	if DirAccess.make_dir_recursive_absolute(path) != OK: return false
	# Seven six-second takes. At two seconds the player buys the tier's featured order at 1×.
	for level in range(7):
		if not _open_chapter(level) or not _buy("rack"): return false
		var key: String = desk.FOCUS_BUYS[level]
		var order := _quote(key)
		if not _fund(order.cash): return false
		_clear_feedback()
		for frame_index in 60:
			if frame_index == 20:
				desk._order(1)
				if _quote(key).count != order.count + 1: return false
			_step(0.1)
			desk._advance_argus(0.1)
			var filename := "%03d.png" % (level * 60 + frame_index)
			if not await desk._save_frame(path.path_join(filename)): return false
	print("Captured seven live orders in the shared facility at 10 frames per second.")
	return true

func _chapter(level: int) -> bool:
	var compute := "stellar" if level == 9 else "rack"
	var focus: String = desk.FOCUS_BUYS[level]
	if level == 7 and not _buy("agent3"): return false
	if not _fund(_quote(compute).cash): return false
	_clear_feedback()
	if not await _shot("", "营业"): return false

	var capacity: float = desk.live.capacity
	if not _buy(compute) or desk.live.capacity <= capacity: return false
	if not await _shot("-after", "扩容"): return false

	# ATLAS can add its recruitment batch even while new admission is suspended.
	if level == 8: desk._admission()
	if not _fund(_quote(focus).cash): return false
	_clear_feedback()
	if not await _shot("-order", "专项成交前"): return false
	if not _buy(focus): return false
	if not await _shot("-trade", "专项成交"): return false
	if level == 1:
		_step(90)
		if desk.live.policy.get("step") != 6 or not await _shot("-half", "政策恢复一半"): return false
		_step(90)
		if not desk.live.policy.is_empty() or not await _shot("-recovery", "政策恢复完成"): return false
	if level == 8:
		desk._admission()
		if not await _shot("-admit", "开放接入"): return false

	var product := _quote("product", true)
	if not _prepare_job(product.id, false, compute): return false
	product = _quote("product", true)
	desk._act(product, "research")
	if desk.live.job.get("id") != product.id: return false
	_step(product.duration / 3.0)
	if not await _shot("-lab", "研究运行"): return false
	_finish_job()
	if not desk.world_view.product_learned or not desk.live.job.is_empty(): return false
	if not await _shot("-learned", "研究完成"): return false
	if level == 9: return true

	while desk.live.iq < desk.live.evolution.min_iq:
		var study: Dictionary = desk._quick_item()
		if study.is_empty() or not _prepare_job(study.id, false, compute): return false
		desk._quick_research()
		if desk.live.job.is_empty(): return false
		_finish_job()
	if not _prepare_job(desk.live.evolution.id, true, compute): return false
	desk._evolve()
	if desk.live.job.get("kind") != "evolve": return false
	_step(float(desk.live.job.ends - desk.live.time) / 2.0)
	if not await _shot("-publish", "进化研究"): return false
	_finish_job()
	_step(1.4)
	if desk.live.level != level + 1: return false
	if not await _shot("-next", "新代上线"): return false
	if level == 8: return await _atlas_contract()
	return true

func _atlas_contract() -> bool:
	# Alternate, explicitly separate from the worldwide human admission replay.
	desk.session = Session.new()
	if not desk.session.open() or not desk.session.visit(8): return false
	desk._refresh()
	for i in 2:
		if not _buy("rack"): return false
	if not _fund(_quote("agent4").cash): return false
	_clear_feedback()
	if desk.live.agents[3].count != 0 or not await _shot("-a4-ready", "A4 签约前"): return false
	if not _buy("agent4") or desk.live.agents[3].count <= 0: return false
	return await _shot("-a4", "A4 首次实付")

func _prepare_job(id: String, evolution: bool, compute: String) -> bool:
	# Pause admission while reserving room. Starting the job reopens it under the regular rules.
	for attempt in 32:
		var quote: Dictionary = desk.live.evolution if evolution else _quote(id.get_slice("/", 2), true)
		match str(quote.reason):
			"": return true
			"cash":
				if not _fund(quote.cash): return false
			"capacity":
				if not desk.live.paused: desk._admission()
				if not _buy(compute): return false
			_:
				push_error("Unavailable job %s: %s" % [id, quote.reason])
				return false
	return false

func _quote(key: String, study := false) -> Dictionary:
	var rows: Array = desk.live.research if study else desk.live.purchases
	for row: Dictionary in rows:
		if str(row.id).get_slice("/", 2) == key: return row
	return {}

func _fund(cost: float) -> bool:
	if desk.live.cash >= cost: return true
	if desk.live.revenue <= 0: return false
	_step(ceilf((cost - desk.live.cash) * 60.0 / desk.live.revenue) + 1.0)
	return desk.live.cash >= cost

func _buy(key: String) -> bool:
	var item := _quote(key)
	if item.is_empty() or not _fund(item.cash): return false
	item = _quote(key)
	if not item.available: return false
	desk._act(item, "purchase")
	return _quote(key).count == int(item.count) + 1

func _step(seconds: float) -> void:
	desk.clock += seconds
	# Show the latest ordinary two-second receipt even when skipping a long funding wait.
	if seconds > 2.0:
		desk._tick(seconds - 2.0)
		desk.pending_income = 0
		desk.next_payout = 0
		desk._tick(2.0)
	else:
		desk._tick(seconds)

func _finish_job() -> void:
	_step(float(desk.live.job.ends) - float(desk.live.time))

func _clear_feedback() -> void:
	desk.effect = 0
	desk.payout_age = 0
	desk.next_payout = 0
	desk.pending_income = 0
	desk.receipt_life = 0
	desk.popup = ""
	desk.event_kind = ""

func _shot(suffix: String, state: String) -> bool:
	# Identical animation phase within a chapter makes object changes directly comparable.
	desk.clock = 1.25
	desk._refresh()
	desk._advance_argus(0.1)
	var filename := prefix + suffix + ".png"
	if not await desk._save_frame(folder.path_join(filename)): return false
	var v: Dictionary = desk.live
	var record := {"image": filename, "state": state, "model": v.model.name}
	for key in ["cash","humans","pending","capacity","revenue","used","free","locked","fee","iq","paused","time"]:
		record[key] = v[key]
	record["agent_counts"] = desk.world_view.agent_counts
	record["a3_load"] = v.agents[2].load
	record["a3_fee"] = v.agents[2].subscription
	record["min_iq"] = v.evolution.get("min_iq", 0)
	record["job"] = v.job
	record["policy"] = v.policy
	records.append(record)
	return true

func capture_layouts(studio: Control, path: String) -> bool:
	desk = studio
	if DirAccess.make_dir_recursive_absolute(path) != OK: return false
	# Resize the same window and exercise wheel input, clipped rows and mouse targets.
	for target: Vector2i in [Vector2i(1152,648), Vector2i(1440,900), Vector2i(1920,1080), Vector2i(900,600), Vector2i(800,500)]:
		desk.get_window().size = target
		for i in 5: await desk.get_tree().process_frame
		var window: Window = desk.get_window()
		var canvas_size: Vector2 = desk.size
		var expected_scroll: Vector2 = desk.shop_area.size-desk.ORDER_INSET-desk.ORDER_END_PADDING
		if window.size != target or not desk.order_scroll.size.is_equal_approx(expected_scroll): return false
		var compact: Vector2i = desk.COMPACT_DESK
		if canvas_size.x < compact.x-1.0 or canvas_size.y < compact.y-1.0: return false
		if not desk.get_rect().encloses(desk.scene_area): return false
		var research: Rect2 = desk.buttons.research.get_rect()
		var evolve: Rect2 = desk.buttons.evolve.get_rect()
		if research.intersects(evolve) or not desk.get_rect().encloses(evolve): return false
		var admission: Rect2 = desk.buttons.admission.get_rect()
		var speed: Rect2 = desk.buttons.speed.get_rect()
		if admission.position.y != desk.status_area.position.y or speed.position.y != desk.shop_area.end.y+4: return false
		if not await _click("admission") or not desk.live.paused: return false
		if not await _click("admission") or desk.live.paused: return false
		print("Desk %s, logical %s, camera %s, scroll height %d" % [target, canvas_size, desk.image.size, desk.order_scroll.size.y])
		desk._advance_argus(0.1)
		if not await desk._save_frame(path.path_join("layout-%dx%d.png" % [target.x,target.y])): return false

		# Buy the final entry and start the final project through the scrolled hit targets.
		var saved: Dictionary = desk.session.economy.export_state()
		var last: int = desk.current_order_count-1
		if not await _scroll_to_order(last): return false
		var item: Dictionary = desk.rows[last]
		var button: Button = desk.buttons["row"+str(last)]
		var hit_at := button.get_global_rect().get_center()
		if not _fund(item.cash) or not await _click("row"+str(last)): return false
		if desk.rows[last].count != item.count + 1:
			push_error("Last purchase %s missed its target %s at %s (scroll %d)" % [item.id,hit_at,target,desk.order_scroll.scroll_vertical])
			return false
		if not desk.session.economy.restore(saved): return false
		desk.order_scroll.scroll_vertical = 0
		desk._refresh()
		await desk.get_tree().process_frame
		if not _fund(desk.rows[0].cash) or not await _click("row0"): return false
		if not await _click("labtab") or not desk.research_tab: return false
		last = desk.current_order_count-1
		if not await _scroll_to_order(last): return false
		var project: Dictionary = desk.rows[last]
		if not _fund(project.cash) or not await _click("row"+str(last)): return false
		if desk.live.job.get("id") != project.id:
			push_error("Last study missed its target at " + str(target))
			return false
		desk._advance_argus(0.1)
		if not await desk._save_frame(path.path_join("scrolled-%dx%d.png" % [target.x,target.y])): return false
		if not desk.session.economy.restore(saved): return false
		_clear_feedback()
		if not await _click("buytab") or desk.research_tab or desk.order_scroll.scroll_vertical != 0: return false
	return true

func _scroll_to_order(index: int) -> bool:
	var scroll: ScrollContainer = desk.order_scroll
	var row: Button = desk.buttons["row"+str(index)]
	var window: Window = desk.get_window()
	var point := window.get_final_transform() * scroll.get_global_rect().get_center()
	for i in 24:
		if scroll.get_global_rect().encloses(row.get_global_rect()): return true
		for pressed in [true,false]:
			var wheel := InputEventMouseButton.new()
			wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
			wheel.pressed = pressed
			wheel.position = point
			wheel.global_position = point
			window.push_input(wheel)
		await desk.get_tree().process_frame
	return false

func _click(id: String) -> bool:
	var button: Button = desk.buttons[id]
	var center := button.get_global_rect().get_center()
	var window: Window = desk.get_window()
	if not desk.get_rect().has_point(center): return false
	var pixels := window.get_final_transform() * center
	var move := InputEventMouseMotion.new()
	move.position = pixels
	move.global_position = pixels
	window.push_input(move)
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = pixels
		click.global_position = pixels
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		window.push_input(click)
	await desk.get_tree().process_frame
	return true
