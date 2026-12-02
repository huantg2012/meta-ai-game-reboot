extends RefCounted
## Fine-grid equipment sculpt. Buried faces disappear before equal coplanar
## surfaces merge, so a cut or a paint change does not split the entire part.
const CELL := 0.05
const Voxels = preload("res://preview/argus/voxels.gd")
const CORNERS := [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(0,1)]

var _cells := {}


func fill(x: int, y: int, z: int, w: int, h: int, d: int, tint: Color) -> void:
	var pigment := tint.to_rgba32()
	for iy in range(y,y+h):
		for iz in range(z,z+d):
			for ix in range(x,x+w):
				_cells[Vector3i(ix,iy,iz)] = pigment


func erase(x: int, y: int, z: int, w: int, h: int, d: int) -> void:
	for iy in range(y,y+h):
		for iz in range(z,z+d):
			for ix in range(x,x+w):
				_cells.erase(Vector3i(ix,iy,iz))


func coarse_mesh(step: int) -> ArrayMesh:
	var blocks: Dictionary[Vector3i,Dictionary] = {}
	for cell: Vector3i in _cells:
		var at := Vector3i((Vector3(cell)/float(step)).floor())
		if not blocks.has(at): blocks[at] = {}
		var pigments := blocks[at]
		var pigment: int = _cells[cell]
		pigments[pigment] = int(pigments.get(pigment,0))+1
	var coarse := new()
	for at in blocks:
		var pigments := blocks[at]
		var best := -1
		var score := 0
		for pigment: int in pigments:
			var light := 3 if (pigment & 255) < 240 else 1
			var points: int = pigments[pigment]*light
			if points > score or (points == score and pigment > best):
				best = pigment
				score = points
		coarse._cells[at] = best
	return coarse.mesh()

func mesh() -> ArrayMesh:
	if _cells.is_empty():
		return ArrayMesh.new()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Array in Voxels.FACES:
		var normal: Vector3i = face[0]
		var u: Vector3i = face[1]
		var v: Vector3i = face[2]
		var exposed := {}
		for cell: Vector3i in _cells:
			var outside := cell + normal
			if not _cells.has(outside):
				var pigment: int = _cells[cell]
				exposed[cell] = (pigment << 8) | _corner_shadows(outside,u,v)
		_merge_faces(surface, exposed, normal, u, v, face[3])
	surface.index()
	return surface.commit()


# Each corner accounts for the three adjacent cells outside the face. Store
# the four two-bit values with the pigment so a merge respects contact shadows.
func _corner_shadows(outside: Vector3i, u: Vector3i, v: Vector3i) -> int:
	var shadows := 0
	for i in CORNERS.size():
		var corner: Vector2i = CORNERS[i]
		var du := u * (2*corner.x-1)
		var dv := v * (2*corner.y-1)
		var count := int(_cells.has(outside+du)) + int(_cells.has(outside+dv)) + int(_cells.has(outside+du+dv))
		shadows |= count << (2*i)
	return shadows


func _merge_faces(surface: SurfaceTool, exposed: Dictionary, normal: Vector3i,
		u: Vector3i, v: Vector3i, light: Color) -> void:
	var cells := exposed.keys()
	cells.sort()
	for cell: Vector3i in cells:
		if not exposed.has(cell):
			continue
		var style: int = exposed[cell]
		var width := 1
		while exposed.get(cell+width*u,-1) == style:
			width += 1
		var height := 1
		while _row_matches(exposed, cell+height*v, u, width, style):
			height += 1
		for j in height:
			for i in width:
				exposed.erase(cell+i*u+j*v)
		var origin := cell + normal.max(Vector3i.ZERO)
		var tint := Color.hex(style >> 8) * light
		var colors := PackedColorArray()
		for i in CORNERS.size():
			var shadow := (style >> (2*i)) & 3
			var gain := 1.0-0.10*shadow
			colors.append(Color(tint.r*gain,tint.g*gain,tint.b*gain,tint.a))
		for i in [0,1,2,0,2,3]:
			var corner: Vector2i = CORNERS[i]
			var position := origin + u*width*corner.x + v*height*corner.y
			surface.set_color(colors[i])
			surface.set_normal(Vector3(normal))
			surface.add_vertex(Vector3(position)*CELL)


func _row_matches(exposed: Dictionary, start: Vector3i, u: Vector3i, width: int, style: int) -> bool:
	for i in width:
		if exposed.get(start+i*u,-1) != style:
			return false
	return true
