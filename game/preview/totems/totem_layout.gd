extends RefCounted
## One stable, append-only socket per delivered piece of hardware. Positions
## are expressed in the workshop's coordinate system, including for 2D views.
const SolidEye = preload("res://preview/totems/solid_eye.gd")
const CathedralLayout = preload("res://preview/totems/cathedral_layout.gd")
const RackLayout = preload("res://preview/argus/rack_layout.gd")
const PITCH := SolidEye.PITCH
const FRAME := Basis(Vector3.UP,32.0*PI/180.0)
const ORIGIN := Vector3(-1.8,1.3,-5.4)
const MACHINE := AABB(Vector3(-1.09,0,-0.935),Vector3(2.18,1.64,1.87))
const EYE_EQUATOR := 5
const EYE_SUSPENSION := Vector3.UP * 8.88
const Totems = preload("res://core/totems.gd")
const EYE_CORE_PAIRS := Totems.EYE_CORE >> 1
const CATHEDRAL_CORE := Totems.CATHEDRAL_CORE
const IMPORTED := ["penguin","twin_towers"]
static var layouts: Dictionary = {}

# Keep a prefix entry only when the envelope changes. Most added equipment
# fills the interior and shares the same bounds as its predecessor.
class BoundsHistory:
	var counts := PackedInt32Array()
	var boxes: Array[AABB] = []

	func add(count: int, box: AABB) -> void:
		var merged := box if boxes.is_empty() else boxes[-1].merge(box)
		if not boxes.is_empty() and merged == boxes[-1]: return
		counts.append(count)
		boxes.append(merged)

	func bounds(count: int) -> AABB:
		return boxes[counts.bsearch(count,false)-1]

class Shape:
	var points := PackedVector3Array()
	var extent := BoundsHistory.new()
	var cells: Dictionary = {}
	var eye_extent := BoundsHistory.new()
	var eye_builder: SolidEye
	var cathedral: CathedralLayout
	var facing := FRAME
	var core := 0
	var layer := 0
	var offset_y := 0.0
	var last_stage := 0
	var scarf_folds := false
	var scarf_depths: Dictionary[Vector2i,Vector2i] = {}
	var extension: Array[Vector3i] = []
	var repeat_step := Vector3i.ZERO

	func add(cell: Vector3i) -> void:
		if cells.has(cell): return
		cells[cell] = true
		var local := Vector3(cell) * PITCH
		# Break the long vertical gaps between cylindrical racks in each course.
		if scarf_folds:
			var column := Vector2i(cell.x,cell.y)
			var span: Vector2i = scarf_depths.get(column,Vector2i(cell.z,cell.z))
			scarf_depths[column] = Vector2i(mini(span.x,cell.z),maxi(span.y,cell.z))
			local.x += (float(cell.y % 2)-0.5)*PITCH.x*0.44
		append_socket(ORIGIN + FRAME * local + Vector3.UP * offset_y)

	func extend_scarf_to(cell: Vector3i) -> void:
		# Join each fold to the occupied depth at this height and width.
		# Growing from the existing span keeps every delivery free of enclosed gaps.
		var span: Vector2i = scarf_depths.get(Vector2i(cell.x,cell.y),Vector2i(cell.z,cell.z))
		for z in range(span.y+1,cell.z+1): add(Vector3i(cell.x,cell.y,z))
		for z in range(span.x-1,cell.z-1,-1): add(Vector3i(cell.x,cell.y,z))
		add(cell)

	func append_socket(position: Vector3) -> void:
		points.append(position)
		var box := Transform3D(facing,position) * MACHINE
		extent.add(points.size(),box)

static func imported_ids() -> Array:
	return IMPORTED.filter(available)

static func imported_core_counts() -> Dictionary:
	var counts := {}
	for id: String in imported_ids(): counts[id] = core_count(id)
	return counts

static func imported_stage_limits() -> Dictionary:
	var limits := {}
	for id in IMPORTED:
		var last := _shape(id).last_stage
		if last > 0: limits[id] = last
	return limits

static func eye_focus() -> Vector3:
	return ORIGIN + EYE_SUSPENSION + Vector3.UP * (EYE_EQUATOR * PITCH.y + MACHINE.size.y * 0.5)

static func eye_local_bounds(count: int) -> AABB:
	if count <= 0: return AABB()
	return _ensure("eye",count).eye_extent.bounds(count)

static func eye_load_ranks(count: int) -> PackedInt32Array:
	var ranks := PackedInt32Array()
	if count <= 0: return ranks
	var shape := _ensure("eye",count)
	var half_extent := shape.eye_extent.bounds(count).size * 0.5
	var center := eye_focus() - Vector3.UP * MACHINE.size.y * 0.5
	var inverse := FRAME.transposed()
	var sockets: Array[Vector4] = []
	sockets.resize(count)
	for slot in count:
		var at := (inverse * (shape.points[slot] - center)).snapped(Vector3.ONE * 0.0001)
		var radius := eye_iris_radius_squared(at,half_extent)
		# From the two tips to the limbus, then from the shell into the globe.
		# Reading in reverse lights both visible faces from their optical centers.
		sockets[slot] = Vector4(0.0, -absf(at.x), -radius, slot) if radius > 1.0 \
			else Vector4(1.0, -radius, absf(at.z), slot)
	sockets.sort()
	ranks.resize(count)
	for rank in count: ranks[int(sockets[rank].w)] = rank
	return ranks

# Carry the archived gold iris contour through the depth of the two-sided eye.
static func eye_iris_radius_squared(at: Vector3, half_extent: Vector3) -> float:
	var p := at / half_extent
	return Vector2(p.x / 0.58, (p.y - 0.105 * absf(p.z)) / 0.86).length_squared()

