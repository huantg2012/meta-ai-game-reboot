extends RefCounted
## Open 1/8-unit voxel assemblies for the shared facility. +Z is the service face.

const Vox = preload("res://preview/argus/voxels.gd")
const Argus = preload("res://preview/argus/assets.gd")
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
			_part(model, "收银结算", register(generation), material, Vector3(-0.875,0.625 if generation == 3 else 0.0,0.25))
			_part(model, "资金储存", storage(generation), material, Vector3(0.75,0,-0.125))
		USERS:
			var human := _part(model, "近景订户", Units.human(generation-1,fee_grade), material)
			human.scale = Vector3.ONE*Crowd.NEAR_MAX_SCALE
			if agents:
				var low := _part(model, "远景订户", Units.distant_human(), material, Vector3(-0.65,0,-0.25))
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


static func _rail(v: Vox, x: float, z: float, height: float, tint: Color) -> void:
	v.fill(x-0.125,0,z-0.125,0.5,0.125,0.5,EDGE)
	v.fill(x,0.125,z,0.25,height-0.125,0.25,tint)
	v.fill(x,0.375,z+0.25,0.125,height-0.5,0.125,INK if tint == EDGE else EDGE)


static func compute(generation: int) -> ArrayMesh:
	if generation == 3:
		return Argus.rack()
	var v := Vox.new()
	match generation:
		1, 2:
			_card_rack(v,generation)
		4:
			_liquid_rack(v)
		5, 6, 7:
			_optical_rack(v,generation)
	var core: Color = COMPUTE_CORES[generation-1]
	_recolor(v,{MINT:core, ICE:core.lightened(0.35), TEAL:core.darkened(0.50)})
	return v.mesh()


static func _card_rack(v: Vox, generation: int) -> void:
	var height := 1.25 if generation == 1 else 1.875
	var width := 2.0 if generation == 1 else 2.25
	var left := -width * 0.5
	for x: float in [left,width*0.5-0.25]:
		for z: float in [-0.625,0.5]:
			_rail(v,x,z,height,EDGE)
		v.fill(x,0.125,-0.625,0.25,0.125,1.375,STEEL)
		v.fill(x,height-0.125,-0.625,0.25,0.125,1.375,IVORY)
	v.fill(left,0.125,-0.5,width,0.125,0.25,STEEL)
	var cards := 2 if generation == 1 else 4
	for i in cards:
		var y := 0.375+i*0.375
		v.fill(left+0.25,y,-0.5,width-0.5,0.125,1.0,TEAL)
		v.fill(left+0.375,y+0.125,-0.375,0.625,0.125,0.625,INK)
		v.fill(left+0.5,y+0.25,-0.25,0.375,0.125,0.375,EDGE)
		v.fill(-0.125,y+0.125,-0.375,0.5,0.125,0.625,INK)
		for n in 4:
			v.fill(-0.125+n*0.125,y+0.125,0.25,0.0625,0.125,0.25,BRASS)
		v.fill(left+0.25,y,0.5,width-0.5,0.125,0.125,BRASS)
		v.fill(0.375,y,0.625,0.25,0.125,0.125,MINT)
		if generation == 2:
			v.fill(-0.5,y+0.125,0.5,0.625,0.125,0.125,IVORY)
			v.fill(-0.375,y+0.125,0.625,0.375,0.125,0.125,COPPER)
	for x: float in [left-0.125,width*0.5]:
		v.fill(x,0.25,-0.5,0.125,height-0.5,0.125,COPPER)
		v.fill(x,height-0.375,-0.5,0.125,0.125,1.0,BRASS)
		v.fill(x,0.375,0.375,0.125,height-0.625,0.125,BRASS)
	if generation == 1:
		v.fill(-0.625,height,-0.625,0.625,0.25,0.5,STEEL)
		v.fill(-0.5,height+0.25,-0.5,0.375,0.125,0.25,INK)
		v.fill(-0.5,height+0.25,-0.375,0.375,0.125,0.125,BRASS)
	else:
		for x: float in [-0.625,0.25]:
			v.fill(x,height,-0.5,0.5,0.125,0.875,IVORY)
			v.fill(x+0.125,height+0.125,-0.375,0.25,0.125,0.625,INK)
			v.fill(x+0.125,height+0.125,-0.125,0.25,0.125,0.125,MINT)
		v.fill(-0.875,0.25,0.75,0.375,0.25,0.125,STEEL)
		v.fill(0.5,0.25,0.75,0.375,0.25,0.125,STEEL)
		# One prominent quick-release handle sits on the service face.
		v.fill(0.625,0.5,0.75,0.125,0.875,0.125,COPPER)
		v.fill(0.625,1.375,0.75,0.375,0.125,0.125,IVORY)
		v.fill(0.875,0.625,0.75,0.125,0.75,0.125,BRASS)


