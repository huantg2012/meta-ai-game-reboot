extends RefCounted
## Early inference hardware, dimensioned for the common 1.64-unit rack pitch.
## Each assembly is one mesh. Coordinates are in 0.05-unit voxels.
const Part = preload("res://preview/objects/voxel_part.gd")
const FRAME := Color("#5f746f")
const DARK := Color("#303f43")
const CREAM := Color("#b2b19a")
const WARM := Color("#9e7854")
const COPPER := Color("#bd824e")
const PCB := Color("#527562")
const PCB_LIGHT := Color("#729282")
const STEEL := Color("#819d99")
const FAN := Color("#3e5051")
const LAMP := Color("#dfbd7e")
const CONTACT := Color("#689b8caa")


static func build(generation: int) -> ArrayMesh:
	var v := Part.new()
	if generation == 1:
		_old_computer(v)
	else:
		_card_bay(v)
	return v.mesh()


# Octagonal face of a fan. It is a continuous ring in front of recessed
# blades, so its silhouette reads even when the complete machine is small.
static func _fan(v: Part, cx: int, cy: int, z: int, radius: int, body: Color, accent: Color) -> void:
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var d := maxi(absi(x),absi(y)) + mini(absi(x),absi(y))/2
			if d > radius: continue
			var color := FAN
			if d >= radius-1:
				color = body
			elif absi(x) <= 1 and absi(y) <= 1:
				color = accent
			elif (x >= 1 and y >= -1 and y <= 1) or (x <= 1 and x >= -1 and y >= 1):
				color = STEEL.darkened(0.15)
			elif (x <= -1 and y <= 1 and y >= -1) or (x <= 1 and x >= -1 and y <= -1):
				color = STEEL.darkened(0.15)
			v.fill(cx+x,cy+y,z,1,1,2,color)


static func _old_computer(v: Part) -> void:
	# Shallow open test chassis with the original equipment foot. Two slim
	# back posts land on the next chassis and don't obscure the mechanism.
	v.fill(-18,0,-15,36,3,30,DARK)
	v.fill(-18,3,-15,36,2,30,WARM)
	v.fill(-14,5,-11,25,1,21,PCB.darkened(0.15))
	# The heat sink and transformer grow into stepped cast supports. Their
	# broad feet merge with the board and their two seats meet the next bay.
	for x in [-16, 11]:
		v.fill(x,5,-14,5,11,8,DARK)
		v.fill(x,16,-14,5,8,6,DARK)
		v.fill(x,24,-14,5,7,4,DARK)
		v.fill(x,31,-14,5,2,4,FRAME)
	# One old square fan mounted on a processor heat sink. The short copper
	# block behind it fixes it to the board and leaves the two sides open.
	v.fill(-14,6,-8,16,3,14,COPPER)
	v.fill(-13,9,-8,14,9,8,FRAME)
	for x in [-12,-9,-6,-3,0]:
		v.fill(x,9,-8,1,9,8,STEEL)
	# The reverse side of the fan uses the heat sink's own exposed face.
	v.fill(-12,10,-8,12,6,1,Color(STEEL,0.58))
	_fan(v,-6,18,2,7,Color(CREAM,0.48),Color(COPPER,0.72))
	v.fill(-12,10,-2,12,1,3,FRAME)
	# Independent, aged power transformer and a small disc on the motherboard.
	v.fill(5,6,-8,8,9,8,WARM)
	v.fill(6,8,-8,6,5,8,DARK)
	v.fill(5,15,-8,8,2,8,COPPER)
	v.fill(7,6,4,4,3,4,CREAM)
	v.fill(8,9,5,2,2,2,COPPER)
	# A feed window and two exposed contacts lead back to the processor.
	for z in [-15,14]:
		v.fill(-7,2,z,19,2,1,CONTACT)
	v.fill(-4,5,-3,2,1,16,CONTACT)
	v.fill(-14,2,14,3,2,1,COPPER)


static func _card_bay(v: Part) -> void:
	# A shallow casting rises into two integral mounting cheeks. Unlike the
	# first improvised workstation, this machine has a repeatable connector bay.
	v.fill(-19,0,-16,38,3,32,DARK)
	v.fill(-19,3,-16,38,3,32,FRAME)
	v.fill(-15,6,-12,30,2,24,PCB)
	v.fill(-19,3,-16,4,30,4,FRAME)
	v.fill(15,3,-16,4,30,4,FRAME)
	v.fill(-19,30,-16,4,3,4,CREAM)
	v.fill(15,30,-16,4,3,4,CREAM)
	# Three comparatively broad upright insertions form one exposed block.
	# They plug into a common socket and remain distinct from the chassis.
	v.fill(-12,8,-8,24,3,15,COPPER)
	for x in [-11,-3,5]:
		v.fill(x,11,-8,5,15,15,PCB)
		v.fill(x,14,-8,5,9,1,Color(PCB_LIGHT,0.56))
		v.fill(x,23,-8,5,3,15,Color(PCB_LIGHT,0.56))
		v.fill(x,13,6,5,10,1,DARK)
		v.fill(x+1,15,7,3,5,1,Color(COPPER,0.63))
	# A single broad air duct sits behind the cards with a round exposed
	# intake on its right edge, sharing a fixed lower bracket with the bay.
	v.fill(10,8,-11,5,18,17,FRAME)
	_fan(v,12,19,5,6,STEEL,Color(LAMP,0.70))
	v.fill(-13,26,-9,28,2,16,CREAM)
	v.erase(-9,26,-5,20,2,8)
	v.fill(-13,27,-9,4,1,16,FRAME)
	v.fill(11,27,-9,4,1,16,FRAME)
	for z in [-16,15]:
		v.fill(-7,2,z,19,2,1,CONTACT)
