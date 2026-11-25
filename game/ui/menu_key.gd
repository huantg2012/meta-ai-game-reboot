extends Button
## A pixel-drawn menu row with native keyboard activation and focus.

const Pixels = preload("res://ui/menu_pixels.gd")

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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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


# Sprites are small company artefacts: a server grows from seed, another runs
# on a drip, its backup lives in a specimen jar, and its last chip sits in a grave.
const OBJECTS := {
	"new": [
		"....gg...GGG.", "....GGg.GGg..", "......GgG....", ".......g.....",
		"...bbbbbb....", "..bBBBBBBb...", "..bBBwwBBb...", "...lllllll...",
		"..lWWWWWWWl..", "..BggBBwwBB..", "..BBBBBBBBB..", "...kk...kk..."],
	"continue": [
		"...lllllll...", "...l..l......", "...l.bwwb....", "...l.WwwW....",
		"...l.WGGW....", "...l..gg.....", "...l...g.....", "...l...gggg..",
		"...l..wwwwgww", "...l..lBBggBl", "..lll.BBBwwBB", ".kk.kk.kkkkk."],
	"load": [
		"....wwwww....", "...wgggggW...", "...gGkkkGg...", "...gGkGkGg...",
		"...gGkkkGg...", "...lGGGGGl...", "....lllll....", "..lWWWWWWWl..",
		".lwwkkkwwwwl.", ".lBBBBBBBBBl.", ".BwwBBbbbBBk.", "..kkkkkkkkk.."],
	"save": [
		"....bbbbbb...", "...bWWWWWWB..", "....llllll...", "...W......l..",
		"..Wg......gl.", "..WG.llll.gl.", "..WG.wkkw.gl.", "..WGGGGGGGgl.",
		"..WGGGggGGgl.", "..WGGgggGGgl.", "...Wllllllk..", "....kkkkkk..."],
	"quit": [
		".....lll.....", "....lWWWl....", "...lWWWwWl...", "...lwwwwWl...",
		"...lkkWkkW...", "...lwwBwwW...", "...lwwwlwW...", "...lwWlwWl.r.",
		"...lWlwwWlrrr", "..blwwwwWlgG.", ".bBBBBBBBBg..", ".kkkkkkkkkkk."],
	"ledger": [
		"....wwwww....", "....wrrrw....", "....wwwrw....", "...bwwwwwb...",
		"..bBBBBBBBl..", ".bwwwwwwwwBl.", ".lBggBBBBBkl.", ".lBBBBBBBBkl.",
		"..kwwwwwwkk..", "...wrrrrw....", "...wwwwrw....", "...wwwwww...."],
	"confirm": [
		".....bb......", "....bWWb.....", "....bBBb.....", ".....BB......",
		"....bBBb.....", "...bBBBBb....", "..lwwwwwwl...", "..BkkkkkkB...",
		".............", ".wwwwwwwww...", ".wrrwrrwww...", ".wwrrrrwww..."],
	"back": [
		".............", ".....llll....", "...llWWWWl...", "..lww....Wl..",
		"..lw.....Wl..", ".bWWb....Wl..", ".bBBb....ll..", ".bBBb...bb...",
		".bbbb...bb...", ".w..w...bb...", "........kk...", "............."],
	"title": [
		"......b......", "......B......", "....lllll....", "...lWWWWWl...",
		"...lBwwBWl...", "...lBGGBWl...", "...lBwwBWl...", "..llBBBBWll..",
		".lwwwBBwwwwl.", ".lGGWggWGGWl.", ".lBBBgBBBBWl.", "..kkkkkkkkk.."],
	"restart": [
		"....wwwww....", "....wrrrw....", "....wwrrw....", "..llwwwwwll..",
		".lWWkkkkkWWl.", ".lBBBrrBBBBk.", ".lBBBBBBBBBk.", ".BkkkkkkkkkB.",
		"...w.r.w.w...", "...w.r.r.w...", "...r.w...w...", ".....w......."],
	"opening": [
		"...lll..lll..", "..lwkwllwkwl.", "...lll..lll..", "...bbbbbbb...",
		"..bWWWWWWWb..", "..BllgggBBk.l", "..BBlgggBBlll", "..BBBBBBBBlll",
		"...kkkBkkk..l", ".....lBl.....", "....ll.ll....", "...ll...ll..."],
	"playtest": [
		".....bbb.....", "....bWWWb....", ".....W.l.....", ".....W.l.....",
		"....W...l....", "....W.G.l....", "...W.....l...", "..W..vvvv.l..",
		"..Wvvvvvvvl..", ".WvvvWvvvVvl.", ".WvvvvvvvVvl.", "..lllllllll.."],
	"model": [
		"....l..l.....", "....l..l.....", "...lW..Wl....", "...BG..Gl....",
		"...BGGGGl....", "....gGGg.....", "....llll.....", "..bbbbbbbbb..",
		".bWWWWWWWWWB.", ".BlllGgglllk.", ".BBBBBBBBBBk.", "..kkkkkkkkk.."],
}