static func _liquid_rack(v: Vox) -> void:
	for x: float in [-1.125,0.875]:
		for z: float in [-0.75,0.5]:
			_rail(v,x,z,1.875,EDGE)
		v.fill(x,1.75,-0.75,0.25,0.125,1.5,IVORY)
	for y: float in [0.25,1.625]:
		v.fill(-1.0,y,-0.75,2.0,0.125,0.375,IVORY)
		v.fill(-1.0,y,0.5,2.0,0.125,0.25,STEEL)
	for k in 4:
		var y := 0.5+k*0.25
		v.fill(-0.875,y,-0.5,1.75,0.125,0.875,CORE)
		for i in 7:
			v.fill(-0.75+i*0.25,y+0.125,-0.5,0.125,0.125,0.875,EDGE)
		v.fill(-0.875,y,0.375,1.75,0.125,0.125,IVORY)
		v.fill(-0.375,y,0.5,0.75,0.125,0.125,TEAL)
		v.fill(-0.25,y,0.5,0.5,0.125,0.125,MINT)
		v.fill(-0.75,y,0.5,0.125,0.125,0.125,AMBER)
	for x: float in [-1.375,1.125]:
		v.fill(x,0.375,-0.375,0.25,1.25,0.25,TEAL)
		v.fill(x,0.375,0.25,0.25,1.25,0.25,TEAL)
		for y: float in [0.375,1.5]:
			v.fill(x,y,-0.25,0.25,0.25,0.625,IVORY)
		v.fill(x+0.0625,0.625,0.5,0.125,0.875,0.125,MINT)
		v.fill(x+0.0625,0.75,-0.5,0.125,0.625,0.125,ICE)
		v.fill(x-0.0625,0.375,0.125,0.375,0.125,0.375,BRASS)
	v.fill(-0.75,1.875,-0.625,1.5,0.25,0.5,STEEL)
	v.fill(-0.625,2.125,-0.5,1.25,0.125,0.25,TEAL)
	v.fill(-0.5,2.25,-0.5,1.0,0.125,0.125,MINT)
	for k in 5:
		v.fill(-0.5+0.25*k,1.875,-0.125,0.125,0.125,0.625,EDGE)


