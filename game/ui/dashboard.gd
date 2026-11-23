extends Control
## Renders snapshots and sends commands. Rules and validation live in the session.

const REASONS := {
	"cash": "余额不足",
	"capacity": "可用算力不足",
	"intelligence": "智力点不足",
	"slot_busy": "研究槽已占用",
	"learned": "本代已完成",
	"purchase_cap": "达到本代购买次数",
	"ratio_cap": "达到派生比上限",
	"policy_active": "上一次事件仍在结算",
	"wrong_stage": "当前代际不可用",
	"invalid_command": "无效操作",
	"restart_save_failed": "无法保存新的游戏进度",
	"playtest_checkpoints": "试玩检查点缺失或与当前规则不兼容",
	"playtest_save_failed": "无法写入试玩存档",
	"content_unavailable": "找不到本地配置数据",
	"content_invalid": "本地配置版本不匹配或内容无效",
	"unsupported_save": "存档版本和当前规则不兼容，原文件已保留",
	"invalid_save": "无法读取存档与备份，原文件已保留",
}

var _query: Callable
var _send: Callable
var _stage_id: String
var _model: Label
var _restart: Button
var _mode_button: Button
var _speed_select: OptionButton
var _stage_select: OptionButton
var _jump_button: Button
var _restart_dialog: ConfirmationDialog
var _meaning: Label
var _cash: Label
var _market: Label
var _compute: Label
var _progress: Label
var _status: Label
var _save_warning: Label
var _pause: CheckButton
var _tabs: TabContainer
var _purchase_list: VBoxContainer
var _research_list: VBoxContainer
var _agent_list: VBoxContainer
var _purchase_rows: Dictionary = {}
var _research_rows: Dictionary = {}
var _agent_rows: Dictionary = {}
var _evolution_row: Dictionary = {}
var _submitting := false
var _last_event_key: String
var _return_notice: String
var _last_notice: String


func start(query: Callable, send: Callable, opened: Dictionary, toggle_mode: Callable = Callable()) -> void:
	_query = query
	_send = send
	var root := _root_box()
	var header := HBoxContainer.new()
	root.add_child(header)
	_model = _label(header)
	_model.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var playtest: Dictionary = opened.get("playtest", {})
	if toggle_mode.is_valid():
		_mode_button = Button.new()
		_mode_button.text = "返回正常玩法" if not playtest.is_empty() else "试玩测试"
		_mode_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_mode_button.pressed.connect(toggle_mode)
		header.add_child(_mode_button)
	_restart = Button.new()
	_restart.text = "重开"
	_restart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_restart.pressed.connect(_confirm_restart)
	header.add_child(_restart)
	_restart_dialog = ConfirmationDialog.new()
	_restart_dialog.title = "重开游戏"
	_restart_dialog.dialog_text = "当前进度将被清除，游戏将从 ECHO 重新开始。"
	_restart_dialog.ok_button_text = "确认重开"
	_restart_dialog.cancel_button_text = "取消"
	_restart_dialog.confirmed.connect(_submit.bind({"type": "restart"}))
	add_child(_restart_dialog)
	_model.add_theme_font_size_override("font_size", 24)
	if not playtest.is_empty():
		_add_playtest_controls(root, playtest)
	_meaning = _label(root, "", true)
	_cash = _label(root)
	_market = _label(root, "", true)
	_compute = _label(root)
	_progress = _label(root, "", true)

	_pause = CheckButton.new()
	_pause.text = "暂停新接入 · 为研究预留算力"
	_pause.toggled.connect(func(paused: bool) -> void: _submit({"type": "set_admission_paused", "paused": paused}))
	root.add_child(_pause)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_tabs)
	_purchase_list = _list_tab("购买")
	_research_list = _list_tab("研究与进化")
	_agent_list = _list_tab("付费 Agent")

	_status = _label(root, "", true)
	_save_warning = _label(root, "", true)
	_save_warning.hide()
	if opened.get("recovered", false):
		_return_notice = "已从有效的本地备份恢复。"
	if float(opened.get("offline_seconds", 0)) >= 1:
		_return_notice += " 离线 %s，订阅到账 %s。" % [
			_seconds(opened["offline_seconds"]), _number(opened["offline_income"]),
		]
	_refresh()
	var timer := Timer.new()
	timer.wait_time = 0.25
	timer.timeout.connect(_refresh)
	add_child(timer)
	timer.start()


func show_start_error(reason: String) -> void:
	_label(_root_box(), REASONS.get(reason, "启动失败") + "。", true)


func show_mode_error(reason: String) -> void:
	_last_notice = "无法切换模式 · " + REASONS.get(reason, "当前不可用")
	_refresh()


