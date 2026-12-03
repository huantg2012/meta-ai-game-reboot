extends RefCounted
## On-demand picking of seated devices, including racks drawn in a MultiMesh.

static func pick(camera: Camera3D, pixel: Vector2, count: int, mesh: Mesh, world_pose: Callable,
		allow_nearest := false) -> int:
	if count <= 0 or mesh == null: return -1
	var bounds := mesh.get_aabb()
	var triangles := mesh.generate_triangle_mesh()
	if triangles == null: return -1
	var slot := _first_surface(camera, pixel, count, bounds, triangles, world_pose)
	if slot >= 0 or not allow_nearest: return slot

	# The workshop overview may center on the floor or a gap between machines.
	var viewport := camera.get_viewport().get_visible_rect()
	var best_distance := INF
	var candidate := -1
	var candidate_pose := Transform3D.IDENTITY
	var camera_pose := camera.get_camera_transform()
	var forward := -camera_pose.basis.z
	for i in count:
		var pose: Transform3D = world_pose.call(i)
		var center := pose * bounds.get_center()
		var depth := forward.dot(center - camera_pose.origin)
		if depth < camera.near or depth > camera.far: continue
		var on_screen := camera.unproject_position(center)
		var distance := pixel.distance_squared_to(on_screen)
		if viewport.has_point(on_screen) and distance < best_distance:
			best_distance = distance
			candidate = i
			candidate_pose = pose
	if candidate < 0: return -1

	# Resolve occlusion again on a point on the chosen mesh. Using a real face
	# also works for a rack whose geometric center lies inside an open socket.
	var faces := triangles.get_faces()
	var face_center := (faces[0] + faces[1] + faces[2]) / 3.0
	var aim := camera.unproject_position(candidate_pose * face_center)
	var front := _first_surface(camera, aim, count, bounds, triangles, world_pose)
	return candidate if front < 0 else front

static func _first_surface(camera: Camera3D, pixel: Vector2, count: int, bounds: AABB,
		triangles: TriangleMesh, world_pose: Callable) -> int:
	var start := camera.project_position(pixel, camera.near)
	var end := camera.project_position(pixel, camera.far)
	var picked := -1
	for i in count:
		var pose: Transform3D = world_pose.call(i)
		var inverse := pose.affine_inverse()
		var local_start := inverse * start
		var local_end := inverse * end
		if bounds.intersects_segment(local_start, local_end) == null: continue
		var hit := triangles.intersect_segment(local_start, local_end)
		if hit.is_empty(): continue
		end = pose * Vector3(hit.position)
		picked = i
	return picked
