extends "res://pixel_scene.gd"
## One oblique coordinate system for the platform, racks, rails and their shadows.

const METAL := Color("#586064")
const FACE := Color("#252d31")
const COPPER := Color("#da7445")
const GOLD := Color("#ffd197")
const SLATE := Color("#13171c")

var _origin: Vector2
var _tile: float
var _y_scale: float
var _x: int
var _y: int


func paint() -> void:
	draw_rect(SCREEN, SLATE)
	_bay()
	match rank:
		0:
			_origin = Vector2(580, 123)
			_tile = 34
			_y_scale = 0.47
			_x = 11
			_y = 8
		1:
			_origin = Vector2(562, 96)
			_tile = 19
			_y_scale = 0.43
			_x = 27
			_y = 21
		_:
			_origin = Vector2(555, 96)
			_tile = 11.9
			_y_scale = 0.39
			_x = 46
			_y = 31
	_deck()
	if rank == 0:
		_room_back()
	_channels()
	match rank:
		0: _workshop()
		1: _factory()
		_: _orbital_machine()
	_impulse()


func _bay() -> void:
	draw_rect(Rect2(0, 330, 1200, 140), Color("#1a2024"))
	for i in range(16):
		var y := 29.0 + i * 24
		draw_line(Vector2(0, y), Vector2(1200, y), Color("#24282b"), 1)
	for i in range(10):
		var x := 32.0 + i * 129.0
		draw_line(Vector2(x, 0), Vector2(x, 337), Color("#24282b"), 1)
		if rank < 2:
			panel(x - 1, 11, 3, 65, Color("#313538"))
			panel(x - 1, 40 + (i % 3) * 14, 3, 6, Color("#755241"))
	if rank == 2:
		var p := Vector2(610, 144)
		draw_circle(p, 136, Color("#272f35"))
		draw_circle(p + Vector2(-31, 6), 118, Color("#1e252c"))
		ring(p, 136, Color("#643f33"), 2.0, -1.39, 3.45)
		orbit(p, 273, 58, Color("#735041"), 1.5, 3.1, 3.3)
		for i in range(22):
			pixel(Vector2((i * 323 + 43) % 1180, (i * 83 + 11) % 325), Color("#8a7866") if i % 4 == 0 else Color("#434749"), 2)
	for i in range(24):
		panel(21 + i * 49, 443, 23, 2, Color("#393c39"))
		panel(21 + i * 49, 449, 13, 1, Color("#282b2b"))


func _point(x: float, y: float, z: float = 0.0) -> Vector2:
	return (_origin + Vector2((x - y) * _tile, (x + y) * _tile * _y_scale - z * _tile)).round()


func _quad(x: float, y: float, w: float, d: float, z: float = 0.0) -> Array[Vector2]:
	return [_point(x, y, z), _point(x + w, y, z), _point(x + w, y + d, z), _point(x, y + d, z)]


func _box(x: float, y: float, w: float, d: float, h: float, roof: Color, base: float = 0.0, outline: bool = true) -> void:
	var bottom := _quad(x, y, w, d, base)
	var top := _quad(x, y, w, d, base + h)
	ink([top[1], top[2], bottom[2], bottom[1]], roof.darkened(0.58))
	ink([top[2], top[3], bottom[3], bottom[2]], roof.darkened(0.33))
	ink(top, roof)
	if outline:
		wire([top[3], top[0], top[1]], roof.lightened(0.27))
		wire([top[1], top[2], top[3], bottom[3]], Color("#151b1e"))
		wire([bottom[3], bottom[2], bottom[1]], Color("#101419"))


