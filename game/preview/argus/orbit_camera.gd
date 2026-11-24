extends RefCounted
## Shared projection for live play and review captures.
const HOME := Vector2(32,30)
const FOV := 34.0
const NEAR := 0.2
const FAR := 160.0

static func configure(camera: Camera3D) -> void:
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = FOV
	camera.near = NEAR
	camera.far = FAR

static func direction(orbit: Vector2) -> Vector3:
	var yaw := deg_to_rad(orbit.x)
	var tilt := deg_to_rad(orbit.y)
	return Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt))

static func place(camera: Camera3D, focus: Vector3, orbit: Vector2, distance: float) -> void:
	camera.position = focus + direction(orbit)*distance
	camera.look_at(focus)
