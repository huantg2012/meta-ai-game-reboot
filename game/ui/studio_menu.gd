extends Control
## The studio's model register, records and restart confirmation share one modal.

signal selected(id: int)
signal restart_confirmed

const KeyCap = preload("res://ui/menu_key.gd")
const Pixels = preload("res://ui/menu_pixels.gd")
const Engraving = preload("res://preview/studio_type.gd")
const ROW_HEIGHT := 44.0
const SWITCH_MODE := 104

var page := ""
var _font: Font
var _heading_font: Font
var _heading := ""
var _code := ""
var _panel := Rect2()
var _models := GridContainer.new()
var _actions := VBoxContainer.new()
var _foot := HBoxContainer.new()
var _scroll := ScrollContainer.new()
var _document := VBoxContainer.new()
var _ledger := VBoxContainer.new()
var _text := Label.new()
var _warning := Label.new()
var _keys: Array[Button] = []
var _return_focus: Control

func setup(typeface: Font, heading_font: Font) -> void:
	_font = typeface
	_heading_font = heading_font
	name = "StudioMenu"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	hide()
	_models.columns = 2
	_models.add_theme_constant_override("h_separation", 7)
	_models.add_theme_constant_override("v_separation", 8)
	for box in [_models, _actions, _foot, _scroll, _warning]:
		add_child(box)
	_actions.add_theme_constant_override("separation", 10)
	_foot.add_theme_constant_override("separation", 8)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(_document)
	_document.size_flags_horizontal = SIZE_EXPAND_FILL
	_document.add_child(_text)
	_document.add_child(_ledger)
	_ledger.add_theme_constant_override("separation", 12)
	_text.size_flags_horizontal = SIZE_EXPAND_FILL
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_override("font", _font)
	_text.add_theme_font_size_override("font_size", 18)
	_text.add_theme_color_override("font_color", KeyCap.PAPER)
	_text.add_theme_constant_override("line_spacing", 4)
	_warning.add_theme_font_override("font", _font)
	_warning.add_theme_font_size_override("font_size", 14)
	_warning.add_theme_color_override("font_color", KeyCap.LIGHT)
	KeyCap.style_scrollbar(_scroll.get_v_scroll_bar())
	resized.connect(_layout)


func _begin(next_page: String, title: String, code: String = "") -> void:
	if not visible:
		_return_focus = get_viewport().gui_get_focus_owner()
	page = next_page
	_heading = title
	_code = code
	_keys.clear()
	for box in [_models, _actions, _foot, _ledger]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_ledger.hide()
	_text.show()
	_models.hide()
	_actions.hide()
	_foot.hide()
	_scroll.hide()
	_warning.hide()
	_scroll.scroll_vertical = 0
	show()


func show_models(model_name: String, level: int, stages: Array, game_mode: bool, can_replay: bool, mode_caption: String) -> void:
	_begin("models", "模型档案", "%02d / %s" % [level + 1, model_name])
	var preferred: Button
	for i in stages.size():
		var stage: Dictionary = stages[i]
		var detail: String = stage.get("gloss", "")
		if i == level:
			detail = "当前模型" if detail.is_empty() else detail + "  ·  当前"
		var key := _key(_models, "Model%d" % i, "model", "%02d  %s" % [i + 1, stage.name], _pick.bind(i), detail)
		if i == level:
			preferred = key
	if game_mode:
		_key(_actions, "Details", "model", "模型说明", _pick.bind(100))
		_key(_actions, "Agents", "ledger", "付费 Agent 明细", _pick.bind(101))
	if can_replay:
		_key(_actions, "Opening", "opening", "重看开场", _pick.bind(103))
	if not mode_caption.is_empty():
		_key(_actions, "Mode", "model", mode_caption, _pick.bind(SWITCH_MODE))
	if game_mode:
		_key(_actions, "Restart", "restart", "重开游戏", _pick.bind(102))
	_key(_actions, "Close", "back", "返回游戏", dismiss)
	_models.visible = not stages.is_empty()
	_actions.show()
	if game_mode and not stages.is_empty():
		_warning.text = "切换代际会覆盖当前试玩进度。"
		_warning.show()
	_finish(preferred)


