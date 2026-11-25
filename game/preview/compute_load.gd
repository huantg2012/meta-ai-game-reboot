extends RefCounted
## Presentation envelope for the service prefix and the service-plus-research
## prefix. A change can reverse from the currently displayed load.
const DURATION := 0.84
const IDLE := Color("#2d4650")
const SERVICE := Color("#76ebd6")
const RESEARCH := Color("#d5a7f2")

var from := Vector2.ZERO
var target := Vector2.ZERO
var elapsed := DURATION
var release_power := 1.0
var release_flash := 0.0


static func fractions(view: Dictionary) -> Vector2:
	var capacity := float(view.get("capacity",0.0))
	if capacity <= 0.0: return Vector2.ZERO
	var service := clampf(float(view.get("used",0.0))/capacity,0.0,1.0)
	var busy := clampf(service+float(view.get("locked",0.0))/capacity,service,1.0)
	return Vector2(service,busy)


# The final visible rack may only represent a fraction of a rack's capacity.
static func slice(load: Vector2, index: int, volume: float) -> Vector2:
	var width := clampf(volume-index,0.0,1.0)
	if width <= 0.0: return Vector2.ZERO
	return ((load*volume-Vector2.ONE*index)/width).clamp(Vector2.ZERO,Vector2.ONE)


# Round-robin across the installed banks so light reaches each layer of the scene.
static func bank_index(counts: Vector3i, bank: int, slot: int) -> int:
	var index := 0
	for other in 3:
		index += mini(slot,counts[other])
		if other < bank and slot < counts[other]:
			index += 1
	return index


func retarget(next: Vector2, immediate := false, delay := 0.0) -> bool:
	if not immediate and target.is_equal_approx(next): return false
	from = next if immediate else from.lerp(target,smoothstep(0.0,1.0,progress()))
	target = next
	elapsed = DURATION if immediate else -delay
	return true


func advance(delta: float) -> bool:
	if elapsed >= DURATION: return false
	elapsed = minf(elapsed+delta,DURATION)
	return true


func progress() -> float:
	return clampf(elapsed/DURATION,0.0,1.0)


func pixel_light(index: int, count: float, route: float) -> Color:
	var before := slice(from,index,count)
	var after := slice(target,index,count)
	var front := route if after.y >= before.y else 1.0-route
	var phase := clampf((progress()-front*0.44)/0.56,0.0,1.0)
	var load := before.lerp(after,smoothstep(0.0,1.0,phase))
	var tint := IDLE.lerp(SERVICE,load.x).lerp(RESEARCH,load.y-load.x)
	var change := maxf(absf(after.x-before.x),absf(after.y-before.y))
	var playing := tint.lerp(Color("#efffff"),sin(PI*phase)*change*0.67)
	return IDLE.lerp(playing,release_power).lerp(Color("#d9fff4"),release_flash*0.90)
