extends Control
## A model register with generation, research and subscriber records.

signal selected(id: int)

const KeyCap = preload("res://ui/menu_key.gd")
const Pixels = preload("res://ui/menu_pixels.gd")
const Engraving = preload("res://preview/studio_type.gd")
const EventPalette = preload("res://ui/event_palette.gd")
const EventText = preload("res://core/world_event_text.gd")
const Impact = EventPalette.World.Impact
const ROW_HEIGHT := 44.0
const SWITCH_MODE := 104
const WORLD_EVENTS := 105

var page := ""
var _font: Font
var _heading_font: Font
var _heading := ""
var _code := ""
var _panel := Rect2()
var _model_origin := Vector2.ZERO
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
var _world_rows: Array[Label] = []
var _world_items: Array[Label] = []
var _world_choices: Dictionary = {}
var _world_deliveries: Array[Label] = []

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
	_document.minimum_size_changed.connect(_on_document_size_changed)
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
	_world_rows.clear()
	_world_items.clear()
	_world_choices.clear()
	_world_deliveries.clear()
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


func show_models(model_name: String, level: int, stages: Array, origin: Vector2, game_mode: bool, mode_caption: String, has_world_events: bool) -> void:
	_model_origin = origin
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
		if has_world_events:
			_key(_actions, "WorldEvents", "confirm", "事件", _pick.bind(WORLD_EVENTS))
	else:
		_key(_actions, "Opening", "opening", "重看开场", _pick.bind(103))
	if not mode_caption.is_empty():
		_key(_actions, "Mode", "playtest", mode_caption, _pick.bind(SWITCH_MODE))
	_key(_actions, "Close", "back", "关闭档案", dismiss)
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
	_finish(_key(_foot, "Close", "back", "关闭档案", dismiss))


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
	_finish(_key(_foot, "Close", "back", "关闭档案", dismiss))


func _ledger_label(parent: Container, caption: String, points: int, color: Color) -> void:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _font)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", points)
	parent.add_child(label)


func show_world(world: Dictionary, tab: String, now: float, view_tab: Callable, submit: Callable, number: Callable) -> void:
	var previous_scroll := _scroll.scroll_vertical if page == "world" else 0
	_begin("world", "世界事件")
	_text.hide()
	_ledger.show()
	_scroll.show()
	_foot.show()
	var tabs := {"active":"当前", "calendar":"日历", "history":"历史"}
	if world.has("test_events"): tabs["test_events"] = "试玩"
	for key: String in tabs:
		_key(_foot, "World_"+key, "ledger", tabs[key], view_tab.bind(key))
	var close := _key(_foot, "Close", "back", "关闭", dismiss)
	var entries: Array = world.get(tab, [])
	if entries.is_empty():
		_world_label(_ledger, "目前没有生效的世界事件" if tab == "active" else "暂无记录", 16, KeyCap.PAPER)
	if tab == "calendar":
		_world_label(_ledger, "以下是下一次开放时间。事件要在届时满足条件才会触发。", 14, Color("#a7bab6"))
		var markets := PackedStringArray()
		var names := {"supply":"供应","rival":"竞品","users":"口碑","research":"研发","contracts":"采购","agents":"任务"}
		for market: Dictionary in world.get("markets", []):
			if not str(market.last).is_empty(): markets.append("%s · %s" % [names[market.group],market.last])
		if not markets.is_empty():
			_world_label(_ledger, "最近动向  "+ " / ".join(markets), 14, Color("#a7bab6"))
	for row: Dictionary in entries:
		var entry := VBoxContainer.new()
		entry.add_theme_constant_override("separation", 6)
		_ledger.add_child(entry)
		var accent: Color = EventPalette.ACCENTS[EventPalette.world_tone(row)]
		_world_rows.append(_world_label(entry, _world_title(row,tab,now), 17, KeyCap.LIGHT))
		var effect_lines: Array = row.get("effect_lines", [])
		if not effect_lines.is_empty():
			_set_effects({"losses":_world_label(entry, "", 15, EventPalette.ACCENTS[EventPalette.Tone.RISK]),
				"gains":_world_label(entry, "", 15, EventPalette.ACCENTS[EventPalette.Tone.OPPORTUNITY])}, effect_lines)
		if not str(row.get("result","")).is_empty():
			_world_label(entry, "结果 · "+str(row.result), 15, KeyCap.PAPER.lerp(accent,0.62))
		else:
			if row.has("summary") and effect_lines.is_empty() and row.get("choices", []).is_empty():
				_world_label(entry, row.summary, 15, KeyCap.PAPER.lerp(accent,0.62))
			if not str(row.get("guidance","")).is_empty() and row.get("response","").is_empty():
				_world_label(entry, row.guidance, 14, KeyCap.PAPER)
			if not str(row.get("response","")).is_empty(): _world_label(entry, row.response, 14, Color("#a7bab6"))
		if tab == "active":
			var items := _world_label(entry, "", 14, KeyCap.PAPER)
			_set_world_items(items, row)
			_world_items.append(items)
		for option: Dictionary in row.get("choices", []):
			var detail := "支出 ¥%s" % number.call(option.cost) if float(option.cost) > 0.0 else "免费"
			var button := _key(entry, "Choose_"+str(option.id), "confirm", option.title, submit.bind(row.key, option.id), detail)
			button.disabled = not option.available
			var effects := {"losses":_world_label(entry,"",15,EventPalette.ACCENTS[EventPalette.Tone.RISK]),
				"gains":_world_label(entry,"",15,EventPalette.ACCENTS[EventPalette.Tone.OPPORTUNITY]),
				"conditions":_world_label(entry,"",14,KeyCap.PAPER)}
			_set_effects(effects, option.effect_lines)
			var reason := _world_label(entry, "", 14, Color("#edb29a"))
			_set_world_choice_reason(reason,option.get("missing",""))
			_world_choices[str(row.key)+"/"+str(option.id)] = {"button":button,"reason":reason,"effects":effects}
		if not str(row.get("story","")).is_empty():
			_world_label(entry, "背景 · "+str(row.story), 14, Color("#a7bab6"))
		if tab == "test_events":
			_key(entry, "Fire", "playtest", "触发试玩事件", submit.bind("", row.id))
		var rule := ColorRect.new()
		rule.color = Color("#415758").lerp(accent,0.25)
		rule.custom_minimum_size.y = 1
		entry.add_child(rule)
	if tab == "active" and not world.get("deliveries",[]).is_empty():
		_world_label(_ledger, "待到账", 16, KeyCap.LIGHT)
		for delivery: Dictionary in world.get("deliveries", []):
			_world_deliveries.append(_world_label(_ledger,_world_delivery(delivery,now),15,KeyCap.PAPER))
	_finish(close if entries.is_empty() else _foot.get_node("World_"+tab))
	_scroll.set_deferred("scroll_vertical", previous_scroll)