func show_record(title: String, body: String, code: String) -> void:
	_begin("record", title, code)
	_text.text = body
	_scroll.show()
	_foot.show()
	_finish(_key(_foot, "Close", "back", "返回游戏", dismiss))


func show_agents(agents: Array, format_number: Callable, code: String) -> void:
	_begin("record", "付费 Agent 明细", code)
	_text.hide()
	_ledger.show()
	for agent: Dictionary in agents:
		if not agent.unlocked:
			continue
		var entry := VBoxContainer.new()
		entry.name = "Agent%d" % agent.generation
		entry.add_theme_constant_override("separation", 3)
		_ledger.add_child(entry)
		var heading := HBoxContainer.new()
		heading.add_theme_constant_override("separation", 12)
		entry.add_child(heading)
		_ledger_label(heading, "A%d" % agent.generation, 18, KeyCap.MINT)
		_ledger_label(heading, agent.work, 17, KeyCap.PAPER)
		var volume := "付费 %s    派生比 %s    单席算力 %s" % [
			format_number.call(agent.count), format_number.call(agent.ratio), format_number.call(agent.load)]
		_ledger_label(entry, volume, 15, Color("#b8c7bb"))
		var amounts := HBoxContainer.new()
		entry.add_child(amounts)
		var names := ["任务收入 / 分", "成本 / 分", "会费 / 分", "留存 / 分"]
		var values := [agent.earnings, agent.operating, agent.subscription, agent.retained]
		for i in names.size():
			var field := VBoxContainer.new()
			field.size_flags_horizontal = SIZE_EXPAND_FILL
			field.add_theme_constant_override("separation", 0)
			amounts.add_child(field)
			_ledger_label(field, names[i], 13, Color("#b8c7bb"))
			_ledger_label(field, format_number.call(values[i]), 17, KeyCap.LIGHT if i == 3 else KeyCap.PAPER)
		var rule := ColorRect.new()
		rule.color = Color("#415758")
		rule.custom_minimum_size.y = 1
		entry.add_child(rule)
	if _ledger.get_child_count() == 0:
		_text.text = "TALOS 开放第一代派生协议。"
		_text.show()
		_ledger.hide()
	_scroll.show()
	_foot.show()
	_finish(_key(_foot, "Close", "back", "返回游戏", dismiss))


func _ledger_label(parent: Container, caption: String, points: int, color: Color) -> void:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _font)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", points)
	parent.add_child(label)


func show_restart() -> void:
	_begin("restart", "重开游戏")
	_text.text = "当前存档的进度会被替换。你将从 ECHO 重新开始。"
	_scroll.show()
	_foot.show()
	var cancel := _key(_foot, "Cancel", "back", "取消", dismiss)
	_key(_foot, "Confirm", "restart", "确认重开", _accept_restart)
	_finish(cancel)


func _pick(id: int) -> void:
	if id != 100 and id != 101 and id != 102:
		dismiss()
	selected.emit(id)


func _accept_restart() -> void:
	dismiss()
	restart_confirmed.emit()


func dismiss() -> void:
	hide()
	page = ""
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	_return_focus = null


func _key(box: Container, id: String, glyph: String, caption: String, action: Callable, detail := "") -> Button:
	var key := KeyCap.new()
	key.name = id
	key.size_flags_horizontal = SIZE_EXPAND_FILL
	key.compact = true
	key.clip_text = true
	key.custom_minimum_size.y = 58.0 if box == _models else ROW_HEIGHT
	box.add_child(key)
	key.setup(glyph, caption, Pixels.font(), detail)
	key.pressed.connect(action)
	_keys.append(key)
	return key


func _finish(preferred: Button) -> void:
	_layout()
	for i in _keys.size():
		var next := _keys[i].get_path_to(_keys[(i + 1) % _keys.size()])
		var prior := _keys[i].get_path_to(_keys[posmod(i - 1, _keys.size())])
		_keys[i].focus_next = next
		_keys[i].focus_previous = prior
	(preferred if preferred != null else _keys[0]).grab_focus()


