extends RefCounted
## Shared facility hardware. +Z is the service face of each module.

const Vox = preload("res://preview/argus/voxels.gd")
const EarlyCompute = preload("res://preview/objects/compute_early.gd")
const LateCompute = preload("res://preview/objects/compute_late.gd")
const IntelligenceGrowth = preload("res://preview/objects/intelligence_growth.gd")
const FundsGrowth = preload("res://preview/objects/funds_growth.gd")
const ResearchGrowth = preload("res://preview/objects/research_growth.gd")
const PrometheusCompute = preload("res://preview/objects/prometheus_compute.gd")
const Units = preload("res://preview/argus/crowd_units.gd")
const Crowd = preload("res://preview/argus/crowd.gd")

const INK := Color("#1b2b38")
const STEEL := Color("#354d60")
const EDGE := Color("#63818b")
const IVORY := Color("#bfcbbe")
const COPPER := Color("#b57647")
const BRASS := Color("#d4a46c")
const MINT := Color("#82d8bd")
const ICE := Color("#c4f7df")
const TEAL := Color("#448b83")
const CORE := Color("#304b5d")
const VIOLET := Color("#9e7db8")
const LILAC := Color("#dec0ee")
const GOLD := Color("#edaa51")
const AMBER := Color("#ffe29a")
const PAPER := Color("#eee0b1")

const COMPUTE := 0
const INTELLIGENCE := 1
const FUNDS := 2
const USERS := 3

const TILL_FRAMES := [
	Color("#857e64"), Color("#a36f56"), EDGE, Color("#7b989b"),
	Color("#52646e"), Color("#9ba9ae"), Color("#67798d"),
]

static func build(kind: int, generation: int, fee_grade: int, material: Material, agents := true,
		include_research_fixture := true) -> Node3D:
	var model := Node3D.new()
	match kind:
		COMPUTE:
			_part(model, "算力柜", compute(generation), material)
		INTELLIGENCE:
			if include_research_fixture:
				var fixture_position := Vector3(-1.1, -1.38, 0.48)
				var fixture_mesh := fit_socket(fixture(generation), Vector3(1.9, 1.4, 1.8))
				_part(model, "研究夹具", fixture_mesh, material, fixture_position)
			var archive_position := Vector3(1.1, 0, 0)
			_part(model, "智能晶管", archive(generation, false), null, archive_position)
			for index in 7:
				var offset := archive_offset(generation, index)
				_part(model, "晶管芯体", archive_plate(generation, index), null, archive_position + offset)
		FUNDS:
			_part(model, "资金储存", storage(generation), material)
		USERS:
			var human := _part(model, "近景订户", Units.human(generation-1,fee_grade,false), material)
			human.scale = Vector3.ONE*Crowd.NEAR_MAX_SCALE
			if agents:
				var low := _part(model, "远景订户", Units.distant_human(false), material, Vector3(-0.65,0,-0.25))
				low.scale = Vector3.ONE*0.48
				for rank in range(1,clampi(generation-3,1,3)):
					var agent := _part(model, "A%d"%rank, Units.agent(rank), material, Vector3(0.46*rank,0,-0.15))
					agent.scale = Vector3.ONE*0.51
	return model


