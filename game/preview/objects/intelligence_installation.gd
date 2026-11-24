extends RefCounted
## Physical handoff between the research fixture and the installed memory banks.
## Socket coordinates are local to the front of the workshop.
const Vessel = preload("res://preview/objects/crystal_vessel.gd")
const Early = preload("res://preview/objects/intelligence_valves_early.gd")
const Hydra = preload("res://preview/objects/intelligence_hydra.gd")
const Themis = preload("res://preview/objects/intelligence_themis.gd")
const IRON := Color("#414653")
const STEEL := Color("#758493")
const ALLOY := Color("#a1acb5")
const PORCELAIN := Color("#b6a8c8")
const GUIDE := Color("#9276b3")
const LIGHT := Color("#ccb2e6")
const HEADER := Vector3(0, 0.13, -1.40)
const LAB_FEED := Vector3(-1.34, -0.79, -0.56)
const BENCH_OUTLET := Vector3(LAB_FEED.x, -1.24, -0.94)
const CABLE_RADIUS := 0.035
const CABLE_JACKET := Color("#857889")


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


# Follow the two lips of the research seat, the service floor and the side of
# the post. TALOS has its receiver directly on the bench beside the outlet.
static func feed_cable(generation: int) -> Curve3D:
	var corners := PackedVector3Array([BENCH_OUTLET])
	if generation == 5:
		var side_z := LAB_FEED.z-0.16
		corners.append_array(PackedVector3Array([
			Vector3(LAB_FEED.x,BENCH_OUTLET.y,side_z), Vector3(LAB_FEED.x,LAB_FEED.y,side_z), LAB_FEED]))
	else:
		var lip_x := -1.185
		var lip_y := -1.395
		var trench_z := -1.93
		var floor_y := -1.52
		var post_x := HEADER.x-0.17
		corners.append_array(PackedVector3Array([
			Vector3(lip_x,BENCH_OUTLET.y,BENCH_OUTLET.z), Vector3(lip_x,lip_y,BENCH_OUTLET.z),
			Vector3(lip_x,lip_y,trench_z), Vector3(lip_x,floor_y,trench_z),
			Vector3(post_x,floor_y,trench_z), Vector3(post_x,floor_y,HEADER.z),
			Vector3(post_x,HEADER.y,HEADER.z), HEADER]))
	# A short bend radius lets the jacket wrap each edge without a sharp kink.
	var curve := Curve3D.new()
	curve.up_vector_enabled = false
	curve.bake_interval = 0.025
	curve.add_point(corners[0])
	for i in range(1,corners.size()-1):
		var incoming := corners[i-1].direction_to(corners[i])
		var outgoing := corners[i].direction_to(corners[i+1])
		const BEND := 0.055
		const HANDLE := BEND*0.552285
		curve.add_point(corners[i]-incoming*BEND,Vector3.ZERO,incoming*HANDLE)
		curve.add_point(corners[i]+outgoing*BEND,-outgoing*HANDLE,Vector3.ZERO)
	curve.add_point(corners[-1])
	return curve


