extends RefCounted
## Physical handoff between the research fixture and the installed memory banks.
## Socket coordinates are local to the front of the workshop.
const Vessel = preload("res://preview/objects/crystal_vessel.gd")
const IRON := Color("#414653")
const STEEL := Color("#758493")
const ALLOY := Color("#a1acb5")
const PORCELAIN := Color("#b6a8c8")
const GUIDE := Color("#9276b3")
const LIGHT := Color("#ccb2e6")
const HEADER := Vector3(0, 0.13, -1.40)
const LAB_FEED := Vector3(-1.34, -0.79, -0.56)


static func port(pose: Transform3D) -> Vector3:
	return pose * Vector3(0, 0.085, 0.035)


static func _beam(v: Vessel, a: Vector3, b: Vector3, w: float, h: float, tint: Color) -> void:
	var line := b-a
	if line.length_squared() < 0.0001:
		return
	var forward := line.normalized()
	var across := Vector3.UP.cross(forward)
	if across.length_squared() < 0.001:
		across = Vector3.RIGHT
	across = across.normalized()
	var basis := Basis(across, forward.cross(across), forward)
	v.block((a+b)*0.5,Vector3(w,h,line.length()),tint,basis)


static func _guide(v: Vessel, a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	if a.distance_squared_to(b) > 0.0001:
		v.bar(a,b,width,tint,6)


static func build(generation: int, poses: Array[Transform3D]) -> ArrayMesh:
	var v := Vessel.new()
	if poses.is_empty():
		return v.mesh()
	var primary := port(poses[0])
	match generation:
		1:
			for pose in poses:
				var end := port(pose)
				var pin := Vector3(end.x,0.03,-1.40)
				_guide(v,pin,end,0.047,STEEL)
				v.block(end,Vector3(0.22,0.14,0.22),PORCELAIN)
		2:
			var lo := primary.x-0.65
			var hi := primary.x+0.65
			for pose in poses:
				var end := port(pose)
				lo = minf(lo,end.x-0.42)
				hi = maxf(hi,end.x+0.42)
				_beam(v,Vector3(end.x,0.12,-0.35),end,0.15,0.12,ALLOY)
			_beam(v,Vector3(lo,0.12,-0.35),Vector3(hi,0.12,-0.35),0.18,0.16,STEEL)
			_beam(v,HEADER,Vector3(0,0.12,-0.35),0.17,0.12,IRON)
		3:
			# A continuous open bed receives the tape below the reels.
			var low_x := LAB_FEED.x
			var high_x := LAB_FEED.x
			for pose in poses:
				var belt := _belt_route(pose)
				low_x = minf(low_x,belt[1].x)
				high_x = maxf(high_x,belt[1].x)
				_beam(v,belt[1],belt[2],0.20,0.085,ALLOY)
				_beam(v,belt[2],belt[3],0.20,0.085,ALLOY)
				var left := pose * Vector3(-0.78,-1.37,-0.40)
				var right := pose * Vector3(0.69,-1.37,-0.40)
				_beam(v,left,right,0.46,0.14,STEEL)
				_beam(v,pose*Vector3(-0.67,-0.04,-0.62),left,0.16,0.14,IRON)
				_beam(v,pose*Vector3(0.59,-0.05,-0.62),right,0.16,0.14,IRON)
				_beam(v,pose*Vector3(-0.67,-0.04,-0.62),port(pose),0.15,0.09,ALLOY)
			_beam(v,Vector3(low_x,LAB_FEED.y,LAB_FEED.z),
				Vector3(high_x,LAB_FEED.y,LAB_FEED.z),0.26,0.095,STEEL)
		4:
			for pose in poses:
				var shoe := pose*Vector3(-0.50,-1.43,-0.30)
				var heel := pose*Vector3(-0.54,-1.10,-0.86)
				var shoulder := pose*Vector3(-0.47,0.10,-0.80)
				_beam(v,shoe,heel,0.46,0.22,ALLOY)
				_beam(v,heel,shoulder,0.48,0.29,STEEL)
				_beam(v,shoulder,port(pose),0.44,0.20,ALLOY)
				var bus := Vector3(shoulder.x,0.06,-1.4)
				_guide(v,bus,shoulder,0.14,IRON)
				_guide(v,bus.lerp(shoulder,0.35),bus.lerp(shoulder,0.70),0.18,PORCELAIN)
		5:
			_optical_circuits(poses,v)
		6:
			# One synchronisation bus feeds every active spindle in parallel.
			var junction := Vector3(0,0.33,-0.36)
			_beam(v,HEADER,junction,0.27,0.21,IRON)
			v.block(junction,Vector3(0.43,0.25,0.36),PORCELAIN)
			for pose in poses:
				var input := port(pose)
				var corner := Vector3(input.x,junction.y,input.z-0.24)
				_beam(v,junction,corner,0.23,0.17,STEEL)
				_guide(v,junction+Vector3.UP*0.09,corner+Vector3.UP*0.09,0.055,GUIDE)
				_beam(v,corner,input,0.22,0.20,ALLOY)
		7:
			# Opposed lens shoes define a field between independently hung
			# crystal poles. Most of each span is air, visible from either side.
			_beam(v,HEADER,primary,0.21,0.15,STEEL)
			if poses.size() > 1:
				var edges := poses.size() if poses.size() > 2 else 1
				for i in edges:
					var a := port(poses[i])
					var b := port(poses[(i+1)%poses.size()])
					_field_link(v,a,b)
	return v.mesh()


# Each ring taps the same rear supply and forward return. Its active path
# traverses three quarters of its existing transparent annular channel.
static func _optical_circuits(poses: Array[Transform3D], v: Vessel = null) -> Array[PackedVector3Array]:
	var circuits: Array[PackedVector3Array] = []
	var supply := Vector3(LAB_FEED.x,-0.61,-0.72)
	var front := 1.34
	var outside := -1.72
	for pose in poses:
		front = maxf(front,pose.origin.z + 0.94)
		outside = minf(outside,pose.origin.x - 0.88)
	var collector := Vector3(outside,-1.32,front)
	var back := PackedVector3Array([collector,collector+Vector3(-0.21,0,-0.27),
		Vector3(collector.x-0.21,-1.26,LAB_FEED.z+0.47),LAB_FEED])
	var supply_lo := supply.x
	var supply_hi := supply.x
	var return_hi := collector.x
	for pose in poses:
		var ring := pose * Transform3D(Basis(Vector3.UP,0.25)*Basis(Vector3.RIGHT,1.27),Vector3(0,-0.92,0))
		var arc := PackedVector3Array()
		for sample_index in 19:
			var phase := PI * (0.75 + 1.5*sample_index/18.0)
			arc.append(ring*Vector3(0.72*cos(phase),0.21,0.72*sin(phase)))
		var inlet := pose*Vector3(-0.95,-1.16,-0.27)
		var tap_in := Vector3(inlet.x,supply.y,supply.z)
		var outlet := pose*Vector3(0.99,-1.12,0.57)
		var tap_out := Vector3(outlet.x,collector.y,collector.z)
		supply_lo = minf(supply_lo,tap_in.x)
		supply_hi = maxf(supply_hi,tap_in.x)
		return_hi = maxf(return_hi,tap_out.x)
		var path := PackedVector3Array([LAB_FEED,supply,tap_in,inlet])
		path.append_array(arc)
		path.append(outlet)
		path.append(tap_out)
		path.append_array(back)
		circuits.append(path)
		if v:
			_guide(v,tap_in,inlet,0.084,GUIDE)
			_guide(v,inlet,arc[0],0.084,GUIDE)
			_guide(v,arc[-1],outlet,0.076,LIGHT)
			_guide(v,outlet,tap_out,0.076,LIGHT)
			_guide(v,inlet.lerp(arc[0],0.70),arc[0],0.125,STEEL)
			_guide(v,outlet.lerp(arc[-1],0.70),arc[-1],0.125,ALLOY)
	if v:
		_guide(v,LAB_FEED,supply,0.092,GUIDE)
		_guide(v,Vector3(supply_lo,supply.y,supply.z),Vector3(supply_hi,supply.y,supply.z),0.09,GUIDE)
		_guide(v,collector,Vector3(return_hi,collector.y,collector.z),0.085,LIGHT)
		for i in range(1,back.size()):
			_guide(v,back[i-1],back[i],0.085,LIGHT)
		v.block(collector,Vector3(0.26,0.16,0.24),ALLOY)
		v.block(supply,Vector3(0.22,0.20,0.24),STEEL)
	return circuits


static func _field_link(v: Vessel, a: Vector3, b: Vector3) -> void:
	var line := b-a
	var length := line.length()
	if length < 0.05:
		return
	var axis := line/length
	var reach := minf(0.48,length*0.24)
	for endpoint in [a,b]:
		var forward: Vector3 = axis if endpoint == a else -axis
		var pose := Transform3D(Basis(Quaternion(Vector3.UP,forward)),endpoint)
		v.metal(PackedVector2Array([Vector2(0,0),Vector2(0.17,0),Vector2(0.205,reach*0.38),
			Vector2(0.15,reach*0.78),Vector2(0.11,reach),Vector2(0,reach)]),PORCELAIN,pose,6)
		_guide(v,endpoint+forward*(reach*0.87),endpoint+forward*(reach*1.03),0.12,LIGHT)
	_guide(v,a+axis*reach,b-axis*reach,0.026,GUIDE)


# Shared trunk behind the decks, then a short branch down to the read head.
static func _belt_route(pose: Transform3D) -> PackedVector3Array:
	var branch := pose * Vector3(-0.56,-1.38,-0.43)
	var head := pose * Vector3(0.034,-1.517,0.395)
	return PackedVector3Array([LAB_FEED,Vector3(branch.x,LAB_FEED.y,LAB_FEED.z),branch,head])


static func routes(generation: int, poses: Array[Transform3D]) -> Array[PackedVector3Array]:
	var paths: Array[PackedVector3Array] = []
	if poses.is_empty():
		return paths
	match generation:
		3:
			for pose in poses:
				paths.append(_belt_route(pose))
		4:
			for pose in poses:
				var shoulder := pose*Vector3(-0.47,0.10,-0.80)
				paths.append(PackedVector3Array([Vector3(shoulder.x,0.06,-1.4),shoulder,
					pose*Vector3(-0.54,-1.10,-0.86),pose*Vector3(-0.50,-1.43,-0.30)]))
		5:
			return _optical_circuits(poses)
		6:
			var split := Vector3(0,0.42,-0.36)
			for pose in poses:
				var input := port(pose)
				var corner := Vector3(input.x,split.y,input.z-0.24)
				paths.append(PackedVector3Array([split,corner,input]))
		7:
			for i in range(1,poses.size()):
				paths.append(PackedVector3Array([port(poses[i]),port(poses[0])]))
	return paths
