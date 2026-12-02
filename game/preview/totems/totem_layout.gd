extends RefCounted
## One stable, append-only socket per delivered piece of hardware. Positions
## are expressed in the workshop's coordinate system, including for 2D views.
const PITCH := Vector3(2.24,1.72,1.96)
const FRAME := Basis(Vector3.UP,32.0*PI/180.0)
const ORIGIN := Vector3(-1.8,1.3,-5.4)
const MACHINE := AABB(Vector3(-1.09,0,-0.935),Vector3(2.18,1.64,1.87))
const IMPORTED := ["penguin","twin_towers"]
static var layouts: Dictionary = {}

class Shape:
	var points := PackedVector3Array()
	var extent: Array[AABB] = []
	var cells: Dictionary = {}
	var core := 0
	var layer := 0
	var extension: Array[Vector3i] = []
	var repeat_step := Vector3i.ZERO

	func add(cell: Vector3i) -> void:
		if cells.has(cell): return
		cells[cell] = true
		var position := ORIGIN + FRAME * (Vector3(cell) * PITCH)
		points.append(position)
		var box := Transform3D(FRAME,position) * MACHINE
		extent.append(box if extent.is_empty() else extent[-1].merge(box))

static func imported_ids() -> Array:
	return IMPORTED.filter(available)

static func available(id: String) -> bool:
	return core_count(id) > 0

static func core_count(id: String) -> int:
	return _shape(id).core if id in IMPORTED else 0

static func socket(id: String, index: int) -> Transform3D:
	var shape := _ensure(id,index+1)
	return Transform3D(FRAME,shape.points[index])

static func bounds(id: String, count: int) -> AABB:
	if count <= 0: return AABB(ORIGIN,Vector3.ZERO)
	return _ensure(id,count).extent[count-1]

static func _shape(id: String) -> Shape:
	if layouts.has(id): return layouts[id]
	var shape := Shape.new()
	if id not in IMPORTED: return shape
	layouts[id] = shape
	var path := "res://data/totems/%s.json" % id
	if FileAccess.file_exists(path):
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if valid_template(doc,id):
			for row in doc.sockets: shape.add(Vector3i(row[0],row[1],row[2]))
			for row in doc.extension: shape.extension.append(Vector3i(row[0],row[1],row[2]))
			shape.repeat_step = Vector3i(doc.step[0],doc.step[1],doc.step[2])
	shape.core = shape.points.size()
	return shape

static func _ensure(id: String, count: int) -> Shape:
	var shape := _shape(id)
	assert(shape.core > 0, "No construction template for "+id)
	while shape.points.size() < count and shape.core > 0:
		for cell in shape.extension:
			shape.add(cell + shape.repeat_step * shape.layer)
		shape.layer += 1
	return shape

static func valid_template(doc: Variant, id: String) -> bool:
	if id not in IMPORTED or not doc is Dictionary or doc.get("schema") != 1 or doc.get("id") != id: return false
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
