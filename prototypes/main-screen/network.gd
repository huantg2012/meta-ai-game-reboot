extends "res://pixel_scene.gd"
## The number of connected generations follows the underlying sample. Dot clouds are aggregated.

const VOID := Color("#090e21")
const ACID := Color("#65e5df")
const RIME := Color("#c2fff4")
const VIOLET := Color("#a886ff")
const MAGENTA := Color("#e58df1")
const INACTIVE := Color("#555779")


func paint() -> void:
	draw_rect(SCREEN, VOID)
	_grid()
	match rank:
		0: _first_connection()
		1: _recursive_fan()
		_: _singularity()
	if effect == "research" and age < 1.0:
		var origin := Vector2(600 if rank != 2 else 681, 224)
		for i in range(3):
			ring(origin, 45 + age * 282 + i * 23, toned(VIOLET, glow(1.0) * (0.65 - i * 0.13)), 2.0)
	if effect == "publish" and age < 1.2:
		var x := 1200 * minf(1, age / 0.8)
		panel(x - 60, 0, 60, 470, toned(VIOLET, glow(1.2) * 0.15))
		panel(x, 0, 2, 470, toned(RIME, glow(1.2)))


func _grid() -> void:
	for i in range(33):
		var x := 20.0 + i * 36.0
		draw_line(Vector2(x, 0), Vector2(x, 470), Color("#171c36"), 1.0)
	for i in range(14):
		draw_line(Vector2(0, i * 36 + 3), Vector2(1200, i * 36 + 3), Color("#171c36"), 1.0)
	for i in range(100):
		var p := Vector2(14 + (i * 263 + i * i * 19) % 1173, 12 + (i * 43 + i * i * 3) % 445)
		pixel(p, Color("#302c52") if i % 7 else Color("#514777"), 1 if i % 3 else 2)
	for i in range(19):
		var x := 54 + i * 60
		panel(x, 14, 1, 5 + i % 3 * 2, Color("#2d3155"))
		panel(x, 450, 1, 5 + i % 3 * 2, Color("#2d3155"))


func _node(p: Vector2, tone: Color, radius: float, connected: bool) -> void:
	var color := tone if connected else INACTIVE
	var r := radius
	ink([p + Vector2(-r, -r * 0.43), p + Vector2(-r * 0.43, -r), p + Vector2(r * 0.43, -r),
		p + Vector2(r, -r * 0.43), p + Vector2(r, r * 0.43), p + Vector2(r * 0.43, r),
		p + Vector2(-r * 0.43, r), p + Vector2(-r, r * 0.43)], color.darkened(0.72))
	wire([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0), p + Vector2(0, -r)], toned(color, 0.8), 1.4)
	pixel(p - Vector2(2, 2), color, maxf(2.0, radius / 3.0))
	if radius >= 18:
		ring(p, r + 5, toned(color, 0.5), 1.0, -2.3, 1.2)
		ring(p, r + 5, toned(color, 0.5), 1.0, 0.85, 1.3)


func _beam(points: Array[Vector2], color: Color, phase: float, intensity: float = 1.0) -> void:
	wire(points, toned(color, 0.43 * intensity), 1.2)
	wire(points, toned(color, 0.068 * intensity), 7.0)
	if intensity > 0.2:
		spark_path(points, clock * 0.32 + phase, color, 3.0)
		if effect in ["expand", "growth"] and age < 1.05:
			for i in range(4):
				spark_path(points, age * 1.18 + i * 0.17 + phase, toned(RIME, glow()), 4)


func _human_set(p: Vector2, large: bool) -> void:
	var cols := 14 if large else 8
	var rows := 8 if large else 7
	var spacing := 8 if large else 12
	var count := cols * rows if rank > 0 else mini(int(state["humans"]), cols * rows)
	for i in range(cols * rows):
		var v := p + Vector2((i % cols) * spacing, floori(i / float(cols)) * spacing)
		pixel(v, (RIME if i % 5 == 0 else ACID) if i < count else Color("#243251"), 3)
	for i in range(mini(int(state["pending"]), 13)):
		pixel(p + Vector2(i * 7, rows * spacing + 10), INACTIVE, 3)


func _first_connection() -> void:
	var nucleus := Vector2(612, 233)
	_human_set(Vector2(187, 190), false)
	for lane in range(5):
		var y := 193 + lane * 15
		var points: Array[Vector2] = [Vector2(283, y), Vector2(355, y), Vector2(430, 233 + (lane - 2) * 7), nucleus + Vector2(-91, (lane - 2) * 7)]
		_beam(points, ACID, lane * 0.16)
	var extra := int(state["capacity"] > 40)
	for i in range(4 + extra):
		ring(nucleus, 41 + i * 17, toned(ACID, 0.14 + 0.06 * (i % 2)), 1)
		ring(nucleus, 41 + i * 17, toned(ACID, 0.4), 1.7, clock * (0.19 + i * 0.035) + i, 0.44)
	_node(nucleus, ACID, 36, true)
	_node(nucleus, RIME, 17, true)
	for i in range(4):
		var x := 831 + i * 43
		_node(Vector2(x, 233), ACID, 11, i < extra + 1)
		if i < extra + 1:
			_beam([nucleus + Vector2(107, 0), Vector2(x, 233)], ACID, i * 0.25, 0.65)
	draw_line(Vector2(612, 93), Vector2(612, 125), toned(INACTIVE, 0.5))
	draw_line(Vector2(612, 342), Vector2(612, 384), toned(INACTIVE, 0.5))


