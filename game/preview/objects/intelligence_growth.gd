extends RefCounted
## Seven memory mechanisms. The shared runtime keeps up to seven visible
## samples per column; slot_offset describes each mechanism's own arrangement.
const Vox = preload("res://preview/argus/voxels.gd")
const DARK := Color("#344755")
const COPPER := Color("#ad7855")
const METAL := Color("#718b91")
const IVORY := Color("#c5c9b3")
const LIGHT := Color("#e4c4f1")
const CORES := [
	Color("#be9a71"), Color("#8997bd"), Color("#ae95c8"),
	Color("#6dbbbd"), Color("#c78ab8"), Color("#9488d6"), Color("#b59bef")
]


static func slot_offset(generation: int, slot: int) -> Vector3:
	match generation:
		2:
			# The same seven cassette units occupy a circular magazine.
			var angle := PI * 0.5 - TAU * slot / 7.0
			return Vector3(0.62*cos(angle),-0.95+0.68*sin(angle),0)
		3:
			# Upright glass pages stand side-by-side, not in a vertical pile.
			return Vector3(-0.75+slot*0.25,-1.625,0)
		5:
			# Seven facets build one suspended tapered knowledge nucleus.
			return Vector3(0,-0.20-slot*0.23,0)
		6:
			# The samples alternate between two independent hanging cores.
			return Vector3(-0.37 if slot%2 == 0 else 0.37,-0.35-floori(slot/2.0)*0.245,0)
		7:
			# A staggered 3D constellation occupies the interior of the field.
			var points := [
				Vector3(0,-0.25,-0.125), Vector3(-0.5,-0.55,0.0),
				Vector3(0.5,-0.55,0.0), Vector3(0,-0.85,0.25),
				Vector3(-0.5,-1.15,0.0), Vector3(0.5,-1.15,0.0),
				Vector3(0,-1.45,-0.125)
			]
			return points[slot]
	return Vector3(0,-0.22-slot*0.24,0)


static func archive(generation: int, stocked := true) -> ArrayMesh:
	var v := Vox.new()
	var accent: Color = CORES[generation-1]
	# Each support is individually visible, including the empty state.
	match generation:
		1:
			# A hanging open folio cradle with a wood back, jaw and end stop.
			v.fill(-0.875,0,-0.375,1.75,0.125,0.75,COPPER)
			for x: float in [-0.875,0.75]:
				v.fill(x,-1.875,-0.375,0.125,1.875,0.625,COPPER)
			v.fill(-0.875,-1.875,-0.375,1.75,0.125,0.75,COPPER)
			v.fill(-0.75,-0.125,-0.375,1.5,0.125,0.125,IVORY)
		2:
			# A visible octagonal carousel with a central axle and open rim.
			_ring(v,-0.875,-0.5,0.875,COPPER)
			v.fill(-0.125,-1.0,-0.375,0.25,0.25,0.5,IVORY)
			v.fill(-0.875,0,-0.375,1.75,0.125,0.75,DARK)
		3:
			# A horizontal shoe receives upright panes side by side.
			v.fill(-0.875,0,-0.375,1.75,0.125,0.75,METAL)
			v.fill(-0.875,-1.75,-0.375,1.75,0.125,0.75,METAL)
			v.fill(-0.875,-1.75,-0.375,0.125,1.75,0.125,IVORY)
			v.fill(0.75,-1.75,-0.375,0.125,1.75,0.125,IVORY)
		4:
			# One exposed vertical receiving prism, narrowing toward its tip.
			for side in [-1,1]:
				for row in 7:
					var y := -0.125-row*0.25
					var x: float = (0.75-row*0.0625)*side
					v.fill(x-0.125,y-0.125,-0.375,0.125,0.25,0.25,METAL)
			v.fill(-0.875,0,-0.375,1.75,0.125,0.75,DARK)
		5:
			# Opposed field emitters leave a floating tapered core between.
			v.fill(-0.875,0,-0.375,1.75,0.125,0.75,DARK)
			for side in [-1,1]:
				var x: float = -0.875 if side < 0 else 0.625
				v.fill(x,-0.375,-0.25,0.25,0.375,0.5,accent)
				v.fill(x,-1.75,-0.25,0.25,0.375,0.5,accent)
				v.fill(x,-0.375,0.25,0.25,0.125,0.125,LIGHT)
				v.fill(x,-1.5,0.25,0.25,0.125,0.125,LIGHT)
		6:
			# Twin magnetic hoops surround independent core chains.
			v.fill(-0.875,0,-0.375,1.75,0.125,0.75,DARK)
			for x: float in [-0.375,0.375]:
				_small_ring(v,x,-0.9,-0.375,accent)
		7:
			# Intersecting field arches surround a spatial constellation.
			v.fill(-0.875,0,-0.375,1.75,0.125,0.75,DARK)
			_ring(v,-0.875,-0.5,0.875,accent)
			_ring(v,-0.875,0.375,0.875,IVORY)
			for z: float in [-0.5,0.375]:
				v.fill(-0.125,0.125,z,0.25,0.125,0.125,LIGHT)
	var frame := v.mesh()
	if not stocked:
		return frame
	# Exactly the same frame and arrangement as live gameplay.
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	out.append_from(frame,0,Transform3D(Basis.IDENTITY,Vector3(0,1.875,0)))
	for i in 7:
		var sample := plate(generation,i)
		out.append_from(sample,0,Transform3D(Basis.IDENTITY,Vector3(0,1.875,0)+slot_offset(generation,i)))
	return out.commit()


