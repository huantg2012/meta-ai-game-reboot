extends RefCounted
## World geometry uses a 1/8-unit grid. Emit only the faces a camera can see.
const CELL := 0.125
# Baked illumination from above and the service side, with cool fill in shadow.
const FACES := [
	[Vector3i(1,0,0), Vector3i(0,0,1), Vector3i(0,1,0), Color(0.88,0.89,0.92)],
	[Vector3i(-1,0,0), Vector3i(0,1,0), Vector3i(0,0,1), Color(0.65,0.72,0.83)],
	[Vector3i(0,1,0), Vector3i(1,0,0), Vector3i(0,0,1), Color(1.24,1.18,1.06)],
	[Vector3i(0,-1,0), Vector3i(0,0,1), Vector3i(1,0,0), Color(0.46,0.52,0.64)],
	[Vector3i(0,0,1), Vector3i(0,1,0), Vector3i(1,0,0), Color(1.03,0.99,0.94)],
	[Vector3i(0,0,-1), Vector3i(1,0,0), Vector3i(0,1,0), Color(0.68,0.76,0.88)],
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
			var lit: Color = tint * face[3]
			var start := cell + Vector3i(maxi(0,normal.x),maxi(0,normal.y),maxi(0,normal.z))
			var uv := [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(0,1)]
			var colors := PackedColorArray()
			for corner: Vector2i in uv:
				var du := u * (corner.x * 2 - 1)
				var dv := v * (corner.y * 2 - 1)
				var occlusion := int(cells.has(near+du)) + int(cells.has(near+dv)) + int(cells.has(near+du+dv))
				var gain := 1.0 - occlusion * 0.12
				colors.append(Color(lit.r*gain,lit.g*gain,lit.b*gain,lit.a))
			for index in [0,1,2,0,2,3]:
				var point: Vector2i = uv[index]
				surface.set_color(colors[index])
				surface.set_normal(Vector3(normal))
				surface.add_vertex(Vector3(start+u*point.x+v*point.y)*CELL)
	return surface.commit()