func _recursive_fan() -> void:
	var root := Vector2(318, 229)
	_human_set(Vector2(98, 201), true)
	_beam([Vector2(216, 229), root], ACID, 0.13)
	_node(root, ACID, 33, true)
	ring(root, 52, toned(ACID, 0.22), 1.4)
	var second := depth() > 1
	var port_open: bool = state["level"] == 5
	for i in range(6):
		var y := 61.0 + 65 * i
		var parent := Vector2(611, y)
		var in_line: Array[Vector2] = [root, Vector2(402, 229), Vector2(516, y), parent]
		_beam(in_line, VIOLET, i * 0.19)
		_node(parent, VIOLET, 16, depth() > 0)
		for j in range(3):
			var tip := Vector2(965 + 49 * (j % 2), y + 20 * (j - 1))
			var links: Array[Vector2] = [parent, Vector2(704, y), Vector2(808, tip.y), tip]
			if second:
				_beam(links, MAGENTA, i * 0.16 + j * 0.32, 0.73)
			else:
				wire(links, toned(VIOLET if port_open else INACTIVE, 0.29 if port_open else 0.15))
			_node(tip, MAGENTA, 8, second)
		if second:
			pixel(Vector2(802, y - 2), RIME, 4)
	orbit(Vector2(708, 226), 398, 194, toned(VIOLET, 0.2), 1.0, -1.43, 2.86)
	if port_open:
		orbit(Vector2(708, 226), 391, 187, toned(MAGENTA, 0.34), 2.0, -1.03 + sin(clock * 0.44) * 0.30, 1.18)
		orbit(Vector2(708, 226), 391, 187, toned(ACID, 0.37), 1.5, 0.12 + sin(clock * 0.44) * 0.30, 0.51)


func _singularity() -> void:
	var p := Vector2(692, 235)
	_human_set(Vector2(101, 197), true)
	var human_port := Vector2(272, 232)
	_beam([Vector2(221, 229), human_port, Vector2(346, 233), Vector2(451, 233)], ACID, 0.5)
	_node(human_port, ACID, 15, true)
	var converged: bool = state["level"] == 9
	draw_circle(p, 158, Color("#171736") if converged else Color("#101c2b"))
	if converged:
		for i in range(5):
			ring(p, 172 + i * 4, toned(VIOLET, 0.075), 1.0)
	draw_circle(p, 124, Color("#11162d"))
	for j in range(12):
		var radius := 39.0 + j * 12.0
		var shade := VIOLET.lerp(ACID, 0.12 + j * 0.048) if converged else ACID.darkened(0.20)
		ring(p, radius, toned(shade, 0.19 + 0.035 * (j % 3)), 1)
		ring(p, radius, toned(shade, 0.65), 1.9, j * 2.13 + clock * (0.24 - j * 0.019), 0.50 + 0.13 * (j % 3))
	for j in range(5):
		var live: bool = state["agents"][j] > 0
		var color := ACID.lerp(MAGENTA, 0.20 + j * 0.16) if live else INACTIVE
		var rx := 179.0 + j * 29.0
		var ry := 54.0 + j * 25.0
		orbit(p, rx, ry, toned(color, 0.58 if live else 0.25), 1.4)
		for i in range(29 + j * 7):
			var theta := TAU * i / (29.0 + j * 7) + clock * (0.18 + j * 0.036) * (1 - 2 * (j % 2))
			var here := p + Vector2(cos(theta) * rx, sin(theta) * ry)
			if live:
				pixel(here, color if i % 6 else RIME, 2.0 + float(i % 7 == 0) * 2.0)
				if i % 8 == 0 and j > 0:
					var inner := p + Vector2(cos(theta - 0.11) * (rx - 29), sin(theta - 0.11) * (ry - 25))
					wire([inner, here], toned(color, 0.34))
					if effect in ["expand", "growth"] and age < 1.0:
						spark_path([inner, here], age * 2.0, RIME, 4)
	for i in range(7):
		var theta := TAU * (i + 0.33) / 7
		var node := p + Vector2(cos(theta) * 75, sin(theta) * 75)
		wire([p, node], toned(VIOLET, 0.53), 1.2)
		_node(node, VIOLET, 9, true)
	_node(p, RIME, 33, true)
	_node(p, VIOLET if converged else ACID, 18, true)
	if converged:
		orbit(p, 83, 32, toned(RIME, 0.68), 1.7, clock * 0.3, 4.4)
		orbit(p, 87, 43, toned(VIOLET, 0.62), 2.1, -clock * 0.4, 3.7)