static func _ring(v: Vox, cy: float, z: float, radius: float, tint: Color) -> void:
	for iy in range(-7,8):
		for ix in range(-7,8):
			var d := Vector2(ix,iy).length()*0.125
			if d >= radius-0.18 and d <= radius:
				v.fill(ix*0.125,cy+iy*0.125,z,0.125,0.125,0.125,tint)


static func _small_ring(v: Vox, cx: float, cy: float, z: float, tint: Color) -> void:
	for iy in range(-6,7):
		for ix in range(-3,4):
			var d := Vector2(ix/3.0,iy/6.0).length()
			if d >= 0.76 and d <= 1.0:
				v.fill(cx+ix*0.125,cy+iy*0.125,z,0.125,0.125,0.125,tint)


static func plate(generation: int, slot := 0) -> ArrayMesh:
	var v := Vox.new()
	var c: Color = CORES[generation-1]
	match generation:
		1:
			# Bound folio with a broad paper face.
			v.fill(-0.75,0,-0.375,1.5,0.125,0.75,c.darkened(0.4))
			v.fill(-0.625,0.125,-0.25,1.25,0.125,0.5,IVORY)
			v.fill(-0.625,0.125,0.25,1.25,0.125,0.125,COPPER)
		2:
			# Cartridge is small enough for seven around the rotating rim.
			v.fill(-0.25,0,-0.25,0.5,0.25,0.5,DARK)
			v.fill(-0.125,0,0.25,0.25,0.25,0.125,c)
			v.fill(-0.125,0.125,0.375,0.25,0.125,0.125,IVORY)
		3:
			# One tall page, edge-on in the cartridge shoe.
			v.fill(0,0,-0.25,0.125,1.375,0.5,c)
			v.fill(0,0.125,0.25,0.125,1.0,0.125,LIGHT)
		4:
			# Seven contiguous faceted slices resolve into a single upright prism.
			var sizes := [2,3,4,4,4,3,2]
			_diamond(v,c,sizes[slot])
		5:
			# Joined trapezoid slices form one tapered floating nucleus.
			var sizes := [1,2,3,4,3,2,1]
			_diamond(v,c,sizes[slot])
		6:
			# Each of the two chains fills from the top down.
			var sizes := [1,1,2,2,2,2,1]
			_diamond(v,c,sizes[slot])
			v.fill(-0.125,0.125,0.125,0.25,0.125,0.125,LIGHT)
		7:
			_diamond(v,c,2)
			v.fill(-0.125,0.125,0.125,0.25,0.125,0.125,LIGHT)
	return v.mesh()


static func _diamond(v: Vox, c: Color, radius: int) -> void:
	for z in range(-radius+1,radius):
		var half := radius-absi(z)
		v.fill(-half*0.125,0,z*0.125,half*0.25,0.25,0.125,c)
