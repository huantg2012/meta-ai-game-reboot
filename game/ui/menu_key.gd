extends Button
## Pressed metal key with an engraved pictogram. Remains a native keyboard button.

var glyph := ""
var detail := ""
var compact := false

const LIGHT := Color("#e6c99a")
const PAPER := Color("#f5e5be")
const MINT := Color("#9ccbb8")
const FACE := Color("#192c32")
const INK := Color("#203032")


func setup(icon_id: String, caption: String, typeface: Font, subline := "") -> void:
	glyph = icon_id
	text = caption
	detail = subline
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	add_theme_font_override("font", typeface)
	flat = true
	var blank := StyleBoxEmpty.new()
	for key in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(key, blank)
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		add_theme_color_override(key, Color.TRANSPARENT)
	mouse_entered.connect(func() -> void:
		if not disabled:
			grab_focus()
	)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var active := has_focus() and not disabled
	var depth := 2.0 if not is_pressed() or disabled else 0.0
	var bounds := Rect2(1, 3.0-depth, size.x-2.0, size.y-4.0)
	var accent := LIGHT if active else MINT
	var foreground := INK if active else PAPER
	if disabled:
		accent = Color("#789191")
		foreground = Color("#94a09b")
	var shadow := _outline(Rect2(bounds.position+Vector2(0,depth),bounds.size))
	draw_colored_polygon(shadow,Color("#09181b"))
	var shape := _outline(bounds)
	var face := Color("#e4bc80") if active else FACE
	draw_colored_polygon(shape,face)
	draw_polyline(shape,Color("#f6dba5") if active else Color("#607a78"),1.0,true)
	var bottom_y := bounds.end.y-2.0
	draw_line(Vector2(2,bottom_y),Vector2(bounds.end.x-9,bottom_y),Color("#aa8b64") if active else Color("#263d42"))
	# Inset indicator contact, drawn in the same mint as the model's terminals.
	var middle := bounds.get_center().y
	draw_rect(Rect2(1,middle-8,3,16),INK if active else accent.darkened(0.25))
	var icon_x := 28.0 if not compact else 21.0
	_icon(Vector2(icon_x,middle),foreground if active else accent)
	var label_x := 56.0 if not compact else 43.0
	var font := get_theme_font("font")
	var point_size := 19 if not compact else 16
	var line_offset := 0.0 if detail.is_empty() else -9.0
	var baseline := roundf(middle + (font.get_ascent(point_size)-font.get_descent(point_size))*0.5 + line_offset)
	draw_string(font,Vector2(label_x,baseline),text,HORIZONTAL_ALIGNMENT_LEFT,bounds.size.x-label_x-25,point_size,foreground)
	if not detail.is_empty():
		draw_string(font,Vector2(label_x,baseline+21),detail,HORIZONTAL_ALIGNMENT_LEFT,bounds.size.x-label_x-26,14,INK.lightened(0.12) if active else Color("#b0c2b9"))
	if active:
		var arrow_x := size.x-20
		_line([Vector2(arrow_x-3,middle-4),Vector2(arrow_x+1,middle),Vector2(arrow_x-3,middle+4)],INK,1.5)


func _outline(box: Rect2) -> PackedVector2Array:
	var a := box.position
	var b := box.end
	return PackedVector2Array([a,Vector2(b.x-9,a.y),Vector2(b.x,a.y+9),Vector2(b.x,b.y-6),Vector2(b.x-6,b.y),Vector2(a.x,b.y),a])


func _line(points: Array, tint: Color, weight := 1.5) -> void:
	draw_polyline(PackedVector2Array(points),tint,weight,true)


func _icon(p: Vector2, tint: Color) -> void:
	draw_set_transform(p)
	match glyph:
		"continue", "resume":
			_line([Vector2(-5,-7),Vector2(6,0),Vector2(-5,7),Vector2(-5,-7)],tint)
		"new":
			_line([Vector2(-7,-7),Vector2(2,-7),Vector2(7,-2),Vector2(7,7),Vector2(-7,7),Vector2(-7,-7)],tint)
			draw_line(Vector2(-3,1),Vector2(3,1),tint,1.5)
			draw_line(Vector2(0,-2),Vector2(0,4),tint,1.5)
		"load":
			_line([Vector2(-8,5),Vector2(-8,-6),Vector2(-2,-6),Vector2(1,-3),Vector2(7,-3)],tint)
			_line([Vector2(-8,6),Vector2(-5,-1),Vector2(9,-1),Vector2(6,6),Vector2(-8,6)],tint)
		"save", "slot":
			draw_rect(Rect2(-8,-7,16,14),tint,false,1.5,true)
			draw_line(Vector2(-7,0),Vector2(7,0),tint,1.5)
			draw_line(Vector2(-5,-4),Vector2(0,-4),tint,1.5)
			draw_line(Vector2(-5,3),Vector2(-3,3),tint,1.5)
		"title":
			_line([Vector2(-8,0),Vector2(0,-7),Vector2(8,0)],tint)
			_line([Vector2(-6,-1),Vector2(-6,7),Vector2(6,7),Vector2(6,-1)],tint)
		"quit":
			draw_arc(Vector2.ZERO,7,deg_to_rad(-54),deg_to_rad(234),20,tint,1.5,true)
			draw_line(Vector2(0,-9),Vector2(0,0),tint,1.5,true)
		"back":
			_line([Vector2(-1,-6),Vector2(-7,0),Vector2(-1,6)],tint)
			draw_line(Vector2(-6,0),Vector2(7,0),tint,1.5)
		"confirm":
			_line([Vector2(-7,0),Vector2(-2,5),Vector2(7,-5)],tint,2.0)
	draw_set_transform(Vector2.ZERO)
