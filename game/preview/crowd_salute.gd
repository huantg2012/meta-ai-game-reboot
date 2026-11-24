extends RefCounted
## Playback stays on real frame time, including when the test economy is accelerated.
signal started(purchase_id: String)

const DURATION := 1.70
const SUBSCRIBER_FIELDS := ["fee", "human_fee", "agent_fee", "efficiency", "audit_load", "audit_fee"]

var age := -1.0
var variation := 0.0
var _pending: Array[String] = []


static func applies_to(item: Dictionary) -> bool:
	for effect: Dictionary in item.get("effects", []):
		match effect.op:
			"recovery", "agent_ratio": return true
			"multiply":
				if effect.field in SUBSCRIBER_FIELDS: return true
	return false


func enqueue(purchase_id: String) -> void:
	_pending.append(purchase_id)
	if age < 0.0: _start_next()


func advance(delta: float) -> void:
	if age < 0.0: return
	age += delta
	if age >= DURATION: _start_next()


func _start_next() -> void:
	if _pending.is_empty():
		age = -1.0
		return
	age = 0.0
	variation = randf()
	started.emit(_pending.pop_front())


func clear() -> void:
	age = -1.0
	_pending.clear()

# Centerline height used for receipts that start while the GPU figures jump.
static func head_offset(height: float, delay_seed: float, strength_seed: float, material: ShaderMaterial) -> float:
	var salute_age := float(material.get_shader_parameter("salute_age"))
	if salute_age < 0.0: return height
	var variation := float(material.get_shader_parameter("salute_variation"))
	var progress := salute_age-fposmod(delay_seed+variation,1.0)*0.24
	var strength := fposmod(strength_seed+variation,1.0)
	var hop := sin(PI*clampf((progress-0.35)/0.50,0.0,1.0))
	var crouch := smoothstep(0.13,0.32,progress)*(1.0-smoothstep(0.32,0.41,progress))
	var bow := smoothstep(0.81,0.99,progress)*(1.0-smoothstep(0.99,1.28,progress))
	var nod := bow*lerpf(0.51,0.77,strength)-hop*0.12
	return height*(1.0-crouch*0.34-bow*0.17)*cos(nod)+hop*lerpf(1.90,2.55,strength)


# The pixel scenes draw around the feet so landings meet the same ground point.
func pose(screen_position: Vector2, focus: Vector2, index: int, height: float) -> Transform2D:
	if age < 0.0: return Transform2D.IDENTITY
	var delay := fposmod(index*0.618034 + variation, 1.0)*0.24
	var progress := age-delay
	var strength := fposmod(index*0.438447 + variation, 1.0)
	var toward := screen_position.direction_to(focus).rotated((strength-0.5)*0.23)
	var turn := smoothstep(0.0,0.24,progress)*(1.0-smoothstep(1.05,1.43,progress))
	var hop := sin(PI*clampf((progress-0.35)/0.50,0.0,1.0))
	var bow := smoothstep(0.81,0.99,progress)*(1.0-smoothstep(0.99,1.28,progress))
	var tilt := toward.x*(turn*0.19 + bow*0.34)
	var lift := height*lerpf(0.79,1.17,strength)*hop
	var displacement := toward*(lift*0.30) - Vector2(0,lift)
	return Transform2D(tilt,screen_position+displacement-screen_position.rotated(tilt))
