extends Control

signal finished

const Shots = preload("res://opening/shots.gd")
const Plate = preload("res://opening/shot_plate.gd")
const INK := Color("#16242b")
const DECK := Color("#24363b")
const EDGE := Color("#46616a")
const PAPER := Color("#eee2c6")
const MUTED := Color("#a7bab6")
const MINT := Color("#88d9ba")
const GOLD := Color("#f2be73")
const DISSOLVE := 0.75

var replay := false
var _index := 0
var _elapsed := 0.0
var _paused := false
var _focused := true
var _completed := false
var _plate: Plate
var _outgoing: Plate
var _fade_time := DISSOLVE
var _footer: MarginContainer
var _progress: Array[ProgressBar] = []
var _location: Label
var _narration: Label
var _previous: Button
var _next: Button
var _pause: Button


func mount(host: Node, desk: Control, replaying: bool) -> void:
	replay = replaying
	name = "Opening"
	var focus: Control
	if desk != null:
		focus = desk.get_viewport().gui_get_focus_owner()
		desk.set_process_input(false)
		desk.hide()
	finished.connect(_dismiss.bind(desk, focus), CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	host.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _dismiss(desk: Control, focus: Control) -> void:
	queue_free()
	if is_instance_valid(desk):
		desk.show()
		desk.set_process_input(true)
		if is_instance_valid(focus) and focus.is_visible_in_tree():
			focus.grab_focus()


func _ready() -> void:
	_build()
	_show_shot(0)


func _process(delta: float) -> void:
	if _paused or _completed or not _focused:
		return
	if _fade_time < DISSOLVE:
		_fade_time = minf(_fade_time + delta, DISSOLVE)
		_plate.modulate.a = smoothstep(0, DISSOLVE, _fade_time)
		if _fade_time == DISSOLVE:
			_outgoing.clear()
	var duration: float = Shots.SHOTS[_index].seconds
	if duration > 0.0:
		_elapsed += delta
		_progress[_index].value = _elapsed / duration
		if _elapsed >= duration:
			_show_shot(_index + 1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_focused = what == NOTIFICATION_WM_WINDOW_FOCUS_IN
		_hold_media()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _completed or key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_LEFT: _go_back()
		KEY_RIGHT: _advance()
		KEY_ESCAPE: _finish()
		KEY_P: _toggle_pause()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if get_viewport().gui_get_focus_owner() is Button:
				return
			_advance()
		_: return
	get_viewport().set_input_as_handled()


func _build() -> void:
	var background := ColorRect.new()
	background.color = INK
	add_child(background)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for i in 2:
		var plate := Plate.new()
		add_child(plate)
		plate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		if i == 0:
			_outgoing = plate
		else:
			_plate = plate

	var wash := GradientTexture2D.new()
	wash.gradient = Gradient.new()
	wash.gradient.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	wash.gradient.colors = PackedColorArray([Color(INK,0), Color(INK,0.91), INK])
	wash.fill_from = Vector2(0.5,0)
	wash.fill_to = Vector2(0.5,1)
	var shade := TextureRect.new()
	shade.texture = wash
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)

	_footer = MarginContainer.new()
	_footer.add_theme_constant_override("margin_bottom", 18)
	add_child(_footer)
	_footer.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_footer.grow_vertical = GROW_DIRECTION_BEGIN

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	_footer.add_child(content)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 14)
	content.add_child(heading)
	_location = Label.new()
	_location.add_theme_font_size_override("font_size", 15)
	_location.add_theme_color_override("font_color", MINT)
	heading.add_child(_location)

	var track := HBoxContainer.new()
	track.size_flags_vertical = SIZE_SHRINK_CENTER
	track.add_theme_constant_override("separation", 3)
	heading.add_child(track)
	for shot in Shots.SHOTS:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(13, 3)
		bar.max_value = 1.0
		bar.step = 0.0
		bar.show_percentage = false
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", _surface(EDGE))
		bar.add_theme_stylebox_override("fill", _surface(MINT))
		track.add_child(bar)
		_progress.append(bar)

	var sans := SystemFont.new()
	sans.font_names = PackedStringArray(["PingFang SC","Noto Sans CJK SC","Microsoft YaHei","sans-serif"])
	var ui_theme := Theme.new()
	ui_theme.default_font = sans
	theme = ui_theme

	_narration = Label.new()
	_narration.name = "Narration"
	_narration.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narration.add_theme_constant_override("line_spacing", 4)
	_narration.add_theme_font_size_override("font_size", 23)
	_narration.add_theme_color_override("font_color", PAPER)
	_narration.add_theme_color_override("font_shadow_color", Color("#0d161bd0"))
	_narration.add_theme_constant_override("shadow_offset_y", 1)
	content.add_child(_narration)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 6)
	content.add_child(controls)
	_add_button(controls, "Skip", "跳过开场", "Esc", _finish)
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	controls.add_child(spacer)
	_previous = _add_button(controls, "Previous", "上一幕", "←", _go_back)
	_pause = _add_button(controls, "Pause", "暂停", "P", _toggle_pause)
	_next = _add_button(controls, "Next", "下一幕", "→", _advance, true)
	_footer.resized.connect(func() -> void:
		shade.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		shade.offset_top = -_footer.size.y - 98
		_fit_plates()
	)
	resized.connect(_fit_caption_width)
	_fit_caption_width()


