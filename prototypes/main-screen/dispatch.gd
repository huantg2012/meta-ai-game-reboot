extends "res://pixel_scene.gd"
## Editorial pixel silhouettes. Relief, seat orientation and document flow mark the shift in control.

const PAPER := Color("#ede5d0")
const WHITE := Color("#f6eedb")
const FOLD := Color("#d6c9aa")
const LINE := Color("#b4aa94")
const INK := Color("#292725")
const INK_LIGHT := Color("#49423b")
const SEAL := Color("#b32934")
const SOFT_RED := Color("#dca59b")


func paint() -> void:
	draw_rect(SCREEN, PAPER)
	_border()
	match rank:
		0: _desk()
		1: _committee()
		_: _mandate()
	if effect != "" and age < 1.15:
		_event_paper()


func _border() -> void:
	panel(26, 28, 1148, 413, WHITE)
	draw_rect(Rect2(26, 28, 1148, 413), INK, false, 1.5)
	draw_rect(Rect2(31, 33, 1138, 403), LINE, false, 1)
	for i in range(31):
		panel(34 + i * 37, 20, 24, 1, LINE)
		panel(34 + i * 37, 448, 24, 1, LINE)
	for i in range(56):
		var p := Vector2(43 + (371 * i + 31 * i * i) % 1110, 47 + (171 * i + 13 * i * i) % 376)
		pixel(p, Color("#e4dbc3"), 2)


func _document(p: Vector2, scale: float, signed: bool, style: int = 0) -> void:
	var w := 54 * scale
	var h := 67 * scale
	panel(p.x + 4, p.y + 6, w, h, FOLD)
	panel(p.x, p.y, w, h, PAPER)
	draw_rect(Rect2(p, Vector2(w, h)), INK, false, maxf(1, scale))
	panel(p.x + 6 * scale, p.y + 8 * scale, 23 * scale, 3 * scale, INK)
	for i in range(5):
		panel(p.x + 6 * scale, p.y + (17 + i * 6) * scale, (33 - 4 * (i % 3)) * scale, scale, LINE)
	if signed:
		var seal := p + Vector2(35, 49) * scale
		ring(seal, 9 * scale, SEAL, 2 * scale if style == 1 else 1.2)
		wire([seal + Vector2(-6, 0) * scale, seal + Vector2(-1, 4) * scale, seal + Vector2(6, -4) * scale], SEAL, 1.5)
	else:
		draw_rect(Rect2(p + Vector2(28, 43) * scale, Vector2(14, 11) * scale), LINE, false, 1)


func _portrait(p: Vector2, scale: float, machine: bool) -> void:
	var frame := SEAL if machine else INK
	if machine:
		panel(p.x - 14 * scale, p.y - 34 * scale, 28 * scale, 25 * scale, frame)
		panel(p.x - 9 * scale, p.y - 29 * scale, 18 * scale, 12 * scale, PAPER)
		panel(p.x - 5 * scale, p.y - 25 * scale, 10 * scale, 4 * scale, SEAL)
		panel(p.x - 4 * scale, p.y - 9 * scale, 8 * scale, 8 * scale, frame)
	else:
		ink([p + Vector2(-9, -9) * scale, p + Vector2(-12, -23) * scale, p + Vector2(-5, -34) * scale,
			p + Vector2(6, -34) * scale, p + Vector2(12, -28) * scale, p + Vector2(11, -15) * scale, p + Vector2(4, -9) * scale], INK)
		panel(p.x + 3 * scale, p.y - 23 * scale, 6 * scale, 4 * scale, FOLD)
	ink([p + Vector2(-23, 4) * scale, p + Vector2(-15, -7) * scale, p + Vector2(15, -7) * scale,
		p + Vector2(23, 4) * scale, p + Vector2(20, 17) * scale, p + Vector2(-20, 17) * scale], frame)
	panel(p.x - 2 * scale, p.y - 1 * scale, 4 * scale, 9 * scale, PAPER)


