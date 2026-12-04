extends Control
## The catalogue reads the same offers that execute the purchase and activation.
const Layout = preload("res://preview/totems/totem_layout.gd")

signal ordered(kind: String, id: String)

const INK := Color("#192a31")
const PANEL := Color("#20353b")
const LINE := Color("#435e63")
const PAPER := Color("#efe7d5")
const SOFT := Color("#a7bebc")
const MINT := Color("#8ce1c5")
const GOLD := Color("#efc685")
const RISK := Color("#f0a090")
const PANEL_SIZE := Vector2(748,414)
const BADGES := {
	"eye": [
		".............", "....#####....", "..##..#..##..", ".#...###...#.", "#....###....#",
		".#...###...#.", "..##..#..##..", "....#####....", ".............",
	],
	"penguin": [
		".....###.....", "....####....", "....#####....", "....##.......", "...#####.....",
		".#######.#...", ".#.######....", "...######....", "...##..##....",
	],
	"twin_towers": [
		"...#.........", "...##........", "..###....#...", "..###...##...", "..###..###...",
		"..###..###...", "..###..###...", "..###..###...", "..###..###...",
	],
	"cathedral": [
		"...#.....#...", "...#.....#...", "..###...###..", "..###...###..",
		"..####.####..", ".###########.", ".#####.#####.", ".#####.#####.",
		"#############",
	],
}

var _font: Font
var _heavy: Font
var _number: Callable
var _duration: Callable
var _state: Dictionary
var _selected := ""
var _confirm := ""
var _error := ""
var _return_focus: Control
var _panel := PanelContainer.new()
var _catalogue := VBoxContainer.new()
var _detail_scroll := ScrollContainer.new()
var _buttons := {}
var _statuses := {}
var _balance: Label
var _title: Label
var _intent: Label
var _benefit: Label
var _cost: Label
var _forecast: Label
var _note: Label
var _action := Button.new()
var _back := Button.new()
var _close := Button.new()

func build(font: Font, heavy: Font, number: Callable, duration: Callable) -> void:
	_font = font
	_heavy = heavy
	_number = number
	_duration = duration
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_panel)
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.add_theme_stylebox_override("panel", _box(PANEL, LINE, 18, 15))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 11)
	_panel.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var heading := _label(header, 24, PAPER, true)
	heading.text = "硅基崇拜"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_balance = _label(header, 15, SOFT)
	_style_button(_close)
	header.add_child(_close)
	_close.text = "关闭"
	_close.pressed.connect(dismiss)
	_divider(body)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size.x = 226
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.follow_focus = true
	columns.add_child(list_scroll)
	_catalogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalogue.add_theme_constant_override("separation", 5)
	list_scroll.add_child(_catalogue)
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(_detail_scroll)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 5)
	_detail_scroll.add_child(detail)
	_title = _label(detail, 23, GOLD, true)
	_intent = _label(detail, 15, SOFT)
	_intent.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_benefit = _label(detail, 16, MINT)
	_cost = _label(detail, 16, RISK)
	_divider(detail)
	_forecast = _label(detail, 15, PAPER)
	for label: Label in [_benefit,_cost,_forecast]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_divider(body)
	var footer := HBoxContainer.new()
	footer.custom_minimum_size.y = 45
	footer.add_theme_constant_override("separation", 8)
	body.add_child(footer)
	_note = _label(footer, 15, SOFT)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note.max_lines_visible = 2
	_style_button(_back)
	_back.text = "取消"
	_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(_cancel)
	footer.add_child(_back)
	_style_button(_action, true)
	_action.custom_minimum_size.x = 136
	_action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_action.pressed.connect(_pressed)
	footer.add_child(_action)
	hide()

func _box(fill: Color, edge: Color, x: int, y: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	for side in [SIDE_LEFT, SIDE_RIGHT]: box.set_content_margin(side, x)
	for side in [SIDE_TOP, SIDE_BOTTOM]: box.set_content_margin(side, y)
	return box

func _style_button(button: Button, primary := false) -> void:
	button.add_theme_font_override("font", _heavy)
	button.add_theme_font_size_override("font_size", 16)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal := _box(Color("#403e33") if primary else INK, Color("#a98a57") if primary else LINE, 12, 6)
	var select := _box(Color("#37544e"), MINT, 12, 6)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", select)
	button.add_theme_stylebox_override("pressed", select)
	button.add_theme_stylebox_override("disabled", _box(INK, LINE, 12, 6))
	var focus := _box(Color.TRANSPARENT, GOLD, 0, 0)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", GOLD if primary else PAPER)
	button.add_theme_color_override("font_disabled_color", SOFT)

func _label(parent: Control, points: int, color: Color, bold := false) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", _heavy if bold else _font)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _divider(parent: Control) -> void:
	var rule := ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)

