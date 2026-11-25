extends RefCounted
## Real-time presentation beats for an already completed evolution.

const WORKSHOP_SWAP := 0.86
const WORKSHOP_BOOT := 1.86
const WORKSHOP_SALUTE := 2.23
const ORBIT_SWAP := 1.19
const ORBIT_BOOT := 2.31
const ORBIT_SALUTE := 2.68
const CAMERA_REFERENCE := Vector2(400,230)
const OLD_INK := Color("#a5c6ed")
const NEW_INK := Color("#a9f4df")
const HOT_INK := Color("#fff2cd")

var level := -1
var age := 0.0


func begin(destination: int) -> void:
	level = destination
	age = 0.0


func clear() -> void:
	level = -1


func active() -> bool:
	return level >= 0


func orbital() -> bool:
	return level >= 7


func destination_visible() -> bool:
	return not active() or age >= (ORBIT_SWAP if orbital() else WORKSHOP_SWAP)


func waiting_for_startup() -> bool:
	return active() and age < (ORBIT_SALUTE if orbital() else WORKSHOP_SALUTE)


func advance(delta: float) -> void:
	age += delta
	if age >= (4.05 if orbital() else 3.65): clear()


func title_strength() -> float:
	var since := age-(ORBIT_BOOT if orbital() else WORKSHOP_BOOT)
	return smoothstep(0.0,0.15,since)*(1.0-smoothstep(0.92,1.60,since))


func boot_strength() -> float:
	var since := age-(ORBIT_BOOT if orbital() else WORKSHOP_BOOT)
	return smoothstep(0.0,0.065,since)*(1.0-smoothstep(0.09,0.60,since))


static func workshop_shape(at: float, delay: float) -> Vector3:
	var extent := 1.0-smoothstep(0.23+delay,0.66+delay,at)
	if at >= WORKSHOP_SWAP:
		extent = smoothstep(0.95+delay,1.63+delay,at)
	var steps := ceilf(extent*16.0)/16.0
	var width := lerpf(0.24,1.0,steps)
	return Vector3(width,maxf(steps,0.008),width)


func old_anchor(workshop_anchor: Vector2) -> Vector2:
	return [workshop_anchor,Vector2(189,113),Vector2(193,93)][level-7]


func new_anchor() -> Vector2:
	return [Vector2(189,113),Vector2(193,93),Vector2(271,76)][level-7]


func optics(image_rect: Rect2, scene_rect: Rect2, source: Vector2) -> Dictionary:
	var incoming := destination_visible()
	var close := smoothstep(0.26,1.13,age)
	if incoming: close = 1.0-smoothstep(1.25,2.14,age)
	var pinned := image_rect.position+image_rect.size*source/CAMERA_REFERENCE
	var bridge := scene_rect.position+scene_rect.size*Vector2(0.50,0.47)
	var focus := pinned.lerp(bridge,close)
	var zoom := lerpf(1.0,2.5,close)
	return {
		"source":source/CAMERA_REFERENCE, "center":(focus-image_rect.position)/image_rect.size,
		"point":focus-scene_rect.position, "zoom":zoom,
		"cover":smoothstep(0.06,1.0,close),
		"aperture":lerpf(1.70,-0.06,close),
	}


func draw_workshop(canvas: Control, path: PackedVector2Array, wave: PackedVector2Array) -> void:
	if age < WORKSHOP_SWAP:
		_draw_runner(canvas,path,smoothstep(0.08,0.62,age),OLD_INK)
	elif age < WORKSHOP_BOOT:
		path.reverse()
		_draw_runner(canvas,path,smoothstep(0.91,1.70,age),NEW_INK)
	else:
		var glow := boot_strength()
		if wave.size() > 1:
			canvas.draw_polyline(wave,Color(NEW_INK,glow*0.16),8.0)
			canvas.draw_polyline(wave,Color(NEW_INK,glow*0.82),2.0)


func _draw_runner(canvas: Control, path: PackedVector2Array, progress: float, ink: Color) -> void:
	var segment := progress*(path.size()-1)
	var index := mini(floori(segment),path.size()-2)
	var lead := path[index].lerp(path[index+1],segment-index)
	var trail := PackedVector2Array()
	for i in index+1: trail.append(path[i])
	trail.append(lead)
	canvas.draw_polyline(trail,Color(ink,0.14),7.0)
	canvas.draw_polyline(trail,Color(ink,0.65),2.0)
	var core := 3.0+4.0*sin(PI*smoothstep(0.45,0.91,age))
	canvas.draw_rect(Rect2((lead-Vector2.ONE*core).round(),Vector2.ONE*core*2.0),Color(ink,0.28))
	canvas.draw_rect(Rect2((lead-Vector2(2,2)).round(),Vector2(4,4)),HOT_INK)


func draw_orbit(canvas: Control, camera: Dictionary, native_scale: Vector2) -> void:
	var incoming := destination_visible()
	var center: Vector2 = camera.point
	var zoom: float = camera.zoom
	var pin: float = camera.cover
	var alpha := smoothstep(0.03,0.24,age)*(1.0-smoothstep(2.51,3.17,age))
	var axes: Vector2
	var tilt: float
	var length: float
	if incoming:
		axes = [Vector2(111,33),Vector2(184,50),Vector2(83,34)][level-7]
		tilt = [0.0,-0.26,-0.15][level-7]
		length = lerpf(0.16,PI if level == 9 else TAU,smoothstep(1.30,2.37,age))
	else:
		axes = [Vector2(15,8),Vector2(111,33),Vector2(184,50)][level-7]
		tilt = -0.26 if level == 9 else 0.0
		length = lerpf(TAU,0.16,pin)
	axes = (axes*native_scale*zoom).lerp(Vector2(76,12),pin)
	tilt = lerpf(tilt,-0.21,pin)
	var ink := OLD_INK.lerp(NEW_INK,smoothstep(1.15,1.48,age))
	var start := 4.64-length*0.5
	if level == 9 and incoming and age > 1.47:
		var open := smoothstep(1.47,2.22,age)
		var lower := Vector2(axes.x,axes.y*open)
		_draw_ring(canvas,center,lower,0.0,PI*open,tilt,HOT_INK,alpha*open*0.76,2.0)
	_draw_ring(canvas,center,axes,start,start+length,tilt,ink,alpha,2.0)
	if pin > 0.03:
		var flare := sin(pin*PI/2.0)*alpha
		for i in 4:
			var radius := axes*(1.04+0.14*i)
			_draw_ring(canvas,center,radius,start-0.25,start+length+0.25,tilt,ink,flare*(0.28-i*0.048),1.0)
	if incoming:
		var shock := boot_strength()
		_draw_ring(canvas,center,axes*(1.0+0.58*smoothstep(2.32,2.93,age)),0.0,TAU,tilt,HOT_INK,shock,2.0)


static func _draw_ring(canvas: Control, center: Vector2, axes: Vector2, from: float,
		to: float, tilt: float, ink: Color, strength: float, width: float) -> void:
	if strength <= 0.003 or to <= from: return
	var points := PackedVector2Array()
	for step in 65:
		var angle := lerpf(from,to,step/64.0)
		points.append((center+(Vector2.from_angle(angle)*axes).rotated(tilt)).round())
	canvas.draw_polyline(points,Color(ink,strength*0.19),width+6.0)
	canvas.draw_polyline(points,Color(ink,strength),width)