func _deck() -> void:
	ink(_quad(0.7, 0.8, _x + 1.0, _y + 1.1, -0.7), Color("#0b0e12"))
	_box(0, 0, _x, _y, 0.72, Color("#353b3c"), -0.82)
	_box(0.22, 0.22, _x - 0.44, _y - 0.44, 0.13, Color("#434749"), -0.1)
	for i in range(1, _x):
		draw_line(_point(i, 0.3), _point(i, _y - 0.3), Color("#2b3033"))
	for i in range(1, _y):
		draw_line(_point(0.3, i), _point(_x - 0.3, i), Color("#2b3033"))
	for i in range(1, _x):
		if i % 2 == 0:
			wire([_point(i, _y, -0.12), _point(i + 0.56, _y, -0.12)], COPPER.darkened(0.37), 2)
	for i in range(1, _y, 2):
		wire([_point(_x, i, -0.15), _point(_x, i + 0.5, -0.15)], GOLD.darkened(0.56), 2)


func _room_back() -> void:
	# The back walls, bench and floor share the same three projected axes.
	ink([_point(0, 0), _point(10.7, 0), _point(10.7, 0, 2.30), _point(0, 0, 2.30)], Color("#343639"))
	ink([_point(0, 0), _point(0, 7.7), _point(0, 7.7, 2.30), _point(0, 0, 2.30)], Color("#50504b"))
	wire([_point(0, 7.7, 2.3), _point(0, 0, 2.30), _point(10.7, 0, 2.30)], Color("#89908b"), 2)
	wire([_point(0, 7.7, 0.15), _point(0, 0, 0.15), _point(10.7, 0, 0.15)], Color("#231c1b"), 5)
	for x in [0.0, 3.5, 7.0, 10.5]:
		wire([_point(x, 0, 0.16), _point(x, 0, 2.24)], Color("#252729"), 2)
	for y in [1.9, 3.8, 5.7]:
		wire([_point(0, y, 0.2), _point(0, y, 2.24)], Color("#393a39"), 2)
	for j in range(2):
		var x := 2.2 + j * 5.5
		ink([_point(x, 0.02, 0.57), _point(x + 2.7, 0.02, 0.57), _point(x + 2.7, 0.02, 1.89), _point(x, 0.02, 1.89)], Color("#252426"))
		ink([_point(x + 0.12, 0.03, 0.69), _point(x + 2.57, 0.03, 0.69), _point(x + 2.57, 0.03, 1.77), _point(x + 0.12, 0.03, 1.77)], Color("#816049"))
		for k in range(4):
			wire([_point(x + 0.14, 0.04, 0.82 + k * 0.25), _point(x + 2.55, 0.04, 0.82 + k * 0.25)], Color("#523f38"), 2)
		ink(_quad(x + 0.12, 0.08, 2.55, 3.6), Color(0.80, 0.48, 0.21, 0.11))


func _channels() -> void:
	var energy := GOLD if effect == "expand" and age < 0.85 else COPPER
	for n in range(1 if rank == 0 else 3 + rank):
		var y := float(1.5 + n * (_y - 4.0) / (3 + rank))
		var line: Array[Vector2] = [_point(0.45, y), _point(_x - 1.2, y), _point(_x - 1.2, _y - 1.0)]
		wire(line, Color("#202326"), 8)
		wire(line, energy.darkened(0.50), 2)
		if state["humans"] > 0:
			spark_path(line, clock * 0.44 + n * 0.13, energy, 4)
		if effect in ["expand", "growth"] and age < 1.0:
			for i in range(6):
				spark_path(line, age * 1.3 + i * 0.12, toned(GOLD, glow()), 4)


func _cabinet(x: float, y: float, height: float, lit: bool, width: float = 0.78) -> void:
	ink(_quad(x + 0.05, y + 0.07, width + 0.43, 1.23), Color("#22272a"))
	var metal := METAL.lerp(COPPER, 0.12) if lit else Color("#424a4c")
	_box(x, y, width, 0.87, height, metal)
	for i in range(1, ceili(height * 4)):
		var z := i * 0.24
		var a := _point(x + 0.11, y + 0.88, z)
		var b := _point(x + width - 0.11, y + 0.88, z)
		wire([a, b], Color("#111819"), maxi(1, int(_tile / 14.0)))
		if lit and i % 2 == 1:
			pixel(a + Vector2(2, -2), GOLD if i % 3 == 0 else COPPER, 2)
	wire([_point(x + width, y + 0.18, height - 0.17), _point(x + width, y + 0.67, height - 0.17)], FACE, 3)


