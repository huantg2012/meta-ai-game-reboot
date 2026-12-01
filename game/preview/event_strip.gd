extends Control
## Collapsible event list within the workshop viewport.

signal layout_changed
signal choice_requested(event: String, choice: String)

const Feed = preload("res://preview/event_feed.gd")
const EventText = preload("res://core/world_event_text.gd")
const Icons = preload("res://preview/studio_icons.gd")
const Palette = preload("res://ui/event_palette.gd")
const Impact = Palette.World.Impact
const CARD_FACE := Color("#203039")
const CARD_COPY := Color("#dedfd8")
const GLYPHS := ["research", "evolve", "system", "system"]
const MARGIN := 12.0
const TAG_SIZE := Vector2(128, 27)
const CARD_GAP := 5.0

var _toggle := Button.new()
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _font: Font
var _heavy: Font
var _expanded := true
var _occupied := Rect2()
var _revision := -1
var _game_time := 0.0
var _cards: Dictionary = {}
var _open_quote := ""


func build(font: Font, heavy: Font) -> void:
	_font = font
	_heavy = heavy
	mouse_filter = MOUSE_FILTER_IGNORE
	_toggle.name = "EventListToggle"
	_toggle.text = "事件列表 0   ▾"
	_toggle.toggle_mode = true
	_toggle.set_pressed_no_signal(true)
	_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_toggle.add_theme_font_override("font", heavy)
	_toggle.add_theme_font_size_override("font_size", 14)
	_toggle.add_theme_color_override("font_color", Color("#c9d8d8"))
	_toggle.add_theme_stylebox_override("normal", _box(Color("#20343a"), Vector2(9, 3)))
	_toggle.add_theme_stylebox_override("hover", _box(Color("#294851"), Vector2(9, 3)))
	_toggle.add_theme_stylebox_override("hover_pressed", _box(Color("#29454c"), Vector2(9, 3)))
	_toggle.add_theme_stylebox_override("pressed", _box(Color("#233a41"), Vector2(9, 3)))
	_toggle.add_theme_stylebox_override("focus", _focus_box(Color("#7d9b9d")))
	_toggle.toggled.connect(_set_expanded)
	add_child(_toggle)

	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = true
	_scroll.clip_contents = true
	add_child(_scroll)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", CARD_GAP)
	_scroll.add_child(_list)
	_list.minimum_size_changed.connect(_fit)
	var bar := _scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 5
	bar.add_theme_stylebox_override("scroll", _box(Color("#15242b"), Vector2(2, 0)))
	var handle := _box(Color("#607e7e"), Vector2(2, 5))
	for name: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(name, handle)
	visibility_changed.connect(_fit)
	hide()


func layout(field: Rect2) -> void:
	position = field.position + Vector2.ONE * MARGIN
	var available := (field.size - Vector2.ONE * MARGIN * 2.0).max(Vector2.ZERO)
	size = Vector2(floorf(minf(clampf(field.size.x * 0.3, 186.0, 222.0), available.x)), available.y)
	_fit()


func occupied_rect() -> Rect2:
	return _occupied


func card_count() -> int:
	return _cards.size()


func _set_expanded(expanded: bool) -> void:
	_expanded = expanded
	_fit()


func sync(feed: Feed, game_time: float) -> void:
	_game_time = game_time
	if _revision != feed.revision:
		var bar := _scroll.get_v_scroll_bar()
		var following := _scroll.visible and bar.value >= bar.max_value - bar.page - 8.0
		var removed := _cards.keys()
		var added := false
		var focus := get_viewport().gui_get_focus_owner()
		var replaced_focus := false
		for index in feed.notices.size():
			var notice := feed.notices[index]
			var key: String = notice.key
			var entry: Dictionary = _cards.get(key, {})
			var has_timer: bool = not notice.timer.is_empty()
			if not entry.is_empty() and (entry.tone != notice.tone or entry.tags != notice.tags or entry.has("clock") != has_timer):
				if is_instance_valid(focus) and entry.panel.is_ancestor_of(focus):
					replaced_focus = true
				_remove_card(key)
				entry = {}
			if entry.is_empty():
				entry = _card(notice, feed)
				_cards[key] = entry
				_list.add_child(entry.panel)
				added = added or not removed.has(key)
			removed.erase(key)
			if entry.title.text != notice.title: entry.title.text = notice.title
			if entry.detail.text != notice.detail: entry.detail.text = notice.detail
			entry.detail.visible = not notice.detail.is_empty()
			entry.timer = notice.timer
			if entry.has("offer"): _sync_world_card(key, entry, notice.world)
			if entry.panel.get_index() != index:
				_list.move_child(entry.panel, index)
		for key: String in removed:
			if is_instance_valid(focus) and _cards[key].panel.is_ancestor_of(focus):
				replaced_focus = true
			_remove_card(key)
			if key == _open_quote: _open_quote = ""
		_revision = feed.revision
		_fit()
		if replaced_focus and _toggle.is_visible_in_tree() and not is_instance_valid(get_viewport().gui_get_focus_owner()):
			_toggle.grab_focus()
		if added and following:
			_follow_latest.call_deferred()
	for entry: Dictionary in _cards.values():
		if not entry.has("clock"):
			continue
		var remaining := maxf(0.0, float(entry.timer.end) - game_time)
		var time := EventText.clock(remaining)
		if entry.clock.text != time: entry.clock.text = time
		entry.progress.visible = entry.timer.has("start")
		if entry.progress.visible:
			var duration := maxf(0.001, float(entry.timer.end) - float(entry.timer.start))
			entry.progress.value = clampf(1.0 - remaining / duration, 0.0, 1.0)
		if entry.has("deliveries"):
			var lines := PackedStringArray()
			for delivery: Dictionary in entry.scheduled:
				var wait := EventText.clock(float(delivery.due) - game_time)
				lines.append("%s 后 · %s" % [wait, EventText.outcome(delivery.action.op, float(delivery.amount))])
			_set_text(entry.deliveries, "待到账\n" + "\n".join(lines) if not lines.is_empty() else "")


