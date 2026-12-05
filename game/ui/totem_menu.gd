extends Control
## The catalogue reads the same offers that execute the purchase and activation.
const Layout = preload("res://preview/totems/totem_layout.gd")
const Totems = preload("res://core/totems.gd")
const ProcessionWindow = preload("res://ui/procession_window.gd")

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
var _body := VBoxContainer.new()
var _columns := HBoxContainer.new()
var _list_scroll := ScrollContainer.new()
var _catalogue := BoxContainer.new()
var _case := PanelContainer.new()
var _window := ProcessionWindow.new()
var _procession := false
var _detail_scroll := ScrollContainer.new()
var _buttons := {}
var _statuses := {}
var _balance: Label
var _title: Label
var _intent: Label
var _benefit: Label
var _cost: Label
var _effects := GridContainer.new()
var _effect_names: Array[Label] = []
var _effect_values: Array[Label] = []
var _income_heading: Label
var _construction_bar := ProgressBar.new()
var _equipment: Label
var _extra: Label
var _effect_rule: Control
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
	_body.add_theme_constant_override("separation", 11)
	_panel.add_child(_body)
	var header := HBoxContainer.new()
	_body.add_child(header)
	var heading := _label(header, 24, PAPER, true)
	heading.text = "硅基崇拜"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_balance = _label(header, 15, SOFT)
	_style_button(_close)
	header.add_child(_close)
	_close.text = "关闭"
	_close.pressed.connect(dismiss)
	_divider(_body)
	_columns.add_theme_constant_override("separation", 18)
	_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(_columns)
	_list_scroll.custom_minimum_size.x = 226
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.follow_focus = true
	_columns.add_child(_list_scroll)
	_catalogue.vertical = true
	_catalogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalogue.add_theme_constant_override("separation", 5)
	_list_scroll.add_child(_catalogue)
	_case.custom_minimum_size.x = 378
	_case.add_theme_stylebox_override("panel", _box(INK, LINE, 2, 2))
	_columns.add_child(_case)
	_case.add_child(_window)
	_case.hide()
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_columns.add_child(_detail_scroll)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 5)
	_detail_scroll.add_child(detail)
	_title = _label(detail, 23, GOLD, true)
	_intent = _label(detail, 15, SOFT)
	_intent.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_equipment = _label(detail, 12, SOFT)
	_equipment.hide()
	_construction_bar.show_percentage = false
	_construction_bar.custom_minimum_size.y = 5
	_construction_bar.add_theme_stylebox_override("background", _box(INK, INK, 0, 0))
	_construction_bar.add_theme_stylebox_override("fill", _box(GOLD, GOLD, 0, 0))
	_construction_bar.hide()
	_construction_bar.tooltip_text = "越接近落成，增益增长越快。主体建成后可继续扩建，额外增益最高为额定增益的两成。代价固定。"
	detail.add_child(_construction_bar)
	_effect_rule = _divider(detail)
	_effect_rule.hide()
	_effects.columns = 3
	_effects.add_theme_constant_override("h_separation", 7)
	_effects.add_theme_constant_override("v_separation", 1)
	detail.add_child(_effects)
	_effects.hide()
	for caption: String in ["增益", "", "代价"]:
		var tone := RISK if caption == "代价" else MINT
		var role := _label(_effects, 12, tone, true)
		role.text = caption
		role.custom_minimum_size.x = 29
		var attribute := _label(_effects, 14, PAPER)
		attribute.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_effect_names.append(attribute)
		var change := _label(_effects, 15, tone, true)
		change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_effect_values.append(change)
	_benefit = _label(detail, 16, MINT)
	_cost = _label(detail, 16, RISK)
	_divider(detail)
	_income_heading = _label(detail, 13, SOFT)
	_income_heading.hide()
	_forecast = _label(detail, 15, PAPER)
	_extra = _label(detail, 13, SOFT)
	_extra.hide()
	for label: Label in [_benefit,_cost,_forecast,_equipment,_extra]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_divider(_body)
	var footer := HBoxContainer.new()
	footer.custom_minimum_size.y = 45
	footer.add_theme_constant_override("separation", 8)
	_body.add_child(footer)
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

func _style_button(button: Button, primary := false, compact := false) -> void:
	button.add_theme_font_override("font", _heavy)
	button.add_theme_font_size_override("font_size", 15 if compact else 16)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var x := 8 if compact else 12
	var y := 4 if compact else 6
	var normal := _box(Color("#403e33") if primary else INK, Color("#a98a57") if primary else LINE, x, y)
	var select := _box(Color("#37544e"), MINT, x, y)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", select)
	button.add_theme_stylebox_override("pressed", select)
	button.add_theme_stylebox_override("disabled", _box(INK, LINE, x, y))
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

func _divider(parent: Control) -> Control:
	var rule := ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)
	return rule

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
		button.icon = _emblem(row.id)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.pressed.connect(_select.bind(row.id))
		_catalogue.add_child(button)
		_buttons[row.id] = button
		var status := _label(button, 13, SOFT, true)
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		status.offset_top = -11.0
		status.offset_bottom = 11.0
		status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_statuses[row.id] = status
		_style_tab(row.id)
	_selected = str(state.active_totem)
	if _selected.is_empty(): _selected = state.totems[0].id
	_confirm = ""
	_error = ""
	_detail_scroll.scroll_vertical = 0
	show()
	sync(state)
	_buttons[_selected].grab_focus()

