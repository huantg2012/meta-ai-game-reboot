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
const JADE := Color("#7dcbb2")
const ICE := Color("#b1f5d3")
const LILAC := Color("#deb4e6")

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

static func slip() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.1875,-0.0625,-0.125,0.375,0.125,0.25,LIGHT)
	b.fill(-0.0625,-0.0625,-0.125,0.125,0.125,0.25,GOLD)
	return b.mesh()

# One low cast plinth per occupied ground cell. The flat shoulders meet
# neighbouring cells, while the recessed foot leaves a shadow line below.
static func rack_base(reinforced := false) -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.875,-0.875,-0.75,1.75,0.625,1.50,STEEL)
	b.fill(-1.0,-0.50,-0.875,2.0,0.375,1.75,STEEL)
	b.fill(-1.125,-0.25,-1.0,2.25,0.25,2.0,EDGE.darkened(0.24))
	if reinforced:
		b.fill(-1.125,-0.875,-1.0,2.25,0.25,2.0,BLACK)
		b.fill(-1.25,-0.625,-1.125,2.50,0.25,2.25,STEEL)
		for x in [-1.125,0.875]:
			b.fill(x,-0.75,-1.0,0.25,0.625,2.0,EDGE.darkened(0.31))
			b.fill(x,-0.52,1.0,0.25,0.125,0.125,ICE)
		b.fill(-0.875,-0.62,1.0,1.75,0.25,0.125,BLACK)
		for x in [-0.75,-0.25,0.25,0.75]:
			b.fill(x,-0.52,1.0,0.125,0.125,0.25,BRASS)
	return b.mesh()

static func rack_conduit() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.375,-0.75,-0.625,0.75,0.25,1.25,BLACK)
	b.fill(-0.25,-0.50,-0.625,0.50,0.125,1.25,STEEL)
	b.fill(-0.125,-0.375,-0.625,0.25,0.125,1.25,JADE)
	b.fill(-0.375,-0.38,-0.125,0.75,0.25,0.25,EDGE)
	return b.mesh()

static func rack_crown() -> ArrayMesh:
	var b := Vox.new()
	for x in [-0.93,0.68]:
		b.fill(x,0,-0.82,0.25,0.18,1.64,STEEL)
		for z in [-0.78,0.53]:
			b.fill(x,0.14,z,0.25,0.36,0.25,GOLD)
	for z in [-0.82,0.64]:
		b.fill(-0.82,0,z,1.64,0.18,0.18,JADE)
	return b.mesh()

# A breaker hangs outside the cabinet bank, with two exposed feed rails folded
# back over a narrow pedestal. Rust-coloured insulators break up the cool racks.
static func rack_breaker() -> ArrayMesh:
	var b := Vox.new()
	var rust := Color("#ac6444")
	b.fill(-0.25,-0.875,-0.75,2.75,0.25,1.50,BLACK)
	b.fill(0.38,-0.625,-0.625,1.875,0.25,1.25,STEEL)
	b.fill(1.625,-0.38,-0.375,0.50,1.0,0.75,EDGE)
	b.fill(1.5,0.50,-0.50,0.75,0.50,1.0,rust)
	for side in [-0.375,0.25]:
		b.fill(1.75,0.875,side,0.25,1.125,0.25,BRASS)
		b.fill(1.50,1.875,side,0.50,0.25,0.25,BRASS)
		b.fill(1.25,2.0,side,0.50,0.25,0.25,BRASS)
		b.fill(0.88,2.125,side,0.625,0.25,0.25,BRASS)
		b.fill(0.75,2.25,side-0.0625,0.25,0.25,0.375,GOLD)
		b.fill(1.58,1.13,side-0.0625,0.50,0.25,0.375,STEEL)
		b.fill(1.58,1.62,side-0.0625,0.50,0.25,0.375,STEEL)
	b.fill(0.0,-0.375,-0.1875,1.625,0.25,0.375,JADE)
	return b.mesh()
