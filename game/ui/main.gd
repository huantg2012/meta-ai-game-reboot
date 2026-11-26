extends Control
## Composition root for the title, prologue and live company.

const Session = preload("res://local/session.gd")
const PlaytestSession = preload("res://local/playtest_session.gd")
const Dashboard = preload("res://ui/dashboard.gd")
const Studio = preload("res://preview/studio.gd")
const ReviewSnapshot = preload("res://local/review_snapshot.gd")
const Opening = preload("res://opening/opening.gd")
const CompanyMenu = preload("res://ui/company_menu.gd")

var save_path := Session.SAVE_PATH
var _menu := CompanyMenu.new()
var _session: Session
var _desk: Studio
var _prepared_desk: Studio
var _opening: Opening
var _normal_slot := 0
var _playtest := false
var _prior_focus: Control
var _review := ReviewSnapshot.new()
var _rows: Array
var _slot_action := ""
var _on_back: Callable
var _on_confirm: Callable


func _ready() -> void:
	Studio.configure_window(get_window())
	get_tree().auto_accept_quit = false
	add_child(_menu)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.action.connect(_menu_action)
	_menu.slot_chosen.connect(_slot_chosen)
	_menu.confirmed.connect(_confirm)
	_show_title()
	var review_timer := Timer.new()
	review_timer.wait_time = 0.4
	review_timer.timeout.connect(_publish_review)
	add_child(review_timer)
	review_timer.start()


func _show_title() -> void:
	_rows = Session.list_slots(save_path)
	_on_back = Callable()
	_menu.show_title(Session.latest_slot(_rows) > 0, _has_saves(_rows))
	_menu.show()
	if DisplayServer.get_name() != "headless" and not is_instance_valid(_prepared_desk):
		_prepare_after_title_frame()


func _has_saves(rows: Array) -> bool:
	return rows.any(func(row: Dictionary) -> bool: return row.occupied)


func _menu_action(id: String) -> void:
	match id:
		"new": _new_game()
		"continue":
			var latest := Session.latest_slot(Session.list_slots(save_path))
			if latest > 0:
				_load_slot(latest)
			else:
				_show_title()
		"resume": _resume()
		"save":
			if _playtest:
				if _flush_current():
					_menu.show_notice("试玩进度已保存")
			else:
				_show_slots("save")
		"load": _show_slots("load")
		"opening": _show_opening(true)
		"restart": _confirm_restart()
		"title": _leave_game(false)
		"quit": _leave_game(true)
		"back":
			if _on_back.is_valid():
				_on_back.call()


func _new_game() -> void:
	var slots := Session.list_slots(save_path)
	for slot: Dictionary in slots:
		if not slot.occupied:
			_begin_new(slot)
			return
	_show_slots("new")


func _show_slots(operation: String) -> void:
	_slot_action = operation
	_on_back = _show_pause if _desk != null else _show_title
	_rows = Session.list_slots(save_path)
	var entries: Array[Dictionary] = []
	for slot: Dictionary in _rows:
		var details := "空存档"
		if slot.valid:
			var local_time := int(slot.wall) + int(Time.get_time_zone_from_system().bias) * 60
			var date := Time.get_datetime_dict_from_unix_time(local_time)
			details = "%s  ·  %04d/%02d/%02d  %02d:%02d" % [
				slot.model, date.year, date.month, date.day, date.hour, date.minute]
		elif slot.occupied:
			details = "版本不兼容" if slot.reason == "unsupported_save" else "无法读取"
		var title := "存档 %02d" % int(slot.id)
		if _desk != null and not _playtest and int(slot.id) == _normal_slot:
			title += "  ·  当前"
		entries.append({"id": str(slot.id), "title": title, "detail": details,
			"disabled": operation == "load" and not slot.valid})
	var heading := "保存游戏" if operation == "save" else "读取存档"
	_menu.show_slots("新游戏 · 选择覆盖的存档" if operation == "new" else heading, entries)


func _slot_chosen(id: String) -> void:
	for row: Dictionary in _rows:
		if str(row.id) != id:
			continue
		var slot_id := int(row.id)
		match _slot_action:
			"load":
				if row.valid:
					_load_slot(slot_id)
			"new":
				if row.occupied:
					_ask_overwrite(slot_id, _begin_new.bind(row))
				else:
					_begin_new(row)
			"save":
				if row.occupied and slot_id != _normal_slot:
					_ask_overwrite(slot_id, _save_to.bind(row))
				else:
					_save_to(row)
		return