static func _optical_rack(v: Vox, generation: int) -> void:
	var bays := generation-4
	var step := 0.875 if generation < 7 else 0.825
	var left := -bays * step * 0.5
	var height := 2.0 if generation == 5 else 2.375
	var end := -left
	for x: float in [left-0.375,end+0.125]:
		for z: float in [-0.75,0.625]:
			_rail(v,x,z,height,IVORY)
		v.fill(x,0.25,-0.75,0.25,0.125,1.625,STEEL)
		v.fill(x,height-0.25,-0.75,0.25,0.25,1.625,EDGE)
		v.fill(x-0.125,height,-0.5,0.5,0.125,1.0,IVORY)
		v.fill(x,0.625,0.875,0.125,height-1.0,0.125,TEAL)
		v.fill(x,1.0,1.0,0.125,0.5,0.125,MINT)
	var span := end-left+0.75
	for z: float in [-0.75,0.625]:
		v.fill(left-0.375,height-0.125,z,span,0.125,0.25,IVORY)
		v.fill(left-0.25,height-0.25,z,span-0.25,0.125,0.125,TEAL)
	v.fill(left-0.375,0.25,-0.75,span,0.125,0.25,STEEL)
	v.fill(left-0.375,0.25,0.625,span,0.125,0.25,STEEL)
	v.fill(left-0.25,0.375,0.75,span-0.25,0.125,0.125,BRASS)
	for bay in bays:
		var x := left+bay*step
		var rise := 0.35 if generation == 7 and bay == 1 else 0.0
		v.fill(x+0.125,height-0.125+rise,-0.375,0.50,0.25,0.75,CORE)
		v.fill(x+0.25,height+0.125+rise,-0.25,0.25,0.125,0.5,MINT)
		v.fill(x+0.25,height-0.625,-0.5,0.25,0.5,0.25,EDGE)
		for i in 3:
			var y := 0.625+i*0.375+rise
			var z := -0.5 + ((i+bay)%2)*0.125
			v.fill(x,y,z,0.75,0.125,1.125,IVORY)
			v.fill(x+0.125,y+0.125,z+0.125,0.5,0.125,0.875,CORE)
			v.fill(x+0.25,y+0.125,z+0.25,0.25,0.125,0.625,TEAL)
			v.fill(x+0.125,y,0.625,0.5,0.125,0.25,MINT if i%2 else ICE)
			v.fill(x+0.25,y,0.875,0.25,0.125,0.125,TEAL)
			if generation >= 6:
				v.fill(x+0.125,y+0.125,-0.625,0.5,0.125,0.125,BRASS)
		if generation == 7:
			for z: float in [-0.625,0.375]:
				v.fill(x+0.125,height+rise,z,0.5,0.25,0.25,EDGE)
				v.fill(x+0.25,height+rise+0.25,z,0.25,0.125,0.25,ICE)
	if generation == 5:
		# A single exposed light guide takes the place of a stack of connectors.
		v.fill(-0.625,0.625,0.75,0.25,1.0,0.25,INK)
		v.fill(-0.5,0.75,0.875,0.125,0.75,0.125,ICE)
		v.fill(-0.5,1.625,0.75,0.625,0.125,0.25,MINT)
	if generation == 6:
		for z: float in [-0.375,0.25]:
			v.fill(-0.125,0.375,z,0.25,1.875,0.125,TEAL)
			v.fill(-0.125,2.25,z,0.25,0.25,0.125,ICE)
		for x: float in [-1.125,0.875]:
			v.fill(x,1.8,-0.75,0.25,0.75,1.0,STEEL)
			v.fill(x,2.55,-0.625,0.25,0.125,0.75,ICE)
	if generation == 7:
		for i in 3:
			var y := 2.375+i*0.125
			var half_span := 1.125-i*0.25
			v.fill(-half_span,y,-0.75,2*half_span,0.125,0.25,INK)
			v.fill(-half_span,y+0.125,-0.625,2*half_span,0.125,0.125,TEAL if i<2 else ICE)
		v.fill(-0.375,2.75,-0.625,0.75,0.125,0.5,IVORY)
		v.fill(-0.125,2.875,-0.5,0.25,0.125,0.25,ICE)