func _workshop() -> void:
	var lit: bool = state["capacity"] > 40
	_box(1.25, 1.28, 0.24, 0.22, 0.60, Color("#54463c"))
	_box(3.68, 2.22, 0.24, 0.22, 0.60, Color("#54463c"))
	_box(1.2, 1.2, 2.8, 1.25, 0.16, Color("#b07b58"), 0.60)
	_box(2.92, 2.01, 0.69, 0.37, 0.07, Color("#aca48b"), 0.76)
	for i in range(4):
		wire([_point(3.0 + i * 0.12, 2.08, 0.84), _point(3.0 + i * 0.12, 2.32, 0.84)], Color("#292d2a"), 1)
	_box(1.5, 1.43, 1.26, 0.63, 0.69, METAL, 0.66)
	_box(1.63, 1.42, 1.02, 0.67, 0.38, Color("#273c37"), 1.00)
	ink([_point(1.68, 2.1, 1.34), _point(2.56, 2.1, 1.34), _point(2.56, 2.1, 1.06), _point(1.68, 2.1, 1.06)], Color("#9ebc84"))
	for i in range(4):
		_box(4.8 + i * 0.88, 2.3, 0.66, 0.84, 0.12, Color("#313b39"))
		if i == 0 or lit:
			_cabinet(4.7 + i * 0.96, 2.2, 1.63 + i % 2 * 0.21, true, 0.69)
	_box(7.9, 4.1, 1.4, 1.65, 0.44, Color("#8d614a"))
	for i in range(8):
		var p := _point(3.4 + (i % 4) * 0.43, 5.1 + floori(i / 4.0) * 0.49, 0.03)
		pixel(p, GOLD if i < 4 else Color("#a07e5e"), 3)
	var q := _point(2.4, 3.55)
	pixel(q - Vector2(2, 14), Color("#d3a67d"), 5)
	panel(q.x - 3, q.y - 9, 7, 8, Color("#816047"))
	panel(q.x - 2, q.y - 2, 5, 5, Color("#42362e"))
	for i in range(8):
		if state["pending"] > i:
			pixel(_point(6.1 + i * 0.45, 6.4), COPPER, 3)


func _factory() -> void:
	var generation_count := depth()
	var bays := 2
	if state["capacity"] >= 4068452160:
		bays = 3
	if state["capacity"] >= 6521965056:
		bays = 4
	for y in range(2, 18, 4):
		for x in range(2, 24, 3):
			var laned := (y - 2) / 4.0 < bays
			var height := (0.96 + ((x * 5 + y) % 4) * 0.48) if laned else 0.28
			_box(x - 0.35, y - 0.38, 2.25, 1.78, 0.2, Color("#313b3e"))
			_cabinet(x, y, height, laned, 1.1)
			_cabinet(x + 1.1, y + 0.22, height * 0.86, laned, 0.92)
	_box(11.9, 8.3, 4.1, 3.1, 2.55, Color("#8a6151"), 0.0)
	_box(12.4, 8.7, 3.2, 2.2, 0.81, Color("#b17d5d"), 2.55)
	_box(13.02, 9.04, 1.91, 1.37, 0.51, Color("#bb9468"), 3.36)
	for i in range(7):
		wire([_point(12.03 + i * 0.51, 11.44, 2.37), _point(12.3 + i * 0.51, 11.44, 2.37)], GOLD, 2)
	var orange: Array[Vector2] = [_point(1.0, 19.0), _point(16.5, 19.0), _point(16.5, 12.5), _point(16.5, 3.0), _point(24.5, 3.0)]
	wire(orange, COPPER, 3)
	if generation_count > 1 or state["level"] == 5:
		var output: Array[Vector2] = [_point(14.2, 11.9), _point(14.2, 17.2), _point(24.9, 17.2)]
		wire(output, GOLD.darkened(0.32 if generation_count > 1 else 0.69), 3)
		if generation_count > 1:
			for i in range(9):
				spark_path(output, clock * 0.58 + i * 0.11, GOLD, 3)


