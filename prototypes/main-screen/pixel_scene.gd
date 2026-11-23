extends Control

const FRAME := Vector2(1200, 470)
const SCREEN := Rect2(Vector2.ZERO, FRAME)

var rank := 0
var state: Dictionary
var clock := 0.0
var effect := ""
var age := 10.0


func set_frame(stage_rank: int, sample: Dictionary, seconds: float, action: String, elapsed: float) -> void:
	rank = stage_rank
	state = sample
	clock = seconds
	effect = action
	age = elapsed
	queue_redraw()


func _draw() -> void:
	if state.is_empty() or size.x <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / FRAME)
	paint()


func paint() -> void:
	pass


func glow(seconds: float = 1.4) -> float:
	return clampf(1.0 - age / seconds, 0.0, 1.0)


func depth() -> int:
	var result := 0
	for count: float in state["agents"]:
		if count > 0:
			result += 1
	return result


func ink(points: Array[Vector2], color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func wire(points: Array[Vector2], color: Color, width: float = 1.0) -> void:
	draw_polyline(PackedVector2Array(points), color, width, true)


func panel(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func pixel(p: Vector2, color: Color, length: float = 3.0) -> void:
	draw_rect(Rect2(p.round(), Vector2(length, length)), color)


func toned(color: Color, alpha: float) -> Color:
	return Color(color, alpha)


func ring(p: Vector2, radius: float, color: Color, width: float = 1.0, start: float = 0.0, span: float = TAU) -> void:
	draw_arc(p, maxf(radius, 0.5), start, start + span, clampi(ceili(radius / 2.0), 24, 210), color, width, true)


func orbit(p: Vector2, rx: float, ry: float, color: Color, width: float = 1.0, start: float = 0.0, span: float = TAU) -> void:
	var points: Array[Vector2] = []
	for i in range(81):
		var theta := start + span * i / 80.0
		points.append(p + Vector2(cos(theta) * rx, sin(theta) * ry))
	wire(points, color, width)


func spark_path(points: Array[Vector2], t: float, color: Color, width: float = 3.0) -> void:
	var scaled := fposmod(t, 1.0) * (points.size() - 1)
	var index := mini(floori(scaled), points.size() - 2)
	pixel(points[index].lerp(points[index + 1], scaled - index), color, width)


func text_at(p: Vector2, caption: String, size_px: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, p, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)
