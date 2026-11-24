extends RefCounted
## The suspension, row and exposed tape transport read from the workshop camera.
const Tube = preload("res://preview/objects/crystal_vessel.gd")
const IRON := Color("#57465f")
const VIOLET := Color("#965fb3")
const LAVENDER := Color("#d7b8dc")
const CHARGE := Color("#f2a4ff")
const RELAY_LENGTH := [1.33, 1.05, 1.49]


static func frame(v: Tube, generation: int) -> void:
	match generation:
		1:
			v.metal(PackedVector2Array([Vector2(0,-0.29), Vector2(0.21,-0.29),
				Vector2(0.30,-0.16), Vector2(0.30,0.02), Vector2(0,0.02)]), LAVENDER, Transform3D.IDENTITY, 8)
			# The solid heel and clear belly share one pear profile.
			v.metal(PackedVector2Array([Vector2(0,-1.72), Vector2(0.32,-1.62),
				Vector2(0.55,-1.37), Vector2(0.59,-1.16)]), VIOLET, Transform3D.IDENTITY, 10)
			v.body(PackedVector2Array([Vector2(0.59,-1.16), Vector2(0.58,-1.02),
				Vector2(0.46,-0.79), Vector2(0.28,-0.52), Vector2(0.17,-0.27)]), Transform3D.IDENTITY, 10)
		2:
			v.block(Vector3(0,-0.15,0),Vector3(2.04,0.32,0.55),VIOLET)
			for i in 3:
				var h: float = RELAY_LENGTH[i]
				var p := Transform3D(Basis.IDENTITY, Vector3((i-1)*0.70,-0.29,0))
				v.metal(PackedVector2Array([Vector2(0,-h), Vector2(0.18,-h),
					Vector2(0.255,-h+0.09), Vector2(0.255,-h+0.27)]), LAVENDER, p, 8)
				v.body(PackedVector2Array([Vector2(0.255,-h+0.27), Vector2(0.255,-0.31)]), p, 8)
				v.metal(PackedVector2Array([Vector2(0.255,-0.31), Vector2(0.29,-0.23),
					Vector2(0.29,0.01), Vector2(0,0.01)]), IRON, p, 8)
		3: _tape_transport(v)


# The deck is pitched up; both cartridge faces are visible from the factory
# camera. The narrow rear bridge leaves the reels exposed from below as well.
static func _deck() -> Transform3D:
	var basis := Basis(Vector3.UP,0.40) * Basis(Vector3.RIGHT,-0.45)
	return Transform3D(basis,Vector3(0,-1.04,0.16))


static func _reel_center(i: int) -> Vector3:
	return Vector3(-0.53,0.25,0) if i == 0 else Vector3(0.59,-0.03,0)


static func _tape_transport(v: Tube) -> void:
	var p := _deck()
	var axle := p.basis * Basis(Vector3.RIGHT,PI*0.5)
	var bridge := p * Vector3(-0.12,0.12,-0.19)
	v.bar(Vector3(bridge.x,0,bridge.z),bridge,0.14,IRON,6)
	v.bar(p*(_reel_center(0)+Vector3.FORWARD*0.19),p*(_reel_center(1)+Vector3.FORWARD*0.19),0.16,IRON)
	for i in 2:
		var center := _reel_center(i)
		var radius := 0.53 if i == 0 else 0.41
		var reel := Transform3D(axle,p*center)
		# Solid wound tape sits between the flanges; the front flange has
		# three open spokes and one continuous lip, like an open tape reel.
		v.metal(PackedVector2Array([Vector2(0,-0.20),Vector2(radius,-0.20),
			Vector2(radius,-0.11),Vector2(radius*0.73,-0.09),Vector2(radius*0.73,0.08),
			Vector2(0,0.08)]),VIOLET,reel,10)
		v.metal(PackedVector2Array([Vector2(radius*0.81,0.12),Vector2(radius,0.12),
			Vector2(radius,0.20),Vector2(radius*0.81,0.20),Vector2(radius*0.81,0.12)]),LAVENDER,reel,10)
		v.bar(p*(center+Vector3.FORWARD*0.21),p*(center+Vector3.BACK*0.23),radius*0.24,IRON,8)
		for spoke in 3:
			var angle := spoke*TAU/3.0+0.35
			var root := p*(center+Vector3.BACK*0.16)
			v.bar(root,root+p.basis*Vector3(cos(angle),sin(angle),0)*radius*0.91,radius*0.13,LAVENDER,4)
	# The writer deflects the taut band below the two spools.
	var path := [Vector3(-0.90,0.02,0),Vector3(-0.41,-0.48,0),
		Vector3(0.24,-0.58,0),Vector3(0.85,-0.22,0)]
	for i in range(path.size()-1):
		var a: Vector3 = path[i]
		var b: Vector3 = path[i+1]
		var direction := b-a
		var segment := p.basis*Basis(Vector3.BACK,atan2(direction.y,direction.x))
		v.block(p*((a+b)*0.5),Vector3(direction.length()+0.03,0.085,0.24),VIOLET,segment)
	var head := Transform3D(p.basis,p*Vector3(-0.06,-0.53,0))
	v.metal(PackedVector2Array([Vector2(0,-0.17),Vector2(0.22,-0.17),
		Vector2(0.22,-0.10)]),IRON,head,4)
	v.body(PackedVector2Array([Vector2(0.22,-0.10),Vector2(0.22,0.12),Vector2(0,0.12)]),head,4)


static func offset(generation: int, slot: int) -> Vector3:
	match generation:
		1: return Vector3(0,-1.17+slot*0.101,0)
		2:
			var h: float = RELAY_LENGTH[slot%3]
			return Vector3(((slot%3)-1)*0.70,-0.29-h+0.32+floori(slot/3.0)*0.19,0)
		3: return _deck()*(_reel_center(slot%2)+Vector3.BACK*0.10)
	return Vector3.ZERO


static func carrier(v: Tube, generation: int, slot: int) -> void:
	match generation:
		1:
			var r := 0.335-0.028*slot
			v.bar(Vector3(0,-0.045,0),Vector3(0,0.045,0),r,CHARGE,8)
		2:
			v.bar(Vector3(0,-0.065,0),Vector3(0,0.065,0),0.16,CHARGE,8)
		3:
			var reel := slot%2
			var sectors := 4 if reel == 0 else 3
			var radius := 0.30 if reel == 0 else 0.23
			var start := floori(slot/2.0)*TAU/sectors
			var basis := _deck().basis
			for j in 3:
				var a := start+j*TAU/(sectors*3)
				var b := start+(j+1)*TAU/(sectors*3)
				v.bar(basis*Vector3(cos(a),sin(a),0)*radius,
					basis*Vector3(cos(b),sin(b),0)*radius,0.075,CHARGE,6)
