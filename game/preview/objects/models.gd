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
	# The contact foot stays compatible with the common bay. Everything above
	# it exposes a working mechanism with its own outline and negative space.
	v.fill(-0.75,0,-0.625,1.5,0.125,1.25,STEEL)
	match generation:
		1:
			# Salvaged bare board: transformer, processor and copper power loop.
			v.fill(-0.75,0.125,-0.5,1.5,0.125,1.0,Color("#536e58"))
			v.fill(-0.375,0.25,-0.25,0.625,0.25,0.5,INK)
			v.fill(-0.25,0.5,-0.125,0.375,0.125,0.25,BRASS)
			v.fill(0.375,0.25,-0.375,0.375,0.5,0.5,Color("#80664e"))
			v.fill(0.375,0.75,-0.375,0.375,0.125,0.5,COPPER)
			v.fill(-0.75,0.25,0.375,1.5,0.125,0.125,COPPER)
			v.fill(-0.75,0.375,0.25,0.125,0.375,0.125,BRASS)
			v.fill(-0.75,0.75,0.0,0.75,0.125,0.375,COPPER)
		2:
			# A slanted bank of exposed upright boards on a shared copper rail.
			v.fill(-0.75,0.125,-0.375,1.5,0.25,0.75,EDGE)
			for i in 3:
				var x := -0.625+i*0.5
				var y := 0.375+i*0.125
				v.fill(x,y,-0.375,0.125,0.875,0.875,Color("#557964"))
				v.fill(x+0.125,y+0.125,0.0,0.125,0.5,0.375,INK)
				v.fill(x,y+0.75,-0.375,0.25,0.125,0.875,BRASS)
				v.fill(x,y+0.25,0.5,0.125,0.375,0.125,COPPER)
			v.fill(-0.875,0.375,0.5,1.75,0.25,0.125,COPPER)
			v.fill(-0.875,0.625,0.5,0.25,0.25,0.125,IVORY)
		3:
			# Open cold plate in front of a tall fin stack; two coolant elbows
			# stay visibly separated from the inference surface.
			v.fill(-0.75,0.125,-0.375,1.5,0.25,0.75,CORE)
			for z: float in [-0.375,-0.125,0.125]:
				v.fill(-0.625,0.375,z,1.25,0.875,0.125,EDGE)
			v.fill(-0.625,0.375,0.375,1.25,0.75,0.125,TEAL)
			v.fill(-0.5,0.5,0.5,1.0,0.5,0.125,MINT)
			v.fill(-0.375,0.625,0.625,0.75,0.25,0.125,ICE)
			for x: float in [-0.875,0.75]:
				v.fill(x,0.25,-0.375,0.125,1.0,0.125,BRASS)
				v.fill(x,1.125,-0.375,0.125,0.125,0.875,BRASS)
			v.fill(-0.5,1.25,-0.375,1.0,0.125,0.75,IVORY)
		4:
			# Liquid bath: a glowing core between two broad, circular coolant
			# loops. Corners and the hollow center survive the game camera.
			v.fill(-0.5,0.125,-0.375,1.0,0.25,0.75,STEEL)
			v.fill(-0.375,0.375,-0.25,0.75,0.75,0.5,CORE)
			v.fill(-0.25,0.5,0.25,0.5,0.5,0.125,core)
			for x: float in [-0.875,0.625]:
				v.fill(x,0.375,-0.375,0.25,0.75,0.25,core)
				v.fill(x,0.375,0.25,0.25,0.75,0.25,core)
				v.fill(x,0.25,-0.25,0.25,0.25,0.5,IVORY)
				v.fill(x,1.125,-0.25,0.25,0.25,0.5,IVORY)
				v.fill(x,0.5,0.5,0.25,0.5,0.125,ICE)
			v.fill(-0.5,1.25,-0.25,1.0,0.125,0.5,core)
		5:
			# Photonic comb: three angled vertical wafers radiate from a
			# bright forward spine instead of being packed into a housing.
			v.fill(-0.375,0.125,-0.25,0.75,0.25,0.5,STEEL)
			for i in 3:
				var x := -0.75+i*0.5
				var height := 0.75 if i != 1 else 1.125
				v.fill(x,0.375,-0.375,0.25,height,0.75,core.darkened(0.25))
				v.fill(x,0.5,0.375,0.25,height-0.25,0.125,core)
				v.fill(x,0.375+height,-0.25,0.25,0.125,0.5,IVORY)
			v.fill(-0.125,0.375,0.5,0.25,0.875,0.25,ICE)
			v.fill(-0.375,1.375,0.25,0.75,0.125,0.375,core)
		6:
			# Twin processors separated by a substantial air gap, joined only
			# by the top data bridge. The floating cores face opposite sides.
			for x: float in [-0.75,0.375]:
				v.fill(x,0.125,-0.375,0.375,0.25,0.75,STEEL)
				v.fill(x,0.375,-0.25,0.375,0.875,0.5,core.darkened(0.40))
				v.fill(x,0.5,0.25,0.375,0.625,0.125,core)
				v.fill(x+0.125,0.625,0.375,0.125,0.375,0.125,ICE)
				v.fill(x,1.25,-0.375,0.375,0.125,0.75,IVORY)
			v.fill(-0.625,1.375,-0.125,1.25,0.125,0.25,core)
			v.fill(-0.25,1.5,-0.25,0.5,0.125,0.5,ICE)
		7:
			# Three arms hold an exposed suspended optical nucleus. Chunky,
			# stepped tips form a crown instead of a rectilinear machine case.
			v.fill(-0.25,0.125,-0.25,0.5,0.25,0.5,STEEL)
			v.fill(-0.375,0.5,-0.25,0.75,0.5,0.5,core.darkened(0.35))
			v.fill(-0.25,0.625,0.25,0.5,0.25,0.125,ICE)
			v.fill(-0.125,1.0,-0.125,0.25,0.125,0.25,core)
			for side: float in [-1.0,1.0]:
				var x := -0.875 if side < 0 else 0.625
				v.fill(x,0.125,-0.25,0.25,0.25,0.5,EDGE)
				v.fill(x,0.375,-0.125,0.25,0.5,0.25,core)
				v.fill(x+0.125*int(side<0),0.875,-0.25,0.125,0.25,0.5,IVORY)
				v.fill(x+0.125*int(side<0),1.125,-0.125,0.125,0.25,0.25,ICE)
			v.fill(-0.25,0.375,-0.625,0.5,0.25,0.25,EDGE)
			v.fill(-0.125,0.625,-0.625,0.25,0.5,0.25,core)
			v.fill(-0.25,1.125,-0.625,0.5,0.25,0.25,IVORY)
			v.fill(-0.125,1.375,-0.625,0.25,0.125,0.25,ICE)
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
	var v := Vox.new()
	var accent: Color = ARCHIVE_CORES[generation-1]
	# A common receiving cradle keeps the experiment's workpiece at the same
	# socket. The machine around it is a different physical mechanism each era.
	v.fill(-0.625,0,-0.375,1.25,0.125,0.875,STEEL)
	v.fill(-0.375,0.125,-0.25,0.75,0.125,0.625,INK)
	v.fill(-0.25,0.25,-0.125,0.5,0.125,0.375,accent)
	match generation:
		1:
			# Hand press with exposed piston, lever and counterweight.
			v.fill(-0.625,0.125,-0.375,0.25,0.875,0.375,COPPER)
			v.fill(-0.625,0.875,-0.375,0.75,0.25,0.375,IVORY)
			v.fill(-0.125,0.5,-0.125,0.25,0.375,0.25,BRASS)
			v.fill(-0.875,1.125,-0.25,0.75,0.125,0.125,COPPER)
			v.fill(-1.0,1.0,-0.25,0.25,0.25,0.25,BRASS)
		2:
			# Mechanical flywheel drives a horizontal scanning arm.
			v.fill(-0.625,0.125,-0.375,0.25,1.0,0.25,EDGE)
			v.fill(-0.625,1.0,-0.375,1.0,0.25,0.25,IVORY)
			v.fill(0.125,0.625,-0.25,0.25,0.375,0.25,BRASS)
			_optical_loop(v,-0.375,0.625,0.375,0.375,0.125,COPPER)
			v.fill(-0.5,0.5,0.5,0.25,0.25,0.125,INK)
		3:
			# Hinged optical scanner swings across the transparent sample.
			v.fill(-0.625,0.125,-0.375,0.25,0.875,0.25,EDGE)
			v.fill(-0.625,0.875,-0.375,0.375,0.25,0.375,IVORY)
			v.fill(-0.375,1.0,-0.25,0.625,0.125,0.25,IVORY)
			v.fill(0.0,0.875,0.0,0.375,0.125,0.25,accent)
			_optical_loop(v,0.125,0.625,0.25,0.25,0.125,accent.lightened(0.4))
		4:
			# Opposed lenses inspect the sample from both directions.
			for x: float in [-0.625,0.375]:
				v.fill(x,0.125,-0.25,0.25,0.75,0.25,EDGE)
				v.fill(x,0.75,-0.25,0.25,0.25,0.625,IVORY)
				v.fill(x,0.625,0.25,0.25,0.25,0.125,accent)
			v.fill(-0.25,0.5,-0.125,0.5,0.125,0.375,accent.lightened(0.4))
			v.fill(-0.625,1.0,-0.25,1.25,0.125,0.25,TEAL)
		5:
			# An open U-shaped spectral cradle surrounds a floating centre.
			v.fill(-0.625,0.125,-0.25,0.25,0.875,0.375,EDGE)
			v.fill(0.375,0.125,-0.25,0.25,0.875,0.375,EDGE)
			v.fill(-0.625,0.875,-0.25,1.25,0.125,0.375,accent)
			_optical_loop(v,0.0,0.625,0.25,0.375,0.125,IVORY)
			v.fill(-0.125,0.5,0.375,0.25,0.25,0.125,accent.lightened(0.45))
		6:
			# Dual projector arms suspend the workpiece, no enclosing wall.
			for x: float in [-0.625,0.375]:
				v.fill(x,0.125,-0.375,0.25,0.875,0.25,EDGE)
				v.fill(x,0.875,-0.375,0.25,0.25,0.625,IVORY)
				v.fill(x,0.625,0.25,0.25,0.25,0.25,accent)
			_optical_loop(v,0.0,0.625,0.375,0.375,0.125,accent)
			v.fill(-0.125,0.5,0.5,0.25,0.25,0.125,PALE_VIOLET)
		7:
			# Concentric suspension rings hold a freestanding luminous sample.
			_optical_loop(v,0.0,0.625,0.0,0.625,0.125,EDGE)
			_optical_loop(v,0.0,0.625,0.25,0.375,0.125,accent)
			v.fill(-0.125,0.5,0.375,0.25,0.25,0.25,PALE_VIOLET)
			v.fill(-0.5,0.125,-0.25,0.25,0.25,0.25,IVORY)
			v.fill(0.375,0.125,-0.25,0.25,0.25,0.25,IVORY)
	return v.mesh()