func _add_playtest_controls(root: VBoxContainer, playtest: Dictionary) -> void:
	var toolbar := HFlowContainer.new()
	toolbar.add_theme_constant_override("h_separation", 9)
	root.add_child(toolbar)
	_label(toolbar, "试玩测试 · 独立存档   速度")
	_speed_select = OptionButton.new()
	for speed: int in playtest["speeds"]:
		_speed_select.add_item("×%d" % speed, speed)
	_speed_select.item_selected.connect(func(index: int) -> void:
		_submit({"type": "playtest_set_speed", "speed": _speed_select.get_item_id(index)})
	)
	toolbar.add_child(_speed_select)
	_label(toolbar, "代际")
	_stage_select = OptionButton.new()
	for stage: Dictionary in playtest["stages"]:
		_stage_select.add_item("%s %s" % [stage["id"], stage["name"]])
		_stage_select.set_item_metadata(_stage_select.item_count - 1, stage["id"])
	toolbar.add_child(_stage_select)
	_jump_button = Button.new()
	_jump_button.text = "跳转"
	_jump_button.pressed.connect(func() -> void:
		_submit({"type": "playtest_jump", "id": _stage_select.get_selected_metadata()})
	)
	toolbar.add_child(_jump_button)
	_label(root, "跳转会以该代刚发布时的参考进度覆盖当前试玩存档。")


func show_save_error(error: Error) -> void:
	_save_warning.text = "存档失败（%s）。请保留窗口，游戏会定期重试。" % error_string(error)
	_save_warning.show()


func _root_box() -> VBoxContainer:
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	margin.add_child(box)
	return box


func _list_tab(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 9)
	scroll.add_child(margin)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 7)
	margin.add_child(list)
	return list


func _refresh() -> void:
	var data: Dictionary = _query.call()
	var stage: Dictionary = data["model"]
	if _stage_id != stage["id"]:
		_stage_id = stage["id"]
		_build_rows(data)
		if _stage_select != null:
			_stage_select.select(int(data["level"]))
	var meaning: Dictionary = stage["meaning"]
	_model.text = "%s  %s · %s" % [stage["id"], stage["name"], meaning.get("gloss", "")]
	_meaning.text = "%s\n%s %s" % [stage["capability"], meaning.get("connection", ""), stage["power"]]
	_cash.text = "余额 %s  |  %s 钱/分  |  人类单客 %s 钱/分  |  智力 %s" % [
		_number(data["cash"]), _number(data["revenue"]), _number(data["fee"]), _number(data["iq"]),
	]
	var pending := _number(data["pending"])
	match data["pending_reason"]:
		"paused":
			pending += "（接入已暂停，关闭下方开关）"
		"capacity":
			pending += "（算力不足，到「购买」扩容）"
	_market.text = "付费人类 %s / %s  |  候补 %s  |  付费 Agent %s  |  总订阅 %s" % [
		_number(data["humans"]), _number(stage["human_limit"]), pending,
		_number(data["subscribers"] - data["humans"]), _number(data["subscribers"]),
	]
	_compute.text = "算力  总量 %s  |  服务 %s  |  研究 %s  |  空闲 %s  |  人类单席 %s" % [
		_number(data["capacity"]), _number(data["used"]), _number(data["locked"]), _number(data["free"]), _number(data["unit"]),
	]
	var progress_parts := PackedStringArray()
	if not data["job"].is_empty():
		progress_parts.append("研究中：%s，剩余 %s" % [data["job"]["name"], _seconds(data["job"]["ends"] - data["time"])])
	else:
		progress_parts.append("研究槽空闲")
	if not data["policy"].is_empty():
		var policy: Dictionary = data["policy"]
		progress_parts.append("一粒蛋 CEO：仍有 %s 人待恢复，剩余 %s" % [
			_number(policy["out"]), _seconds(policy["started"] + policy["seconds"] - data["time"]),
		])
	_progress.text = "  |  ".join(progress_parts)
	_pause.set_pressed_no_signal(data["paused"])
	_pause.disabled = _submitting
	_restart.disabled = _submitting
	if _mode_button != null:
		_mode_button.disabled = _submitting
	if _speed_select != null:
		_speed_select.disabled = _submitting
		_stage_select.disabled = _submitting
		_jump_button.disabled = _submitting
		_speed_select.select(_speed_select.get_item_index(data["playtest_speed"]))
	for quote: Dictionary in data["purchases"]:
		var row: Dictionary = _purchase_rows[quote["id"]]
		var cap: Variant = quote["cap"]
		row["button"].disabled = _submitting or not quote["available"]
		row["details"].text = "%s 钱 · 已购 %d%s%s\n%s" % [
			_number(quote["cash"]), quote["count"], (" / %d" % cap) if cap != null else "",
			_reason_suffix(quote), quote["description"],
		]
	for quote: Dictionary in data["research"]:
		_show_job(_research_rows[quote["id"]], quote)
	if not data["evolution"].is_empty():
		_show_job(_evolution_row, data["evolution"])
	for agent: Dictionary in data["agents"]:
		if not agent["unlocked"]:
			continue
		_agent_rows[agent["generation"]].text = "A%d · %s  |  付费 %s  |  派生比 %s  |  单席算力 %s\n任务收入 %s  −  成本 %s  −  会费 %s  =  留存 %s 钱/分" % [
			agent["generation"], agent["work"], _number(agent["count"]), _number(agent["ratio"]), _number(agent["load"]),
			_number(agent["earnings"]), _number(agent["operating"]), _number(agent["subscription"]), _number(agent["retained"]),
		]
	if data["save_error"] != OK:
		show_save_error(data["save_error"])
	else:
		_save_warning.hide()
	if not data["events"].is_empty():
		var event: Dictionary = data["events"].back()
		var event_key := "%s/%s/%s" % [event["at"], event["kind"], event["id"]]
		if event_key != _last_event_key:
			_last_event_key = event_key
			_last_notice = "%s%s" % [event["label"], " · 完成" if event["kind"] == "research_finished" else ""]
	_status.text = (_return_notice.strip_edges() + " " + _last_notice).strip_edges()