func _orbital_machine() -> void:
	var n := depth()
	for y in range(2, 29, 4):
		for x in range(3, 44, 4):
			if x in range(16, 32) and y in range(8, 22):
				continue
			var engaged := n > 3 or (x + y) % 3 > 0
			var altitude := float(2 + (x * 2 + y * 3) % 7) if engaged else 1.2
			_box(x - 0.35, y - 0.34, 2.8, 2.4, 0.42, Color("#4c565a"))
			_cabinet(x, y, altitude, engaged, 1.30)
			_cabinet(x + 1.45, y + 0.35, altitude * 0.63, engaged, 0.96)
	_box(15, 8, 18, 14, 1.2, Color("#555f63"))
	var core_live: bool = state["level"] == 9
	var center := _point(23.9, 15.05, 7.2)
	for i in range(12):
		var angle := TAU * i / 12
		var xx := 23.9 + cos(angle) * 7.9
		var yy := 15.05 + sin(angle) * 5.1
		var high := 4.7 if i % 3 else 7.0
		_box(xx, yy, 1.35, 1.35, high, Color("#8d7561"), 1.2)
		_box(xx + 0.12, yy + 0.12, 1.11, 1.11, 0.24, Color("#b68b63"), high + 1.2)
		if i % 3 == 0:
			wire([_point(xx + 0.48, yy + 0.53, high + 2.0), _point(xx + 0.48, yy + 0.53, high + 4.3)], GOLD.darkened(0.4), 1.5)
	for band in range(4 + int(n > 4)):
		var location := center + Vector2(0, 35 - band * 14)
		var outer := 167.0 - band * 15
		var minor := 39.0 - band * 3
		var outer_color := COPPER.lerp(GOLD, band * 0.14).darkened(0.3 if core_live else 0.65)
		orbit(location + Vector2(0, 5), outer, minor, Color("#222022"), 8.0)
		orbit(location, outer, minor, outer_color, 5.0)
		orbit(location + Vector2(0, -2), outer, minor, outer_color.lightened(0.35), 1.4)
		if core_live:
			var a := clock * (0.63 + band * 0.16) + band
			orbit(location, outer, minor, GOLD, 2.3, a, 0.58)
			pixel(location + Vector2(cos(a) * outer, sin(a) * minor), GOLD, 4)
	_box(22.9, 14.1, 2.2, 1.98, 13.5 if core_live else 6.3, Color("#928075"), 1.25)
	var tip := _point(23.9, 15.10, 15.0 if core_live else 7.5)
	if core_live:
		draw_line(tip, Vector2(tip.x, 11), toned(COPPER, 0.34), 7.0)
		draw_line(tip, Vector2(tip.x, 11), toned(GOLD, 0.78), 1.15)
	for j in range(14):
		var p := _point(16.5 + j * 1.06, 21.9, 1.21)
		pixel(p, GOLD if j % 3 == 0 else COPPER, 3)


func _impulse() -> void:
	if effect == "publish" and age < 1.35:
		var height := 13.0 + 18.0 * glow(1.35)
		var y := 442.0 - minf(1, age / 1.05) * 424.0
		panel(0, y, 1200, height, toned(COPPER, glow(1.35) * 0.25))
		panel(0, y + height, 1200, 2, toned(GOLD, glow(1.35)))
	if effect == "research" and age < 1.3:
		var center := _point(_x * 0.52, _y * 0.44, 0.6)
		for i in range(3):
			orbit(center, (age + i * 0.22) * 246, (age + i * 0.22) * 83, toned(GOLD, glow(1.3) * (0.75 - i * 0.14)), 3)
