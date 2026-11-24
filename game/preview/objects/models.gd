extends RefCounted
## Open 1/8-unit voxel assemblies for the shared facility. +Z is the service face.

const Vox = preload("res://preview/argus/voxels.gd")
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
const PLUM := Color("#59476c")
const VIOLET := Color("#9e7db8")
const LILAC := Color("#dec0ee")
const PALE_VIOLET := Color("#f5d8ff")
const GOLD := Color("#edaa51")
const AMBER := Color("#ffe29a")
const PAPER := Color("#eee0b1")

const COMPUTE := 0
const INTELLIGENCE := 1
const FUNDS := 2
const USERS := 3

# The active surfaces define each generation from the orbit camera. Structure
# colors stay quieter so that a slot, reader or payment path keeps its role.
const COMPUTE_CORES := [
	Color("#b87949"), Color("#d68b51"), MINT, Color("#47baf2"),
	Color("#c3da66"), Color("#5cd6d1"), Color("#b091f3"),
]
const ARCHIVE_CORES := [
	Color("#bb8b6f"), Color("#839cda"), LILAC, Color("#79c7dc"),
	Color("#dc79b0"), Color("#b39bef"), Color("#cf9ffa"),
]
const TILL_FRAMES := [
	Color("#857e64"), Color("#a36f56"), EDGE, Color("#7b989b"),
	Color("#52646e"), Color("#9ba9ae"), Color("#67798d"),
]

static func build(kind: int, generation: int, fee_grade: int, material: Material, agents := true) -> Node3D:
	var model := Node3D.new()
	match kind:
		COMPUTE:
			_part(model, "算力柜", compute(generation), material)
		INTELLIGENCE:
			_part(model, "研究夹具", fixture(generation), material, Vector3(-0.875,0,0.125))
			_part(model, "智力档架", archive(generation), material, Vector3(0.75,0,-0.125))
		FUNDS:
			_part(model, "收银结算", register(generation), material, Vector3(-0.875,0,0.25))
			_part(model, "资金储存", storage(generation), material, Vector3(0.75,0,-0.125))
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
	var v := Vox.new()
	var core: Color = COMPUTE_CORES[generation-1]
	# A continuous chassis makes each repeating unit legible from the game camera.
	v.fill(-1.0,0,-0.75,2.0,0.25,1.5,STEEL)
	v.fill(-0.875,0.25,-0.625,1.75,0.125,1.25,EDGE)
	match generation:
		1:
			# Two large bare circuit cards and a single heavy power transformer.
			v.fill(-0.75,0.375,-0.375,1.5,0.25,0.75,Color("#80664e"))
			v.fill(-0.625,0.625,-0.25,1.25,0.375,0.5,INK)
			v.fill(-0.5,1.0,-0.125,1.0,0.25,0.25,COPPER)
			v.fill(-0.75,0.375,0.375,1.5,0.25,0.125,BRASS)
			v.fill(-0.625,0.875,0.375,1.25,0.25,0.125,core)
			v.fill(0.5,0.375,-0.625,0.375,0.75,0.375,BRASS)
		2:
			# A broad stepped cartridge block with a prominent eject handle.
			v.fill(-0.875,0.375,-0.5,1.75,1.125,1.0,CORE)
			for y: float in [0.5,0.875,1.25]:
				v.fill(-0.75,y,0.5,1.5,0.25,0.125,core)
				v.fill(-0.625,y+0.125,0.625,1.25,0.125,0.125,BRASS)
			v.fill(-0.625,1.5,-0.5,1.25,0.25,1.0,IVORY)
			v.fill(0.75,0.625,0.375,0.25,0.875,0.25,COPPER)
			v.fill(0.75,1.5,0.375,0.375,0.25,0.25,IVORY)
		3:
			# Broad unified heat sink with the mint inference plate exposed.
			v.fill(-0.875,0.375,-0.5,1.75,1.0,1.0,CORE)
			v.fill(-0.75,0.5,0.5,1.5,0.75,0.125,TEAL)
			v.fill(-0.625,0.625,0.625,1.25,0.5,0.125,MINT)
			v.fill(-0.5,0.75,0.75,1.0,0.25,0.125,ICE)
			v.fill(-0.875,1.375,-0.5,1.75,0.25,1.0,IVORY)
			v.fill(0.75,0.5,-0.375,0.125,0.875,0.75,BRASS)
		4:
			# One wide cold plate with paired blue coolant cylinders on its sides.
			v.fill(-0.75,0.375,-0.5,1.5,1.0,1.0,CORE)
			v.fill(-0.625,0.5,0.5,1.25,0.75,0.125,core.darkened(0.35))
			v.fill(-0.5,0.625,0.625,1.0,0.125,0.125,core.lightened(0.25))
			v.fill(-0.5,1.0,0.625,1.0,0.125,0.125,core.lightened(0.25))
			for x: float in [-1.0,0.75]:
				v.fill(x,0.375,-0.25,0.25,1.25,0.625,core)
				v.fill(x,0.5,0.375,0.25,1.0,0.125,ICE)
			v.fill(-0.625,1.375,-0.5,1.25,0.25,1.0,IVORY)
			v.fill(-0.375,1.625,-0.375,0.75,0.25,0.75,core)
		5:
			# One tall illuminated optical core held by a heavy U-shaped yoke.
			v.fill(-0.625,0.375,-0.375,1.25,1.125,0.75,CORE)
			v.fill(-0.375,0.5,0.375,0.75,0.875,0.25,core)
			v.fill(-0.125,0.625,0.625,0.25,0.625,0.125,ICE)
			for x: float in [-0.875,0.625]:
				v.fill(x,0.375,-0.5,0.25,1.5,1.0,EDGE)
			v.fill(-0.875,1.75,-0.5,1.75,0.25,1.0,IVORY)
			v.fill(-0.375,2.0,-0.375,0.75,0.25,0.75,core)
		6:
			# Twin continuous computing cassettes hang from a shared crown.
			v.fill(-0.875,1.5,-0.5,1.75,0.375,1.0,IVORY)
			v.fill(-0.625,1.875,-0.375,1.25,0.25,0.75,core)
			for x: float in [-0.75,0.125]:
				v.fill(x,0.375,-0.375,0.625,1.125,0.75,CORE)
				v.fill(x+0.125,0.5,0.375,0.375,0.875,0.25,core)
				v.fill(x+0.125,0.75,0.625,0.375,0.375,0.125,ICE)
		7:
			# Three joined optical modules terminate in one raised central crown.
			v.fill(-0.875,0.375,-0.5,1.75,1.125,1.0,CORE)
			v.fill(-0.75,0.5,0.5,1.5,0.875,0.125,core.darkened(0.45))
			for x: float in [-0.625,-0.125,0.375]:
				v.fill(x,0.625,0.625,0.25,0.625,0.125,core)
				v.fill(x,0.875,0.75,0.25,0.25,0.125,ICE)
			v.fill(-0.875,1.5,-0.5,1.75,0.25,1.0,IVORY)
			v.fill(-0.625,1.75,-0.375,1.25,0.25,0.75,core)
			v.fill(-0.375,2.0,-0.25,0.75,0.25,0.5,ICE)
	return v.mesh()