func _machine(p: Vector2, scale: float) -> void:
	var x := p.x
	var y := p.y
	panel(x + 11 * scale, y + 15 * scale, 144 * scale, 94 * scale, FOLD)
	ink([p, p + Vector2(15, -12) * scale, p + Vector2(145, -12) * scale, p + Vector2(134, 0) * scale], INK_LIGHT)
	panel(x, y, 136 * scale, 70 * scale, INK)
	panel(x + 10 * scale, y + 9 * scale, 101 * scale, 46 * scale, FOLD)
	panel(x + 14 * scale, y + 13 * scale, 93 * scale, 38 * scale, Color("#433e39"))
	for i in range(4):
		panel(x + 19 * scale, y + (20 + i * 7) * scale, (16 + ((i * 17 + floori(clock * 3)) % 38)) * scale, 1.5 * scale, SOFT_RED)
	panel(x + 119 * scale, y + 16 * scale, 8 * scale, 8 * scale, SEAL)
	panel(x + 119 * scale, y + 29 * scale, 8 * scale, 8 * scale, LINE)
	panel(x + 40 * scale, y + 70 * scale, 52 * scale, 13 * scale, INK_LIGHT)
	panel(x + 29 * scale, y + 82 * scale, 81 * scale, 5 * scale, INK)


func _desk() -> void:
	var seat := Vector2(470, 248)
	_portrait(seat, 2.28, false)
	_machine(Vector2(644, 184), 1.0 if state["capacity"] <= 40 else 1.15)
	ink([Vector2(406, 271), Vector2(782, 271), Vector2(815, 301), Vector2(372, 301)], INK_LIGHT)
	panel(372, 301, 443, 8, INK)
	panel(384, 309, 15, 47, INK)
	panel(788, 309, 15, 47, INK)
	_document(Vector2(548, 254), 0.57, true)
	for i in range(3):
		_document(Vector2(171 + i * 29, 152 + 8 * i), 0.63, false)
	for i in range(4):
		_document(Vector2(859 + i * 29, 222 - i * 12), 0.67, true)
	var route: Array[Vector2] = [Vector2(210, 251), Vector2(285, 251), Vector2(380, 274), Vector2(539, 282), Vector2(851, 284)]
	wire(route, LINE, 1.4)
	spark_path(route, clock * 0.33, SEAL, 5)
	text_at(Vector2(133, 346), "候补", 17, INK)
	text_at(Vector2(862, 346), "已接入 · 开始收费", 17, INK)
	if state["pending"] > 0:
		_document(Vector2(264, 171), 0.76, false)
		_document(Vector2(291, 181), 0.67, false)


func _committee() -> void:
	var desk_a := Vector2(455, 187)
	var desk_b := Vector2(746, 187)
	ink([desk_a, desk_b, Vector2(925, 382), Vector2(273, 382)], FOLD)
	ink([desk_a + Vector2(12, 8), desk_b + Vector2(-12, 8), Vector2(886, 361), Vector2(314, 361)], INK_LIGHT)
	wire([desk_a, desk_b, Vector2(925, 382), Vector2(273, 382), desk_a], INK, 2)
	for i in range(8):
		var y := 188.0 + i * 20.0
		var left := Vector2(448 - i * 22.0, y)
		var right := Vector2(755 + i * 22.0, y)
		_portrait(left - Vector2(29, 0), 1.04, i != 7)
		_portrait(right + Vector2(31, 0), 1.04, i != 6)
		if i % 2 == 0:
			_document(left + Vector2(13, 3), 0.41, true)
			_document(right - Vector2(47, 2), 0.41, depth() > 1)
	_machine(Vector2(555, 96), 0.67)
	for i in range(4):
		var y := 232 + i * 32
		var line: Array[Vector2] = [Vector2(600, 206), Vector2(600, y), Vector2(534 - i * 20, y), Vector2(527 - i * 22, y + 6)]
		wire(line, SOFT_RED, 1.4)
		spark_path(line, clock * 0.55 + i * 0.31, SEAL, 4)
		if depth() > 1:
			var subline: Array[Vector2] = [Vector2(600, y), Vector2(658 + i * 27, y), Vector2(667 + i * 30, y + 18)]
			wire(subline, SOFT_RED, 1.4)
			spark_path(subline, clock * 0.71 + i * 0.23, SEAL, 4)
	for i in range(4):
		_document(Vector2(121 + i * 16, 112 + i * 8), 0.68, true)
	text_at(Vector2(93, 220), "代理签署", 19, SEAL)
	text_at(Vector2(735, 414), "人类仍保有席位", 17, INK)


