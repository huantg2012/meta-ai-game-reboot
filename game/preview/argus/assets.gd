extends RefCounted
## Reusable exposed hardware for the ARGUS verification exchange.
const Vox = preload("res://preview/argus/voxels.gd")

const BLACK := Color("#182836")
const STEEL := Color("#354d5e")
const EDGE := Color("#69868d")
const IVORY := Color("#b9c2ad")
const BRASS := Color("#bf8d55")
const GOLD := Color("#f5be66")
const LIGHT := Color("#ffe4a2")
const TURQUOISE := Color("#417b7b")
const JADE := Color("#7dcbb2")
const ICE := Color("#b1f5d3")
const VIOLET := Color("#9875ad")
const LILAC := Color("#deb4e6")
const DARK_LILAC := Color("#5e516e")

# A narrow service floor with a wider landing at the work seat. Its dark,
# stepped edges keep the freestanding equipment visible from either side.
static func service_floor() -> ArrayMesh:
	var b := Vox.new()
	var iron := Color("#34454c")
	var cover := Color("#46595d")
	b.fill(-3.125,0,0.75,7.625,0.125,1.125,iron)
	b.fill(-2.75,0,-0.125,2.0,0.125,1.25,iron)
	b.fill(-1.0,0,0.375,3.875,0.125,1.50,iron)
	b.fill(-2.75,0.125,0.625,5.125,0.125,0.625,cover)
	b.fill(4.0,0,0.875,1.375,0.125,0.875,iron)
	b.fill(4.25,0,1.625,0.75,0.125,0.625,iron)
	b.fill(-0.625,0,1.375,1.875,0.25,2.0,iron)
	b.fill(-0.50,0.25,1.50,1.625,0.125,1.75,cover)
	return b.mesh()

static func rack() -> ArrayMesh:
	var b := Vox.new()
	# Open cold plate, armoured end cheeks, and recessed slot rails.
	b.fill(-1.0,0,-0.75,2.0,0.25,1.5,STEEL)
	b.fill(-1.0,0.25,-0.875,0.25,1.25,1.625,EDGE)
	b.fill(0.75,0.25,-0.875,0.25,1.25,1.625,EDGE)
	b.fill(-0.75,0.25,-0.75,1.5,1.125,0.375,BLACK)
	b.fill(-0.875,1.25,-0.75,1.75,0.25,1.5,IVORY)
	b.fill(-0.875,0.25,0.625,1.75,0.125,0.25,BRASS)
	for y in [0.375,0.625,0.875,1.125]:
		b.fill(-0.75,y,-0.375,1.5,0.125,1.0,STEEL)
		b.fill(-0.625,y,0.625,1.25,0.125,0.125,IVORY)
		b.fill(-0.625,y,0.75,0.125,0.125,0.125,ICE)
		b.fill(-0.375,y,0.75,0.875,0.125,0.125,JADE)
	for x in [-0.625,-0.25,0.125,0.5]:
		b.fill(x,1.5,-0.5,0.125,0.125,0.875,EDGE)
		b.fill(x,0.25,-0.5,0.125,1.0,0.125,TURQUOISE)
	b.fill(0.99,0.125,-0.5,0.125,1.25,0.125,BRASS)
	b.fill(0.99,0.125,-0.5,0.125,0.125,1.0,BRASS)
	b.fill(0.99,0.375,0.5,0.125,1.0,0.125,JADE)
	b.fill(-1.0,0.5,0.75,0.25,0.5,0.125,BRASS)
	b.fill(-1.0,0.625,0.875,0.125,0.125,0.125,GOLD)
	# Rear cooling channel and recessed side fins remain legible on orbit.
	b.fill(-1.125,0.375,-0.625,0.125,0.875,1.125,BLACK)
	for y in [0.5,0.625,0.75,0.875,1.0]:
		b.fill(-1.25,y,-0.5,0.125,0.125,0.875,TURQUOISE)
		b.fill(-1.25,y,0.375,0.125,0.125,0.125,EDGE)
	b.fill(-1.25,0.38,-0.625,0.125,0.875,0.125,BRASS)
	b.fill(-0.625,0.375,-0.875,1.25,0.125,0.125,EDGE)
	b.fill(-0.625,1.0,-0.875,1.25,0.125,0.125,EDGE)
	for x in [-0.5,-0.25,0.0,0.25,0.5]:
		b.fill(x,0.5,-0.875,0.125,0.5,0.125,TURQUOISE)
	return b.mesh()

