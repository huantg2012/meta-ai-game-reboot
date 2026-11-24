extends RefCounted
## A volume holographic recorder. The two perpendicular optical axes address
## pages inside one piece of glass, held on the same bench as both heads.
const Tube = preload("res://preview/objects/crystal_vessel.gd")

const MOUNT := Vector3(0, 0, -0.50)
const REFERENCE_APERTURE := Vector3(0.18, -0.32, 0.06)
const DATA_APERTURE := Vector3(-0.70, -1.04, 0.06)
const FOCUS := Vector3(0.18, -1.04, 0.06)
const GRAPHITE := Color("#484955")
const ALLOY := Color("#9299a4")
const CERAMIC := Color("#d4c8d6")
const OPTICS := Color("#795c99")
const APERTURE := Color("#e4b6ff")


static func _outline(x: float, z: float, bevel: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-x+bevel,-z), Vector2(x-bevel,-z),
		Vector2(x,-z+bevel), Vector2(x,z-bevel), Vector2(x-bevel,z),
		Vector2(-x+bevel,z), Vector2(-x,z-bevel), Vector2(-x,-z+bevel)])


static func _level(center: Vector3, x: float, z: float, bevel: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for p in _outline(x,z,bevel):
		ring.append(center + Vector3(p.x,0,p.y))
	return ring


static func _walls(v: Tube, lower: PackedVector3Array, upper: PackedVector3Array,
		glass: bool, pigment: Color) -> void:
	for i in lower.size():
		var j := (i+1) % lower.size()
		v.quad(lower[i],lower[j],upper[j],upper[i],glass,pigment)


static func _cap(v: Tube, ring: PackedVector3Array, upper: bool, glass: bool, pigment: Color) -> void:
	for i in range(1,ring.size()-1):
		if upper:
			v.quad(ring[0],ring[i],ring[i+1],ring[0],glass,pigment)
		else:
			v.quad(ring[0],ring[i+1],ring[i],ring[0],glass,pigment)


static func _glass_and_chuck(v: Tube) -> void:
	var center := Vector3(FOCUS.x,0,FOCUS.z)
	var base := _level(center+Vector3.DOWN*1.85,0.51,0.47,0.13)
	var seat := _level(center+Vector3.DOWN*1.73,0.65,0.57,0.16)
	var lip := _level(center+Vector3.DOWN*1.62,0.65,0.57,0.16)
	_cap(v,base,false,false,GRAPHITE)
	_walls(v,base,seat,false,GRAPHITE)
	_walls(v,seat,lip,false,ALLOY)
	_cap(v,lip,true,false,CERAMIC)
	var bottom := _level(center+Vector3.DOWN*1.62,0.44,0.38,0.12)
	var lower := _level(center+Vector3.DOWN*1.51,0.555,0.495,0.12)
	var upper := _level(center+Vector3.DOWN*0.54,0.555,0.495,0.12)
	var crown := _level(center+Vector3.DOWN*0.43,0.445,0.385,0.12)
	_cap(v,bottom,false,true,Color.WHITE)
	_walls(v,bottom,lower,true,Color.WHITE)
	_walls(v,lower,upper,true,Color.WHITE)
	_walls(v,upper,crown,true,Color.WHITE)
	_cap(v,crown,true,true,Color.WHITE)


static func _casting(v: Tube) -> void:
	# The C shaped casting is at the *rear*, with an opening behind the entire
	# sample. Its two ends lie on the micrometer head and the sample chuck.
	var contour := PackedVector2Array([Vector2(0.37,0.035),Vector2(-0.56,0.035),
		Vector2(-0.89,-0.22), Vector2(-0.89,-1.47),Vector2(-0.63,-1.80),
		Vector2(0.49,-1.80),Vector2(0.58,-1.61),Vector2(-0.50,-1.59),
		Vector2(-0.66,-1.38),Vector2(-0.66,-0.33),Vector2(-0.46,-0.165),
		Vector2(0.37,-0.165)])
	var back := PackedVector3Array()
	var front := PackedVector3Array()
	for p in contour:
		back.append(Vector3(p.x,p.y,-0.65))
		front.append(Vector3(p.x,p.y,-0.41))
	var triangles := Geometry2D.triangulate_polygon(contour)
	for i in range(0,triangles.size(),3):
		var a := triangles[i]
		var b := triangles[i+1]
		var c := triangles[i+2]
		v.quad(front[a],front[c],front[b],front[a],false,ALLOY)
		v.quad(back[a],back[b],back[c],back[a],false,GRAPHITE)
	for i in contour.size():
		var j := (i+1)%contour.size()
		v.quad(back[i],front[i],front[j],back[j],false,ALLOY)


static func frame(v: Tube) -> void:
	_casting(v)
	_glass_and_chuck(v)
	# A broad rectangular data projector sits across the left arm of the
	# casting. Its circular objective ends before the glass.
	v.block(Vector3(-0.998,-1.04,-0.105),Vector3(0.45,0.43,0.69),GRAPHITE)
	var axis_x := Basis(Vector3.BACK,-PI*0.5)
	var data_head := Transform3D(axis_x,DATA_APERTURE)
	v.metal(PackedVector2Array([Vector2(0,-0.43),Vector2(0.28,-0.43),
		Vector2(0.30,-0.37),Vector2(0.30,-0.14),Vector2(0.23,-0.12),
		Vector2(0.18,-0.02),Vector2(0.165,0),Vector2(0,0)]),CERAMIC,data_head,8)
	v.bar(DATA_APERTURE,DATA_APERTURE+Vector3.RIGHT*0.018,0.126,OPTICS,8)
	# The reference source is overhead. Its flat flange mounts to the casting;
	# the narrower condensing lens points down to meet the horizontal image.
	v.block(Vector3(FOCUS.x,-0.055,-0.24),Vector3(0.40,0.16,0.59),ALLOY)
	var reference_head := Transform3D(Basis(Vector3.RIGHT,PI),REFERENCE_APERTURE)
	v.metal(PackedVector2Array([Vector2(0,-0.36),Vector2(0.195,-0.36),
		Vector2(0.245,-0.28),Vector2(0.245,-0.15),Vector2(0.145,-0.08),
		Vector2(0.145,0),Vector2(0,0)]),CERAMIC,reference_head,8)
	v.bar(REFERENCE_APERTURE,REFERENCE_APERTURE+Vector3.DOWN*0.018,0.11,OPTICS,8)


static func offset(slot: int) -> Vector3:
	return Vector3(FOCUS.x,-1.47+0.146*slot,FOCUS.z)


static func carrier(v: Tube, slot: int) -> void:
	# Leave a clear central registration window so the optical axis and lower
	# pages remain visible even with seven exposed layers.
	var outer := _level(Vector3.ZERO,0.442,0.379,0.12)
	var inner := _level(Vector3.ZERO,0.174,0.151,0.064)
	var edge := _level(Vector3.DOWN*0.049,0.442,0.379,0.12)
	var well := _level(Vector3.DOWN*0.049,0.174,0.151,0.064)
	var tint := Color("#d891f0") if slot%2 == 0 else Color("#be81e3")
	for i in outer.size():
		var j := (i+1)%outer.size()
		v.quad(outer[i],outer[j],inner[j],inner[i],false,tint)
		v.quad(edge[j],edge[i],well[i],well[j],false,OPTICS)
		v.quad(edge[i],edge[j],outer[j],outer[i],false,APERTURE)
		v.quad(well[j],well[i],inner[i],inner[j],false,OPTICS)