static func fixture(generation: int) -> ArrayMesh:
	var v := Vox.new()
	var accent: Color = ARCHIVE_CORES[generation-1]
	# A single substantial workpiece and solid pedestal establish the lab silhouette.
	v.fill(-0.625,0,-0.5,1.25,0.25,1.125,STEEL)
	v.fill(-0.5,0.25,-0.375,1.0,0.25,0.875,EDGE)
	v.fill(-0.375,0.5,-0.25,0.75,0.125,0.625,INK)
	v.fill(-0.25,0.625,-0.125,0.5,0.125,0.375,accent)
	if generation <= 2:
		v.fill(-0.625,0.5,-0.5,0.25,0.875,0.375,EDGE)
		v.fill(-0.625,1.25,-0.5,0.875,0.25,0.5,IVORY)
		v.fill(-0.25,0.875,-0.125,0.375,0.375,0.375,COPPER)
		if generation == 2:
			v.fill(0.375,0.5,-0.5,0.25,0.875,0.375,EDGE)
			v.fill(-0.625,1.5,-0.5,1.25,0.125,0.375,BRASS)
	else:
		v.fill(-0.625,0.5,-0.5,0.25,1.0,0.375,EDGE)
		v.fill(0.375,0.5,-0.5,0.25,1.0,0.375,EDGE)
		v.fill(-0.625,1.375,-0.5,1.25,0.25,0.375,IVORY)
		v.fill(-0.375,1.125,-0.125,0.75,0.25,0.5,accent.darkened(0.25))
		v.fill(-0.25,1.0,0.25,0.5,0.125,0.125,accent.lightened(0.4))
		if generation >= 5:
			v.fill(-0.375,1.625,-0.375,0.75,0.25,0.375,accent)
		if generation >= 6:
			v.fill(-0.5,0.75,0.375,1.0,0.125,0.125,accent.lightened(0.3))
		if generation == 7:
			v.fill(-0.25,1.875,-0.25,0.5,0.125,0.25,accent.lightened(0.4))
	return v.mesh()


static func archive(generation: int) -> ArrayMesh:
	var v := Vox.new()
	var core: Color = ARCHIVE_CORES[generation-1]
	v.fill(-0.625,0,-0.5,1.25,0.25,1.0,STEEL)
	# Broad visible memory media with shallow, separated highlights.
	v.fill(-0.5,0.25,-0.375,1.0,1.0,0.75,core.darkened(0.4))
	for y: float in [0.375,0.75,1.125]:
		v.fill(-0.375,y,0.375,0.75,0.25,0.125,core)
	if generation >= 4:
		v.fill(-0.75,0.25,-0.375,0.25,1.25,0.75,IVORY)
		v.fill(0.5,0.25,-0.375,0.25,1.25,0.75,IVORY)
	if generation >= 5:
		v.fill(-0.5,1.375,-0.375,1.0,0.25,0.75,core)
	if generation >= 6:
		v.fill(-0.375,1.625,-0.25,0.75,0.25,0.5,core.lightened(0.3))
	if generation == 7:
		v.fill(-0.625,0.5,0.5,1.25,0.25,0.125,core.lightened(0.4))
		v.fill(-0.25,1.875,-0.125,0.5,0.125,0.25,IVORY)
	return v.mesh()


