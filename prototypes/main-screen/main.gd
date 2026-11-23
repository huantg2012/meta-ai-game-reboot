extends Control

const Facility = preload("res://facility.gd")
const Network = preload("res://network.gd")
const Dispatch = preload("res://dispatch.gd")
const FORMS := ["机柜长城", "递归星图", "董事会公报"]
const FORM_KEYS := ["facility", "network", "dispatch"]
const STAGES := ["ECHO", "HYDRA", "ALEPH"]
const EFFECTS := ["expand", "growth", "research", "publish"]

const GROUND := Color("#0e141c")
const SURFACE := Color("#151e29")
const LIGHT := Color("#eef3fb")
const QUIET := Color("#a5b3c5")
const ACCENT := Color("#95efcf")

var _fixtures: Array
var _scene: Control
var _frame: AspectRatioContainer
var _form := 0
var _rank := 0
var _clock := 0.0
var _action := -1
var _age := 0.0
var _shown: Dictionary
var _metrics: Dictionary = {}
var _form_buttons: Array[Button] = []
var _stage_buttons: Array[Button] = []
var _action_buttons: Array[Button] = []
var _heading: Label
var _receipt: Label
var _capture_path := ""


func _ready() -> void:
	var loaded: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://samples.json"))
	if not loaded is Array or loaded.size() != STAGES.size():
		push_error("Prototype fixtures missing. Run node prototypes/main-screen/build-samples.mjs")
		get_tree().quit(1)
		return
	_fixtures = loaded
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--capture":
		_capture_path = args[1]
	_create_ui()
	_select(0, 0)
	if not _capture_path.is_empty():
		_capture.call_deferred()


func _process(delta: float) -> void:
	if _capture_path.is_empty() and is_instance_valid(_scene):
		_clock += delta
		if _action != -1:
			_age += delta
		_present()


func _create_ui() -> void:
	var bg := ColorRect.new()
	bg.color = GROUND
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18 if side in ["left", "right"] else 14)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	column.add_child(top)
	var title := _label(top, "主画面原型", 20, LIGHT)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	for i in range(FORMS.size()):
		_form_buttons.append(_button(top, FORMS[i], func() -> void: _select(i, _rank), true))
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 14
	top.add_child(spacer)
	for i in range(STAGES.size()):
		_stage_buttons.append(_button(top, STAGES[i], func() -> void: _select(_form, i), true))

	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 6)
	column.add_child(status)
	_heading = _label(status, "", 17, LIGHT)
	_heading.size_flags_horizontal = SIZE_EXPAND_FILL
	_label(status, "样本结算 · 钱 / 分钟", 13, QUIET)

	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation", 6)
	column.add_child(metrics)
	_add_metric(metrics, "cash", "余额")
	_add_metric(metrics, "revenue", "每分钟收入")
	_add_metric(metrics, "humans", "付费人类")
	_add_metric(metrics, "agents", "付费 Agent")
	_add_metric(metrics, "pending", "候补")
	_add_metric(metrics, "capacity", "总算力")
	_add_metric(metrics, "free", "空闲算力")
	_add_metric(metrics, "locked", "研究锁定")
	_add_metric(metrics, "iq", "智力")

	_frame = AspectRatioContainer.new()
	_frame.ratio = 1200.0 / 470.0
	_frame.size_flags_vertical = SIZE_EXPAND_FILL
	_frame.custom_minimum_size = Vector2(600, 235)
	column.add_child(_frame)

	var action_bar := HBoxContainer.new()
	action_bar.add_theme_constant_override("separation", 8)
	column.add_child(action_bar)
	var names := ["扩容", "获客 / 派生", "研究完成", "发布重播"]
	for i in range(names.size()):
		_action_buttons.append(_button(action_bar, names[i], func() -> void: _play(i), true))
	var hint := _label(action_bar, "点击重播本代的一次实际结算", 14, QUIET)
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", _box(SURFACE, Color("#283444"), 7, 8))
	column.add_child(strip)
	_receipt = _label(strip, "", 15, LIGHT)
	_receipt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _add_metric(row: HBoxContainer, key: String, caption: String) -> void:
	var cell := PanelContainer.new()
	cell.add_theme_stylebox_override("panel", _box(SURFACE, Color("#253347"), 6, 8))
	cell.size_flags_horizontal = SIZE_EXPAND_FILL
	cell.custom_minimum_size.x = 114
	row.add_child(cell)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 1)
	cell.add_child(body)
	_label(body, caption, 13, QUIET)
	var amount := _label(body, "", 20, LIGHT)
	amount.custom_minimum_size.x = 100
	_metrics[key] = amount


