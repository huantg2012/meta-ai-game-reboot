extends RefCounted
## Playback stays on real frame time, including when the test economy is accelerated.
signal started(action_id: String)

const DURATION := 1.70
const SUBSCRIBER_FIELDS := ["fee", "human_fee", "agent_fee", "efficiency", "audit_load", "audit_fee"]
const Lines = preload("res://preview/crowd_salute_lines.gd")

var age := -1.0
var variation := 0.0
var is_release := false
var paused := false:
	set(value):
		paused = value
		if not paused and age < 0.0 and not _pending.is_empty():
			_start_next()
var _pending: Array[Dictionary] = []
var _lines: Array[String] = []
var _line_pool: Array = []
var _last_line := ""


static func applies_to(item: Dictionary) -> bool:
	for effect: Dictionary in item.get("effects", []):
		match effect.op:
			"recovery", "agent_ratio": return true
			"multiply":
				if effect.field in SUBSCRIBER_FIELDS: return true
	return false


func enqueue(action_id: String, release := false) -> void:
	_pending.append({"id":action_id,"release":release})
	if age < 0.0 and not paused: _start_next()


func advance(delta: float) -> void:
	if age < 0.0 or paused: return
	age += delta
	if age >= DURATION: _start_next()


func _start_next() -> void:
	if _pending.is_empty():
		age = -1.0
		is_release = false
		return
	var action: Dictionary = _pending.pop_front()
	is_release = action.release
	age = 0.0
	variation = randf()
	started.emit(action.id)


func clear() -> void:
	age = -1.0
	_pending.clear()
	is_release = false
	paused = false

func take_line(stage_index: int) -> String:
	var pool: Array = Lines.RELEASE_BY_STAGE[stage_index] if is_release else Lines.PURCHASE_BY_STAGE[stage_index]
	if not is_same(pool,_line_pool):
		_line_pool = pool
		_lines.clear()
		_last_line = ""
	if pool.is_empty(): return ""
	if _lines.is_empty():
		_lines.assign(pool)
		_lines.shuffle()
		if _lines.back() == _last_line:
			_lines[_lines.size()-1] = _lines[0]
			_lines[0] = _last_line
	_last_line = _lines.pop_back()
	return _last_line


# Keep the lift and bow in sync with crowd_salute.gdshaderinc for projected heads.
static func _jump_and_bow(progress: float, seeds: Vector2, variation_seed: float) -> Vector2:
	var strength := fposmod(seeds.y+variation_seed,1.0)
	var double_jump := fposmod(seeds.dot(Vector2(1.37,0.73))+variation_seed*1.81,1.0)<0.43
	var second_strength := fposmod(seeds.dot(Vector2(0.73,1.91))+variation_seed*1.41,1.0)
	var lift := sin(PI*clampf((progress-0.30)/0.44,0.0,1.0))*lerpf(0.74,1.30,strength)
	if double_jump:
		lift += sin(PI*clampf((progress-0.79)/0.32,0.0,1.0))*lerpf(0.55,1.10,second_strength)
	var bow_time := progress-(1.09 if double_jump else 0.72)
	var bow := smoothstep(0.0,0.12,bow_time)*(1.0-smoothstep(0.12,0.34,bow_time))
	return Vector2(lift,bow)


# Centerline height used for floating text that starts while the GPU figures jump.
static func head_offset(height: float, delay_seed: float, strength_seed: float, material: ShaderMaterial) -> float:
	var salute_age := float(material.get_shader_parameter("salute_age"))
	if salute_age < 0.0: return height
	var variation := float(material.get_shader_parameter("salute_variation"))
	var progress := salute_age-fposmod(delay_seed+variation,1.0)*0.24
	var strength := fposmod(strength_seed+variation,1.0)
	var motion := _jump_and_bow(progress,Vector2(delay_seed,strength_seed),variation)
	var crouch := smoothstep(0.08,0.24,progress)*(1.0-smoothstep(0.24,0.35,progress))
	var nod := motion.y*lerpf(0.51,0.77,strength)-motion.x*0.12
	return height*(1.0-crouch*0.34-motion.y*0.17)*cos(nod)+motion.x*2.1


# The pixel scenes draw around the feet so landings meet the same ground point.
func pose(screen_position: Vector2, focus: Vector2, index: int, height: float) -> Transform2D:
	if age < 0.0: return Transform2D.IDENTITY
	var seeds := Vector2(fposmod(index*0.618034,1.0),fposmod(index*0.438447,1.0))
	var delay := fposmod(seeds.x+variation,1.0)*0.24
	var progress := age-delay
	var strength := fposmod(seeds.y+variation,1.0)
	var toward := screen_position.direction_to(focus).rotated((strength-0.5)*0.23)
	var turn := smoothstep(0.0,0.24,progress)*(1.0-smoothstep(1.05,1.43,progress))
	var motion := _jump_and_bow(progress,seeds,variation)
	var tilt := toward.x*(turn*0.19 + motion.y*0.34)
	var lift := height*motion.x
	var displacement := toward*(lift*0.30) - Vector2(0,lift)
	return Transform2D(tilt,screen_position+displacement-screen_position.rotated(tilt))
