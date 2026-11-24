extends RefCounted
## Seven eras of stored wealth. Every slot can appear and disappear separately.
## Coordinates are 0.05 world units; +Z faces the player.
const Sculpt = preload("res://preview/objects/voxel_part.gd")
const DARK := Color("#263d48")
const SLATE := Color("#4b6470")
const IRON := Color("#779193")
const CERAMIC := Color("#c2d1c6")
const WOOD := Color("#866147")
const COPPER := Color("#b37748")
const BRASS := Color("#d2a66d")
const PAPER := Color("#e9d5ab")
const GOLD := Color("#efad55")
const LIGHT_GOLD := Color("#ffdb91")
const FIELD_AMBER := Color("#d29a52")
const FIELD_LIGHT := Color("#f5cd83")
const FIELD_DARK := Color("#91683f")


static func storage(generation: int, stocked := true) -> ArrayMesh:
	var v := Sculpt.new()
	match generation:
		1: _cash_tray(v)
		2: _banknote_crate(v)
		3: _compression_cabinet(v)
		4: _reserve_core(v)
		5: _magnetic_vault(v)
		6: _twin_vault(v)
		7: _field_vault(v)
	var housing := v.mesh()
	if not stocked:
		return housing
	# The board and live scene share both the meshes and exact slot positions.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.append_from(housing, 0, Transform3D.IDENTITY)
	var deposit := unit(generation)
	for slot in 8:
		surface.append_from(deposit, 0, Transform3D(Basis.IDENTITY, unit_offset(generation, slot)))
	return surface.commit()


static func unit_offset(_generation: int, slot: int) -> Vector3:
	return Vector3(-0.33+(slot%2)*0.65, 0.13+floori(slot/2.0)*0.2, 0.21)


static func unit(generation: int) -> ArrayMesh:
	var v := Sculpt.new()
	match generation:
		1: _loose_notes(v)
		2: _note_brick(v)
		3: _pressed_gold(v)
		4: _dense_core(v)
		5: _magnetic_ingot(v)
		6: _wealth_capsule(v)
		7: _wealth_solid(v)
	return v.mesh()


# Shared bounds x +/-0.85, z +/-0.60. Its upper face is below live slots.
static func _foot(v: Sculpt, material: Color) -> void:
	v.fill(-17,0,-12,34,2,24,DARK)
	v.fill(-17,2,-12,34,1,24,material)


static func _cash_tray(v: Sculpt) -> void:
	_foot(v,WOOD)
	# Worn sides form one low open tray: scattered bills remain visible.
	for x in [-17,14]:
		v.fill(x,3,-12,3,4,24,WOOD)
	v.fill(-14,3,-12,28,3,2,WOOD)
	v.fill(-12,3,10,24,1,2,COPPER)


static func _banknote_crate(v: Sculpt) -> void:
	_foot(v,COPPER)
	# An open-front, thick-sided document crate holds blocks of bundled cash.
	for side in [-1,1]:
		var x := -17 if side < 0 else 13
		v.fill(x,3,-12,4,11,24,WOOD)
		v.fill(x,3,-9,4,9,18,COPPER)
		v.fill(x,12,-10,4,2,20,BRASS)
	# The centre of the rear panel is open too.
	v.fill(-13,3,-12,26,2,2,BRASS)
	v.fill(-13,10,-12,26,2,2,COPPER)


static func _compression_cabinet(v: Sculpt) -> void:
	_foot(v,SLATE)
	# Heavier side plates with genuinely cut-away centres reveal the pressed
	# reserves. Two broad pressure heads occupy the very rear, not the money.
	for x in [-17,13]:
		v.fill(x,3,-12,4,19,24,SLATE)
		v.erase(x,7,-6,4,10,12)
		v.fill(x,4,-10,4,3,20,IRON)
		v.fill(x,19,-10,4,3,20,CERAMIC)
	for x in [-11,3]:
		v.fill(x,16,-12,9,4,4,IRON)
		v.fill(x+2,16,-8,5,3,2,BRASS)


static func _reserve_core(v: Sculpt) -> void:
	_foot(v,DARK)
	# Two thick split-shell clamps carry an exposed high-density reserve.
	# Stepped exterior is one solid profile, cut out in the viewing direction.
	for x in [-17,13]:
		for y in range(3,22):
			for z in range(-11,11):
				var z_max := 11 - absi(y-12)/5
				if absi(z) > z_max or (y>6 and y<18 and absi(z)<5):
					continue
				v.fill(x,y,z,4,1,1,IRON if absi(z)>7 else BRASS)
		v.fill(x,9,-3,4,6,6,FIELD_AMBER)
	# Rear buttress stops below the cores, leaving a visible air gap.
	v.fill(-13,3,-12,26,4,4,SLATE)
	v.fill(-11,5,-10,22,2,2,COPPER)


