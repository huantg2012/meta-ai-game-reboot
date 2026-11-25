extends ScrollContainer
## Paper notes mounted on the scene's left edge.

const Feed = preload("res://preview/event_feed.gd")
const Icons = preload("res://preview/studio_icons.gd")
const FACES := [Color("#352e43ed"), Color("#403529ed"), Color("#233e3eed")]
const INKS := [Color("#e1c4ed"), Color("#f3cb89"), Color("#a0decc")]
const GLYPHS := ["research", "evolve", "system"]

var _list := VBoxContainer.new()
var _font: Font
var _heavy: Font
var _height_limit := 0.0
var _revision := -1
var _timers: Array[Dictionary] = []


func build(font: Font, heavy: Font) -> void:
	_font = font
	_heavy = heavy
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_AUTO
	clip_contents = true
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	add_child(_list)
	_list.minimum_size_changed.connect(_fit)
	var bar := get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", _box(Color("#15242b"), Vector2(2,0)))
	var handle := _box(Color("#607e7e"), Vector2(2,5))
	for name in ["grabber","grabber_highlight","grabber_pressed"]:
		bar.add_theme_stylebox_override(name,handle)
	hide()


func layout(field: Rect2, bottom_clearance: float) -> void:
	position = field.position + Vector2(12,12)
	size.x = floorf(clampf(field.size.x*0.32,184.0,240.0))
	_height_limit = maxf(0.0,field.size.y-bottom_clearance-12.0)
	_fit()


func sync(feed: Feed, game_time: float) -> void:
	if _revision != feed.revision:
		var bar := get_v_scroll_bar()
		var following := bar.value >= bar.max_value-bar.page-8.0
		for child in _list.get_children():
			_list.remove_child(child)
			child.queue_free()
		_timers.clear()
		for notice: Dictionary in feed.notices:
			_list.add_child(_card(notice))
		_revision = feed.revision
		_fit()
		if following: _follow_latest.call_deferred()
	for timer in _timers:
		var remaining := maxf(0.0,float(timer.end)-game_time)
		var duration := maxf(0.001,float(timer.end)-float(timer.start))
		timer.clock.text = _clock(ceili(remaining))
		timer.progress.value = clampf(1.0-remaining/duration,0.0,1.0)


func _fit() -> void:
	size.y = minf(_height_limit, _list.get_combined_minimum_size().y)
	visible = _list.get_child_count() > 0 and size.y > 0.0


func _follow_latest() -> void:
	scroll_vertical = roundi(get_v_scroll_bar().max_value)


func _card(notice: Dictionary) -> Control:
	var color: Color = INKS[notice.source]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(FACES[notice.source],Vector2(9,7)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",2)
	card.add_child(stack)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",6)
	stack.add_child(header)
	var symbol := Control.new()
	symbol.custom_minimum_size = Vector2(17,16)
	symbol.mouse_filter = MOUSE_FILTER_IGNORE
	var glyph: String = GLYPHS[notice.source]
	symbol.draw.connect(func() -> void:
		Icons.stamp(symbol,Vector2(0,2),glyph,1,color,color.darkened(0.55),color.lightened(0.20)))
	header.add_child(symbol)
	var caption := _label(notice.caption,14,color,_heavy)
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(caption)

	var timer: Dictionary = notice.timer
	if not timer.is_empty():
		var clock := _label("",15,color,_heavy)
		header.add_child(clock)
		var progress := ProgressBar.new()
		progress.show_percentage = false
		progress.max_value = 1.0
		progress.step = 0.0
		progress.custom_minimum_size.y = 3.0
		progress.add_theme_stylebox_override("background",_box(Color(color,0.18),Vector2.ZERO))
		progress.add_theme_stylebox_override("fill",_box(color,Vector2.ZERO))
		stack.add_child(progress)
		_timers.append({"clock":clock, "progress":progress, "start":timer.start, "end":timer.end})

	var title := _label(notice.title,16,Color("#f0e7d5"),_heavy)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(title)
	if not str(notice.detail).is_empty():
		var detail := _label(notice.detail,14,Color("#c9d0c8"),_font)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(detail)
	return card


static func _label(text: String, pixels: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",color)
	label.text = text
	return label


static func _box(color: Color, padding: Vector2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	box.corner_detail = 1
	box.set_content_margin(SIDE_LEFT,padding.x)
	box.set_content_margin(SIDE_RIGHT,padding.x)
	box.set_content_margin(SIDE_TOP,padding.y)
	box.set_content_margin(SIDE_BOTTOM,padding.y)
	return box


static func _clock(seconds: int) -> String:
	if seconds >= 3600: return "%d:%02d:%02d" % [seconds/3600,seconds/60%60,seconds%60]
	return "%02d:%02d" % [seconds/60,seconds%60]