func _remove_card(key: String) -> void:
	var panel: Control = _cards[key].panel
	_list.remove_child(panel)
	panel.queue_free()
	_cards.erase(key)


func _fit() -> void:
	_toggle.size = Vector2(minf(TAG_SIZE.x, size.x), TAG_SIZE.y)
	var caption := "事件列表 %d   %s" % [card_count(), "▾" if _expanded else "▸"]
	if _toggle.text != caption: _toggle.text = caption
	_scroll.position = Vector2(0.0, TAG_SIZE.y + CARD_GAP)
	var available := maxf(0.0, size.y - _scroll.position.y)
	var content := _list.get_combined_minimum_size().y
	_scroll.visible = _expanded and card_count() > 0 and available > 0.0
	_scroll.size = Vector2(size.x, minf(available, content))
	# The list can use all available height without intercepting clicks in the blank part of the scene.
	var bounds := _toggle.size
	if _scroll.visible:
		bounds = Vector2(size.x, _scroll.position.y + _scroll.size.y)
	var next := Rect2(position, bounds) if visible else Rect2()
	if next != _occupied:
		_occupied = next
		layout_changed.emit()


func _follow_latest() -> void:
	_scroll.scroll_vertical = roundi(_scroll.get_v_scroll_bar().max_value)


func _card(notice: Dictionary, feed: Feed) -> Dictionary:
	var color: Color = Palette.ACCENTS[notice.tone]
	var card := PanelContainer.new()
	card.mouse_filter = MOUSE_FILTER_PASS
	var face := _box(CARD_FACE, Vector2(8, 6))
	face.border_color = CARD_FACE.lerp(color, 0.21)
	face.set_border_width_all(1)
	card.add_theme_stylebox_override("panel", face)

	var copy := VBoxContainer.new()
	copy.mouse_filter = MOUSE_FILTER_IGNORE
	copy.add_theme_constant_override("separation", 3)
	card.add_child(copy)
	var header := HBoxContainer.new()
	header.mouse_filter = MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 5)
	copy.add_child(header)

	var symbol := Control.new()
	symbol.custom_minimum_size = Vector2(21, 17)
	symbol.mouse_filter = MOUSE_FILTER_IGNORE
	var glyph: String = GLYPHS[notice.source]
	symbol.draw.connect(func() -> void:
		symbol.draw_rect(Rect2(0, 1, 21, 16), CARD_FACE.lerp(color, 0.19))
		Icons.stamp(symbol, Vector2(3, 3), glyph, 1, color, color.darkened(0.46), color.lightened(0.16)))
	header.add_child(symbol)

	var tags := HBoxContainer.new()
	tags.size_flags_horizontal = SIZE_EXPAND_FILL
	tags.add_theme_constant_override("separation", 6)
	header.add_child(tags)
	for caption: String in notice.tags:
		tags.add_child(_label(caption, 12, Palette.ACCENTS[notice.tags[caption]], _heavy))
	var title := _label(notice.title, 15, Color("#f0e7d5"), _heavy, true)
	var detail := _label(notice.detail, 14, CARD_COPY.lerp(color, 0.46), _font, true)
	copy.add_child(title)
	copy.add_child(detail)
	var entry := {"panel":card, "tags":notice.tags, "title":title, "detail":detail, "tone":notice.tone}

	if not notice.timer.is_empty():
		var clock := _label("", 13, color, _heavy)
		header.add_child(clock)
		var progress := ProgressBar.new()
		progress.show_percentage = false
		progress.max_value = 1.0
		progress.step = 0.0
		progress.custom_minimum_size.y = 2.0
		progress.mouse_filter = MOUSE_FILTER_IGNORE
		progress.add_theme_stylebox_override("background", _box(Color(color, 0.18), Vector2.ZERO))
		progress.add_theme_stylebox_override("fill", _box(color, Vector2.ZERO))
		copy.add_child(progress)
		entry.merge({"clock":clock, "progress":progress})
	elif notice.dismissible:
		header.add_child(_dismiss_button(notice.key, color, feed))
	if notice.source == Feed.Source.WORLD:
		var losses := _label("", 13, Palette.ACCENTS[Palette.Tone.RISK], _heavy, true)
		var gains := _label("", 13, Palette.ACCENTS[Palette.Tone.OPPORTUNITY], _heavy, true)
		var story := _label("", 12, Color("#a7bab6"), _font, true)
		var guidance := _label("", 13, CARD_COPY, _font, true)
		var progress_text := _label("", 13, Color("#ffce87"), _heavy, true)
		var receipts := _label("", 13, CARD_COPY, _font, true)
		var deliveries := _label("", 13, Color("#b1ccdc"), _font, true)
		var offer := _action_button("ViewEventOffer")
		offer.pressed.connect(_toggle_quote.bind(notice.key))
		var options := VBoxContainer.new()
		options.add_theme_constant_override("separation", 6)
		var response := _label("", 13, CARD_COPY, _font, true)
		var error := _label("", 13, Palette.ACCENTS[Palette.Tone.RISK], _font, true)
		options.add_child(response)
		for control: Control in [losses, gains, guidance, progress_text, offer, options, receipts, deliveries, story, error]:
			control.hide()
			copy.add_child(control)
		entry.merge({"contract_progress":progress_text, "receipts":receipts, "deliveries":deliveries,
			"offer":offer, "options":options, "response":response, "error":error, "choices":{}, "scheduled":[],
			"losses":losses, "gains":gains, "story":story, "guidance":guidance, "has_effects":false, "preview_lines":[]})
	return entry


