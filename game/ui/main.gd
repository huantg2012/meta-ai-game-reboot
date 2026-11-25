extends Control
## Composition root. To change the backend, replace only the session adapter here.

const Session = preload("res://local/session.gd")
const PlaytestSession = preload("res://local/playtest_session.gd")
const Dashboard = preload("res://ui/dashboard.gd")
const Studio = preload("res://preview/studio.gd")
const ReviewSnapshot = preload("res://local/review_snapshot.gd")
const Opening = preload("res://opening/opening.gd")

var _session: Session
var _desk: Studio
var _opening: Opening
var _opened := false
var _playtest := false
var _quit_dialog: ConfirmationDialog
var _review := ReviewSnapshot.new()


func _ready() -> void:
	Studio.configure_window(get_window())
	_open_mode(false)
	var review_timer := Timer.new()
	review_timer.wait_time = 0.4
	review_timer.timeout.connect(_publish_review)
	add_child(review_timer)
	review_timer.start()


func _toggle_mode() -> void:
	_open_mode(not _playtest)


func _open_mode(playtest: bool, allow_opening := true) -> void:
	if _opening != null:
		return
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
	get_tree().auto_accept_quit = true
	if result["ok"]:
		if allow_opening and not playtest and result["is_new"]:
			# Open the profile after the prologue so a new game's clock starts at the desk.
			_show_opening(false, _open_mode.bind(false, false))
			return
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


func _show_opening(replay: bool, after := Callable()) -> void:
	if _opening != null:
		return
	_opening = Opening.new()
	_opening.mount(self, _desk, replay)
	_opening.finished.connect(_finish_opening.bind(after), CONNECT_DEFERRED | CONNECT_ONE_SHOT)


func _finish_opening(after: Callable) -> void:
	_opening = null
	if after.is_valid():
		after.call()


func _start_game(session: Session, result: Dictionary, playtest: bool) -> void:
	_session = session
	_playtest = playtest
	_opened = true
	get_tree().auto_accept_quit = false
	_desk = Studio.new()
	_desk.configure_game(_session.query, _session.submit, result, _toggle_mode, _show_opening)
	add_child(_desk)
	_desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_review.rules_hash = result["rules_hash"]
	_publish_review()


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
