extends Control
## Composition root. To change the backend, replace only the session adapter here.

const Session = preload("res://local/session.gd")
const PlaytestSession = preload("res://local/playtest_session.gd")
const Dashboard = preload("res://ui/dashboard.gd")

var _session: Session
var _dashboard: Dashboard
var _opened := false
var _playtest := false
var _quit_dialog: ConfirmationDialog


func _ready() -> void:
	_open_mode(false)


func _toggle_mode() -> void:
	_open_mode(not _playtest)


func _open_mode(playtest: bool) -> void:
	if _opened:
		var save_error := _session.flush()
		if save_error != OK:
			_dashboard.show_save_error(save_error)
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
		_dashboard.show_mode_error(result["reason"])
		return

	if _dashboard != null:
		remove_child(_dashboard)
		_dashboard.queue_free()
	_dashboard = Dashboard.new()
	add_child(_dashboard)
	_dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_opened = result["ok"]
	if _opened:
		_session = candidate
		_playtest = playtest
		get_tree().auto_accept_quit = false
		_dashboard.start(_session.query, _session.submit, result, _toggle_mode)
	else:
		_dashboard.show_start_error(result["reason"])


func _notification(what: int) -> void:
	if not _opened:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		var error := _session.flush()
		if error == OK:
			get_tree().quit()
		else:
			_dashboard.show_save_error(error)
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