static func well() -> ArrayMesh:
	var b := Vox.new()
	# A cantilevered receiving cage leaves the intelligence layers and its single clamp exposed.
	for x in [-1.625,1.5]:
		for z in [-0.75,0.75]:
			b.fill(x,-1.25,z,0.25,1.5,0.25,DARK_LILAC)
			b.fill(x-0.125,-1.375,z-0.125,0.5,0.125,0.5,EDGE)
			b.fill(x,0.125,z,0.25,0.25,0.25,IVORY)
		b.fill(x,-1.375,-0.75,0.25,0.125,1.75,EDGE)
	b.fill(-1.625,-1.5,-0.75,3.375,0.125,1.75,STEEL)
	b.fill(-1.375,-1.375,-0.5,2.875,0.125,1.25,DARK_LILAC)
	b.fill(-1.625,0.25,-0.75,3.375,0.125,0.375,EDGE)
	b.fill(-0.625,-0.5,-0.25,1.25,0.25,0.5,EDGE)
	b.fill(-0.375,-0.25,-0.125,0.75,0.25,0.25,VIOLET)
	b.fill(-0.625,-1.25,-0.25,1.25,0.125,0.75,IVORY)
	b.fill(-0.375,-1.125,0,0.75,0.125,0.375,TURQUOISE)
	for x in [-1.25,1.125]:
		b.fill(x,-1.25,0.5,0.25,0.875,0.25,STEEL)
		b.fill(x,-0.5,0.5,0.25,0.125,0.25,LILAC)
	return b.mesh()

static func plate() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.875,0,-0.375,1.75,0.125,0.75,DARK_LILAC)
	b.fill(-0.625,0.125,-0.25,1.25,0.125,0.5,VIOLET)
	b.fill(-0.875,0,0.25,1.75,0.125,0.125,LILAC)
	for i in 5: b.fill(-0.625+i*0.25,0.125,0.25,0.125,0.125,0.125,LILAC)
	return b.mesh()

static func cashier() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.875,-0.625,-0.625,1.75,0.25,1.375,STEEL)
	b.fill(-0.75,-0.375,-0.625,1.5,0.625,1.125,TURQUOISE)
	b.fill(-0.75,0.25,-0.625,1.5,0.25,1.25,IVORY)
	b.fill(-0.625,0.5,-0.5,1.25,0.625,0.75,EDGE)
	b.fill(-0.5,0.625,0.25,1.0,0.375,0.125,BLACK)
	b.fill(-0.375,0.75,0.375,0.75,0.125,0.125,JADE)
	b.fill(-0.5,0.375,0.625,1.0,0.125,0.125,BRASS)
	b.fill(-0.375,0,0.5,0.75,0.125,0.125,LIGHT)
	for side in [-0.875,0.75]:
		b.fill(side,-0.125,0.5,0.125,0.5,0.25,BRASS)
	return b.mesh()

static func vault() -> ArrayMesh:
	var b := Vox.new()
	for x in [-0.875,0.75]:
		for z in [-0.625,0.5]:
			b.fill(x,0,z,0.125,1.0,0.125,BRASS)
	for y in [0.0,0.5,1.0]:
		b.fill(-0.875,y,-0.625,1.75,0.125,1.25,STEEL)
		b.fill(-0.875,y,0.5,1.75,0.125,0.125,EDGE)
	b.fill(-0.75,0.125,-0.625,1.5,0.875,0.125,TURQUOISE)
	return b.mesh()

