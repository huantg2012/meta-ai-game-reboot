extends Control
## Composition root. To change the backend, replace only the session adapter here.

const Session = preload("res://local/session.gd")
const PlaytestSession = preload("res://local/playtest_session.gd")
const Dashboard = preload("res://ui/dashboard.gd")
const Studio = preload("res://preview/studio.gd")
const Prologue = preload("res://ui/prologue.gd")
const ReviewSnapshot = preload("res://local/review_snapshot.gd")

var _session: Session
var _desk: Studio
var _opened := false
var _playtest := false
var _quit_dialog: ConfirmationDialog
var _prologue: Prologue
var _review := ReviewSnapshot.new()


func _ready() -> void:
	get_window().content_scale_size = Vector2i.ZERO
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_open_mode(false)
	var review_timer := Timer.new()
	review_timer.wait_time = 0.4
	review_timer.timeout.connect(_publish_review)
	add_child(review_timer)
	review_timer.start()


func _toggle_mode() -> void:
	_open_mode(not _playtest)


func _open_mode(playtest: bool, show_intro := true) -> void:
	if _opened:
		var save_error := _session.flush()
		if save_error != OK:
			_desk.show_notice("存档失败（%s）" % error_string(save_error))
			return

	var candidate: Session
	var result: Dictionary
	if playtest:
		var test_session := PlaytestSession.new()
		candidate = test_session
		result = test_session.open_playtest()
	else:
		candidate = Session.new()
		result = candidate.open()
	if not result["ok"] and _opened:
		_desk.show_notice("无法切换模式 · " + Dashboard.REASONS.get(result["reason"], "当前不可用"))
		return

	if _desk != null:
		remove_child(_desk)
		_desk.queue_free()
		_desk = null
	_opened = false
	if result["ok"]:
		if not playtest and result["is_new"] and show_intro:
			_show_prologue(_open_mode.bind(false, false))
		else:
			_start_game(candidate, result, playtest)
			if not playtest and result["is_new"]:
				var error := _session.flush()
				if error != OK:
					_desk.show_notice("存档失败（%s）" % error_string(error))
	else:
		var error_view := Dashboard.new()
		add_child(error_view)
		error_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		error_view.show_start_error(result["reason"])


func _start_game(session: Session, result: Dictionary, playtest: bool) -> void:
	_session = session
	_playtest = playtest
	_opened = true
	get_tree().auto_accept_quit = false
	_desk = Studio.new()
	_desk.configure_game(_session.query, _session.submit, result, _toggle_mode)
	_desk.prologue_requested.connect(_replay_prologue)
	add_child(_desk)
	_desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_review.rules_hash = result["rules_hash"]
	_publish_review()


func _show_prologue(on_finished: Callable) -> void:
	_prologue = Prologue.new()
	_prologue.finished.connect(func() -> void:
		remove_child(_prologue)
		_prologue.queue_free()
		_prologue = null
		on_finished.call()
	)
	add_child(_prologue)
	_prologue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _replay_prologue() -> void:
	_desk.hide()
	_desk.set_process_input(false)
	_show_prologue(func() -> void:
		_desk.show()
		_desk.set_process_input(true)
	)


func _publish_review() -> void:
	if _opened:
		_review.publish(_desk.live)


func _notification(what: int) -> void:
	if not _opened:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		var error := _session.flush()
		if error == OK:
			get_tree().quit()
		else:
			_desk.show_notice("存档失败（%s）" % error_string(error))
			_confirm_quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_session.flush()


func _confirm_quit() -> void:
	if _quit_dialog == null:
		_quit_dialog = ConfirmationDialog.new()
		_quit_dialog.title = "未能保存"
		_quit_dialog.dialog_text = "关闭会丢失自上次保存以来的进度。"
		_quit_dialog.ok_button_text = "直接退出"
		_quit_dialog.cancel_button_text = "返回游戏"
		_quit_dialog.confirmed.connect(func() -> void: get_tree().quit())
		add_child(_quit_dialog)
	_quit_dialog.popup_centered()
