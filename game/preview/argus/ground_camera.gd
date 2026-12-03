extends RefCounted
## A walkable camera whose position and aim are retained between visits.
const FOV := 58.0
const NEAR := 0.08
const WALK_SPEED := 4.5
const DESCENT := 1.35
const ASCENT := 0.90

var active := false
var position := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var adjusted := false
var _from := Transform3D.IDENTITY
var _from_lens := Vector2.ZERO
var _age := ASCENT
var _duration := ASCENT

func switch(camera: Camera3D, enabled: bool) -> void:
	active = enabled
	_from = camera.transform
	_from_lens = Vector2(camera.fov,camera.near)
	_age = 0.0
	_duration = DESCENT if enabled else ASCENT

func place(at: Vector3, focus: Vector3) -> void:
	position = at
	var direction := (focus-at).normalized()
	yaw = atan2(-direction.x,-direction.z)
	pitch = clampf(asin(direction.y),deg_to_rad(-20.0),deg_to_rad(62.0))

func drag(delta: Vector2) -> void:
	if delta == Vector2.ZERO: return
	adjusted = true
	yaw = wrapf(yaw-deg_to_rad(delta.x*0.25),-PI,PI)
	pitch = clampf(pitch-deg_to_rad(delta.y*0.25),deg_to_rad(-45.0),deg_to_rad(80.0))

func motion(input: Vector2, dt: float) -> Vector3:
	var offset := Vector3(input.x,0.0,input.y).limit_length()
	return offset.rotated(Vector3.UP,yaw) * WALK_SPEED * minf(dt,0.1)

func move_to(at: Vector3) -> void:
	if position.is_equal_approx(at): return
	position = at
	adjusted = true

func transitioning() -> bool:
	return _age < _duration

func advance(camera: Camera3D, dt: float, overview_lens: Vector2) -> void:
	if not active and not transitioning(): return
	_age = minf(_duration,_age+dt)
	var weight := smoothstep(0.0,1.0,_age/_duration)
	var destination := Transform3D(Basis.from_euler(Vector3(pitch,yaw,0.0)),position) if active else camera.transform
	var lens := Vector2(FOV,NEAR) if active else overview_lens
	camera.transform = _from.interpolate_with(destination,weight)
	camera.fov = lerpf(_from_lens.x,lens.x,weight)
	camera.near = lerpf(_from_lens.y,lens.y,weight)