static func bond() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.25,0,-0.25,0.5,0.125,0.5,BRASS)
	b.fill(-0.25,0.125,-0.25,0.5,0.125,0.5,GOLD)
	b.fill(-0.125,0.125,-0.375,0.25,0.125,0.75,LIGHT)
	return b.mesh()

# A single admission lane. The lamp and moving boom share the left pivot.
static func admission_lane() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-1.125,0,-0.375,2.25,0.125,0.75,BLACK)
	for x: float in [-1.125,0.75]:
		b.fill(x,0,-0.375,0.375,0.25,0.75,STEEL)
		b.fill(x,0.25,-0.25,0.375,0.25,0.5,EDGE)
	b.fill(-1.125,0.50,-0.25,0.375,0.375,0.5,IVORY)
	b.fill(0.75,0.50,-0.125,0.375,0.125,0.25,IVORY)
	return b.mesh()

static func admission_arm() -> ArrayMesh:
	var b := Vox.new()
	b.fill(0,0,-0.125,0.875,0.25,0.25,EDGE)
	b.fill(0.875,0.0625,-0.125,1.0,0.125,0.25,IVORY)
	b.fill(1.625,0.0625,-0.125,0.25,0.125,0.25,BRASS)
	return b.mesh()

static func citizen() -> ArrayMesh:
	var b := Vox.new()
	var cloth := Color("#e3dfc6")
	var skin := Color("#f4d3a4")
	b.fill(-0.125,0,-0.125,0.125,0.25,0.25,STEEL)
	b.fill(0,0.125,-0.25,0.125,0.25,0.25,STEEL)
	b.fill(-0.25,0.25,-0.125,0.5,0.375,0.25,cloth)
	b.fill(-0.125,0.625,-0.125,0.25,0.25,0.25,skin)
	b.fill(-0.125,0.875,-0.125,0.25,0.125,0.25,IVORY)
	b.fill(0.125,0.375,0.125,0.125,0.125,0.125,LIGHT)
	return b.mesh()

static func slip() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.1875,-0.0625,-0.125,0.375,0.125,0.25,LIGHT)
	b.fill(-0.0625,-0.0625,-0.125,0.125,0.125,0.25,GOLD)
	return b.mesh()

static func distant_guest() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.125,0,-0.125,0.25,0.25,0.25,Color("#9daea9"))
	b.fill(-0.25,0.25,-0.125,0.5,0.25,0.25,Color("#c5c8af"))
	b.fill(-0.125,0.5,-0.125,0.25,0.25,0.25,Color("#ffdfad"))
	return b.mesh()

# One low cast plinth per occupied ground cell. The flat shoulders meet
# neighbouring cells, while the recessed foot leaves a shadow line below.
static func rack_base() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.875,-0.875,-0.75,1.75,0.625,1.50,STEEL)
	b.fill(-1.0,-0.50,-0.875,2.0,0.375,1.75,STEEL)
	b.fill(-1.125,-0.25,-1.0,2.25,0.25,2.0,EDGE.darkened(0.24))
	return b.mesh()

static func archive_spindle() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.93,-0.16,-0.42,1.85,0.28,0.85,STEEL)
	b.fill(-0.78,0.12,-0.25,1.56,0.125,0.50,IVORY)
	for x in [-0.83,0.70]:
		b.fill(x,-1.85,-0.34,0.13,1.75,0.125,DARK_LILAC)
		b.fill(x,-1.82,0.34,0.15,1.75,0.125,VIOLET)
	b.fill(-0.93,-1.94,-0.42,1.85,0.17,0.85,DARK_LILAC)
	for x in [-0.77,-0.50,-0.22,0.06,0.34,0.62]:
		b.fill(x,0.12,0.19,0.125,0.125,0.25,LILAC)
	return b.mesh()