static func fixture(generation: int) -> ArrayMesh:
	var v := Vox.new()
	v.fill(-0.625,0,-0.5,1.25,0.125,1.125,STEEL)
	v.fill(-0.5,0.125,-0.375,1.0,0.125,0.875,EDGE)
	v.fill(-0.375,0.25,-0.25,0.75,0.125,0.625,INK)
	v.fill(-0.25,0.375,-0.125,0.5,0.125,0.375,VIOLET)
	v.fill(-0.25,0.375,0.25,0.5,0.125,0.125,LILAC)
	v.fill(-0.375,0.125,0.625,0.75,0.125,0.125,PLUM)
	v.fill(-0.25,0.125,0.75,0.5,0.125,0.125,PALE_VIOLET)
	if generation < 3:
		v.fill(-0.625,0.125,-0.5,0.25,1.0,0.375,EDGE)
		v.fill(-0.625,1.0,-0.5,0.75,0.25,0.375,IVORY)
		v.fill(-0.125,1.0,-0.25,0.375,0.25,0.5,IVORY)
		v.fill(-0.125,0.625,-0.125,0.25,0.375,0.375,COPPER)
		v.fill(-0.25,0.5,-0.125,0.5,0.125,0.375,PLUM)
		if generation == 2:
			v.fill(0.25,0.125,-0.5,0.25,0.875,0.375,STEEL)
			v.fill(-0.625,1.25,-0.5,1.125,0.125,0.25,IVORY)
			v.fill(0,1.125,0.25,0.5,0.125,0.125,BRASS)
		else:
			v.fill(-0.75,0.75,-0.375,0.25,0.125,0.75,BRASS)
			v.fill(-0.75,0.75,0.25,0.125,0.25,0.125,COPPER)
		_recolor_archive(v,generation)
		return v.mesh()
	for x: float in [-0.625,0.375]:
		var top := 1.25 if generation < 5 else 1.625
		v.fill(x,0.125,-0.5,0.25,top,0.25,PLUM if generation >= 5 else EDGE)
		v.fill(x,top,-0.5,0.25,0.125,1.0,IVORY)
		v.fill(x,top+0.125,0.25,0.25,0.125,0.25,VIOLET)
		v.fill(x+0.0625,0.75,-0.25,0.125,top-0.5,0.125,LILAC)
	var rail_y := 1.125 if generation < 5 else 1.5
	v.fill(-0.625,rail_y,-0.25,1.25,0.125,0.25,EDGE)
	if generation <= 5:
		v.fill(-0.375,rail_y-0.125,-0.125,0.75,0.125,0.375,IVORY)
		v.fill(-0.25,rail_y-0.25,0,0.5,0.125,0.375,VIOLET)
		v.fill(-0.125,rail_y-0.375,0.125,0.25,0.125,0.125,PALE_VIOLET)
	else:
		# The reader has a real gap above and below it. The posts act as emitters.
		v.fill(-0.375,1.0,-0.125,0.75,0.125,0.625,PLUM)
		v.fill(-0.25,1.125,0,0.5,0.125,0.375,VIOLET)
		v.fill(-0.125,0.875,0.125,0.25,0.125,0.25,PALE_VIOLET)
		if generation == 7:
			v.fill(-0.125,1.25,0.125,0.25,0.125,0.25,PALE_VIOLET)
			v.fill(-0.25,0.75,0.125,0.5,0.125,0.125,LILAC)
	if generation >= 4:
		for x: float in [-0.5,0.375]:
			v.fill(x,0.5,0.25,0.125,0.125,0.5,LILAC)
			v.fill(x,0.625,0.625,0.125,0.25,0.125,IVORY)
	if generation >= 6:
		for x: float in [-0.5,0.375]:
			v.fill(x,1.0,0.625,0.125,0.625,0.125,EDGE)
			v.fill(x,1.625,0.375,0.125,0.125,0.375,LILAC)
		if generation == 7:
			v.fill(-0.25,1.75,-0.5,0.5,0.125,0.375,VIOLET)
			v.fill(-0.125,1.875,-0.375,0.25,0.125,0.125,PALE_VIOLET)
	_recolor_archive(v,generation)
	return v.mesh()


static func archive(generation: int) -> ArrayMesh:
	var v := Vox.new()
	var columns := 1 if generation <= 3 else (2 if generation <= 6 else 3)
	var stride := 0.625
	var left := -columns*stride*0.5+0.125
	var height := 1.125 if generation < 3 else 1.5
	if generation >= 5:
		height = 1.875 if generation == 5 else 2.0
	v.fill(left-0.125,0,-0.5,columns*stride+0.25,0.125,0.875,STEEL)
	for column in columns:
		var x := left+column*stride
		for z: float in [-0.5,0.25]:
			v.fill(x-0.125,0.125,z,0.125,height,0.125,EDGE if generation<=3 else PLUM)
		v.fill(x-0.125,height,-0.5,0.125,0.125,0.875,IVORY)
		v.fill(x,height,-0.375,0.5,0.125,0.25,EDGE)
		v.fill(x+0.125,height+0.125,-0.375,0.25,0.125,0.25,VIOLET)
		var sheets := 3 if generation <= 2 else 4
		for i in sheets:
			var y := 0.25+i*(0.25 if generation < 5 else 0.375)
			if generation == 7 and column == 1:
				y += 0.125
			var offset := 0.125 if generation >= 5 and (i+column)%2 == 0 else 0.0
			v.fill(x,y,-0.375+offset,0.5,0.125,0.625,PLUM if generation <= 2 else VIOLET)
			v.fill(x,y,0.25+offset,0.5,0.125,0.125,PALE_VIOLET if generation == 7 and column == 1 else LILAC)
			v.fill(x+0.125,y+0.125,-0.25+offset,0.25,0.125,0.375,EDGE if generation <= 2 else PLUM)
			v.fill(x+0.125,y+0.125,0.125+offset,0.25,0.125,0.125,BRASS if generation <= 2 else PALE_VIOLET)
		if generation >= 5:
			v.fill(x+0.375,0.25,-0.5,0.125,height-0.25,0.125,VIOLET)
			v.fill(x+0.375,0.75,0.375,0.125,0.375,0.125,PALE_VIOLET)
		if generation >= 6:
			v.fill(x+0.125,height+0.25,-0.25,0.25,0.125,0.5,LILAC)
			v.fill(x+0.125,height+0.375,0.125,0.25,0.125,0.125,PALE_VIOLET)
	v.fill(left+columns*stride,0.125,-0.5,0.125,height,0.125,IVORY)
	if generation == 7:
		v.fill(left-0.125,height-0.125,-0.625,columns*stride+0.25,0.125,0.125,VIOLET)
		v.fill(left,height-0.125,-0.75,columns*stride,0.125,0.125,LILAC)
		v.fill(left+0.375,height+0.5,-0.375,1.125,0.125,0.5,PLUM)
		v.fill(left+0.625,height+0.625,-0.25,0.625,0.125,0.375,LILAC)
		v.fill(left+0.875,height+0.75,-0.125,0.25,0.125,0.125,PALE_VIOLET)
	_recolor_archive(v,generation)
	return v.mesh()