func _fit_caption_width() -> void:
	# Keep the caption measure comfortable on wide displays.
	var margin := maxi(28, roundi((size.x - 1032.0) * 0.5))
	_footer.add_theme_constant_override("margin_left", margin)
	_footer.add_theme_constant_override("margin_right", margin)
	_fit_plates()


func _fit_plates() -> void:
	_plate.reserve_caption_space(size, _footer.size.y)
	_outgoing.reserve_caption_space(size, _footer.size.y)


func _add_button(
	parent: Container, node_name: String, caption: String, shortcut_hint: String,
	action: Callable, primary := false
) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.tooltip_text = "%s（%s）" % [caption, shortcut_hint]
	button.custom_minimum_size.y = 32
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 15)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		button.add_theme_color_override(state, INK if primary else MUTED)
	button.add_theme_color_override("font_disabled_color", MUTED.darkened(0.4))
	button.add_theme_stylebox_override("normal", _surface(GOLD if primary else Color.TRANSPARENT, 12))
	button.add_theme_stylebox_override("hover", _surface(GOLD.lightened(0.14) if primary else EDGE.darkened(0.28), 12))
	button.add_theme_stylebox_override("pressed", _surface(GOLD.darkened(0.13) if primary else DECK, 12))
	button.add_theme_stylebox_override("disabled", _surface(Color.TRANSPARENT, 12))
	var focus := _surface(Color.TRANSPARENT)
	focus.set_border_width_all(1)
	focus.border_color = PAPER
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _surface(color: Color, padding := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_left = padding
	style.content_margin_right = padding
	return style


func _show_shot(index: int) -> void:
	_index = index
	_elapsed = 0.0
	var shot: Dictionary = Shots.SHOTS[index]
	var last := index == Shots.SHOTS.size() - 1
	var previous := _plate
	_plate = _outgoing
	_outgoing = previous
	move_child(_plate, 2)
	_outgoing.modulate.a = 1.0
	_plate.present(shot.media)
	_fit_plates()
	var cut := _paused or _outgoing.texture == null
	_fade_time = DISSOLVE if cut else 0.0
	_plate.modulate.a = 1.0 if cut else 0.0
	if cut:
		_outgoing.clear()
	_hold_media()
	_location.text = "%s  /  %s" % [Shots.TITLE, shot.place]
	_narration.text = shot.text
	_previous.disabled = index == 0
	_pause.disabled = last and not _plate.is_motion()
	_next.text = ("返回营业所" if replay else "开始营业") if last else "下一幕"
	_next.tooltip_text = _next.text + "（→）"
	for step in _progress.size():
		_progress[step].value = 1.0 if step < index or (last and step == index) else 0.0


func _go_back() -> void:
	if _index > 0:
		_show_shot(_index - 1)


func _advance() -> void:
	if _index == Shots.SHOTS.size() - 1:
		_finish()
	else:
		_show_shot(_index + 1)


func _toggle_pause() -> void:
	if not _pause.disabled:
		_paused = not _paused
		_pause.text = "继续" if _paused else "暂停"
		_pause.tooltip_text = _pause.text + "（P）"
		_hold_media()


func _hold_media() -> void:
	if _plate != null:
		_plate.hold(_paused or not _focused)
		_outgoing.hold(_paused or not _focused)


func _finish() -> void:
	if not _completed:
		_completed = true
		finished.emit()