static func build(generation: int, poses: Array[Transform3D], feed: Curve3D) -> ArrayMesh:
	var v := Vessel.new()
	if poses.is_empty():
		return v.mesh()
	var primary := port(poses[0])
	# The archive has its own grounded inlet, even when only one tube is hung.
	var riser := LAB_FEED if generation == 5 else HEADER
	var floor_socket := Vector3(riser.x,-1.65,riser.z)
	v.block(floor_socket,Vector3(0.58,0.12,0.53),IRON)
	_beam(v,floor_socket,riser,0.30,0.27,STEEL)
	var jacket := feed.tessellate(3,12.0)
	for i in range(1,jacket.size()):
		_guide(v,jacket[i-1],jacket[i],CABLE_RADIUS,CABLE_JACKET)
	v.block(BENCH_OUTLET,Vector3(0.15,0.12,0.16),IRON)
	var taps := PackedFloat32Array([HEADER.x])
	match generation:
		1:
			for pose in poses:
				var end := port(pose)
				var pin := Vector3(end.x,0.03,-1.40)
				taps.append(pin.x)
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
			for pose in poses:
				# Bolt the open fiche magazine to the lip of the existing workbench.
				for x in [-0.68, 0.63]:
					var foot := pose * Vector3(x,-1.58,-0.33)
					var bracket := Vector3(foot.x, foot.y, -0.58)
					taps.append(bracket.x)
					_beam(v,bracket,foot,0.16,0.13,STEEL)
					_beam(v,bracket,Vector3(foot.x,0.02,-1.38),0.15,0.12,IRON)
		4:
			for pose in poses:
				var shoe := pose*Vector3(-0.50,-1.43,-0.30)
				var heel := pose*Vector3(-0.54,-1.10,-0.86)
				var shoulder := pose*Vector3(-0.47,0.10,-0.80)
				_beam(v,shoe,heel,0.46,0.22,ALLOY)
				_beam(v,heel,shoulder,0.48,0.29,STEEL)
				_beam(v,shoulder,port(pose),0.44,0.20,ALLOY)
				var bus := Vector3(shoulder.x,0.06,-1.4)
				taps.append(bus.x)
				_guide(v,bus,shoulder,0.14,IRON)
				_guide(v,bus.lerp(shoulder,0.35),bus.lerp(shoulder,0.70),0.18,PORCELAIN)
		5:
			_optical_circuits(poses,v)
		6:
			for pose in poses:
				# Both output collars terminate in separate return fibres back to the lab.
				var inlet := pose * Hydra.inlet()
				var foot := Vector3(inlet.x,inlet.y,-0.40)
				_beam(v,HEADER,foot,0.19,0.15,STEEL)
				_beam(v,foot,inlet,0.24,0.15,ALLOY)
				for side: int in [-1,1]:
					var out := pose * Hydra.outlet(side)
					var ferrule := out + pose.basis * Vector3(0,0.08,-0.28)
					_guide(v,out,ferrule,0.11,PORCELAIN)
					var elbow := Vector3(ferrule.x,ferrule.y,-0.48)
					_guide(v,ferrule,elbow,0.054,GUIDE)
					_guide(v,elbow,HEADER + Vector3(side*0.22,0,0),0.054,GUIDE)
		7:
			for pose in poses:
				var mount := pose * Themis.MOUNT
				var rail := Vector3(mount.x,mount.y,-0.78)
				_beam(v,HEADER,rail,0.26,0.16,STEEL)
				_beam(v,rail,mount,0.35,0.18,ALLOY)
	if taps.size() > 1:
		taps.sort()
		_beam(v,Vector3(taps[0]-0.10,0.06,HEADER.z),Vector3(taps[-1]+0.10,0.06,HEADER.z),0.18,0.20,STEEL)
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


static func routes(generation: int, poses: Array[Transform3D]) -> Array[PackedVector3Array]:
	var paths: Array[PackedVector3Array] = []
	if poses.is_empty():
		return paths
	match generation:
		3:
			for pose in poses:
				var middle := (Early.comparator_window(0) + Early.comparator_window(1)) * 0.5
				var sweep := Early.comparator_scan_axis() * 0.32
				paths.append(PackedVector3Array([pose * (middle-sweep), pose * (middle+sweep)]))
		4:
			for pose in poses:
				var shoulder := pose*Vector3(-0.47,0.10,-0.80)
				paths.append(PackedVector3Array([Vector3(shoulder.x,0.06,-1.4),shoulder,
					pose*Vector3(-0.54,-1.10,-0.86),pose*Vector3(-0.50,-1.43,-0.30)]))
		5:
			return _optical_circuits(poses)
		6:
			for pose in poses:
				for side: int in [-1,1]:
					paths.append(pose * Hydra.path(side))
		7:
			for pose in poses:
				for aperture: Vector3 in [Themis.REFERENCE_APERTURE, Themis.DATA_APERTURE]:
					paths.append(PackedVector3Array([pose * aperture, pose * Themis.FOCUS]))
	return paths