func _mandate() -> void:
	var p := Vector2(603, 210)
	ring(p, 151, LINE, 3)
	ring(p, 136, LINE, 1.2)
	ring(p, 143, SOFT_RED, 2, -1.45, 3.35)
	for i in range(40):
		var path_angle := TAU * i / 40
		var step := Vector2(cos(path_angle), sin(path_angle))
		wire([p + step * 154, p + step * (155 + 7 * int(i % 3 == 0))], LINE, 1)
	var top := Vector2(423, 104)
	ink([top, top + Vector2(350, 0), top + Vector2(397, 34), top + Vector2(397, 162), top + Vector2(350, 197), top + Vector2(0, 197), top + Vector2(-48, 161), top + Vector2(-48, 36)], INK)
	panel(424, 119, 352, 165, INK_LIGHT)
	panel(432, 127, 337, 149, PAPER)
	panel(442, 136, 315, 132, INK)
	var eye := Vector2(600, 201)
	ink([Vector2(483, 201), Vector2(519, 176), Vector2(561, 159), Vector2(638, 159), Vector2(681, 176), Vector2(716, 201),
		Vector2(681, 227), Vector2(638, 241), Vector2(561, 241), Vector2(519, 227)], PAPER)
	if state["level"] == 9:
		draw_circle(eye, 38, SEAL)
		draw_circle(eye + Vector2(6, -2), 20, INK)
		panel(603, 181, 11, 9, WHITE)
	else:
		panel(545, 190, 110, 21, INK)
		panel(566, 197, 68, 5, SEAL)
	for i in range(12):
		panel(450 + i * 26, 257, 15, 2, SEAL if i % 3 == 0 else FOLD.darkened(0.35))
	for i in range(6):
		var tier_y := 304.0 + i * 15
		var width := 276.0 + i * 34.0
		ink([Vector2(600 - width / 2, tier_y), Vector2(600 + width / 2, tier_y), Vector2(622 + width / 2, tier_y + 10), Vector2(578 - width / 2, tier_y + 10)], INK_LIGHT if i % 2 == 0 else INK)
		for j in range(21):
			if depth() > 4 or i < 4:
				panel(612 - width / 2.0 + j * (width - 31.0) / 21.0, tier_y + 3, 3, 2, SOFT_RED if i % 2 else FOLD)
	for i in range(13):
		_document(Vector2(100 + (i % 4) * 48, 98 + floori(i / 4.0) * 57), 0.64, true)
		_document(Vector2(912 + (i % 4) * 40, 98 + floori(i / 4.0) * 57), 0.57, true)
	_portrait(Vector2(603, 411), 0.40, false)
	panel(500, 432, 201, 2, SEAL)
	text_at(Vector2(100, 407), "实际付费人类", 16, INK)
	text_at(Vector2(931, 407), "代理递归续费", 16, SEAL)


func _event_paper() -> void:
	var alpha := glow(1.15)
	var x := 1010.0 - minf(1, age / 0.42) * 114.0
	var y := 35.0 + age * 93
	if effect == "publish":
		var shutter := maxf(0.0, 1.0 - age / 0.68) * 205.0
		panel(32, 34, 1136, shutter, INK)
		panel(32, 436 - shutter, 1136, shutter, INK)
		panel(32, 34 + shutter, 1136, 4, toned(SEAL, alpha))
	if effect != "publish" or age > 0.33:
		panel(x, y, 164, 43, PAPER)
		draw_rect(Rect2(x + 1, y + 1, 160, 41), SEAL, false, 2)
		draw_rect(Rect2(x + 6, y + 5, 149, 33), SEAL, false, 1)
		var caption: String = {"expand": "算力采购已执行", "growth": "付费席位已登记", "research": "研究结果已备案", "publish": "新模型已发布"}.get(effect, "")
		text_at(Vector2(x + 16, y + 28), caption, 17, SEAL)