func _select(form: int, stage_rank: int) -> void:
	_form = form
	_rank = stage_rank
	_action = -1
	_age = 0.0
	_shown = {}
	if is_instance_valid(_scene):
		_frame.remove_child(_scene)
		_scene.queue_free()
	match _form:
		0: _scene = Facility.new()
		1: _scene = Network.new()
		_: _scene = Dispatch.new()
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.clip_contents = true
	_frame.add_child(_scene)
	for i in range(_form_buttons.size()):
		_form_buttons[i].set_pressed_no_signal(i == _form)
	for i in range(_stage_buttons.size()):
		_stage_buttons[i].set_pressed_no_signal(i == _rank)
	for button in _action_buttons:
		button.set_pressed_no_signal(false)
	_action_buttons[1].text = "购买获客" if _rank == 0 else "购买派生协议"
	_present()


func _play(index: int) -> void:
	_action = index
	_age = 0.0
	_shown = {}
	for i in range(_action_buttons.size()):
		_action_buttons[i].set_pressed_no_signal(i == index)
	_present()


func _present() -> void:
	var shot: Dictionary = _fixtures[_rank]["base"]
	var action := ""
	if _action >= 0:
		var clip: Dictionary = _fixtures[_rank]["actions"][_action]
		var reveal := 0.64 if _action == 3 else 0.37
		shot = clip["before"] if _age < reveal else clip["after"]
		action = EFFECTS[_action]
	_scene.set_frame(_rank, shot, _clock, action, _age if _action >= 0 else 10.0)
	if shot != _shown:
		_shown = shot
		_write_metrics(shot)
	if _action >= 0:
		_highlight(_fixtures[_rank]["actions"][_action])
	else:
		_receipt.text = [
			"付费席位驱动灯和输送线。容量与新一代 Agent 让设备区从工作台一直长到轨道设施。",
			"人类节点以青色表示，Agent 以紫色表示。新付费席位连上线后，派生层持续运行。",
			"候补纸单接入后盖章。随着代理接手签署，人类在桌边的位置逐代退到画面边缘。",
		][_form]


func _write_metrics(shot: Dictionary) -> void:
	_heading.text = "L%d  %s" % [int(shot["level"]) + 1, shot["name"]]
	for key: String in _metrics:
		var value := _agent_total(shot) if key == "agents" else float(shot[key])
		var label: Label = _metrics[key]
		label.text = _compact(value)
		label.tooltip_text = "%.2f" % value