func _style_tab(id: String) -> void:
	var button: Button = _buttons[id]
	var status: Label = _statuses[id]
	_style_button(button, false, _procession)
	button.custom_minimum_size.y = 31 if _procession else 39
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _procession else Control.SIZE_FILL
	button.add_theme_constant_override("h_separation", 6 if _procession else 9)
	button.add_theme_constant_override("icon_max_width", 19 if _procession else 0)
	status.add_theme_font_size_override("font_size", 12 if _procession else 13)
	status.offset_left = -61 if _procession else -88
	status.offset_right = -5 if _procession else -10
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _procession else HORIZONTAL_ALIGNMENT_CENTER

func _set_procession(enabled: bool) -> void:
	if enabled == _procession: return
	_procession = enabled
	_title.text = ""
	_catalogue.vertical = not enabled
	if enabled:
		_catalogue.reparent(_body, false)
		_body.move_child(_catalogue, _columns.get_index())
	else:
		_catalogue.reparent(_list_scroll, false)
	_list_scroll.visible = not enabled
	_case.visible = enabled
	_effect_rule.visible = enabled
	_effects.visible = enabled
	_income_heading.visible = enabled
	_equipment.visible = enabled
	_extra.visible = enabled
	_benefit.visible = not enabled
	_cost.visible = not enabled
	_body.add_theme_constant_override("separation", 8 if enabled else 11)
	_columns.add_theme_constant_override("separation", 17 if enabled else 18)
	_title.add_theme_font_size_override("font_size", 24 if enabled else 23)
	_intent.add_theme_font_size_override("font_size", 14 if enabled else 15)
	var scroll := _detail_scroll.get_v_scroll_bar()
	if enabled:
		scroll.add_theme_stylebox_override("scroll", _box(INK, INK, 1, 1))
		for part in ["grabber", "grabber_highlight", "grabber_pressed"]:
			scroll.add_theme_stylebox_override(part, _box(LINE, LINE, 2, 2))
	else:
		for part in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
			scroll.remove_theme_stylebox_override(part)
	for id: String in _buttons: _style_tab(id)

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
	_set_procession(int(state.level) < 7)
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
	_sync_details(state, row)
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

func _sync_details(state: Dictionary, row: Dictionary) -> void:
	if _title.text != row.name:
		_title.text = row.name
		_intent.text = row.intent
	if _procession:
		var keys: Array = Totems.MODELS[row.id].factors.keys()
		for i in keys.size():
			_effect_names[i].text = Totems.LABELS[keys[i]]
			_effect_values[i].text = Totems.effect_change(row.id, keys[i], row.strength)
			_effect_values[i].mouse_filter = Control.MOUSE_FILTER_STOP
			_effect_values[i].tooltip_text = "主体建成时　" + Totems.effect_change(row.id, keys[i])
	else:
		_benefit.text = "增益　%s\n　　　%s" % [row.effects[0], row.effects[1]]
		_cost.text = "代价　%s" % row.effects[2]

	var income := "¥%s / 分" % _number.call(state.revenue)
	if not row.active:
		var next := "¥%s / 分" % _number.call(row.revenue)
		income = "¥%s　→　%s" % [_number.call(state.revenue), next] if _procession else income + "　→　" + next
	var notes := PackedStringArray()
	if float(row.research_remaining) >= 0.0:
		var remaining := maxf(0.0, float(state.job.ends) - float(state.time))
		var research := "在研剩余　%s" % _duration.call(remaining)
		if not row.active: research += "　→　%s" % _duration.call(row.research_remaining)
		notes.append(research)
	var stock := ""
	_construction_bar.visible = _procession and row.model_ready and row.core_target > 0
	if _construction_bar.visible:
		var count := int(state.compute_installations)
		var target := int(row.core_target)
		var progress := float(count) / target
		_construction_bar.value = minf(100.0, progress * 100.0)
		stock = "%s　%s　·　%d / %d 台" % ["构建" if row.active else "激活后构建", Totems.percent(progress), count, target]
		stock += "\n主体还需 %d 台" % (target-count) if count < target else "\n主体落成　·　扩建 %d 台" % (count-target)
		stock += "　·　增益发挥 " + Totems.percent(row.strength)
		if row.id == "penguin": notes.append("企鹅工程　L06、L07 可在采购单订购算力专列。")
	elif row.model_ready:
		var count := int(state.compute_installations)
		var needed := Layout.core_count(row.id)
		if count < needed:
			stock = "主设备　%d 台　·　距主体成形还需 %d 台" % [count, needed-count]
		else:
			stock = "主设备　%d 台　·　主体 %d 台，扩建 %d 台" % [count, needed, count-needed]
		if not _procession: notes.append(stock)
		if row.id == "penguin": notes.append("企鹅工程　L06、L07 可在采购单订购算力专列。")
	elif _procession and row.id == "twin_towers":
		stock = "暂定剪影　·　正式模型待交付"
	if row.model_ready and _procession:
		notes.append("设备灯　蓝色为订户占用，紫色为研究或进化锁定，空闲熄灯。")
	elif row.id == "eye":
		notes.append("虹膜　金黄表示订户占用，亮紫表示研究或进化锁定，暗处表示空闲。")
	if _procession:
		_window.present(row.id, row.owned)
		_income_heading.text = "当前订阅收入" if row.active else "激活后订阅收入"
		_forecast.text = income
		_equipment.text = stock
		_extra.text = "\n".join(notes)
	else:
		notes.insert(0, "订阅收入　" + income)
		_forecast.text = "\n".join(notes)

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