static func _magnetic_vault(v: Sculpt) -> void:
	_foot(v,DARK)
	# Wide C-shaped magnet bodies face inward around the deposit columns.
	# The pole pieces are solid, connected masses rather than thin rails.
	for x in [-17,13]:
		for y in range(3,22):
			for z in range(-11,11):
				var r := Vector2(float(z)/11.0,float(y-12)/9.5).length()
				if r > 1.02 or r < 0.49:
					continue
				v.fill(x,y,z,4,1,1,BRASS if r>0.76 else GOLD)
		v.fill(x,9,-9,4,6,4,CERAMIC)
		v.fill(x,9,5,4,6,4,CERAMIC)
	# Thick rear bridge joins the magnets without covering the deposits.
	v.fill(-13,4,-12,26,4,4,SLATE)
	v.fill(-11,7,-12,22,2,4,COPPER)


static func _twin_vault(v: Sculpt) -> void:
	_foot(v,SLATE)
	# Each column has its own cylindrical base and a split cap. Open front
	# and rear reveal successive condensed capsules as the balance grows.
	for cx in [-7,7]:
		_disc(v,cx,4,3,3,7,BRASS)
		_disc(v,cx,4,18,3,7,CERAMIC)
		# Outer sides turn into low, substantial field housings.
		var x := -17 if cx<0 else 13
		v.fill(x,5,-7,4,12,5,SLATE)
		v.fill(x,7,-5,4,8,2,FIELD_AMBER)
		v.fill(x,14,-9,4,4,9,IRON)
		v.fill(x,3,-10,4,4,16,IRON)
	# Cut the front and back of the caps to keep the top unit unobstructed.
	for cx in [-7,7]:
		v.erase(cx-5,18,0,10,3,10)
		v.erase(cx-4,18,-3,8,3,3)


static func _field_vault(v: Sculpt) -> void:
	_foot(v,DARK)
	# Three-dimensional pair of crystalline field vanes. Each is a thick,
	# chamfered volume with an open centre, shaped in the YZ plane.
	for x in [-17,13]:
		for y in range(3,22):
			for z in range(-11,11):
				var r := absf(float(z))*0.75 + absf(float(y-12))
				if r < 6.4 or r > 11.6:
					continue
				var pigment := FIELD_AMBER if r<8.8 else CERAMIC
				v.fill(x,y,z,4,1,1,pigment)
		v.fill(x,9,-2,4,6,4,FIELD_LIGHT)
	# A second diamond floats behind the reserve, readable even at low stock.
	for y in range(3,22):
		for x in range(-13,14):
			var r := absf(float(x))*0.67 + absf(float(y-12))
			if r >= 8.0 and r <= 10.5:
				v.fill(x,y,-12,1,1,2,FIELD_DARK if r<9.1 else CERAMIC)


static func _disc(v: Sculpt, cx: int, cz: int, y: int, height: int, radius: int, color: Color) -> void:
	for z in range(-radius,radius+1):
		var half := floori(sqrt(maxf(0.0,float(radius*radius-z*z))))
		v.fill(cx-half,y,cz+z,half*2+1,height,1,color)


static func _loose_notes(v: Sculpt) -> void:
	# Two slightly offset little notes per slot read as loose cash.
	v.fill(-5,0,-4,9,1,7,PAPER)
	v.fill(-4,1,-5,9,1,7,PAPER)
	v.fill(-1,1,-5,1,1,7,BRASS)


static func _note_brick(v: Sculpt) -> void:
	v.fill(-5,0,-5,10,3,10,PAPER)
	v.fill(-5,0,-5,10,1,10,COPPER)
	v.fill(-1,1,-5,2,2,10,BRASS)


static func _pressed_gold(v: Sculpt) -> void:
	# Thick compact bars: visible dark layers separate individual balances.
	v.fill(-5,0,-5,10,1,10,DARK)
	v.fill(-5,1,-5,10,2,10,GOLD)
	v.fill(-4,2,-4,8,1,8,LIGHT_GOLD)


static func _dense_core(v: Sculpt) -> void:
	# A faceted rectangular reserve block with a luminous inner surface.
	v.fill(-5,0,-4,10,1,8,BRASS)
	v.fill(-5,1,-4,10,3,8,GOLD)
	v.fill(-4,2,-3,8,2,6,LIGHT_GOLD)


static func _magnetic_ingot(v: Sculpt) -> void:
	v.fill(-3,0,-4,6,1,8,DARK)
	v.fill(-5,1,-3,10,2,6,GOLD)
	v.fill(-4,1,-4,8,2,8,GOLD)
	v.fill(-3,2,-3,6,1,6,LIGHT_GOLD)


static func _wealth_capsule(v: Sculpt) -> void:
	# One circular slice of a glowing cylinder. The dark recessed edge
	# makes each slice legible when individual slots enter or leave.
	_disc(v,0,0,0,1,4,SLATE)
	_disc(v,0,0,1,2,4,GOLD)
	_disc(v,0,0,2,1,3,LIGHT_GOLD)


static func _wealth_solid(v: Sculpt) -> void:
	# One faceted piece of a condensed wealth core, rimmed by a field.
	for z in range(-4,5):
		var half := maxi(1,5-absi(z)/2)
		v.fill(-half,0,z,half*2,1,1,FIELD_DARK)
		v.fill(-half,1,z,half*2,2,1,GOLD)
		v.fill(-maxi(1,half-1),2,z,maxi(1,half-1)*2,1,1,LIGHT_GOLD)