static func register(generation: int) -> ArrayMesh:
	if generation == 3:
		return Argus.cashier()
	var v := Vox.new()
	v.fill(-0.625,0,-0.5,1.25,0.125,1.125,STEEL)
	if generation <= 2:
		v.fill(-0.625,0.125,-0.375,1.125,0.375,0.875,BRASS)
		v.fill(-0.5,0.5,-0.375,0.875,0.125,0.75,IVORY)
		v.fill(-0.5,0.625,-0.375,0.875,0.25,0.375,EDGE)
		v.fill(-0.375,0.75,0,0.625,0.125,0.125,INK)
		v.fill(-0.375,0.625,0.375,0.625,0.125,0.125,COPPER)
		v.fill(-0.25,0.625,0.5,0.375,0.125,0.375,PAPER)
		v.fill(-0.125,0.5,0.75,0.25,0.125,0.125,AMBER)
		if generation == 2:
			for x: float in [-0.5,0.25]:
				v.fill(x,0.875,-0.375,0.25,0.25,0.375,STEEL)
			v.fill(-0.25,1.0,-0.25,0.5,0.125,0.25,PAPER)
			v.fill(-0.25,1.125,-0.125,0.5,0.125,0.125,AMBER)
			v.fill(0.5,0.375,-0.125,0.125,0.375,0.25,COPPER)
		_recolor_funds(v,generation)
		return v.mesh()
	for x: float in [-0.625,0.375]:
		v.fill(x,0.125,-0.5,0.25,1.125,0.25,EDGE if generation <= 5 else IVORY)
		v.fill(x,1.0,-0.5,0.25,0.25,1.0,IVORY)
		v.fill(x,0.375,0.5,0.25,0.125,0.25,BRASS)
	v.fill(-0.5,0.375,-0.375,1.0,0.125,1.125,CORE)
	v.fill(-0.375,0.5,-0.25,0.75,0.125,0.875,COPPER)
	for i in 5:
		v.fill(-0.375,0.625,-0.25+i*0.175,0.75,0.125,0.125,BRASS)
	v.fill(-0.25,0.75,0.375,0.5,0.125,0.25,AMBER)
	v.fill(-0.375,1.125,-0.125,0.75,0.125,0.625,STEEL)
	v.fill(-0.25,1.0,0.25,0.5,0.125,0.25,GOLD)
	if generation >= 5:
		v.fill(-0.5,1.25,-0.375,1.0,0.125,0.5,TEAL)
		v.fill(-0.375,1.375,-0.25,0.75,0.125,0.25,IVORY)
		v.fill(-0.25,0.875,0,0.5,0.125,0.125,AMBER)
	if generation >= 6:
		for x: float in [-0.625,0.375]:
			v.fill(x,0.75,0.5,0.25,0.375,0.125,GOLD)
			v.fill(x+0.0625,1.25,0.5,0.125,0.25,0.125,AMBER)
		v.fill(-0.625,1.5,0.375,1.25,0.125,0.25,IVORY)
	if generation == 7:
		v.fill(-0.375,1.625,0.375,0.75,0.125,0.25,BRASS)
		v.fill(-0.125,1.75,0.375,0.25,0.125,0.25,AMBER)
	_recolor_funds(v,generation)
	return v.mesh()


