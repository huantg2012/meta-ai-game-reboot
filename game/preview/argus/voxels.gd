extends RefCounted
## World geometry uses a 1/8-unit grid. Emit only the faces a camera can see.
const CELL := 0.125
const FACES := [
	[Vector3i(1,0,0), Vector3i(0,0,1), Vector3i(0,1,0), 0.76],
	[Vector3i(-1,0,0), Vector3i(0,1,0), Vector3i(0,0,1), 0.56],
	[Vector3i(0,1,0), Vector3i(1,0,0), Vector3i(0,0,1), 1.04],
	[Vector3i(0,-1,0), Vector3i(0,0,1), Vector3i(1,0,0), 0.43],
	[Vector3i(0,0,1), Vector3i(0,1,0), Vector3i(1,0,0), 0.91],
	[Vector3i(0,0,-1), Vector3i(1,0,0), Vector3i(0,1,0), 0.66],
]
var cells: Dictionary = {}

func fill(x: float, y: float, z: float, w: float, h: float, d: float, tint: Color) -> void:
	var a := Vector3i((Vector3(x,y,z)/CELL).round())
	var b := Vector3i((Vector3(x+w,y+h,z+d)/CELL).round())
	for iy in range(a.y,b.y):
		for iz in range(a.z,b.z):
			for ix in range(a.x,b.x):
				cells[Vector3i(ix,iy,iz)] = tint

func mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector3i in cells:
		var tint: Color = cells[cell]
		for face: Array in FACES:
			var normal: Vector3i = face[0]
			var near := cell + normal
			if cells.has(near): continue
			var u: Vector3i = face[1]
			var v: Vector3i = face[2]
			var start := cell + Vector3i(maxi(0,normal.x),maxi(0,normal.y),maxi(0,normal.z))
			var uv := [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(0,1)]
			var colors := PackedColorArray()
			for corner: Vector2i in uv:
				var du := u * (corner.x * 2 - 1)
				var dv := v * (corner.y * 2 - 1)
				var occlusion := int(cells.has(near+du)) + int(cells.has(near+dv)) + int(cells.has(near+du+dv))
				var value := float(face[3]) * (1.0 - occlusion * 0.12)
				colors.append(Color(tint.r*value,tint.g*value,tint.b*value,tint.a))
			for index in [0,1,2,0,2,3]:
				var point: Vector2i = uv[index]
				surface.set_color(colors[index])
				surface.add_vertex(Vector3(start+u*point.x+v*point.y)*CELL)
	return surface.commit()
