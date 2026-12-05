extends RefCounted
## A wave travels across the procession on the ground. The inscription is
## screen-aligned so a worshipper looking up can still read the dedication.
const CHIME = preload("res://preview/totems/dedication.wav")
const DURATION := 3.6
const GOLD := Color("#ffc76c")
const PAPER := Color("#fff4ce")
const INK := Color("#14242c")
var id := ""
var title := ""
var target := 0
var age := 0.0

func start(row: Dictionary) -> void:
	id = row.id
	title = row.name
	target = row.core_target
	age = 0.0

func advance(delta: float) -> void:
	if playing():
		age += delta
		if age >= DURATION: clear()

func playing() -> bool:
	return not id.is_empty()

func clear() -> void:
	id = ""

func draw(canvas: Control, font: Font, scale: float, scene, project: Callable) -> void:
	var center: Vector3 = scene.rack_bounds.get_center()
	center.y = 0.16
	var radius: float = scene.required_procession_radius
	for wave in 2:
		var t := (age - wave * 0.38) / 1.85
		if t < 0.0 or t >= 1.0: continue
		var distance := radius * lerpf(0.12, 1.3, 1.0 - (1.0-t)*(1.0-t))
		var ink := Color(GOLD, (1.0-t) * (0.90 if wave == 0 else 0.55))
		var previous := Vector2.INF
		for i in 81:
			var angle := TAU * i / 80.0
			var point: Vector2 = project.call(center + Vector3(cos(angle), 0.0, sin(angle)) * distance)
			if previous.is_finite() and point.is_finite():
				canvas.draw_line(previous, point, ink, maxf(1.0, 2.0 * scale), true)
			previous = point

	# A broken halo traces the height of the machines before the ground wave fades.
	var lift := clampf(age / 1.55, 0.0, 1.0)
	if lift < 1.0:
		var bounds: AABB = scene.rack_bounds
		var band := bounds.get_center()
		band.y = lerpf(bounds.position.y, bounds.end.y + 1.0, smoothstep(0.0,1.0,lift))
		var radii := Vector2(bounds.size.x, bounds.size.z) * (0.54 + 0.08*sin(PI*lift))
		var strength := sin(PI * lift)
		for i in 48:
			if i % 8 == 7: continue
			var angle := TAU * (float(i)/48.0 + lift*0.09)
			var next := angle + TAU/48.0
			var a: Vector2 = project.call(band + Vector3(cos(angle)*radii.x,0,sin(angle)*radii.y))
			var b: Vector2 = project.call(band + Vector3(cos(next)*radii.x,0,sin(next)*radii.y))
			if a.is_finite() and b.is_finite():
				canvas.draw_line(a,b,Color(GOLD,0.18*strength),maxf(2.0,5.0*scale),true)
				canvas.draw_line(a,b,Color(PAPER,strength),maxf(1.0,1.5*scale),true)
	var alpha := smoothstep(0.05,0.40,age) * (1.0-smoothstep(2.86,DURATION,age))
	var size := canvas.size / scale
	var middle := Vector2(size.x * 0.5, size.y * 0.79)
	canvas.draw_set_transform(middle, 0, Vector2.ONE * scale)
	var half := minf(144.0, size.x * 0.36)
	var span := half * smoothstep(0.04,0.54,age)
	canvas.draw_rect(Rect2(-span,-22,span*2,53),Color(INK,alpha*0.90))
	for side in [-1,1]:
		canvas.draw_line(Vector2(0,-22),Vector2(side*span,-22),Color(GOLD,alpha*0.8),1)
		canvas.draw_rect(Rect2(side*span-2,-24,4,4),Color(PAPER,alpha))
	canvas.draw_string(font,Vector2(-half,1),title+" · 落成",HORIZONTAL_ALIGNMENT_CENTER,2*half,21,Color(PAPER,alpha))
	canvas.draw_string(font,Vector2(-half,23),"%d 台主设备就位　·　完整增益生效" % target,HORIZONTAL_ALIGNMENT_CENTER,2*half,12,Color(GOLD,alpha))
	canvas.draw_set_transform(Vector2.ZERO)
