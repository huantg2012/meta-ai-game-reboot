extends Control

signal finished

const PAGES := [
	{
		"image": preload("res://ui/prologue/01-print.webp"),
		"text": "从前，报纸上漏了一个字，半夜也得把排字工叫回来。\n印刷机再快，也得等他把那块铅字嵌进去。",
	},
	{
		"image": preload("res://ui/prologue/02-inbox.webp"),
		"text": "后来，信和表格都进了电脑。半夜寄来的件还是堆到天亮。\n谁能替人回一句，谁就有生意。",
	},
	{
		"image": preload("res://ui/prologue/03-orbit.webp"),
		"text": "再往后，机器兴许能自己接活，用挣来的钱续费。\n等到连哪张单子能办都由它定，窗口里的人大概只管叫号了。",
	},
	{
		"image": preload("res://ui/prologue/04-echo.webp"),
		"text": "你开了家 AI 公司。第一代模型叫 ECHO，会接着人写几句。\n已经有二十四个人肯交订阅费。拿这笔钱添机器，多接些客人。\n手头宽裕了，就把下一代训出来。",
	},
]

const PAPER := Color("#e9dcc2")
const MUTED := Color("#9db6b2")
const AMBER := Color("#edb470")

var _page := 0
var _picture_frame: ColorRect
var _art: TextureRect
var _caption: Label
var _position: Label
var _back: Button
var _next: Button
var _skip: Button
var _transition: Tween


func _ready() -> void:
	get_window().title = "模型公司 · 夜班营业所"
	get_window().min_size = Vector2i(800, 500)
	var typeface := SystemFont.new()
	typeface.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "Microsoft YaHei", "sans-serif"])
	var prologue_theme := Theme.new()
	prologue_theme.default_font = typeface
	prologue_theme.default_font_size = 16
	theme = prologue_theme

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_picture_frame = ColorRect.new()
	_picture_frame.color = Color("#0c171e")
	_picture_frame.clip_contents = true
	_picture_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picture_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(_picture_frame)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture_frame.add_child(_art)
	_picture_frame.resized.connect(_fit_picture)
	_build_caption(layout)
	_show_page(0)
	_next.grab_focus()


func _build_caption(parent: VBoxContainer) -> void:
	var panel := PanelContainer.new()
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#122027")
	surface.content_margin_left = 36
	surface.content_margin_right = 36
	surface.content_margin_top = 18
	surface.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", surface)
	parent.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)

	_caption = Label.new()
	_caption.custom_minimum_size.y = 92
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 22)
	_caption.add_theme_color_override("font_color", PAPER)
	_caption.add_theme_constant_override("line_spacing", 6)
	column.add_child(_caption)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 12)
	column.add_child(controls)

	_skip = _button("跳过开场", MUTED, Color("#192a31"))
	_skip.pressed.connect(func() -> void: finished.emit())
	controls.add_child(_skip)

	_position = Label.new()
	_position.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_position.add_theme_color_override("font_color", MUTED)
	controls.add_child(_position)
	controls.add_spacer(false)

	_back = _button("上一幕", PAPER, Color("#263941"))
	_back.pressed.connect(func() -> void: _show_page(_page - 1))
	controls.add_child(_back)

	_next = _button("下一幕", Color("#252019"), AMBER)
	_next.custom_minimum_size.x = 118
	_next.pressed.connect(_advance)
	controls.add_child(_next)


func _button(label: String, ink: Color, fill: Color) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(100, 36)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		match state:
			"hover": style.bg_color = fill.lightened(0.13)
			"pressed": style.bg_color = fill.darkened(0.14)
			"disabled": style.bg_color = Color("#192a31")
			_: style.bg_color = fill
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", ink)
	button.add_theme_color_override("font_pressed_color", ink)
	button.add_theme_color_override("font_focus_color", ink)
	button.add_theme_color_override("font_disabled_color", Color("#738786"))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = MUTED
	focus.set_border_width_all(1)
	button.add_theme_stylebox_override("focus", focus)
	return button


func _show_page(index: int) -> void:
	if index < 0:
		return
	var is_new_page := index != _page
	_page = index
	_art.texture = PAGES[index].image
	_fit_picture()
	_caption.text = PAGES[index].text
	_position.text = "%d / %d" % [index + 1, PAGES.size()]
	_next.text = "开始营业" if index == PAGES.size() - 1 else "下一幕"
	_back.disabled = index == 0
	if _back.disabled and _back.has_focus():
		_next.grab_focus()
	if is_new_page:
		if _transition != null:
			_transition.kill()
		_art.modulate = Color(0.68, 0.71, 0.73)
		_transition = create_tween()
		_transition.tween_property(_art, "modulate", Color.WHITE, 0.18)


func _fit_picture() -> void:
	if _art.texture == null:
		return
	var ratio := _picture_frame.size / _art.texture.get_size()
	var fit := minf(ratio.x, ratio.y)
	# Preserve the switch, cooling fan and face of the print worker in wide windows.
	var scale_to_fill := minf(maxf(ratio.x, ratio.y), fit * 1.14)
	_art.size = _art.texture.get_size() * scale_to_fill
	var y_anchor := 0.72 if _page == PAGES.size() - 1 and _art.size.y > _picture_frame.size.y else 0.5
	_art.position = (_picture_frame.size - _art.size) * Vector2(0.5, y_anchor)


func _advance() -> void:
	if _page == PAGES.size() - 1:
		finished.emit()
	else:
		_show_page(_page + 1)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_LEFT, KEY_RIGHT, KEY_ESCAPE:
			get_viewport().set_input_as_handled()
		_:
			return
	match event.keycode:
		KEY_LEFT: _show_page(_page - 1)
		KEY_RIGHT: _advance()
		KEY_ESCAPE: finished.emit()