func update_world(world: Dictionary, tab: String, now: float) -> void:
	if tab != "active" and tab != "calendar": return
	var entries: Array = world.get(tab, [])
	for index in mini(entries.size(),_world_rows.size()):
		var row: Dictionary = entries[index]
		var label := _world_rows[index]
		var title := _world_title(row,tab,now)
		if label.text != title: label.text = title
		if tab == "active": _set_world_items(_world_items[index], row)
		for option: Dictionary in row.get("choices", []):
			var choice: Dictionary = _world_choices.get(str(row.key)+"/"+str(option.id),{})
			if not choice.is_empty():
				choice.button.disabled = not option.available
				_set_world_choice_reason(choice.reason,option.get("missing",""))
				_set_effects(choice.effects, option.effect_lines)
	if tab == "active":
		var deliveries: Array = world.get("deliveries",[])
		for index in mini(deliveries.size(),_world_deliveries.size()):
			var text := _world_delivery(deliveries[index],now)
			if _world_deliveries[index].text != text: _world_deliveries[index].text = text


func _set_effects(labels: Dictionary, lines: Array) -> void:
	for key: String in labels:
		var impact: int = {"losses":Impact.RISK, "gains":Impact.OPPORTUNITY, "conditions":Impact.NEUTRAL}[key]
		var prefix: String = {"losses":"减益 · ", "gains":"增益 · ", "conditions":""}[key]
		var text := EventText.effect_group(lines, impact)
		labels[key].text = prefix + text if not text.is_empty() else ""
		labels[key].visible = not text.is_empty()


func _set_world_items(label: Label, row: Dictionary) -> void:
	var names: String = row.get("affected_items", "")
	var caption := "影响项目　" + names if not names.is_empty() else ""
	if label.text != caption: label.text = caption
	label.visible = not names.is_empty()


func _set_world_choice_reason(label: Label, reason: String) -> void:
	var text := "" if reason.is_empty() else "未满足 · "+reason
	if label.text != text: label.text = text
	label.visible = not text.is_empty()


func _world_delivery(delivery: Dictionary, now: float) -> String:
	return "%s · %s后 %s" % [delivery.title,_world_duration(float(delivery.due)-now),
		EventText.outcome(delivery.action.op,float(delivery.amount))]


func _world_title(row: Dictionary, tab: String, now: float) -> String:
	var title: String = row.title
	if row.has("remaining"):
		if not row.get("ongoing",true):
			return title+"  ·  已接单" if row.get("claimed",false) else title+"  ·  已触发"
		title += "  ·  预告" if row.phase == "warning" else ""
		if row.get("claimed",false):
			title += "  ·  待履约" if row.get("contract_pending",false) else "  ·  已接受"
		title += "  ·  剩余 " + _world_duration(float(row.remaining))
	elif row.has("at") and tab == "calendar":
		title += "  ·  " + _world_duration(float(row.at)-now) + "后"
	elif row.has("at") and tab == "history":
		title += "  ·  " + _world_duration(float(row.at))
	return title


func _world_label(parent: Container, caption: String, points: int, ink: Color) -> Label:
	_ledger_label(parent, caption, points, ink)
	var label := parent.get_child(parent.get_child_count()-1) as Label
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func _world_duration(seconds: float) -> String:
	var total := maxi(0, ceili(seconds))
	return "%02d:%02d:%02d" % [total/3600,total/60%60,total%60] if total >= 3600 else "%02d:%02d" % [total/60,total%60]


func _pick(id: int) -> void:
	if id not in [100, 101, WORLD_EVENTS]:
		dismiss()
	selected.emit(id)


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


func _on_document_size_changed() -> void:
	# Wrapped labels acquire their final minimum size after the container sort.
	if page == "world" and visible: _layout.call_deferred()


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
		_panel = Rect2(_model_origin, Vector2(width, height))
		var start := _panel.position + Vector2(inset, header)
		_models.position = start
		_models.size = Vector2(models_width,body)
		_actions.position = start + Vector2(models_width + (16 if _models.visible else 0), 0)
		_actions.size = Vector2(action_width, _actions.get_combined_minimum_size().y)
		_warning.position = Vector2(start.x, start.y + body + 8)
		_warning.size = Vector2(width - inset * 2.0, 19)
	else:
		width = minf(638.0, size.x - 40.0)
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