static func storage(generation: int, stocked := true) -> ArrayMesh:
	var v := Vox.new()
	var height := 0.875 if generation == 1 else 1.5
	if generation >= 5:
		height = 1.875 if generation < 7 else 2.125
	for x: float in [-0.875,0.75]:
		for z: float in [-0.5,0.375]:
			_rail(v,x,z,height,COPPER if generation < 3 else EDGE)
		v.fill(x,0.125,-0.5,0.25,0.125,1.125,STEEL)
		if generation >= 5:
			v.fill(x,height-0.125,-0.5,0.25,0.125,1.125,IVORY)
	var tiers := 1 if generation == 1 else (2 if generation <= 4 else 3)
	for i in tiers:
		var y := 0.25+i*(0.625 if generation >= 6 else 0.5)
		v.fill(-0.875,y,-0.5,1.875,0.125,1.125,STEEL)
		v.fill(-0.75,y,0.625,1.625,0.125,0.125,BRASS)
		for j in (3 if stocked else 0):
			var x := -0.625+j*0.5
			if generation <= 3:
				v.fill(x,y+0.125,-0.25,0.375,0.25,0.625,GOLD)
				v.fill(x,y+0.375,-0.25,0.375,0.125,0.625,PAPER)
				v.fill(x+0.125,y+0.25,-0.25,0.125,0.25,0.75,BRASS)
			elif generation <= 5:
				v.fill(x,y+0.125,-0.375,0.375,0.125,0.875,EDGE)
				v.fill(x+0.0625,y+0.25,-0.25,0.25,0.125,0.625,GOLD)
				v.fill(x+0.125,y+0.25,0.25,0.125,0.125,0.25,AMBER)
			else:
				var rise := 0.125 if generation == 7 and j == 1 else 0.0
				v.fill(x,y+0.25+rise,-0.375,0.375,0.125,0.75,BRASS)
				v.fill(x+0.125,y+0.375+rise,-0.25,0.125,0.125,0.625,AMBER)
				v.fill(x+0.125,y+0.25+rise,0.375,0.125,0.125,0.125,GOLD)
				v.fill(x,y+0.125,-0.375,0.375,0.125,0.125,EDGE)
		if generation == 4 or generation == 5:
			v.fill(-0.75,y+0.125,0.625,1.625,0.125,0.125,BRASS)
			v.fill(-0.5,y+0.125,0.75,1.125,0.125,0.125,AMBER)
	if generation >= 5:
		v.fill(-0.875,height-0.125,-0.5,1.875,0.125,0.25,IVORY)
		v.fill(-0.75,height,-0.375,1.625,0.125,0.125,GOLD)
	if generation >= 6:
		for x: float in [-0.625,-0.125,0.375]:
			v.fill(x,height,-0.375,0.375,0.125,0.75,EDGE)
			v.fill(x+0.125,height+0.125,0.25,0.125,0.125,0.125,AMBER)
		if generation == 7:
			for x: float in [-1.0,1.0]:
				v.fill(x,0.375,-0.375,0.125,1.625,0.375,CORE)
				v.fill(x,0.625,0,0.125,1.25,0.125,GOLD)
				v.fill(x,2.0,-0.375,0.125,0.125,0.625,IVORY)
	_recolor_funds(v,generation)
	return v.mesh()


static func _recolor_archive(v: Vox, generation: int) -> void:
	var core: Color = ARCHIVE_CORES[generation-1]
	_recolor(v,{LILAC:core, VIOLET:core.darkened(0.28), PLUM:core.darkened(0.58), PALE_VIOLET:core.lightened(0.42)})


static func _recolor_funds(v: Vox, generation: int) -> void:
	var frame: Color = TILL_FRAMES[generation-1]
	_recolor(v,{EDGE:frame, IVORY:frame.lightened(0.43), COPPER:frame.lerp(BRASS,0.65)})


static func _recolor(v: Vox, colors: Dictionary) -> void:
	for cell: Vector3i in v.cells:
		var own: Color = v.cells[cell]
		if colors.has(own):
			v.cells[cell] = colors[own]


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
		1, 2:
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