func show_choice_error(key: String, text: String) -> void:
	if _cards.has(key) and _cards[key].has("error"):
		_set_text(_cards[key].error, text)


func reveal_offer(key: String, option: String) -> void:
	if not _cards.has(key) or not _cards[key].get("choices", {}).has(option): return
	_toggle.button_pressed = true
	if _open_quote != key: _toggle_quote(key)
	await get_tree().process_frame
	if _open_quote != key or not _cards.has(key) or not _cards[key].choices.has(option): return
	var choice: Dictionary = _cards[key].choices[option]
	_scroll.ensure_control_visible(choice.button)


func _toggle_quote(key: String) -> void:
	var previous := _open_quote
	_open_quote = "" if previous == key else key
	for changed: String in [previous, _open_quote]:
		if _cards.has(changed): _set_quote_visibility(changed, _cards[changed])


func _set_quote_visibility(key: String, entry: Dictionary) -> void:
	var expanded: bool = _open_quote == key and not entry.choices.is_empty()
	entry.options.visible = expanded
	entry.offer.text = "收起报价   ▴" if expanded else "查看报价 · %d 项   ▾" % entry.choices.size()
	var effects: Array = entry.effect_lines
	if not expanded: effects = effects + entry.preview_lines
	_set_effect_group(entry.losses, "减益", effects, Impact.RISK)
	_set_effect_group(entry.gains, "增益", effects, Impact.OPPORTUNITY)
	entry.detail.visible = not entry.has_effects and not expanded and not entry.detail.text.is_empty()
	entry.story.visible = not expanded and not entry.story.text.is_empty()