func _ask_overwrite(id: int, after: Callable) -> void:
	_on_back = _show_slots.bind(_slot_action)
	_on_confirm = after
	_menu.show_confirm("覆盖存档 %02d？" % id, "这个位置原有的进度将被替换。", "覆盖存档")


func _confirm() -> void:
	var after := _on_confirm
	_on_confirm = Callable()
	if after.is_valid():
		after.call()


func _begin_new(row: Dictionary) -> void:
	_show_opening(false, _load_slot.bind(int(row.id), true, int(row.revision)))
	if not is_instance_valid(_prepared_desk) and DisplayServer.get_name() != "headless":
		_prepare_workshop.call_deferred()


func _load_slot(id: int, fresh := false, revision := Session.ANY_REVISION) -> void:
	var from_title := _desk == null
	if _desk != null and not _flush_current():
		return
	var candidate := Session.new()
	var request_setup := from_title or fresh
	var result := candidate.open_slot(id, fresh, revision, save_path, request_setup)
	if not result.ok:
		if _desk == null:
			_show_title()
		else:
			if not _menu.visible:
				_show_pause()
			_show_slots("load")
		_report_error(result)
		return
	_normal_slot = id
	_start_game(candidate, result, false, request_setup)


func _save_to(row: Dictionary) -> void:
	var error := _session.save_to_slot(int(row.id), int(row.revision))
	if error != OK:
		_show_slots("save")
		_menu.show_notice("存档已被更新，请重新选择。" if error == ERR_ALREADY_IN_USE else "保存失败 · " + error_string(error))
		return
	_normal_slot = int(row.id)
	_show_pause()
	_menu.show_notice("已保存到存档 %02d" % _normal_slot)


func _report_error(result: Dictionary) -> void:
	var reason := str(result.get("reason", ""))
	var message: String = Dashboard.REASONS.get(reason, {
		"save_changed": "存档已发生变化，请重新选择。", "missing_save": "这个位置还没有存档。",
	}.get(reason, "未能打开存档。"))
	if _menu.visible:
		_menu.show_notice(message)
	elif _desk != null:
		_desk.show_notice(message)


func _flush_current() -> bool:
	var error := _session.flush()
	if error == OK:
		return true
	var message := "保存失败 · " + error_string(error)
	if _menu.visible:
		_menu.show_notice(message)
	else:
		_desk.show_notice(message)
	return false


func _start_game(session: Session, result: Dictionary, playtest: bool, request_setup := false) -> void:
	_clear_desk()
	_session = session
	_playtest = playtest
	_menu.hide()
	var assemble := request_setup and Studio.Startup.supports_level(int(session.query().level))
	var prewarmed := assemble and is_instance_valid(_prepared_desk)
	_desk = _prepared_desk if prewarmed else Studio.new()
	if _desk != _prepared_desk and is_instance_valid(_prepared_desk):
		remove_child(_prepared_desk)
		_prepared_desk.queue_free()
	_prepared_desk = null
	_desk.configure_game(_session.query, _session.submit, result, _toggle_mode)
	if assemble:
		_assemble_company()
	else:
		_session.set_paused(false)
	if _desk.get_parent() == null:
		add_child(_desk)
	else:
		_desk.set_process(true)
		_desk.set_process_input(true)
		_desk.show()
		_desk.show_load_notice()
	move_child(_menu, -1)
	_desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_review.rules_hash = result.rules_hash
	_publish_review()

func _prepare_after_title_frame() -> void:
	await RenderingServer.frame_post_draw
	_prepare_workshop.call_deferred()


func _prepare_workshop() -> void:
	if _desk != null or is_instance_valid(_prepared_desk): return
	var initial := Session.initial_view()
	if initial.is_empty(): return
	var desk := Studio.new()
	_prepared_desk = desk
	desk.configure_game(func() -> Dictionary: return initial,Callable(),{},_toggle_mode)
	desk.set_process(false)
	desk.set_process_input(false)
	# Draw the actual workshop once beneath the opaque title before its meshes enter the show.
	add_child(desk)
	move_child(desk,0)
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desk.prime_company_setup()
	await RenderingServer.frame_post_draw
	if is_instance_valid(desk) and desk == _prepared_desk:
		desk.hide()


