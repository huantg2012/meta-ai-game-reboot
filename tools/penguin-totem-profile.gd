extends RefCounted
## Art direction for the ten-column QQ white model. Coordinates are machine sockets,
## with the beak along +Z and the scarf hanging on the viewer's left.

static func refine(body: Dictionary) -> Array[Vector3i]:
	var feature := {}
	var neck := 6
	var left := {}
	var right := {}
	var front := {}
	var rear := {}
	for cell: Vector3i in body:
		if cell.y != neck: continue
		left[cell.z] = mini(left.get(cell.z,cell.x),cell.x)
		right[cell.z] = maxi(right.get(cell.z,cell.x),cell.x)
		front[cell.x] = maxi(front.get(cell.x,cell.z),cell.z)
		rear[cell.x] = mini(rear.get(cell.x,cell.z),cell.z)
	for z: int in left:
		feature[Vector3i(left[z]-1,neck,z)] = true
		feature[Vector3i(right[z]+1,neck,z)] = true
	for x: int in front:
		feature[Vector3i(x,neck,front[x]+1)] = true
		feature[Vector3i(x,neck,rear[x]-1)] = true
	for z in range(0,4):
		body.erase(Vector3i(0,0,z))
	for side: int in [-1,1]:
		for x: int in [1,2]:
			feature[Vector3i(side*x,0,4)] = true
		for y: int in [2,3,4]:
			feature[Vector3i(side*5,y,0)] = true
		feature[Vector3i(side*6,2,0)] = true
		feature[Vector3i(side*2,11,3)] = true
		feature[Vector3i(side*2,11,4)] = true
	for x in range(-1,2):
		feature[Vector3i(x,9,5)] = true
		feature[Vector3i(x,8,5)] = true
	feature[Vector3i(0,9,6)] = true
	feature[Vector3i(-2,5,5)] = true
	feature[Vector3i(-2,4,5)] = true
	for cell: Vector3i in feature: body[cell] = 0

	# Build the front relief and the side contours ahead of the back of the shell.
	var surface := {}
	var wing := {}
	for cell: Vector3i in body:
		var col := Vector2i(cell.x,cell.y)
		var profile := Vector3i(signi(cell.x),cell.y,cell.z)
		if not surface.has(col) or cell.z > surface[col].z: surface[col] = cell
		if not wing.has(profile) or absi(cell.x) > absi(wing[profile].x): wing[profile] = cell
	var priority := {}
	for cells: Array in [surface.values(),wing.values()]:
		for cell: Vector3i in cells: priority[cell] = 1
	for cell: Vector3i in feature: priority[cell] = 0
	var sockets: Array[Vector3i] = []
	sockets.assign(body.keys())
	sockets.sort_custom(func(a: Vector3i,b: Vector3i) -> bool:
		var first: int = priority.get(a,2)
		var second: int = priority.get(b,2)
		if first != second: return first < second
		if a.y != b.y: return a.y < b.y
		if a.x != b.x: return a.x < b.x
		return a.z < b.z)
	return sockets

# Shell finishes are separate from the blue and violet capacity lamps.
static func finish(cell: Vector3i) -> int:
	var x := absi(cell.x)
	if cell.y == 6 or (cell.y in [4,5] and cell.x in [-2,-1] and cell.z >= 4): return 3
	if (cell.y in [8,9] and x <= 1 and cell.z >= 4) or (cell.y <= 1 and x in [1,2,3] and cell.z >= 1): return 4
	if cell.y in [10,11,12] and x in [1,2] and cell.z >= 3:
		return 5 if cell.y == 11 and x == 2 and cell.z >= 4 else 2
	if cell.y in [2,3,4,5] and cell.z >= 1 and (x <= 2 or x == 3 and cell.y in [3,4]): return 2
	return 1

static func scarf() -> Array[Vector3i]:
	var sockets: Array[Vector3i] = []
	for course in 4:
		var lift := int(course >= 2)
		for offset: Vector2i in [Vector2i(0,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(1,1),
				Vector2i(-1,1),Vector2i(1,0),Vector2i(0,2),Vector2i(-1,2)]:
			sockets.append(Vector3i(-3-course,5+lift+offset.x,5+offset.y))
	return sockets