static func _part(parent: Node3D, label: String, mesh: Mesh, material: Material, offset := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.material_override = material
	part.position = offset
	parent.add_child(part)
	return part


static func compute(generation: int) -> ArrayMesh:
	if generation <= 2:
		return EarlyCompute.build(generation)
	if generation == 4:
		return PrometheusCompute.build()
	if generation >= 5:
		return LateCompute.build(generation)
	var v := Vox.new()
	v.fill(-0.75,0,-0.625,1.5,0.125,1.25,STEEL)
	for z: float in [-0.625,0.50]:
		v.fill(-0.5,0,z,1.0,0.125,0.125,Color(MINT,0.55))
	# Open cold plate in front of a tall fin stack; two coolant elbows
	# stay visibly separated from the inference surface.
	v.fill(-0.75,0.125,-0.375,1.5,0.25,0.75,CORE)
	for z: float in [-0.375,-0.125,0.125]:
		v.fill(-0.625,0.375,z,1.25,0.875,0.125,EDGE)
	v.fill(-0.5,0.5,-0.375,1.0,0.625,0.125,Color(TEAL,0.48))
	v.fill(-0.625,0.375,0.375,1.25,0.75,0.125,Color(TEAL,0.44))
	v.fill(-0.5,0.5,0.5,1.0,0.5,0.125,Color(MINT,0.62))
	v.fill(-0.375,0.625,0.625,0.75,0.25,0.125,Color(ICE,0.77))
	for x: float in [-0.875,0.75]:
		v.fill(x,0.25,-0.375,0.125,1.0,0.125,BRASS)
		v.fill(x,1.125,-0.375,0.125,0.125,0.875,BRASS)
	v.fill(-0.5,1.25,-0.375,1.0,0.125,0.75,IVORY)

	return v.mesh()

# A stepped ring cut from voxels provides a recognisable optical assembly at
# both the game camera and orbital inspection distances. The empty centre
# leaves the active sample or currency visible.
static func _optical_loop(v: Vox, cx: float, cy: float, z: float, radius: float, width: float, color: Color) -> void:
	var cells := ceili(radius / Vox.CELL)
	for iy in range(-cells,cells+1):
		for ix in range(-cells,cells+1):
			var d := Vector2(ix,iy).length() * Vox.CELL
			if d <= radius and d >= radius-width:
				v.fill(cx+ix*Vox.CELL,cy+iy*Vox.CELL,z,Vox.CELL,Vox.CELL,0.125,color)


static func fixture(generation: int) -> ArrayMesh:
	return ResearchGrowth.fixture(generation)


static func archive(generation: int, stocked := true) -> ArrayMesh:
	return IntelligenceGrowth.archive(generation, stocked)


static func register(generation: int) -> ArrayMesh:
	var v := Vox.new()
	var accent: Color = TILL_FRAMES[generation-1]
	v.fill(-0.625,0,-0.375,1.25,0.125,0.875,STEEL)
	match generation:
		1:
			# Hand ledger and exposed stamp.
			v.fill(-0.5,0.125,-0.25,0.75,0.125,0.5,PAPER)
			v.fill(-0.375,0.25,0.25,0.5,0.125,0.125,GOLD)
			v.fill(0.25,0.125,-0.25,0.25,0.625,0.25,COPPER)
			v.fill(0.0,0.625,-0.25,0.5,0.125,0.25,IVORY)
		2:
			# Twin counting wheels above a receipt feed.
			for x: float in [-0.375,0.25]:
				_optical_loop(v,x,0.625,0.125,0.375,0.125,BRASS)
				v.fill(x,0.5,0.25,0.125,0.25,0.125,INK)
			v.fill(-0.375,0.125,0.375,0.75,0.125,0.375,PAPER)
		3:
			# Belt scanner with an exposed recording drum.
			v.fill(-0.5,0.125,-0.25,1.0,0.25,0.5,accent)
			v.fill(-0.375,0.375,-0.125,0.75,0.125,0.375,IVORY)
			_optical_loop(v,0.25,0.75,0.25,0.375,0.125,BRASS)
			v.fill(-0.5,0.25,0.375,0.75,0.125,0.25,PAPER)
		4:
			# Open conveyor passes under a two-sided verification arch.
			v.fill(-0.5,0.125,-0.125,1.0,0.125,0.625,STEEL)
			for x: float in [-0.5,0.375]:
				v.fill(x,0.25,-0.125,0.125,0.75,0.125,IVORY)
			v.fill(-0.5,0.875,-0.125,1.0,0.125,0.125,accent)
			v.fill(-0.25,0.375,0.125,0.5,0.125,0.375,GOLD)
		5:
			# Suspended payment token inside a C-shaped magnetic gate.
			_optical_loop(v,0.0,0.625,0.0,0.625,0.125,accent)
			v.fill(-0.125,0.5,0.25,0.25,0.25,0.25,AMBER)
			v.fill(-0.375,0.125,0.375,0.75,0.125,0.25,GOLD)
		6:
			# Two optical emitters balance a free-floating golden receipt.
			for x: float in [-0.625,0.375]:
				v.fill(x,0.125,-0.25,0.25,0.625,0.375,accent)
				v.fill(x,0.625,-0.25,0.25,0.25,0.625,IVORY)
			v.fill(-0.25,0.5,0.25,0.5,0.125,0.375,GOLD)
			v.fill(-0.125,0.625,0.375,0.25,0.125,0.125,AMBER)
		7:
			# An open optical settlement halo instead of a mechanical till.
			_optical_loop(v,0.0,0.625,0.0,0.625,0.125,accent)
			_optical_loop(v,0.0,0.625,0.25,0.375,0.125,BRASS)
			v.fill(-0.125,0.5,0.375,0.25,0.25,0.125,AMBER)
	return v.mesh()


static func storage(generation: int, stocked := true) -> ArrayMesh:
	return FundsGrowth.storage(generation, stocked)


static func archive_offset(generation: int, slot: int) -> Vector3:
	return IntelligenceGrowth.slot_offset(generation, slot)


static func cash_offset(generation: int, slot: int) -> Vector3:
	return FundsGrowth.unit_offset(generation, slot)


static func archive_plate(generation: int, slot := 0) -> ArrayMesh:
	return IntelligenceGrowth.plate(generation, slot)


static func cash_unit(generation: int) -> ArrayMesh:
	return FundsGrowth.unit(generation)


static func fit_socket(source: ArrayMesh, limits: Vector3, bake_lamps := false) -> ArrayMesh:
	var bounds := source.get_aabb()
	var scale := minf(1.0,minf(limits.x/bounds.size.x,minf(limits.y/bounds.size.y,limits.z/bounds.size.z)))
	var anchor := Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index in vertices.size():
		vertices[index] = (vertices[index]-anchor)*scale
	arrays[Mesh.ARRAY_VERTEX] = vertices
	if bake_lamps: _bake_lamp_spill(arrays)
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return fitted

static func distant_compute(generation: int, detail: ArrayMesh, coarse_step: int) -> ArrayMesh:
	if generation < 4: return detail
	var source := PrometheusCompute.build(coarse_step) if generation == 4 else LateCompute.build(generation,coarse_step)
	var original := source.get_aabb()
	var target := detail.get_aabb()
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var scale := target.size/original.size
	for i in vertices.size():
		vertices[i] = target.position+(vertices[i]-original.position)*scale
	arrays[Mesh.ARRAY_VERTEX] = vertices
	_bake_lamp_spill(arrays)
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return fitted

# The sculpt is built from axis-aligned voxel faces. Each lamp triangle's
# bounding box describes its rectangular panel, including its opposite triangle.
# Bake short-range light falloff into spare UVs once per mesh and detail level.
static func _bake_lamp_spill(arrays: Array) -> void:
	const REACH := 0.34
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array
	if arrays[Mesh.ARRAY_INDEX] != null:
		indices = arrays[Mesh.ARRAY_INDEX]
	var faces := {}
	var entries := vertices.size() if indices.is_empty() else indices.size()
	for i in range(0,entries,3):
		var a := i if indices.is_empty() else indices[i]
		if colors[a].a >= 0.94: continue
		var b := i+1 if indices.is_empty() else indices[i+1]
		var c := i+2 if indices.is_empty() else indices[i+2]
		var box := AABB(vertices[a],Vector3.ZERO).expand(vertices[b]).expand(vertices[c])
		faces[box] = true
	var nearby := {}
	for panel: AABB in faces:
		var volumes := panel.grow(REACH)
		var first := Vector3i((volumes.position/REACH).floor())
		var last := Vector3i((volumes.end/REACH).floor())
		for x in range(first.x,last.x+1):
			for y in range(first.y,last.y+1):
				for z in range(first.z,last.z+1):
					var cell := Vector3i(x,y,z)
					if not nearby.has(cell): nearby[cell] = []
					nearby[cell].append(panel)
	var samples: Dictionary[Vector3,float] = {}
	var light := PackedVector2Array()
	light.resize(vertices.size())
	for i in vertices.size():
		if colors[i].a < 0.94: continue
		var point := vertices[i]
		if not samples.has(point):
			var squared := REACH * REACH
			for panel: AABB in nearby.get(Vector3i((point/REACH).floor()),[]):
				squared = minf(squared,point.distance_squared_to(point.clamp(panel.position,panel.end)))
				if squared == 0.0: break
			samples[point] = 1.0-smoothstep(0.0,REACH,sqrt(squared))
		light[i].x = samples[point]
	arrays[Mesh.ARRAY_TEX_UV2] = light