static func archive(generation: int, stocked := true) -> ArrayMesh:
	var v := Vox.new()
	var core: Color = ARCHIVE_CORES[generation-1]
	if not stocked:
		# Game plates descend from y=0 to y=-1.8. Keep the middle open for
		# those separately animated plates and switch the supporting mechanism.
		v.fill(-0.875,0.0,-0.375,1.75,0.125,0.75,STEEL)
		if generation <= 2:
			for x: float in [-0.875,0.75]:
				v.fill(x,-1.875,-0.375,0.125,1.875,0.125,COPPER if generation == 1 else EDGE)
			v.fill(-0.875,-1.875,-0.375,1.75,0.125,0.75,BRASS)
			if generation == 2:
				_optical_loop(v,-0.75,-0.75,0.375,0.375,0.125,core)
		elif generation <= 4:
			for x: float in [-0.875,0.75]:
				v.fill(x,-1.875,-0.375,0.125,1.875,0.125,EDGE if generation == 3 else IVORY)
				v.fill(x,-1.875,-0.375,0.125,0.125,0.75,core)
			if generation == 4:
				v.fill(-0.875,-0.125,-0.5,1.75,0.125,0.125,core)
		elif generation == 5:
			# Two emitters reach inward without enclosing the moving wafers.
			for x: float in [-0.875,0.75]:
				v.fill(x,-1.875,-0.375,0.125,1.875,0.125,EDGE)
				v.fill(x,-0.5,0.125,0.125,0.25,0.25,core)
				v.fill(x,-1.5,0.125,0.125,0.25,0.25,core)
		else:
			# Large optical arches wrap the plate stack while leaving its front
			# and the delivery path clear.
			for y: float in [-0.5,-1.5]:
				_optical_loop(v,0.0,y,-0.375,0.875 if generation == 7 else 0.75,0.125,core)
			if generation == 7:
				v.fill(-0.25,0.125,-0.25,0.5,0.125,0.5,PALE_VIOLET)
		return v.mesh()
	v.fill(-0.625,0,-0.375,1.25,0.125,0.875,STEEL)
	match generation:
		1:
			# Open slotted ledger and physical memory wafers.
			v.fill(-0.5,0.125,-0.25,0.125,0.75,0.625,COPPER)
			for y: float in [0.25,0.5,0.75]:
				v.fill(-0.375,y,-0.25,0.75,0.125,0.625,core)
				v.fill(0.25,y,0.375,0.125,0.125,0.125,BRASS)
		2:
			# A vertical rolling drum replaces the flat trays.
			_optical_loop(v,0.0,0.625,0.125,0.5,0.25,core)
			v.fill(-0.125,0.5,0.25,0.25,0.25,0.125,BRASS)
			v.fill(-0.625,0.125,-0.25,0.125,0.75,0.25,EDGE)
		3:
			# Transparent memory pages stood upright in a receiving jaw.
			for x: float in [-0.375,-0.125,0.125]:
				v.fill(x,0.25,-0.25,0.125,0.75,0.625,core)
				v.fill(x,0.875,0.25,0.125,0.125,0.125,PALE_VIOLET)
			v.fill(-0.625,0.125,-0.25,0.125,0.875,0.125,EDGE)
		4:
			# A prism stack held between two vertical sensing teeth.
			for y: float in [0.25,0.5,0.75]:
				v.fill(-0.375,y,-0.25,0.75,0.125,0.625,core)
			for x: float in [-0.625,0.5]:
				v.fill(x,0.125,-0.25,0.125,0.875,0.125,IVORY)
				v.fill(x,0.875,-0.25,0.125,0.125,0.625,core)
		5:
			# A suspended luminous memory crystal and forked field emitter.
			v.fill(-0.375,0.375,-0.25,0.75,0.5,0.625,core)
			v.fill(-0.25,0.875,-0.125,0.5,0.125,0.375,core.lightened(0.4))
			for x: float in [-0.625,0.5]:
				v.fill(x,0.125,-0.25,0.125,0.875,0.125,EDGE)
				v.fill(x,0.875,-0.25,0.125,0.125,0.625,IVORY)
		6:
			# Paired memory loops surround two independently held plates.
			for x: float in [-0.375,0.25]:
				_optical_loop(v,x,0.625,0.125,0.375,0.125,core)
				v.fill(x,0.5,0.25,0.125,0.25,0.125,PALE_VIOLET)
		7:
			# Intersecting open loops and a bright floating knowledge seed.
			_optical_loop(v,0.0,0.625,0.0,0.625,0.125,core)
			_optical_loop(v,0.0,0.625,0.25,0.375,0.125,IVORY)
			v.fill(-0.125,0.5,0.375,0.25,0.25,0.125,PALE_VIOLET)
	return v.mesh()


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
	var v := Vox.new()
	var frame: Color = TILL_FRAMES[generation-1]
	# Preserve the live cash bundle positions. Only supports and open arches
	# surround the deposits so that decreasing stock remains visible.
	v.fill(-0.875,0,-0.5,1.75,0.125,1.0,STEEL)
	match generation:
		1:
			# Uncovered shallow tray with retaining clips.
			v.fill(-0.875,0.125,-0.5,1.75,0.125,0.125,COPPER)
			for x: float in [-0.875,0.75]:
				v.fill(x,0.125,-0.5,0.125,0.375,1.0,BRASS)
		2:
			# A curved rear rack with wheel caps and an open front.
			for x: float in [-0.875,0.75]:
				v.fill(x,0.125,-0.5,0.125,0.75,0.25,COPPER)
				v.fill(x,0.75,-0.5,0.125,0.125,0.875,BRASS)
			v.fill(-0.75,0.75,-0.5,1.5,0.125,0.125,frame)
		3:
			# Paired retaining spindles carry open rolls of receipts.
			for x: float in [-0.75,0.625]:
				v.fill(x,0.125,-0.5,0.125,0.875,0.125,EDGE)
				_optical_loop(v,x,0.75,-0.375,0.25,0.125,BRASS)
			v.fill(-0.625,0.875,-0.5,1.25,0.125,0.125,IVORY)
		4:
			# Side-mounted open reader jaws, no front panel.
			for x: float in [-0.875,0.75]:
				v.fill(x,0.125,-0.5,0.125,0.875,0.25,frame)
				v.fill(x,0.875,-0.5,0.125,0.125,0.75,IVORY)
			v.fill(-0.5,0.125,-0.5,1.0,0.125,0.125,BRASS)
		5:
			# A magnetic U holds each row of floating bonds.
			for x: float in [-0.875,0.75]:
				v.fill(x,0.125,-0.5,0.125,0.75,0.25,frame)
				v.fill(x,0.75,-0.5,0.125,0.125,0.75,GOLD)
			v.fill(-0.625,0.875,-0.5,1.25,0.125,0.125,IVORY)
		6:
			# Two large side field coils cradle the open payment stream.
			for x: float in [-0.75,0.625]:
				_optical_loop(v,x,0.625,-0.375,0.375,0.125,frame)
			v.fill(-0.625,0.125,-0.5,1.25,0.125,0.125,BRASS)
		7:
			# A levitation arch reaches around a visible stack of tokens.
			_optical_loop(v,0.0,0.5,-0.375,0.625,0.125,frame)
			v.fill(-0.375,1.0,-0.375,0.75,0.125,0.25,IVORY)
			v.fill(-0.125,1.125,-0.375,0.25,0.125,0.125,GOLD)
	if stocked:
		for x: float in [-0.5,0.0]:
			v.fill(x,0.25,-0.125,0.375,0.25,0.375,GOLD)
			v.fill(x,0.5,-0.125,0.375,0.125,0.375,AMBER)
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
