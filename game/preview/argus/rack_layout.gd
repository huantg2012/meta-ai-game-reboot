extends RefCounted
## Grow one face of a solid block at a time. Existing sockets stay in place,
## and every occupied slot has its support even during a partial delivery.
const PITCH := Vector3(2.50,1.64,2.375)
const GRID_ORIGIN := Vector3(-4.25,-0.825,-0.90)
const OPENING: Array[Vector3i] = [
	Vector3i(1,0,1),Vector3i(2,0,1),Vector3i(1,0,2),Vector3i(2,0,2),
	Vector3i(1,1,2),Vector3i(2,1,2),Vector3i(1,1,1),Vector3i(2,1,1),
]
var cells: Array[Vector3i] = OPENING.duplicate()
var _start := Vector3i(1,0,1)
var _size := Vector3i(2,2,2)


static func position(cell: Vector3i) -> Vector3:
	return GRID_ORIGIN + Vector3(cell)*PITCH*Vector3(1,1,-1)


func ensure(count: int) -> void:
	while cells.size() < count:
		var span := Vector3(_size)*PITCH
		# Choose the shortest edge in world units because the rack pitch differs by axis.
		var axis := span.min_axis_index()
		var start := _start
		var end := _start+_size
		if axis == Vector3.AXIS_X and _size.x % 2 == 1:
			_start.x -= 1
			start.x = _start.x
			end.x = start.x+1
		else:
			start[axis] = end[axis]
			end[axis] += 1
		_size[axis] += 1
		for y in range(start.y,end.y):
			for z in range(start.z,end.z):
				for x in range(start.x,end.x):
					cells.append(Vector3i(x,y,z))
