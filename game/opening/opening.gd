extends Control

signal finished

const Shots = preload("res://opening/shots.gd")
const Plate = preload("res://opening/shot_plate.gd")
const INK := Color("#16242b")
const PAPER := Color("#eee2c6")
const MUTED := Color("#a8b6b2")
const MINT := Color("#88d9ba")
const DISSOLVE := 0.60
const SKIP_HOLD_SECONDS := 0.90
const TAP_SLOP := 18.0
const NO_POINTER := -2
const MOUSE_POINTER := -1

var _index := 0
var _focused := true
var _completed := false
var _pointer_id := NO_POINTER
var _pointer_origin := Vector2.ZERO
var _holding_space := false
var _held_seconds := 0.0
var _plate: Plate
var _outgoing: Plate
var _fade_time := DISSOLVE
var _footer: MarginContainer
var _narration: Label
var _hold_progress: ProgressBar


func mount(host: Node, desk: Control, _replaying: bool) -> void:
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
	if _completed or not _focused:
		return
	if _fade_time < DISSOLVE:
		_fade_time = minf(_fade_time + delta, DISSOLVE)
		_plate.modulate.a = smoothstep(0.0, DISSOLVE, _fade_time)
		if _fade_time == DISSOLVE:
			_outgoing.clear()
	if _holding_space:
		_held_seconds += delta
		_hold_progress.value = _held_seconds
		if _held_seconds >= SKIP_HOLD_SECONDS:
			_finish()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			_focused = what == NOTIFICATION_WM_WINDOW_FOCUS_IN
			_pointer_id = NO_POINTER
			_release_space()
			if _plate != null:
				_plate.hold(not _focused)
				_outgoing.hold(not _focused)


func _input(event: InputEvent) -> void:
	# Consume the release that turns the last page before restoring the desk.
	get_viewport().set_input_as_handled()
	if _completed or not _focused or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey:
		if event.keycode == KEY_SPACE and not event.echo:
			if event.pressed:
				_holding_space = true
				_hold_progress.modulate.a = 1.0
			else:
				_release_space()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_button(MOUSE_POINTER, event.position, event.pressed, event.canceled)
	elif event is InputEventScreenTouch:
		_pointer_button(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventMouseMotion and _pointer_id == MOUSE_POINTER:
		_cancel_drag(event.position)
	elif event is InputEventScreenDrag and _pointer_id == event.index:
		_cancel_drag(event.position)


func _pointer_button(id: int, pos: Vector2, pressed: bool, canceled: bool) -> void:
	if pressed and _pointer_id == NO_POINTER:
		_pointer_id = id
		_pointer_origin = pos
	elif not pressed and _pointer_id == id:
		_pointer_id = NO_POINTER
		if not canceled and pos.distance_to(_pointer_origin) <= TAP_SLOP:
			_advance()


func _cancel_drag(pos: Vector2) -> void:
	if pos.distance_to(_pointer_origin) > TAP_SLOP:
		_pointer_id = NO_POINTER


func _release_space() -> void:
	_holding_space = false
	_held_seconds = 0.0
	if _hold_progress != null:
		_hold_progress.value = 0.0
		_hold_progress.modulate.a = 0.0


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
	wash.gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	wash.gradient.colors = PackedColorArray([Color(INK, 0), Color(INK, 0.91), INK])
	wash.fill_from = Vector2(0.5, 0)
	wash.fill_to = Vector2(0.5, 1)
	var shade := TextureRect.new()
	shade.texture = wash
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)

	var sans := SystemFont.new()
	sans.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "Microsoft YaHei", "sans-serif"])
	var ui_theme := Theme.new()
	ui_theme.default_font = sans
	theme = ui_theme

	_footer = MarginContainer.new()
	_footer.add_theme_constant_override("margin_bottom", 22)
	add_child(_footer)
	_footer.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_footer.grow_vertical = GROW_DIRECTION_BEGIN
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	_footer.add_child(content)

	_narration = Label.new()
	_narration.name = "Narration"
	_narration.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narration.add_theme_constant_override("line_spacing", 4)
	_narration.add_theme_font_size_override("font_size", 23)
	_narration.add_theme_color_override("font_color", PAPER)
	_narration.add_theme_color_override("font_shadow_color", Color("#0d161bd0"))
	_narration.add_theme_constant_override("shadow_offset_y", 1)
	content.add_child(_narration)

	var skip_hint := VBoxContainer.new()
	skip_hint.size_flags_horizontal = SIZE_SHRINK_END
	skip_hint.add_theme_constant_override("separation", 2)
	content.add_child(skip_hint)
	var label := Label.new()
	label.text = "长按空格跳过"
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", MUTED)
	skip_hint.add_child(label)

	_hold_progress = ProgressBar.new()
	_hold_progress.name = "HoldProgress"
	_hold_progress.max_value = SKIP_HOLD_SECONDS
	_hold_progress.step = 0.0
	_hold_progress.custom_minimum_size.y = 2.0
	_hold_progress.show_percentage = false
	_hold_progress.mouse_filter = MOUSE_FILTER_IGNORE
	_hold_progress.modulate.a = 0.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color(MUTED, 0.22)
	var fill := StyleBoxFlat.new()
	fill.bg_color = MINT
	_hold_progress.add_theme_stylebox_override("background", track)
	_hold_progress.add_theme_stylebox_override("fill", fill)
	skip_hint.add_child(_hold_progress)

	_footer.resized.connect(func() -> void:
		shade.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		shade.offset_top = -_footer.size.y - 90
		_fit_plates()
	)
	resized.connect(_fit_caption_width)
	_fit_caption_width()


func _fit_caption_width() -> void:
	var margin := maxi(28, roundi((size.x - 1032.0) * 0.5))
	_footer.add_theme_constant_override("margin_left", margin)
	_footer.add_theme_constant_override("margin_right", margin)
	_fit_plates()


func _fit_plates() -> void:
	_plate.reserve_caption_space(size, _footer.size.y)
	_outgoing.reserve_caption_space(size, _footer.size.y)


func _show_shot(index: int) -> void:
	_index = index
	var shot: Dictionary = Shots.SHOTS[index]
	var previous := _plate
	_plate = _outgoing
	_outgoing = previous
	move_child(_plate, 2)
	_outgoing.modulate.a = 1.0
	_plate.present(shot.media)
	_fit_plates()
	_fade_time = 0.0
	_plate.modulate.a = 0.0
	_narration.text = shot.text


func _advance() -> void:
	if _index == Shots.SHOTS.size() - 1:
		_finish()
	else:
		_show_shot(_index + 1)


func _finish() -> void:
	if not _completed:
		_completed = true
		finished.emit()
