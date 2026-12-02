extends RefCounted
## The eye uses identical equipment on both sides of the optical plane.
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

# Each (x, y) column has monotonically increasing rank in z. Keep its next
# unused depth across deliveries so each socket is ranked and stored once.
var next_depth: Dictionary[Vector2i,int] = {}
var lid_by_column: Dictionary[Vector2i,float] = {}
var emitted_pairs := 0
var rank_limit := 0.0

func extend_to(requested_pairs: int) -> Array[Vector3i]:
	var added: Array[Vector3i] = []
	var goal := requested_pairs if emitted_pairs == 0 else maxi(requested_pairs,emitted_pairs + 128)
	while emitted_pairs < requested_pairs:
		if goal > maxi(1,emitted_pairs) * 2:
			# A large save can request an entire monument in one call. The
			# floor trims a growing fraction of the volume above 1,000 pairs.
			var exponent := lerpf(1.0 / 3.0,0.365,smoothstep(1000.0,16000.0,goal))
			rank_limit = maxf(rank_limit + 0.01,pow(goal / 1530.0,exponent))
		elif emitted_pairs == 0:
			rank_limit = 0.15
		else:
			rank_limit *= pow(float(goal + 8) / emitted_pairs, 0.37)
		var ranked: Array[Vector4] = []
		# At the equal-rank seam the smooth union expands by at most 2^(1/p).
		var padded := rank_limit * pow(2.0, 1.0 / BLEND_POWER)
		var bound := Vector3i((GLOBE_RADII.max(CORNER_RADII) * padded / PITCH).ceil())
		for x in range(-bound.x - 1, bound.x + 2):
			for y in range(maxi(LOWEST_ROW,-bound.y),bound.y + 1):
				var key := Vector2i(x,y)
				var z := int(next_depth.get(key,0))
				var at := grid_position(Vector3i(x,y,z)) * PITCH
				if not lid_by_column.has(key):
					lid_by_column[key] = lid_scale(Vector2(at.x,at.y))
				var lid := lid_by_column[key]
				while z <= bound.z:
					# Vector4's native lexicographic ordering gives the same float
					# precision and x/y/z tie-breaks as the original shape study.
					var candidate := Vector4(growth_rank(at,lid),x,y,z)
					if candidate.x > rank_limit: break
					ranked.append(candidate)
					z += 1
					at.z = (z + 0.5) * PITCH.z
				next_depth[key] = z
		ranked.sort()
		for cell in ranked: added.append(Vector3i(int(cell.y),int(cell.z),int(cell.w)))
		emitted_pairs += ranked.size()
	return added

static func half_cells(pair_count: int) -> Array[Vector3i]:
	var builder := new()
	var cells := builder.extend_to(pair_count)
	cells.resize(pair_count)
	return cells