func _toggle_mode() -> void:
	if _menu.visible or _opening != null:
		return
	if _playtest:
		_load_slot(_normal_slot)
	elif _flush_current():
		var test := PlaytestSession.new()
		var result := test.open_playtest()
		if result.ok:
			_start_game(test, result, true)
		else:
			_report_error(result)


func _confirm_restart() -> void:
	_on_back = _show_pause
	_on_confirm = _restart_from_pause
	var title := "重开试玩" if _playtest else "重开游戏"
	var target := "当前试玩进度" if _playtest else "当前存档的进度"
	_menu.show_confirm(title, "%s将被替换。你将从 ECHO 重新开始。" % target, "确认重开")


func _restart_from_pause() -> void:
	if _playtest:
		_desk.restart_playtest()
		_resume()
	else:
		_show_opening(false,_restart_after_opening)


func _restart_after_opening() -> void:
	var result := _session.submit({"type":"restart"})
	if result.ok:
		_assemble_company()
	else:
		_desk.show_notice("重开失败 · 无法保存新的游戏进度")

func _assemble_company() -> void:
	_session.set_paused(true)
	var resume_clock := _session.set_paused.bind(false)
	if not _desk.company_setup_finished.is_connected(resume_clock):
		_desk.company_setup_finished.connect(resume_clock, CONNECT_ONE_SHOT)
	_desk.begin_company_setup()


func _show_opening(replay: bool, after := Callable()) -> void:
	if _opening != null:
		return
	if _desk != null:
		_session.set_paused(true)
		_desk.process_mode = Node.PROCESS_MODE_INHERIT
		_desk.set_process(false)
	_menu.hide()
	_opening = Opening.new()
	_opening.mount(self, _desk, replay)
	_opening.finished.connect(_finish_opening.bind(after), CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _finish_opening(after: Callable) -> void:
	if _opening == null:
		return
	var previous := _desk
	_opening = null
	if after.is_valid(): after.call()
	if _desk != null and _desk == previous:
		_session.set_paused(_desk.company_starting())
		_desk.set_process(true)
		_restore_desk_focus()
	if _desk != null and not _menu.visible:
		_desk.modulate.a = 0.0
		_desk.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(_desk, "modulate:a", 1.0, 0.38)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Studio.BG)


func _show_pause() -> void:
	if _desk.process_mode != Node.PROCESS_MODE_DISABLED:
		_prior_focus = get_viewport().gui_get_focus_owner()
		if _prior_focus != null:
			_prior_focus.release_focus()
		_session.set_paused(true)
		_desk.process_mode = Node.PROCESS_MODE_DISABLED
	_on_back = _resume
	_on_confirm = Callable()
	_menu.show_pause(_has_saves(Session.list_slots(save_path)),not _desk.company_starting(),_playtest)
	_menu.show()


func _resume() -> void:
	_menu.hide()
	_desk.process_mode = Node.PROCESS_MODE_INHERIT
	_session.set_paused(_desk.company_starting())
	_restore_desk_focus()


func _restore_desk_focus() -> void:
	if is_instance_valid(_prior_focus) and _prior_focus.is_visible_in_tree():
		_prior_focus.grab_focus()
	_prior_focus = null


func _input(event: InputEvent) -> void:
	if _desk == null or _opening != null or _menu.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _desk.handles_menu_escape():
			return
		get_viewport().set_input_as_handled()
		_show_pause()


func _leave_game(quit: bool) -> void:
	if _session != null and not _flush_current():
		# A replay consumes all input. Return to the desk before offering a save retry.
		if _opening != null:
			remove_child(_opening)
			_opening.queue_free()
			_opening = null
			_desk.show()
			_desk.set_process(true)
			_desk.set_process_input(true)
		if not _menu.visible:
			_show_pause()
		_on_back = _show_pause
		_on_confirm = _finish_leave.bind(quit)
		_menu.show_confirm("存档失败", "可以返回游戏重试，或放弃未保存的进度。", "放弃并退出" if quit else "放弃并返回标题")
		return
	_finish_leave(quit)


func _finish_leave(quit: bool) -> void:
	if quit:
		get_tree().quit()
		return
	_clear_desk()
	_show_title()


func _clear_desk() -> void:
	_prior_focus = null
	if _desk != null:
		remove_child(_desk)
		_desk.queue_free()
		_desk = null
	_session = null
	_playtest = false


func _publish_review() -> void:
	if _desk != null:
		_review.publish(_desk.live)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_leave_game(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and _session != null:
		_session.flush()
