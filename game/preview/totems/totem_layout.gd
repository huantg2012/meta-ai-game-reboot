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
	if id != "eye" and id not in IMPORTED: return false
	return _shape(id).core > 0

static func focal_point(id: String) -> Vector3:
	if id == "eye":
		return ORIGIN+FRAME*Vector3(0,5.5*PITCH.y+0.82,0.5*PITCH.z)
	return ORIGIN+Vector3.UP*(3*PITCH.y+0.82)

# The pupil stays on the vertical axis as the tall outer lids open above it.
static func eye_light_scale(count: int) -> float:
	if count <= core_count("eye"): return 1.0
	var height := bounds("eye",count).size.y-MACHINE.size.y
	return maxf(1.0,height/(11.0*PITCH.y))

static func eye_focus(count: int) -> Vector3:
	var focus := focal_point("eye")
	focus.y += (eye_light_scale(count)-1.0)*5.5*PITCH.y
	return focus

static func core_count(id: String) -> int:
	return _shape(id).core

static func socket(id: String, index: int) -> Transform3D:
	var shape := _ensure(id,index+1)
	return Transform3D(FRAME,shape.points[index])

static func bounds(id: String, count: int) -> AABB:
	if count <= 0: return AABB(ORIGIN,Vector3.ZERO)
	return _ensure(id,count).extent[count-1]

static func _shape(id: String) -> Shape:
	if layouts.has(id): return layouts[id]
	var shape := Shape.new()
	layouts[id] = shape
	match id:
		"eye": _eye_core(shape)
		"penguin","twin_towers":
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
		shape.layer += 1
		match id:
			"eye": _eye_layer(shape,shape.layer)
			_:
				for cell in shape.extension: shape.add(cell+shape.repeat_step*(shape.layer-1))
	return shape

static func _lid(x: int, width: int, height: int) -> int:
	var fraction := float(absi(x))/width
	return roundi(height*(1.0-pow(fraction,1.65)))

static func _eye_core(shape: Shape) -> void:
	# Span both eyelids and the suspended pupil early, then give the lids depth.
	for z in [0,-1]:
		for i in 17:
			var x := (i*7)%17-8
			var dy := _lid(x,8,5)
			shape.add(Vector3i(x,5+dy,z))
			shape.add(Vector3i(x,5-dy,z))
			if i < 6:
				var y := 3+(i*5)%6
				shape.add(Vector3i(0,y,-z))
		for x in range(-6,7):
			shape.add(Vector3i(x,6+_lid(x,8,5),z))
		for y in range(4,7):
			shape.add(Vector3i(-1,y,-z))
			shape.add(Vector3i(1,y,-z))

static func _eye_layer(shape: Shape, layer: int) -> void:
	# Each canthus gets a new flared, stepped tip. First order: twelve
	# contiguous sockets beyond the right corner, then its left counterpart.
	var width := roundi(11.0*pow(1.47,layer-1))
	var middle := roundi(width*0.58)
	for side: int in [1,-1]:
		for z in [0,-1]:
			for dx in range(2,-1,-1):
				var x := width-dx
				var rise := _lid(x,width,middle)
				shape.add(Vector3i(side*x,middle+rise,z))
				shape.add(Vector3i(side*x,middle-rise,z))
			shape.add(Vector3i(side*width,middle+1,z))
	# Concentric COMPLETE lids grow at successively wider radii. A flared
	# lower rim leans towards the viewer; this preserves the opening above
	# the floor even at industrial scale. Fill contiguous runs in each lid.
	var thickness := maxi(2,roundi(width/6.0))
	for segment in ceili((width+1)/4.0):
		for side: int in [1,-1]:
			for sign_y: int in [1,-1]:
				for offset in 4:
					var x := width-segment*4-offset
					if x < 0: continue
					var rise := _lid(x,width,middle)
					var depth := roundi(rise/float(middle)*layer)
					var rim := -depth if sign_y > 0 else depth*2
					for thick in thickness:
						shape.add(Vector3i(x*side,middle+sign_y*rise,rim-thick))
		# Interleave the vertical pupil with the rim. Its visible width,
		# height and depth grow in proportion to the current outer lids.
		for side: int in [1,-1]:
			for y in range(-middle*2/3,middle*2/3+1):
				var half := roundi(width*0.13*(1.0-pow(absf(y)/maxf(1.0,middle*0.7),1.5)))
				var x := segment
				if x > half: continue
				for thick in thickness:
					shape.add(Vector3i(side*x,middle+y,layer+2-thick))

static func valid_template(doc: Variant, id: String) -> bool:
	if not doc is Dictionary or doc.get("schema") != 1 or doc.get("id") != id: return false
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