func _sync_world_card(key: String, entry: Dictionary, world: Dictionary) -> void:
	_set_text(entry.contract_progress, world.get("progress", ""))
	_set_text(entry.receipts, "\n".join(world.get("receipts", [])))
	entry.scheduled = world.get("deliveries", [])
	_set_text(entry.response, world.get("response", ""))
	var story: String = world.get("story", "")
	_set_text(entry.story, "背景 · "+story if not story.is_empty() else "")
	_set_text(entry.guidance, world.get("guidance", ""))
	entry.effect_lines = world.get("effect_lines", [])
	entry.preview_lines = []
	var options: Array = world.get("choices", [])
	var removed: Array = entry.choices.keys()
	for option: Dictionary in options:
		var id: String = option.id
		var choice: Dictionary = entry.choices.get(id, {})
		if choice.is_empty():
			var group := VBoxContainer.new()
			group.add_theme_constant_override("separation", 3)
			var rule := HSeparator.new()
			var button := _action_button("EventChoice_" + id)
			var price := _label("", 13, Color("#ffce87"), _heavy, true)
			var effects := _label("", 13, CARD_COPY, _font, true)
			var losses := _label("", 13, Palette.ACCENTS[Palette.Tone.RISK], _font, true)
			var gains := _label("", 13, Palette.ACCENTS[Palette.Tone.OPPORTUNITY], _font, true)
			var reason := _label("", 13, Palette.ACCENTS[Palette.Tone.RISK], _font, true)
			button.pressed.connect(choice_requested.emit.bind(key, id))
			for control: Control in [rule, price, losses, gains, effects, reason, button]: group.add_child(control)
			entry.options.add_child(group)
			choice = {"group":group, "button":button, "price":price, "effects":effects, "reason":reason, "losses":losses, "gains":gains}
			entry.choices[id] = choice
		removed.erase(id)
		choice.button.text = option.title
		choice.button.disabled = not option.available
		_set_text(choice.price, "支出 ¥" + EventText.quantity(option.cost) if option.cost > 0 else "免费")
		var lines: Array = option.effect_lines
		_set_effect_group(choice.losses, "减益", lines, Impact.RISK)
		_set_effect_group(choice.gains, "增益", lines, Impact.OPPORTUNITY)
		_set_text(choice.effects, EventText.effect_group(lines, Impact.NEUTRAL))
		var first_gain := lines.find_custom(func(line: Dictionary) -> bool: return line.impact == Impact.OPPORTUNITY)
		if first_gain >= 0:
			entry.preview_lines.append({"impact":Impact.OPPORTUNITY, "text":"接单后 · "+str(lines[first_gain].text)})
		for line: Dictionary in lines:
			if line.impact == Impact.RISK: entry.preview_lines.append({"impact":Impact.RISK, "text":"若选择「%s」 · %s" % [option.title,line.text]})
		_set_text(choice.reason, "未满足 · " + option.missing if not option.missing.is_empty() else "")
	for id: String in removed:
		var group: Control = entry.choices[id].group
		entry.options.remove_child(group)
		group.queue_free()
		entry.choices.erase(id)
	entry.offer.visible = not options.is_empty()
	entry.has_effects = not entry.effect_lines.is_empty() or not entry.preview_lines.is_empty()
	_set_quote_visibility(key, entry)


static func _set_effect_group(label: Label, title: String, effects: Array, impact: int) -> void:
	var text := EventText.effect_group(effects, impact)
	_set_text(label, title + " · " + text if not text.is_empty() else "")


func _action_button(node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size.y = 26
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_override("font", _heavy)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color("#ceede2"))
	button.add_theme_color_override("font_disabled_color", Color("#9faead"))
	button.add_theme_stylebox_override("normal", _box(Color("#304a4d"), Vector2(6, 4)))
	button.add_theme_stylebox_override("hover", _box(Color("#3c6061"), Vector2(6, 4)))
	button.add_theme_stylebox_override("pressed", _box(Color("#264047"), Vector2(6, 4)))
	button.add_theme_stylebox_override("disabled", _box(Color("#293b42"), Vector2(6, 4)))
	button.add_theme_stylebox_override("focus", _focus_box(Color("#9bc7bb")))
	return button


static func _set_text(label: Label, text: String) -> void:
	if label.text != text: label.text = text
	label.visible = not text.is_empty()


func _dismiss_button(key: String, color: Color, feed: Feed) -> Button:
	var button := Button.new()
	button.name = "Dismiss"
	button.text = "×"
	button.custom_minimum_size = Vector2(24, 22)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", _heavy)
	button.add_theme_font_size_override("font_size", 18)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(state, color)
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _box(Color(color, 0.16), Vector2.ZERO))
	button.add_theme_stylebox_override("pressed", _box(Color(color, 0.25), Vector2.ZERO))
	button.add_theme_stylebox_override("focus", _focus_box(color))
	button.pressed.connect(func() -> void:
		feed.dismiss(key)
		sync(feed, _game_time))
	return button


static func _label(text: String, pixels: int, color: Color, font: Font, wrap := false) -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.text = text
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func _focus_box(color: Color) -> StyleBoxFlat:
	var box := _box(Color.TRANSPARENT, Vector2.ZERO)
	box.border_color = color
	box.set_border_width_all(1)
	return box


static func _box(color: Color, padding: Vector2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	box.corner_detail = 1
	box.set_content_margin(SIDE_LEFT, padding.x)
	box.set_content_margin(SIDE_RIGHT, padding.x)
	box.set_content_margin(SIDE_TOP, padding.y)
	box.set_content_margin(SIDE_BOTTOM, padding.y)
	return box