func _layout() -> void:
	if not visible or page.is_empty():
		return
	var inset := 22.0
	var header := 72.0
	var models_width := 0.0
	var height: float
	var width: float
	if page == "models":
		var header_width := 160.0 + Engraving.width(_code, 2)
		width = maxf(292.0, header_width) if not _models.visible else minf(850.0, size.x - 28.0)
		var action_width := 244.0 if _models.visible else width - 2 * inset
		models_width = width - inset * 2.0 - action_width - 16.0 if _models.visible else 0.0
		var body := maxf(_models.get_combined_minimum_size().y if _models.visible else 0, _actions.get_combined_minimum_size().y)
		height = header + body + inset + (28.0 if _warning.visible else 0.0)
		_panel = Rect2(14, 71, width, height)
		var start := _panel.position + Vector2(inset, header)
		_models.position = start
		_models.size = Vector2(models_width,body)
		_actions.position = start + Vector2(models_width + (16 if _models.visible else 0), 0)
		_actions.size = Vector2(action_width, _actions.get_combined_minimum_size().y)
		_warning.position = Vector2(start.x, start.y + body + 8)
		_warning.size = Vector2(width - inset * 2.0, 19)
	else:
		width = minf(638.0 if page == "record" else 452.0, size.x - 40.0)
		var inner := width - inset * 2.0
		_text.size.x = inner
		var content_h := _ledger.get_combined_minimum_size().y if _ledger.visible else _text.get_minimum_size().y
		var text_h := clampf(content_h + 10.0, 53.0, maxf(70.0, size.y - 220.0))
		height = header + text_h + 14.0 + ROW_HEIGHT + inset
		_panel = Rect2(((size - Vector2(width, height)) * 0.5).round(), Vector2(width, height))
		_scroll.position = _panel.position + Vector2(inset, header)
		_scroll.size = Vector2(inner, text_h)
		_foot.position = _scroll.position + Vector2(0, text_h + 14)
		_foot.size = Vector2(inner, ROW_HEIGHT)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not event.echo:
			dismiss()
	elif event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		get_viewport().set_input_as_handled()
		if page == "record" and event.keycode in [KEY_UP, KEY_DOWN]:
			_scroll.scroll_vertical += -34 if event.keycode == KEY_UP else 34
			return
		var dir := Vector2.LEFT if event.keycode == KEY_LEFT else Vector2.RIGHT
		if event.keycode in [KEY_UP, KEY_DOWN]:
			dir = Vector2.UP if event.keycode == KEY_UP else Vector2.DOWN
		_focus_in_direction(dir)


func _focus_in_direction(dir: Vector2) -> void:
	var current := get_viewport().gui_get_focus_owner()
	if current == null or not current in _keys:
		_keys[0].grab_focus()
		return
	var best: Button
	var distance := INF
	for key in _keys:
		var offset := key.get_global_rect().get_center() - current.get_global_rect().get_center()
		var forward := offset.dot(dir)
		if forward <= 1.0:
			continue
		var score := forward + absf(offset.cross(dir)) * 3.0
		if score < distance:
			distance = score
			best = key
	if best != null:
		best.grab_focus()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not _panel.has_point(event.position):
		accept_event()
		dismiss()


func _draw() -> void:
	if page.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO,size), Color("#0a171c78"))
	KeyCap.draw_plate(self, _panel)
	var origin := _panel.position + Vector2(22, 15)
	draw_string(_heading_font, origin + Vector2(0, _heading_font.get_ascent(23)), _heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, KeyCap.PAPER)
	if not _code.is_empty():
		var code_width := Engraving.width(_code, 2)
		Engraving.paint(self, roundi(_panel.end.x - 22.0 - code_width), roundi(origin.y + 7.0), _code, 2, KeyCap.MINT)
	draw_rect(Rect2(_panel.position + Vector2(22, 51), Vector2(_panel.size.x - 44, 1)), Color("#536963"))