# Compatibility stores MultiMesh custom data at half precision. Keep each
# digit exactly representable even when ranks exceed 2,048 devices.
static func pack_eye_rank(rank: int) -> Color:
	return Color(rank & 255, (rank >> 8) & 255, rank >> 16, 0)

static func available(id: String) -> bool:
	return core_count(id) > 0

static func core_count(id: String) -> int:
	if id == "cathedral": return CATHEDRAL_CORE
	return _shape(id).core if id == "eye" or id in IMPORTED else 0

static func socket(id: String, index: int) -> Transform3D:
	var shape := _ensure(id,index+1)
	return Transform3D(shape.facing,shape.points[index])

static func scarf_growth_direction() -> Vector3:
	return (FRAME * (Vector3(_shape("penguin").repeat_step) * PITCH)).normalized()

static func cathedral_cell(index: int) -> Vector3i:
	var shape := _shape("cathedral")
	shape.cathedral.ensure(index+1)
	return shape.cathedral.cells[index]

static func bounds(id: String, count: int) -> AABB:
	if count <= 0: return AABB(ORIGIN,Vector3.ZERO)
	return _ensure(id,count).extent.bounds(count)

static func _shape(id: String) -> Shape:
	if layouts.has(id): return layouts[id]
	var shape := Shape.new()
	if id == "eye":
		shape.eye_builder = SolidEye.new()
		_append_eye_pairs(shape,EYE_CORE_PAIRS)
		shape.core = EYE_CORE_PAIRS * 2
		layouts[id] = shape
		return shape
	if id == "cathedral":
		shape.cathedral = CathedralLayout.new()
		shape.facing = Basis.IDENTITY
		shape.core = CATHEDRAL_CORE
		layouts[id] = shape
		return shape
	if id not in IMPORTED: return shape
	layouts[id] = shape
	var path := "res://data/totems/%s.json" % id
	if FileAccess.file_exists(path):
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if valid_template(doc,id):
			shape.offset_y = float(doc.get("offset_y",0.0))
			shape.last_stage = int(doc.get("last_stage",0))
			shape.scarf_folds = doc.get("scarf_folds",false)
			for row in doc.sockets: shape.add(Vector3i(row[0],row[1],row[2]))
			for row in doc.extension: shape.extension.append(Vector3i(row[0],row[1],row[2]))
			shape.repeat_step = Vector3i(doc.step[0],doc.step[1],doc.step[2])
	shape.core = shape.points.size()
	return shape

static func _ensure(id: String, count: int) -> Shape:
	var shape := _shape(id)
	assert(shape.core > 0, "No construction template for "+id)
	if id == "eye":
		if shape.points.size() < count:
			_append_eye_pairs(shape,ceili(count * 0.5))
		return shape
	if id == "cathedral":
		shape.cathedral.ensure(count)
		for index in range(shape.points.size(),count):
			shape.append_socket(RackLayout.position(shape.cathedral.cells[index]))
		return shape
	while shape.points.size() < count and shape.core > 0:
		if shape.scarf_folds:
			_append_scarf_fold(shape)
		else:
			for cell in shape.extension:
				shape.add(cell + shape.repeat_step * shape.layer)
		shape.layer += 1
	return shape

static func _append_scarf_fold(shape: Shape) -> void:
	# The first folds clear the left flipper, then the loose end sweeps back.
	for rise in range(shape.layer / 2 + 1):
		var span := shape.layer - 2*rise
		for length in range(span,-1,-1):
			var outward := mini(length,2)
			var trailing := length - outward
			var offset := shape.repeat_step*outward + Vector3i(-trailing,3*rise+(trailing+1)/2,2*(span-length)-4*trailing)
			for cell in shape.extension: shape.extend_scarf_to(cell+offset)

# Both faces grow in mirrored pairs, in the same order at every installation size.
static func _append_eye_pairs(shape: Shape, pairs: int) -> void:
	for front in shape.eye_builder.extend_to(pairs):
		for z: int in [front.z,-1-front.z]:
			var grid := SolidEye.grid_position(Vector3i(front.x,front.y,z)) + Vector3.UP * EYE_EQUATOR
			var offset := grid * PITCH
			shape.append_socket(ORIGIN + FRAME * offset + EYE_SUSPENSION)
			var box := AABB(offset + EYE_SUSPENSION + MACHINE.position,MACHINE.size)
			shape.eye_extent.add(shape.points.size(),box)

static func valid_template(doc: Variant, id: String) -> bool:
	if id not in IMPORTED or not doc is Dictionary or doc.get("schema") != 1 or doc.get("id") != id: return false
	if doc.has("offset_y"):
		var rise: Variant = doc.offset_y
		if not (rise is float or rise is int) or not is_finite(rise) or absf(rise) > 200.0: return false
	if doc.has("last_stage"):
		var last: Variant = doc.last_stage
		if not (last is float or last is int) or last < 1 or last > 10 or last != floorf(last): return false
	if doc.has("scarf_folds") and (id != "penguin" or not doc.scarf_folds is bool): return false
	if not _integer_cell(doc.get("step")): return false
	var step: Array = doc.step
	if Vector3i(step[0],step[1],step[2]) == Vector3i.ZERO or step[1] < 0: return false
	for field in ["sockets","extension"]:
		if not doc.get(field) is Array or doc[field].is_empty(): return false
		var seen := {}
		for cell in doc[field]:
			if not _integer_cell(cell) or cell[1] < 0: return false
			var key := Vector3i(cell[0],cell[1],cell[2])
			if seen.has(key): return false
			seen[key] = true
	return true

static func _integer_cell(cell: Variant) -> bool:
	if not cell is Array or cell.size() != 3: return false
	for value in cell:
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value) or absf(value)>32767 or value != round(value): return false
	return true
