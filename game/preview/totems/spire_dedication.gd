extends "res://preview/totems/dedication_geometry.gd"

# The two bell strikes in spire_bells.wav coincide with the arrival of the traces.
const STRIKES := [0.96,1.78]
const COLORS := [Color("#bda4ff"),Color("#a7e6ff")]
var ridges: Array[Curve3D] = []
var peaks := PackedVector3Array()
var height: float

func prepare(count: int) -> void:
	var box := Layout.bounds("cathedral",count)
	height = box.size.y
	var middle := box.get_center().x
	var slots: Array[PackedVector3Array] = [PackedVector3Array(),PackedVector3Array()]
	peaks = PackedVector3Array([box.position,box.position])
	for i in count:
		var p := Layout.socket("cathedral",i).origin
		var side := int(p.x >= middle)
		slots[side].append(p)
		if p.y > peaks[side].y: peaks[side] = p
	for side in 2:
		var tiers := {}
		var inner_x := lerpf(peaks[side].x,middle,0.42)
		for p: Vector3 in slots[side]:
			# Follow exposed front stones, favouring the edge facing the nave.
			var best: Vector3 = tiers.get(p.y,p)
			if p.z-absf(p.x-inner_x) >= best.z-absf(best.x-inner_x): tiers[p.y] = p
		var levels := tiers.keys()
		levels.sort()
		var ridge := Curve3D.new()
		for level: float in levels:
			var edge: Vector3 = tiers[level]
			ridge.add_point(edge+Vector3(0,0.8,1.15))
		peaks[side] += Vector3.UP*Layout.MACHINE.size.y
		ridge.add_point(peaks[side])
		ridges.append(ridge)

func pose(age: float,camera: Camera3D) -> void:
	surface.clear_surfaces()
	if age >= 4.42: return
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	for side in 2:
		var strike: float = STRIKES[side]
		var t := clampf((age-(0.0 if side == 0 else 1.00))/(strike if side == 0 else strike-1.00),0,1)
		if side == 0 or t > 0.0: _trace(side,t,age,camera)
		if age >= strike: _bell(side,age-strike,age,camera)
	surface.surface_end()

func _trace(side: int,t: float,age: float,camera: Camera3D) -> void:
	var ridge := ridges[side]
	var reach := ridge.get_baked_length()*t*(1.0-smoothstep(3.20,4.42,age))
	var p := ridge.get_point_position(0)
	var width := camera.basis.x * height*0.016
	for i in range(1,31):
		var q := ridge.sample_baked(reach*i/30.0)
		band(p,q,width,width,COLORS[side],COLORS[side])
		band(p,q,width*0.39,width*0.39,Color.WHITE,Color.WHITE)
		p = q

func _bell(side: int,local_age: float,age: float,camera: Camera3D) -> void:
	var tip := peaks[side]
	var color: Color = COLORS[side]
	var pulse := clampf(local_age/0.60,0,1)
	if pulse < 1:
		var radius := height*(0.025+0.105*pulse)
		var x := camera.basis.x*radius
		var y := camera.basis.y*radius*0.67
		var points := [tip+y,tip+x,tip-y,tip-x,tip+y]
		for i in 4:
			var a: Vector3 = points[i]
			var b: Vector3 = points[i+1]
			var w := camera.basis.z.cross(b-a).normalized()*height*0.006
			band(a,b,w,w,Color(color,1.0-pulse),Color(color,1.0-pulse))
	var choir := smoothstep(1.78,2.10,age)*(1.0-smoothstep(3.08,3.78,age))
	if choir <= 0: return
	var w := camera.basis.x * height*0.023
	var top := tip+Vector3.UP*height*0.52*choir
	band(tip,top,w*2,w*0.48,Color(color,0.26*choir),Color(color,0.0))
	band(tip,top,w*0.74,w*0.09,Color(color,choir),Color(color,0.12*choir))
	band(tip,tip.lerp(top,0.82),w*0.26,w*0.025,Color(Color.WHITE,choir),Color(color,0.5*choir))