func _highlight(clip: Dictionary) -> void:
	var active := _age >= (0.64 if _action == 3 else 0.37)
	var before: Dictionary = clip["before"]
	var after: Dictionary = clip["after"]
	var changes := PackedStringArray()
	var delta_by_key: Dictionary = {
		"cash": after["cash"] - before["cash"], "revenue": after["revenue"] - before["revenue"],
		"humans": after["humans"] - before["humans"], "agents": _agent_total(after) - _agent_total(before),
		"pending": after["pending"] - before["pending"], "capacity": after["capacity"] - before["capacity"],
		"free": after["free"] - before["free"], "locked": after["locked"] - before["locked"], "iq": after["iq"] - before["iq"],
	}
	var captions := {"cash": "余额", "revenue": "钱/分", "humans": "人类", "agents": "Agent",
		"pending": "候补", "capacity": "算力", "free": "空闲", "iq": "智力"}
	for key: String in _metrics:
		var d := float(delta_by_key[key])
		var label: Label = _metrics[key]
		label.add_theme_color_override("font_color", ACCENT.lerp(LIGHT, clampf((_age - 0.46) / 1.5, 0, 1)) if active and absf(d) > 0.01 else LIGHT)
		if absf(d) > 0.01 and key not in ["cash", "free", "locked"]:
			changes.append("%s %s%s" % [captions[key], "+" if d > 0 else "−", _compact(absf(d))])
	if float(before["locked"]) > 0 and float(after["locked"]) == 0:
		changes.append("释放 %s 研究算力" % _compact(before["locked"]))
	_receipt.text = "  ·  ".join([clip["label"]] + Array(changes)) if active else "结算前  ·  " + clip["label"]
	if active and changes.is_empty():
		_receipt.text = clip["label"] + "  ·  付费开始计时"


func _capture() -> void:
	var created := DirAccess.make_dir_recursive_absolute(_capture_path)
	if created != OK:
		get_tree().quit(1)
		return
	for form in range(FORMS.size()):
		for stage in range(STAGES.size()):
			_clock = 1.14
			_select(form, stage)
			await _render_frame()
			if not _save_frame("%s-%s.png" % [FORM_KEYS[form], STAGES[stage]]):
				get_tree().quit(1)
				return
		var demos := [["expand", 0, 0], ["growth", 1, 1], ["research", 1, 2], ["publish", 2, 3]]
		for demo: Array in demos:
			var folder := _capture_path.path_join(FORM_KEYS[form] + "-" + String(demo[0]))
			DirAccess.make_dir_recursive_absolute(folder)
			_select(form, demo[1])
			_play(demo[2])
			for i in range(25):
				_age = i / 12.0
				_clock = 1.14 + _age
				_present()
				await _render_frame()
				if not _save_frame("%s-%s/%03d.png" % [FORM_KEYS[form], demo[0], i]):
					get_tree().quit(1)
					return
	print("Captured 9 stage previews and 12 motion sequences.")
	get_tree().quit()


func _render_frame() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save_frame(file: String) -> bool:
	var frame := get_viewport().get_texture().get_image()
	if frame.is_empty():
		push_error("Prototype capture needs the native renderer.")
		return false
	return frame.save_png(_capture_path.path_join(file)) == OK


static func _agent_total(shot: Dictionary) -> float:
	var total := 0.0
	for n: float in shot["agents"]:
		total += n
	return total


static func _compact(value: float) -> String:
	if value >= 1e15:
		return "%.0f 万亿" % (value / 1e12)
	if value >= 1e12:
		return "%.2f 万亿" % (value / 1e12)
	if value >= 1e8:
		return "%.2f 亿" % (value / 1e8)
	if value >= 1e4:
		return "%.2f 万" % (value / 1e4)
	if absf(value - roundf(value)) < 0.005:
		return "%.0f" % value
	return "%.2f" % value


static func _box(fill: Color, stroke: Color, horizontal: int, vertical: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style


static func _label(parent: Control, caption: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


static func _button(parent: Control, caption: String, callback: Callable, toggle: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.toggle_mode = toggle
	button.add_theme_font_size_override("font_size", 15)
	for state in ["normal", "hover", "pressed", "focus"]:
		var active: bool = state in ["pressed", "focus"]
		button.add_theme_stylebox_override(state, _box(Color("#20333d") if active else SURFACE, Color("#597688") if active else Color("#304255"), 11, 7))
	button.add_theme_color_override("font_color", QUIET)
	button.add_theme_color_override("font_pressed_color", LIGHT)
	button.add_theme_color_override("font_hover_color", LIGHT)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
