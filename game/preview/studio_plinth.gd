extends RefCounted
## Draw a complete, isolated cutaway base. Devices above it use the same 400 × 230 camera.

const INK := Color("#160f16")
const BACKDROP := Color("#25363f")
const FLOOR_SEAM := Color("#28373b")

static func paint(p, corners: PackedVector2Array, depth: int, floor_color: Color) -> void:
	p.rect(0, 0, 400, 230, BACKDROP)
	for y in range(0, 230, 2):
		var shade := Color("#42525a").lerp(BACKDROP, float(y) / 230)
		p.rect(0, y, 400, 2, shade)
	var back_left := corners[0]
	var back_right := corners[1]
	var front_right := corners[2]
	var front_left := corners[3]
	var drop := Vector2(0, depth)
	var center := (back_left + back_right + front_right + front_left) / 4.0
	for step in range(5, 0, -1):
		var shadow := PackedVector2Array()
		for corner in corners:
			var spread := (corner - center) * (0.014 * step)
			shadow.append((corner + spread + Vector2(4 + step, depth + step)).round())
		p.poly(shadow, Color(INK, 0.14))
	_quad(p, back_right, front_right, front_right + drop, back_right + drop, floor_color.darkened(0.57))
	_quad(p, front_left, front_right, front_right + drop, front_left + drop, floor_color.darkened(0.42))
	p.poly(corners, floor_color)
	for row in 4:
		var across := float(row + 1) / 5.0
		_line(p, back_left.lerp(front_left, across), back_right.lerp(front_right, across),
			floor_color.lerp(FLOOR_SEAM, 0.25))
	for tile in 6:
		var start := float(tile + 1) / 7.0
		_line(p, back_left.lerp(back_right, start), front_left.lerp(front_right, start),
			floor_color.lerp(FLOOR_SEAM, 0.22))
	_line(p, back_left, back_right, floor_color.lightened(0.17))
	_line(p, front_left, front_right, floor_color.lightened(0.24))
	_line(p, front_right, back_right, floor_color.darkened(0.23))
	_line(p, front_left+drop, front_right+drop, floor_color.darkened(0.71))
	_line(p, front_right+drop, back_right+drop, floor_color.darkened(0.71))
	for i in range(1, 9):
		var vent := front_left.lerp(front_right, float(i) / 9) + Vector2(0, roundi(depth * 0.43))
		p.rect(vent.x, vent.y, 10, 3, floor_color.darkened(0.68))
		p.rect(vent.x + 1, vent.y + 1, 7, 1, floor_color.darkened(0.28))

static func _quad(p, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	p.poly(PackedVector2Array([a,b,c,d]), color)

static func _line(p, a: Vector2, b: Vector2, color: Color) -> void:
	p.line(a.x,a.y,b.x,b.y,color)
