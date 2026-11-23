extends RefCounted
## Draws in a shared 640 × 400 pixel coordinate space.

const AMBER := Color("#ffcc7d")
const CYAN := Color("#80ffe3")
const LILAC := Color("#e9a8ff")
const PAPER := Color("#fff2d8")

var canvas: Control
var rank: int
var state: Dictionary
var clock: float
var effect: int
var age: float
var reference: Dictionary


func render(surface: Control, shot: Dictionary, origin: Dictionary, seconds: float, action: int, elapsed: float) -> void:
	canvas = surface
	rank = int(shot["level"])
	state = shot
	reference = origin
	clock = seconds
	effect = action
	age = elapsed
	paint()


func paint() -> void:
	pass


func rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	canvas.draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), color)


func line(a: Vector2, b: Vector2, color: Color, width: float = 1) -> void:
	canvas.draw_line(a.round(), b.round(), color, width, false)


func path(points: Array[Vector2], color: Color, width: float = 1) -> void:
	canvas.draw_polyline(PackedVector2Array(points), color, width, false)


func shape(points: Array[Vector2], color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(points), color)


func circle(center: Vector2, radius: float, color: Color, solid: bool = true, width: float = 1) -> void:
	canvas.draw_circle(center.round(), maxf(1.0, radius), color, solid, -1 if solid else width, false)


func ellipse(center: Vector2, rx: float, ry: float, tilt: float, color: Color, width: float = 1, span: float = TAU) -> void:
	var points: Array[Vector2] = []
	for i in range(81):
		var a := span * i / 80
		points.append((center + Vector2(rx * cos(a), ry * sin(a)).rotated(tilt)).round())
	path(points, color, width)


func ink(color: Color, opacity: float) -> Color:
	return Color(color, clampf(opacity, 0, 1))


func light(p: Vector2, color: Color, size: float = 2) -> void:
	rect(p.x - size * 2, p.y - size * 2, size * 5, size * 5, ink(color, 0.08))
	rect(p.x - size, p.y - size, size * 3, size * 3, ink(color, 0.22))
	rect(p.x, p.y, size, size, color)


func dot(p: Vector2, color: Color, size: float = 2) -> void:
	rect(p.x, p.y, size, size, color)


func seeded(index: int, seed: int = 0) -> float:
	return fposmod(sin(index * 83.417 + seed * 31.73) * 43758.5453, 1.0)


func pulse(duration: float = 1.2) -> float:
	return 1.0 - clampf(age / duration, 0, 1)


func agents() -> int:
	var count := 0
	for value: float in state["agents"]:
		count += int(value > 0.0)
	return count


func volume(key: String, max_log: float = 12) -> float:
	return clampf(log(1 + float(state[key])) / (log(10) * max_log), 0, 1)


func relative(key: String) -> float:
	return clampf(log(1 + float(state[key]) / maxf(1,float(reference[key]))) / log(5.0), 0, 1)


func draw_service_lights(origin: Vector2, step: Vector2, color: Color, slots: int = 12) -> void:
	var live := maxi(1, roundi(relative("capacity") * slots))
	var load_beats := maxi(1, roundi(relative("revenue") * 10))
	for i in range(slots):
		var p := origin + step*i
		rect(p.x-3,p.y-2,7,5,ink(color,0.13))
		if i < live:
			var op := 0.60 + (0.35 if i % load_beats == int(clock * 5.0) % load_beats else 0.0)
			light(p,ink(color,op),2)


func travel(points: Array[Vector2], amount: int, color: Color, rate: float = 0.5) -> void:
	for i in range(amount):
		var cursor := fposmod(clock * rate + float(i) / amount, 1.0) * (points.size() - 1)
		var n := mini(floori(cursor), points.size() - 2)
		var p := points[n].lerp(points[n + 1], fposmod(cursor, 1))
		light(p, color, 2)


func signal_color() -> Color:
	return [CYAN, LILAC, AMBER, PAPER, CYAN][clampi(effect, 0, 4)]
