extends SceneTree
## The L04 study uses identical equipment on both sides of the optical plane.
## Each returned cell describes the outward half of one physical pair.
const PITCH := Vector3(2.24, 1.72, 1.96)
const GLOBE_RADII := Vector3(15.6, 19.4, 14.6)
const CORNER_RADII := Vector3(35.0, 17.0, 6.0)
const BLEND_POWER := 6.5
# The lowest row is already two equipment heights above the workshop floor.
const LOWEST_ROW := -10

# Find the smallest scaled lid profile which contains this column. The upper
# lid arches over the globe, then rolls down into a slightly raised canthus.
static func lid_scale(column_position: Vector2) -> float:
	var x := absf(column_position.x / CORNER_RADII.x)
	var y := column_position.y / CORNER_RADII.y - 0.07 * x
	var rise := y if y > 0.0 else -y / 0.87
	var lower := x
	var upper := x + rise + 0.00001
	for step in 9:
		var scale := (lower + upper) * 0.5
		var t := x / scale
		var arch := (1.0 - t * t * t) * (1.0 - 0.62 * smoothstep(0.63, 0.93, t))
		if rise > scale * arch:
			lower = scale
		else:
			upper = scale
	return upper

static func growth_rank(position: Vector3, lid: float) -> float:
	var globe := (position / GLOBE_RADII).length()
	var depth := position.z / CORNER_RADII.z
	var corner := Vector2(lid, depth).length() + 0.22 * depth
	var inner := minf(globe, corner)
	var outer := maxf(globe, corner)
	# A smooth union keeps the central globe proud of the tapered sclera.
	return inner / pow(1.0 + pow(inner / outer, BLEND_POWER), 1.0 / BLEND_POWER)

# Keep the pupil on its optical lattice. Move alternate outer courses inward
# so neighbouring housings continue to overlap in the curved transition.
static func column_phase(column: int, row: int) -> float:
	if absi(row) % 2 == 1:
		return 0.0
	var t := smoothstep(5.5, 10.5, float(absi(column)))
	return -signi(column) * 0.5 * t

static func grid_position(cell: Vector3i) -> Vector3:
	return Vector3(cell.x + column_phase(cell.x, cell.y), cell.y, cell.z + 0.5)

static func half_cells(pair_count: int) -> Array[Vector3i]:
	var scale := 1.0
	var ranked: Array[Vector4] = []
	while ranked.size() < pair_count:
		ranked.clear()
		# At the equal-rank seam the smooth union expands by at most 2^(1/p).
		var padded := scale * pow(2.0, 1.0 / BLEND_POWER)
		var bound := Vector3i((GLOBE_RADII.max(CORNER_RADII) * padded / PITCH).ceil())
		for x in range(-bound.x - 1, bound.x + 2):
			for y in range(maxi(LOWEST_ROW, -bound.y), bound.y + 1):
				var position := grid_position(Vector3i(x, y, 0)) * PITCH
				var lid := lid_scale(Vector2(position.x, position.y))
				for z in range(bound.z + 1):
					position.z = (z + 0.5) * PITCH.z
					var rank := growth_rank(position, lid)
					if rank <= scale:
						ranked.append(Vector4(x, y, z, rank))
		scale *= 1.5
	ranked.sort_custom(func(a: Vector4, b: Vector4) -> bool:
		if a.w != b.w: return a.w < b.w
		if a.x != b.x: return a.x < b.x
		if a.y != b.y: return a.y < b.y
		return a.z < b.z)
	var cells: Array[Vector3i] = []
	for i in pair_count:
		var cell := ranked[i]
		cells.append(Vector3i(int(cell.x), int(cell.y), int(cell.z)))
	return cells

# Run this file as a Godot script to export workshop-local grid coordinates.
# Cells are ordered by equipment delivery. Z is offset by half a grid step.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var detailed := args.size() == 2 and args[1] == "--positions"
	if args.size() != 1 and not detailed:
		printerr("Usage: --script solid_eye.gd -- OUTPUT.json [--positions]")
		quit(1)
		return
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if output == null:
		printerr("Cannot open output: ", args[0])
		quit(1)
		return
	var cells := []
	for cell in half_cells(1206):
		for depth: int in [cell.z, -1 - cell.z]:
			if detailed:
				var lattice := Vector3i(cell.x, cell.y, depth)
				var local := grid_position(lattice) * PITCH
				cells.append({"grid": [cell.x, cell.y, depth], "x_phase": column_phase(cell.x, cell.y),
					"local_xyz": [local.x, local.y, local.z]})
			else:
				cells.append([cell.x, cell.y, depth])
	output.store_line(JSON.stringify(cells, "", false, true))
	output.close()
	quit()