func _build_rows(data: Dictionary) -> void:
	for box in [_purchase_list, _research_list, _agent_list]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_purchase_rows.clear()
	_research_rows.clear()
	_agent_rows.clear()
	_evolution_row.clear()
	for quote: Dictionary in data["purchases"]:
		_purchase_rows[quote["id"]] = _action_row(_purchase_list, quote["name"], "purchase", quote["id"])
	if data["evolution"].is_empty():
		_label(_research_list, "主线已完成，仍可继续研究与发展付费 Agent。", true)
	else:
		var quote: Dictionary = data["evolution"]
		_evolution_row = _action_row(_research_list, "进化 · " + quote["name"], "evolve", quote["id"])
		_research_list.add_child(HSeparator.new())
	for quote: Dictionary in data["research"]:
		_research_rows[quote["id"]] = _action_row(_research_list, quote["name"], "research", quote["id"])
	for agent: Dictionary in data["agents"]:
		if agent["unlocked"]:
			_agent_rows[agent["generation"]] = _label(_agent_list, "", true)
			_agent_list.add_child(HSeparator.new())
	if _agent_rows.is_empty():
		_label(_agent_list, "TALOS 开放第一代派生协议。", true)


func _action_row(list: VBoxContainer, text: String, kind: String, id: String) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	list.add_child(row)
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.x = 200
	button.pressed.connect(_submit.bind({"type": kind, "id": id}))
	row.add_child(button)
	var label := _label(row, "", true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return {"button": button, "details": label}


func _show_job(row: Dictionary, quote: Dictionary) -> void:
	row["button"].disabled = _submitting or not quote["available"]
	var details := "%s 钱 · %s · 锁定 %s 算力%s" % [
		_number(quote["cash"]), _seconds(quote["duration"]), _number(quote["capacity"]), _reason_suffix(quote),
	]
	details += "\n启动所需总算力 %s（含完工迁移）" % _number(quote["required_capacity"])
	if quote["kind"] == "evolve":
		details += " · 智力门槛 %s\n%s · %s" % [
			_number(quote["min_iq"]), quote["next"]["name"], quote["next"]["meaning"].get("gloss", ""),
		]
	else:
		details += " · 本代智力基准 +%s%%\n%s" % [_number(quote["points"] * 100), quote["description"]]
	row["details"].text = details


func _confirm_restart() -> void:
	_restart_dialog.popup_centered()
	_restart_dialog.get_cancel_button().grab_focus()


func _submit(request: Dictionary) -> void:
	if _submitting:
		return
	_submitting = true
	var reply: Dictionary = await _send.call(request)
	_submitting = false
	_return_notice = ""
	if not reply["ok"]:
		_last_notice = "操作未执行 · " + REASONS.get(reply.get("reason"), "当前不可用")
	elif request["type"] == "set_admission_paused":
		_last_notice = "已暂停新接入。" if request["paused"] else "已恢复接入。"
	elif request["type"] == "restart":
		_last_event_key = ""
		_last_notice = "已重开，从 ECHO 开始。"
		_tabs.current_tab = 0
	elif request["type"] == "playtest_jump":
		_last_event_key = ""
		_last_notice = "已载入 %s 刚发布时的试玩进度。" % request["id"]
		_tabs.current_tab = 0
	elif request["type"] == "playtest_set_speed":
		_last_notice = "试玩时间速度已设为 ×%d。" % request["speed"]
	_refresh()


static func _label(parent: Control, text: String = "", wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


static func _reason_suffix(quote: Dictionary) -> String:
	if quote["available"]:
		return ""
	return " · " + REASONS.get(quote["reason"], "不可用")


static func _number(value: float) -> String:
	if absf(value) >= 1e18:
		return "%.2e" % value
	if absf(value - roundf(value)) < 0.005:
		return "%.0f" % value
	return "%.2f" % value


static func _seconds(value: float) -> String:
	var seconds := ceili(maxf(0, value))
	var minutes := floori(seconds / 60.0)
	var hours := floori(minutes / 60.0)
	var days := floori(hours / 24.0)
	if days > 0:
		return "%d 天 %d 小时" % [days, hours % 24]
	if hours > 0:
		return "%d 小时 %d 分" % [hours, minutes % 60]
	if minutes > 0:
		return "%d 分 %d 秒" % [minutes, seconds % 60]
	return "%d 秒" % seconds
