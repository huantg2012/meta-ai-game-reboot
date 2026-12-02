extends SceneTree
## The L04 study uses identical equipment on both sides of the optical plane.
## Each returned cell describes the outward half of one physical pair.
const PITCH := Vector3(2.24, 1.72, 1.96)
const GLOBE_RADII := Vector3(15.6, 19.4, 14.6)
const CORNER_RADII := Vector3(34.0, 23.0, 8.2)
const BLEND_POWER := 6.5
# The lowest row is already two equipment heights above the workshop floor.
const LOWEST_ROW := -10

static func growth_rank(position: Vector3) -> float:
	var globe := (position / GLOBE_RADII).length()
	var wing := position / CORNER_RADII
	var corner := wing.length() + 0.61 * absf(wing.y) + 0.32 * wing.z
	var inner := minf(globe, corner)
	var outer := maxf(globe, corner)
	# A smooth union keeps the central globe proud of the tapered sclera.
	return inner / pow(1.0 + pow(inner / outer, BLEND_POWER), 1.0 / BLEND_POWER)

static func half_cells(pair_count: int) -> Array[Vector3i]:
	var scale := 1.0
	var ranked: Array[Vector4] = []
	while ranked.size() < pair_count:
		ranked.clear()
		# At the equal-rank seam the smooth union expands by at most 2^(1/p).
		var padded := scale * pow(2.0, 1.0 / BLEND_POWER)
		var bound := Vector3i((GLOBE_RADII.max(CORNER_RADII) * padded / PITCH).ceil())
		for x in range(-bound.x, bound.x + 1):
			for y in range(maxi(LOWEST_ROW, -bound.y), bound.y + 1):
				for z in range(bound.z + 1):
					var position := Vector3(x, y, z + 0.5) * PITCH
					var rank := growth_rank(position)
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
	if args.size() != 1:
		printerr("Usage: --script solid_eye.gd -- OUTPUT.json")
		quit(1)
		return
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if output == null:
		printerr("Cannot open output: ", args[0])
		quit(1)
		return
	var cells := []
	for cell in half_cells(1206):
		cells.append([cell.x, cell.y, cell.z])
		cells.append([cell.x, cell.y, -1 - cell.z])
	output.store_line(JSON.stringify(cells))
	output.close()
	quit()
