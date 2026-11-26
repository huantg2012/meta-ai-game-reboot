extends ScrollContainer
## Compact notices mounted on the scene's left edge.

const Feed = preload("res://preview/event_feed.gd")
const Icons = preload("res://preview/studio_icons.gd")
const FACES := [Color("#352e43"), Color("#403529"), Color("#233e3e"), Color("#253b46")]
const INKS := [Color("#e1c4ed"), Color("#f3cb89"), Color("#a0decc"), Color("#a6d6e4")]
const GLYPHS := ["research", "evolve", "system", "system"]
const CARD_HEIGHT := 52.0
const CARD_GAP := 5
const VISIBLE_ROWS := 3

var _list := VBoxContainer.new()
var _font: Font
var _heavy: Font
var _height_limit := 0.0
var _revision := -1
var _game_time := 0.0
var _cards: Dictionary = {}


func build(font: Font, heavy: Font) -> void:
	_font = font
	_heavy = heavy
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_AUTO
	clip_contents = true
	follow_focus = true
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", CARD_GAP)
	add_child(_list)
	_list.minimum_size_changed.connect(_fit)
	var bar := get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", _box(Color("#15242b"), Vector2(2, 0)))
	var handle := _box(Color("#607e7e"), Vector2(2, 5))
	for name in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(name, handle)
	hide()


func layout(field: Rect2, bottom_clearance: float) -> void:
	position = field.position + Vector2(12, 12)
	size.x = floorf(minf(clampf(field.size.x * 0.50, 320.0, 400.0), maxf(0.0, field.size.x - 24.0)))
	_height_limit = clampf(field.size.y - bottom_clearance - 12.0, 0.0,
		VISIBLE_ROWS * CARD_HEIGHT + (VISIBLE_ROWS - 1) * CARD_GAP)
	_fit()


func sync(feed: Feed, game_time: float) -> void:
	_game_time = game_time
	if _revision != feed.revision:
		var bar := get_v_scroll_bar()
		var following := bar.value >= bar.max_value - bar.page - 8.0
		var removed := _cards.keys()
		var added := false
		for index in feed.notices.size():
			var notice := feed.notices[index]
			var key: String = notice.key
			if not _cards.has(key):
				_cards[key] = _card(notice, feed)
				_list.add_child(_cards[key].panel)
				added = true
			removed.erase(key)
			var entry: Dictionary = _cards[key]
			entry.detail.text = notice.detail
			if entry.panel.get_index() != index:
				_list.move_child(entry.panel, index)
		for key in removed:
			var panel: Control = _cards[key].panel
			_list.remove_child(panel)
			panel.queue_free()
			_cards.erase(key)
		_revision = feed.revision
		_fit()
		if added and following:
			_follow_latest.call_deferred()
	for entry: Dictionary in _cards.values():
		if not entry.has("clock"):
			continue
		var remaining := maxf(0.0, float(entry.end) - game_time)
		var duration := maxf(0.001, float(entry.end) - float(entry.start))
		entry.clock.text = _clock(ceili(remaining))
		entry.progress.value = clampf(1.0 - remaining / duration, 0.0, 1.0)


func _fit() -> void:
	var count := _list.get_child_count()
	size.y = minf(_height_limit, count * CARD_HEIGHT + maxi(0, count - 1) * CARD_GAP)
	visible = count > 0 and size.y > 0.0


func _follow_latest() -> void:
	scroll_vertical = roundi(get_v_scroll_bar().max_value)


func _card(notice: Dictionary, feed: Feed) -> Dictionary:
	var color: Color = INKS[notice.source]
	var card := Panel.new()
	card.custom_minimum_size.y = CARD_HEIGHT
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", _box(FACES[notice.source], Vector2.ZERO))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	card.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -4
	row.offset_top = 3
	row.offset_bottom = -3

	var symbol := Control.new()
	symbol.custom_minimum_size = Vector2(17, 17)
	symbol.size_flags_vertical = SIZE_SHRINK_CENTER
	symbol.mouse_filter = MOUSE_FILTER_IGNORE
	var glyph: String = GLYPHS[notice.source]
	symbol.draw.connect(func() -> void:
		Icons.stamp(symbol, Vector2(0, 2), glyph, 1, color, color.darkened(0.55), color.lightened(0.20)))
	row.add_child(symbol)

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = SIZE_EXPAND_FILL
	copy.size_flags_vertical = SIZE_SHRINK_CENTER
	copy.add_theme_constant_override("separation", 0)
	row.add_child(copy)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	copy.add_child(header)
	header.add_child(_label(notice.caption, 13, color, _heavy))
	var title := _label(notice.title, 16, Color("#f0e7d5"), _heavy)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)

	var detail := _label(notice.detail, 14, Color("#c9d0c8"), _font)
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	copy.add_child(detail)
	var entry := {"panel": card, "detail": detail}

	var timer: Dictionary = notice.timer
	if not timer.is_empty():
		var clock := _label("", 14, color, _heavy)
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
		entry.merge({"clock": clock, "progress": progress, "start": timer.start, "end": timer.end})

	var dismiss := Button.new()
	dismiss.name = "Dismiss"
	dismiss.text = "×"
	dismiss.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	dismiss.custom_minimum_size = Vector2(36, 36)
	dismiss.size_flags_vertical = SIZE_SHRINK_CENTER
	dismiss.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	dismiss.add_theme_font_override("font", _heavy)
	dismiss.add_theme_font_size_override("font_size", 22)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		dismiss.add_theme_color_override(state, color)
	dismiss.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	dismiss.add_theme_stylebox_override("hover", _box(Color(color, 0.16), Vector2.ZERO))
	dismiss.add_theme_stylebox_override("pressed", _box(Color(color, 0.25), Vector2.ZERO))
	dismiss.add_theme_stylebox_override("hover_pressed", _box(Color(color, 0.25), Vector2.ZERO))
	var focus := _box(Color.TRANSPARENT, Vector2.ZERO)
	focus.border_color = color
	focus.set_border_width_all(1)
	dismiss.add_theme_stylebox_override("focus", focus)
	dismiss.pressed.connect(func() -> void:
		feed.dismiss(notice.key)
		sync(feed, _game_time))
	row.add_child(dismiss)
	return entry


static func _label(text: String, pixels: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.text = text
	return label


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


static func _clock(seconds: int) -> String:
	if seconds >= 3600: return "%d:%02d:%02d" % [seconds/3600,seconds/60%60,seconds%60]
	return "%02d:%02d" % [seconds/60,seconds%60]
