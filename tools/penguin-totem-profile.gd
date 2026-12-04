extends RefCounted
## Reduce the white model to a silhouette and a thick skin. Build the profile
## before the interior, starting at the feet of each stage of construction.
const WIDTH := 22
const CORE_COUNT := 2400
const NEIGHBORS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.UP,Vector3i.DOWN,Vector3i.FORWARD,Vector3i.BACK]

static func refine(samples: Dictionary) -> Dictionary:
	var columns := {}
	var top := 0
	for cell: Vector3i in samples:
		var column := Vector2i(cell.x,cell.y)
		var span: Vector2i = columns.get(column,Vector2i(cell.z,cell.z))
		columns[column] = Vector2i(mini(span.x,cell.z),maxi(span.y,cell.z))
		top = maxi(top,cell.y)
	var volume := {}
	for column: Vector2i in columns:
		var span: Vector2i = columns[column]
		var front := span.y
		# Even out the face above the beak over several equipment positions.
		if column.y >= roundi(top*0.73) and absi(column.x) < WIDTH/4:
			var relief := PackedInt32Array()
			for dy in range(-1,2):
				for dx in range(-1,2):
					var neighbor: Vector2i = columns.get(column+Vector2i(dx,dy),span)
					relief.append(neighbor.y)
			relief.sort()
			front = relief[relief.size()/2]
		for z in range(span.x,front+1):
			volume[Vector3i(column.x,column.y,z)] = true
	var neck := roundi(top*0.53)
	var collar: Array[Vector3i] = []
	for cell: Vector3i in volume:
		if cell.y not in [neck,neck+1]: continue
		for axis: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			if not volume.has(cell+axis):
				collar.append(cell+axis)
				if cell.y == neck: collar.append(cell+2*axis)
	for cell in collar: volume[cell] = true

	var beak := roundi(top*0.66)
	for y in range(beak-1,beak+2):
		var half_width := 3-absi(y-beak)
		for x in range(-half_width,half_width+1):
			var front: Vector2i = columns[Vector2i(x,y)]
			var reach := 12 - absi(x) - 2*absi(y-beak)
			for z in range(front.y+1,reach+1):
				volume[Vector3i(x,y,z)] = true

	# Keep space beneath each wing tip and give the pinned part of the scarf depth.
	for side: int in [-1,1]:
		for y in range(6,13):
			var span := 2 if y >= 9 else 1
			for z in range(-span,span+1):
				volume[Vector3i(side*(11+int(y in range(8,11))),y,z)] = true
		for z in range(-2,3):
			volume[Vector3i(side*11,12,z)] = true
			volume[Vector3i(side*10,12,z)] = true
	for y in range(neck-5,neck):
		for x in range(-6,-3):
			var front: Vector2i = columns[Vector2i(x,y)]
			for z in range(front.y+1,front.y+4):
				volume[Vector3i(x,y,z)] = true

	var exposed := {}
	for cell: Vector3i in volume:
		var faces := 0
		for direction: Vector3i in NEIGHBORS:
			if not volume.has(cell+direction): faces += 1
		if faces > 0: exposed[cell] = faces
	var ranked: Array[Vector4] = []
	for cell: Vector3i in volume:
		var faces: int = exposed.get(cell,0)
		var band := 0
		if faces == 0:
			band = 3
			for direction: Vector3i in NEIGHBORS:
				if exposed.has(cell+direction):
					band = 2
					break
		elif faces == 1:
			band = 1
		# Include the silhouette from both sides before filling the broad surfaces.
		var rank := float(band*100 + cell.y) + 0.002*absi(cell.x) + 0.0004*absi(cell.z)
		ranked.append(Vector4(rank,cell.x,cell.y,cell.z))
	ranked.sort()
	ranked.resize(mini(CORE_COUNT,ranked.size()))
	var sockets: Array[Vector3i] = []
	var used := {}
	for point: Vector4 in ranked:
		var cell := Vector3i(int(point.y),int(point.z),int(point.w))
		sockets.append(cell)
		used[cell] = true

	var scarf: Array[Vector3i] = []
	# Start at the front of the collar, then sweep outwards in overlapping folds.
	for course in 7:
		var shift := course/3
		for cross: Vector2i in [Vector2i(0,0),Vector2i(0,-1),Vector2i(1,0),Vector2i(-1,0),
				Vector2i(1,-1),Vector2i(-1,-1),Vector2i(0,1),Vector2i(-1,1)]:
			var cell := Vector3i(-7-course,neck+shift+cross.x,7-shift+cross.y)
			if not used.has(cell): scarf.append(cell)
	return {"sockets":sockets,"extension":scarf,"step":Vector3i(-7,2,-2)}
