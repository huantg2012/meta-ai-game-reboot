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
	var lifted := 3.0 if not is_pressed() or disabled else 0.0
	var bounds := Rect2(1, 4-lifted, size.x-2, size.y-6)
	var shape := _outline(bounds)
	var depth := _outline(Rect2(bounds.position+Vector2(0,lifted+1),bounds.size))
	var foreground := INK if active else PAPER
	if disabled:
		foreground = Color("#96a39f")
	draw_colored_polygon(depth,Color("#745638") if active else Color("#0c1d22"))
	draw_colored_polygon(shape,Color("#e4bc80") if active else FACE)
	draw_polyline(shape,Color("#f2d19b") if active else Color("#536d6e"),1.0)
	var start := bounds.position
	var end := bounds.end
	draw_line(start+Vector2(3,2),Vector2(end.x-7,start.y+2),Color("#f7ddab") if active else Color("#385256"),2)
	draw_line(Vector2(start.x+3,end.y-2),end-Vector2(5,2),Color("#ba965e") if active else Color("#233c42"),2)
	var middle := roundf(bounds.get_center().y)
	var x := 25.0 if not compact else 21.0
	# Recess for the enamel miniature, with a narrow brass keeper at the left.
	var socket_width := 34 if not compact else 30
	draw_rect(Rect2(x-socket_width/2.0,middle-15,socket_width,30),Color("#c49b66") if active else Color("#0f2026"))
	draw_line(Vector2(x-socket_width/2.0,middle+15),Vector2(x+socket_width/2.0,middle+15),Color("#efd19b") if active else Color("#314549"))
	_icon(Vector2(x,middle))
	var label_x := 53.0 if not compact else 44.0
	var font := get_theme_font("font")
	var point_size := 19 if not compact else 16
	var line_offset := 0.0 if detail.is_empty() else -9.0
	var baseline := roundf(middle+(font.get_ascent(point_size)-font.get_descent(point_size))*0.5+line_offset)
	draw_string(font,Vector2(label_x,baseline),text,HORIZONTAL_ALIGNMENT_LEFT,maxf(1,bounds.size.x-label_x-14),point_size,foreground)
	if not detail.is_empty():
		draw_string(font,Vector2(label_x,baseline+21),detail,HORIZONTAL_ALIGNMENT_LEFT,bounds.size.x-label_x-16,14,INK.lightened(0.12) if active else Color("#b0c2b9"))
	if active and size.x > 144:
		# Two stepped copper contacts show which key is live.
		draw_rect(Rect2(end.x-12,middle-4,3,8),INK)
		draw_rect(Rect2(end.x-9,middle-2,2,4),INK)


static func _outline(box: Rect2) -> PackedVector2Array:
	var a := box.position
	var b := box.end
	return PackedVector2Array([
		Vector2(a.x+2,a.y),Vector2(b.x-6,a.y),Vector2(b.x-6,a.y+3),
		Vector2(b.x-3,a.y+3),Vector2(b.x-3,a.y+6),Vector2(b.x,a.y+6),
		Vector2(b.x,b.y-4),Vector2(b.x-3,b.y-4),Vector2(b.x-3,b.y),
		Vector2(a.x+2,b.y),Vector2(a.x+2,b.y-2),Vector2(a.x,b.y-2),
		Vector2(a.x,a.y+2),Vector2(a.x+2,a.y+2),Vector2(a.x+2,a.y),
	])


static func draw_plate(canvas: CanvasItem, box: Rect2) -> void:
	var rim := _outline(box)
	canvas.draw_colored_polygon(_outline(Rect2(box.position+Vector2(0,4),box.size)),Color("#0b171dcc"))
	canvas.draw_colored_polygon(rim,FACE)
	canvas.draw_polyline(rim,Color("#688078"),1.0)
	var a := box.position
	canvas.draw_rect(Rect2(a+Vector2(3,1),Vector2(42,3)),LIGHT)
	canvas.draw_rect(Rect2(a+Vector2(45,1),Vector2(13,2)),Color("#ad8c66"))
	canvas.draw_line(Vector2(a.x+4,box.end.y-2),box.end-Vector2(4,2),Color("#24393c"),2.0)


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
	var pixel := mini(2,maxi(1,floori((size.y-8)/rows.size())))
	var origin := (center-Vector2(13,rows.size())*pixel*0.5).round()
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