func _emblem(id: String) -> Texture2D:
	var image := Image.create_empty(28, 24, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var rows: Array = BADGES.get(id, [])
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				image.fill_rect(Rect2i(x * 2, 3 + y * 2, 2, 2), Color.WHITE)
	return ImageTexture.create_from_image(image)

func open(state: Dictionary, return_focus: Control) -> void:
	if state.get("totems", []).is_empty(): return
	_return_focus = return_focus
	for row: Dictionary in state.totems:
		if _buttons.has(row.id): continue
		var button := Button.new()
		button.name = row.id
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.custom_minimum_size.y = 39
		button.icon = _emblem(row.id)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.add_theme_constant_override("h_separation", 9)
		_style_button(button)
		button.pressed.connect(_select.bind(row.id))
		_catalogue.add_child(button)
		_buttons[row.id] = button
		var status := _label(button, 13, SOFT, true)
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		status.offset_left = -88.0
		status.offset_right = -10.0
		status.offset_top = -11.0
		status.offset_bottom = 11.0
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_statuses[row.id] = status
	_selected = str(state.active_totem)
	if _selected.is_empty(): _selected = state.totems[0].id
	_confirm = ""
	_error = ""
	_detail_scroll.scroll_vertical = 0
	show()
	sync(state)
	_buttons[_selected].grab_focus()

func _select(id: String) -> void:
	_selected = id
	_detail_scroll.scroll_vertical = 0
	_cancel()

func _cancel() -> void:
	_confirm = ""
	_error = ""
	sync(_state)

func _row() -> Dictionary:
	for row: Dictionary in _state.get("totems", []):
		if row.id == _selected: return row
	return {}

func _status(row: Dictionary) -> Array:
	if row.active: return ["已激活",MINT]
	if row.owned: return ["已购买",PAPER]
	if row.can_buy: return ["可购买",GOLD]
	match row.buy_reason:
		"cash": return ["余额不足",RISK]
		"wrong_stage": return ["等级不足",SOFT]
		"model_pending": return ["待开放",SOFT]
	return ["购买受限",SOFT]

func _operation(row: Dictionary) -> String:
	if row.active: return "deactivate_totem" if row.get("can_deactivate",false) else ""
	return "activate_totem" if row.owned else "buy_totem"

func sync(state: Dictionary) -> void:
	if not visible: return
	_state = state
	var row := _row()
	if row.is_empty():
		dismiss()
		return
	for id: String in _buttons:
		_buttons[id].visible = _state.totems.any(func(entry: Dictionary) -> bool: return entry.id == id)
	for entry: Dictionary in _state.totems:
		if not _buttons.has(entry.id): continue
		var button: Button = _buttons[entry.id]
		var status: Label = _statuses[entry.id]
		var appearance := _status(entry)
		if status.text != appearance[0]:
			status.text = appearance[0]
			status.add_theme_color_override("font_color",appearance[1])
		button.text = entry.name
		button.tooltip_text = str(status.text)
		button.set_pressed_no_signal(entry.id == _selected)
	_balance.text = "可用余额　¥%s　 " % ("∞" if state.get("unlimited_cash", false) else _number.call(state.cash))
	_title.text = row.name
	_intent.text = row.intent
	_benefit.text = "增益　%s\n　　　%s" % [row.effects[0], row.effects[1]]
	_cost.text = "代价　%s" % row.effects[2]
	var projected := "订阅收入　¥%s / 分" % _number.call(state.revenue)
	if not row.active:
		projected += "　→　¥%s / 分" % _number.call(row.revenue)
	if float(row.research_remaining) >= 0.0:
		var left := maxf(0.0, float(state.job.ends) - float(state.time))
		projected += "\n在研剩余　%s" % _duration.call(left)
		if not row.active: projected += "　→　%s" % _duration.call(row.research_remaining)
	if row.model_ready:
		var count := int(state.compute_installations)
		var needed := Layout.core_count(row.id)
		if count < needed:
			projected += "\n主设备　%d 台　·　距主体成形还需 %d 台" % [count,needed-count]
		else:
			projected += "\n主设备　%d 台　·　主体 %d 台，扩建 %d 台" % [count,needed,count-needed]
		if row.id == "penguin":
			projected += "\n企鹅工程　L06、L07 可在采购单订购算力专列。"
	if row.model_ready and int(state.level) < 7:
		projected += "\n设备灯　蓝色为订户占用，紫色为研究或进化锁定，空闲熄灯。"
	elif row.id == "eye":
		projected += "\n虹膜　金黄表示订户占用，亮紫表示研究或进化锁定，暗处表示空闲。"
	_forecast.text = projected
	var kind := _operation(row)
	var available: bool = kind == "deactivate_totem" or (row.can_activate if row.owned else row.can_buy)
	if not available or _confirm != kind: _confirm = ""
	_back.visible = not _confirm.is_empty()
	_action.disabled = not available
	var price := "¥%s" % _number.call(row.cash)
	if row.active:
		_action.text = "确认关闭" if _confirm == "deactivate_totem" else ("关闭图腾" if available else "已激活")
		_note.text = "关闭后，设备回到普通机阵，图腾的增益与代价立即结束。" if _confirm == "deactivate_totem" else "本图腾的增益与代价正在生效。"
	elif not row.model_ready:
		_action.text = "待开放"
		_note.text = "模型待交付，暂未开放购买。"
	elif not row.owned:
		_action.text = ("确认支付 " if _confirm == kind else "购买 ") + price
		match str(row.buy_reason):
			"wrong_stage": _note.text = "达到 L%02d 后开放购买。" % int(row.level)
			"cash": _note.text = "距离购入还差 ¥%s。" % _number.call(maxf(0.0, float(row.cash) - float(state.cash)))
			_:
				var balance: String = "∞" if state.get("unlimited_cash", false) else _number.call(state.cash - row.cash)
				_note.text = "支付后余额约 ¥%s。购买后可自行激活。" % balance if _confirm == kind else "一次购买，永久拥有。激活后增益与代价同时生效。"
	else:
		_action.text = "确认激活" if _confirm == kind else "激活图腾"
		if not available:
			_note.text = "距离可激活还剩 %s" % _duration.call(state.totem_switch_remaining)
		else:
			var active := ""
			for entry: Dictionary in state.totems:
				if entry.active: active = entry.name
			_note.text = ("将替换%s。"%active if not active.is_empty() else "") + "激活后，需等待 8 分钟才能再次切换。"
	if not _error.is_empty(): _note.text = _error

func _pressed() -> void:
	if _action.disabled: return
	var row := _row()
	var kind := _operation(row)
	if _confirm == kind:
		_confirm = ""
		ordered.emit(kind, _selected)
	else:
		_confirm = kind
		_error = ""
		sync(_state)

func show_error(reason: String) -> void:
	var messages := {"cash":"余额不足", "totem_cooldown":"尚在切换冷却中", "wrong_stage":"当前代际尚未开放",
		"model_pending":"模型待交付", "already_owned":"已拥有这尊图腾", "not_owned":"请先购买这尊图腾",
		"already_active":"这尊图腾已激活", "not_active":"这尊图腾当前未激活"}
	_error = str(messages.get(reason, "当前无法执行操作"))
	sync(_state)

func dismiss() -> void:
	hide()
	_state = {}
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree(): _return_focus.grab_focus()
	_return_focus = null

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed: return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if event.echo: return
		if _confirm.is_empty(): dismiss()
		else: _cancel()
	elif event.keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		get_viewport().set_input_as_handled()
		var keys := _buttons.values().filter(func(button: Button) -> bool: return button.visible)
		if _back.visible: keys.append(_back)
		if not _action.disabled: keys.append(_action)
		keys.append(_close)
		var i := keys.find(get_viewport().gui_get_focus_owner())
		var backwards: bool = event.keycode in [KEY_LEFT, KEY_UP] or event.keycode == KEY_TAB and event.shift_pressed
		keys[posmod(i + (-1 if backwards else 1), keys.size())].grab_focus()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not _panel.get_global_rect().has_point(event.global_position):
		accept_event()
		dismiss()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#071217c9"))
