extends RefCounted
## An append-only layout. Each terrace opens new ground and adds tiers to the
## existing stacks, so an arrival can never move or replace an installed core.
const OPENING: Array[Vector3i] = [
	Vector3i(1,0,1),Vector3i(2,0,1),Vector3i(1,0,2),Vector3i(2,0,2),
	Vector3i(1,1,2),Vector3i(2,1,2),Vector3i(0,0,1),Vector3i(3,0,1),
	Vector3i(0,0,2),Vector3i(3,0,2),
]
var cells: Array[Vector3i] = OPENING.duplicate()
var _terrace := 0
var _tops: Dictionary[Vector2i,int] = {}

func _init() -> void:
	for cell in OPENING:
		_tops[Vector2i(cell.x,cell.z)] = cell.y+1

func ensure(count: int) -> void:
	while cells.size() < count:
		var fresh: Array[Vector3i] = []
		var depth := 3+_terrace+(_terrace+1)/2
		for row in range(0 if _terrace >= 2 else 1,depth+1):
			var bevel := maxi(0,row-(depth-3))+int(row <= 1)
			var half_width := maxi(2,3+_terrace*2-bevel)
			for column in range(2-half_width,2+half_width):
				if row == 0 and column in [-1,0,1,2,3]: continue
				var socket := Vector2i(column,row)
				var previous := int(_tops.get(socket,0))
				var off_center := absi(2*column-3)
				var ridge := mini(absi(column+_terrace/2),absi(column-3-_terrace/2))
				var crest := maxi(0,_terrace*2-ridge*2)
				var spire := ridge+absi(row-(2+_terrace/2))
				crest += maxi(0,3-spire*2)*_terrace
				var skirt := off_center/5+absi(row-(2+_terrace/2))/2
				var levels := maxi(2,3+_terrace+crest-skirt+posmod(3*column+5*row,3))
				for tier in range(previous,levels):
					fresh.append(Vector3i(column,tier,row))
				_tops[socket] = maxi(previous,levels)
		fresh.sort_custom(_before)
		cells.append_array(fresh)
		_terrace += 1

func _before(a: Vector3i,b: Vector3i) -> bool:
	var first := _priority(a)
	var second := _priority(b)
	if first != second: return first < second
	if a.z != b.z: return a.z < b.z
	return a.x < b.x

func _priority(cell: Vector3i) -> int:
	return cell.y*4+posmod(cell.x+cell.z,3)+abs(cell.z-2)