const PAINT := {
	"k": Color("#101d26"), "B": Color("#4c555a"), "l": Color("#899494"),
	"w": Color("#d3c9b2"), "W": Color("#f7e8c8"),
	"b": Color("#c18b59"), "g": Color("#427f76"), "G": Color("#a1e1be"),
	"r": Color("#cd796b"), "v": Color("#bd8ab4"), "V": Color("#805e83"),
}


func _draw() -> void:
	var active := has_focus() and not disabled
	var pressed := is_pressed() and not disabled
	var phase := get_global_transform().origin
	draw_set_transform(Pixels.point(phase) - phase)
	var bounds := Rect2(Vector2.ZERO, Pixels.point(size))
	var middle := Pixels.snap(bounds.get_center().y)
	var foreground := PAPER
	if disabled:
		foreground = Color("#9cadaa")
	elif active:
		draw_rect(bounds, Color("#2d5b56") if pressed else Color("#274b48"))
		_focus_marker(Vector2(6, middle - 6), MINT)
	var icon_x := 32.0 if not compact else 28.0
	_icon(Vector2(icon_x, middle))
	var label_x := 54.0 if not compact else 48.0
	var font := get_theme_font("font")
	var width := maxf(1.0, bounds.size.x - label_x - 8.0)
	var point_size := Pixels.LABEL_SIZE
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x > width:
		point_size = Pixels.BODY_SIZE
	var center := middle if detail.is_empty() else middle - 14.0
	var baseline := Pixels.snap(center + (font.get_ascent(point_size) - font.get_descent(point_size)) * 0.5)
	draw_string(font, Vector2(label_x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, width, point_size, foreground)
	if not detail.is_empty():
		draw_string(font, Vector2(label_x, baseline + 26.0), detail, HORIZONTAL_ALIGNMENT_LEFT,
			width, Pixels.BODY_SIZE, Color("#bbd2c2") if not disabled else foreground)
	draw_set_transform(Vector2.ZERO)


func _focus_marker(origin: Vector2, tint: Color) -> void:
	draw_rect(Rect2(origin, Vector2(2, 12)), tint)
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2(2, 8)), tint)
	draw_rect(Rect2(origin + Vector2(4, 4), Vector2(2, 4)), tint)


static func draw_plate(canvas: CanvasItem, box: Rect2) -> void:
	var bounds := Rect2(Pixels.point(box.position), Pixels.point(box.size))
	canvas.draw_rect(bounds, Color("#506b70"))
	canvas.draw_rect(bounds.grow(-Pixels.GRID), Color("#132831"))


static func style_scrollbar(bar: VScrollBar) -> void:
	bar.custom_minimum_size.x = 6
	for state: String in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = {
			"scroll": Color("#233b3f"), "scroll_focus": Color("#385054"),
			"grabber": Color("#78988b"), "grabber_highlight": MINT, "grabber_pressed": LIGHT,
		}[state]
		skin.content_margin_left = 3.0
		skin.content_margin_right = 3.0
		bar.add_theme_stylebox_override(state, skin)


func _icon(center: Vector2) -> void:
	var object := glyph
	match glyph:
		"resume": object = "continue"
		"slot": object = "save"
		"close": object = "back"
	var rows: Array = OBJECTS.get(object,OBJECTS.model)
	var pixel := Pixels.GRID
	var origin := Pixels.point(center - Vector2(13, rows.size()) * pixel * 0.5)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var pigment := row[x]
			if pigment == ".":
				continue
			var tint: Color = PAINT[pigment]
			if disabled:
				tint = tint.lerp(Color("#596a68"),0.42)
			draw_rect(Rect2(origin+Vector2(x,y)*pixel,Vector2(pixel,pixel)),tint)