static func register(generation: int) -> ArrayMesh:
	var v := Vox.new()
	var frame: Color = TILL_FRAMES[generation-1]
	v.fill(-0.625,0,-0.5,1.25,0.25,1.0,STEEL)
	v.fill(-0.5,0.25,-0.375,1.0,0.5,0.75,frame)
	v.fill(-0.375,0.75,-0.25,0.75,0.375,0.5,IVORY)
	v.fill(-0.25,0.875,0.25,0.5,0.125,0.125,INK)
	v.fill(-0.25,0.375,0.375,0.5,0.125,0.25,GOLD)
	if generation >= 4:
		v.fill(-0.375,1.125,-0.25,0.75,0.25,0.5,frame.darkened(0.3))
		v.fill(-0.25,1.375,-0.125,0.5,0.125,0.25,AMBER)
	if generation >= 6:
		v.fill(-0.5,0.625,0.375,1.0,0.125,0.125,AMBER)
	if generation == 7:
		v.fill(-0.25,1.5,-0.125,0.5,0.25,0.25,BRASS)
	return v.mesh()


static func storage(generation: int, stocked := true) -> ArrayMesh:
	var v := Vox.new()
	var frame: Color = TILL_FRAMES[generation-1]
	v.fill(-0.875,0,-0.5,1.75,0.25,1.0,STEEL)
	# A single bank instead of separated slats; the open front exposes deposits.
	v.fill(-0.75,0.25,-0.5,1.5,0.875,0.25,frame.darkened(0.4))
	for x: float in [-0.875,0.625]:
		v.fill(x,0.25,-0.5,0.25,1.0,1.0,frame)
	v.fill(-0.75,1.125,-0.5,1.5,0.25,1.0,frame.lightened(0.3))
	if generation >= 5:
		v.fill(-0.625,1.375,-0.375,1.25,0.25,0.75,frame)
		v.fill(-0.375,1.625,-0.25,0.75,0.125,0.5,BRASS)
	if stocked:
		for x: float in [-0.5,0.0]:
			v.fill(x,0.375,-0.125,0.375,0.5,0.5,GOLD)
			v.fill(x,0.875,-0.125,0.375,0.125,0.5,AMBER)
	return v.mesh()


static func archive_plate(generation: int) -> ArrayMesh:
	var v := Vox.new()
	var core: Color = ARCHIVE_CORES[generation-1]
	v.fill(-0.875,0,-0.375,1.75,0.125,0.75,core.darkened(0.53))
	v.fill(-0.75,0.125,-0.25,1.5,0.125,0.5,core.darkened(0.15))
	v.fill(-0.75,0.125,0.25,1.5,0.125,0.125,core)
	if generation >= 5:
		v.fill(-0.50,0.125,0.125,1.0,0.125,0.125,core.lightened(0.43))
	return v.mesh()


static func cash_unit(generation: int) -> ArrayMesh:
	var v := Vox.new()
	match generation:
		1, 2, 3:
			v.fill(-0.25,0,-0.25,0.50,0.125,0.50,COPPER if generation == 1 else BRASS)
			v.fill(-0.25,0.125,-0.25,0.50,0.125,0.50,PAPER)
			v.fill(-0.125,0.125,-0.25,0.125,0.125,0.50,GOLD)
		4, 5:
			v.fill(-0.25,0,-0.375,0.50,0.125,0.625,CORE)
			v.fill(-0.125,0.125,-0.25,0.25,0.125,0.625,GOLD)
			if generation == 5:
				v.fill(-0.125,0.125,0.25,0.25,0.125,0.125,AMBER)
		6, 7:
			v.fill(-0.25,0,-0.25,0.50,0.125,0.50,EDGE)
			v.fill(-0.125,0.125,-0.25,0.25,0.125,0.50,BRASS)
			v.fill(-0.125,0.125,0.125,0.25,0.125,0.125,AMBER)
			if generation == 7:
				v.fill(-0.125,0.25,0.125,0.25,0.125,0.125,GOLD)
	return v.mesh()


static func fit_socket(source: ArrayMesh, limits: Vector3) -> ArrayMesh:
	var bounds := source.get_aabb()
	var scale := minf(1.0,minf(limits.x/bounds.size.x,minf(limits.y/bounds.size.y,limits.z/bounds.size.z)))
	var anchor := Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index in vertices.size():
		vertices[index] = (vertices[index]-anchor)*scale
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return fitted
