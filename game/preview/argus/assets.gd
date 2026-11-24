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

static func frame() -> ArrayMesh:
	var b := Vox.new()
	# Raised frames carry weight underneath the towers; the front well stays open.
	for x in [-4.0,-1.5,1.0,3.5]:
		for z in [-2.0,0.25]:
			b.fill(x,-1.25,z,0.5,1.5,0.5,STEEL)
			b.fill(x-0.125,-1.25,z-0.125,0.75,0.125,0.75,EDGE)
			b.fill(x-0.125,-0.125,z-0.125,0.75,0.25,0.75,IVORY)
	for z in [-2.25,-0.25,1.125]:
		b.fill(-4.25,0,z,8.25,0.25,0.25,STEEL)
		b.fill(-4.25,0.25,z,8.25,0.125,0.125,EDGE)
	for x in [-4.25,-1.75,0.75,3.75]:
		b.fill(x,0,-2.25,0.25,0.25,4.5,STEEL)
	for lane in 8:
		var x := -4.0 + lane*1.0
		b.fill(x,0.25,-2.0,0.875,0.125,2.0,STEEL if lane%2 else EDGE)
		for z in [-1.875,-0.375]:
			b.fill(x+0.125,0.375,z,0.625,0.125,0.125,IVORY)
	# Cable trays wrap around the bay. Status traces inlay the conduit.
	for i in 3:
		b.fill(-4.0,0.375,0.875+i*0.125,7.625,0.125,0.125,BRASS if i==0 else TURQUOISE)
	b.fill(0.875,-2.25,1.125,0.25,2.5,0.25,EDGE)
	b.fill(1.125,-2.25,1.125,0.125,2.5,0.125,JADE)
	for x in [-3.75,0.25,3.25]:
		b.fill(x,0.125,1.375,1.125,0.125,0.375,STEEL)
		for i in 4: b.fill(x+i*0.25,0.25,1.5,0.125,0.125,0.125,BRASS)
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

static func scanner() -> ArrayMesh:
	var b := Vox.new()
	# Two channels deliver film and printed strips under the same lit reader.
	for x in [-1.5,1.25]:
		for z in [-0.875,0.75]:
			b.fill(x,0,z,0.25,1.25,0.25,STEEL)
			b.fill(x-0.125,0,z-0.125,0.5,0.125,0.5,EDGE)
		b.fill(x,1.125,-0.875,0.25,0.25,1.875,IVORY)
	b.fill(-1.5,1.375,-0.625,3.0,0.25,1.375,EDGE)
	b.fill(-1.25,1.625,-0.5,2.5,0.125,1.0,IVORY)
	for i in 5:
		var x := -1.0+i*0.5
		b.fill(x,1.75,-0.125,0.25,0.25,0.375,TURQUOISE)
		b.fill(x,2,0,0.25,0.125,0.125,ICE)
	b.fill(-1.625,0.25,-0.875,3.25,0.25,1.75,STEEL)
	for z in [-0.5,0.25]:
		b.fill(-1.75,0.5,z,3.5,0.125,0.375,BLACK)
		for i in 12: b.fill(-1.625+i*0.25,0.625,z,0.125,0.125,0.375,BRASS if z>0 else EDGE)
	b.fill(-0.25,0.9,0.875,0.5,0.25,0.125,BLACK)
	b.fill(-0.125,0.9,1.0,0.25,0.125,0.125,ICE)
	# Separate feeds are visible above the flatbed as two exposed reel assemblies.
	for feed in 2:
		var x := -1.04 + feed * 1.88
		var hub_tint := Color("#bc8f58") if feed == 0 else Color("#a88eb9")
		b.fill(x-0.125,1.75,-0.25,0.25,0.75,0.375,EDGE)
		_reel(b,x,2.45,-0.3,0.47,hub_tint)
		_reel(b,x,2.45,0.04,0.47,hub_tint.lightened(0.20))
		b.fill(x-0.125,2.35,-0.25,0.25,0.25,0.5,STEEL)
		b.fill(x-0.0625,2.375,0.23,0.125,0.125,0.125,ICE)
		b.fill(x-0.25,1.50,-0.37,0.5,0.25,0.125,hub_tint)
	return b.mesh()

static func _reel(b, x: float, y: float, z: float, radius: float, tint: Color) -> void:
	for row in range(-4,5):
		for col in range(-4,5):
			var r := Vector2(row,col).length() * 0.125
			if r <= radius and (r >= radius-0.19 or row == 0 or col == 0):
				b.fill(x+col*0.125,y+row*0.125,z,0.125,0.125,0.125,tint)

static func rigging() -> ArrayMesh:
	var b := Vox.new()
	# Physically brackets the lift and carries two cooled feeds down to the research well.
	for x in [-3.95,0.45]:
		b.fill(x,0.375,-2.15,0.25,3.50,0.25,STEEL)
		b.fill(x+0.125,0.375,-2.025,0.125,3.5,0.125,EDGE)
	b.fill(-4.0,3.58,-2.23,4.68,0.25,0.375,EDGE)
	b.fill(-3.875,3.83,-2.23,4.375,0.125,0.25,IVORY)
	for i in 6:
		b.fill(-3.77+i*0.25,3.71,-1.85,0.124,0.125,0.125,BRASS if i%2 else BLACK)
	b.fill(0.45,0.2,-2.0,0.125,3.4,0.125,BRASS)
	b.fill(0.45,0.125,-2.0,0.125,0.125,3.75,BRASS)
	b.fill(1.25,-0.5,1.625,0.125,1.1,0.125,TURQUOISE)
	b.fill(1.25,-0.5,1.625,0.125,0.125,0.75,JADE)
	b.fill(1.35,-0.4,1.625,0.125,1.0,0.125,VIOLET)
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

static func terminal() -> ArrayMesh:
	var b := Vox.new()
	b.fill(-0.375,-0.5,-0.25,0.75,0.125,0.625,STEEL)
	b.fill(-0.25,-0.375,-0.125,0.5,0.625,0.375,EDGE)
	b.fill(-0.375,0.25,-0.25,0.75,0.5,0.5,IVORY)
	b.fill(-0.25,0.375,0.25,0.5,0.25,0.125,BLACK)
	b.fill(-0.125,0.375,0.375,0.25,0.125,0.125,ICE)
	b.fill(-0.25,0.125,0.25,0.5,0.125,0.375,BRASS)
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

static func rack_base() -> ArrayMesh:
	var b := Vox.new()
	for x in [-0.95,0.68]:
		for z in [-0.78,0.67]:
			b.fill(x,-1.54,z,0.28,1.70,0.25,STEEL)
			b.fill(x-0.125,-1.55,z-0.125,0.5,0.125,0.5,EDGE)
	b.fill(-1.0,0,-0.9,2.0,0.25,1.85,EDGE)
	b.fill(-0.78,0.05,0.88,1.55,0.125,0.125,BRASS)
	for x in [-0.7,-0.2,0.3]:
		b.fill(x,-0.25,0.69,0.125,0.24,0.125,TURQUOISE)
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
